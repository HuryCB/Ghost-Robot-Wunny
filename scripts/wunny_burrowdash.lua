--[[
	TOCA-RELÂMPAGO (tecla R): a Wunny salta para dentro da terra, corre por baixo dela mais rápido
	e salta para fora.

	Entrada e saída são dois estados do SGwilson (PatchStategraph), só no servidor. Entre elas a
	Wunny continua andando normalmente, só que invisível, com o monte de terra e as orelhas presos
	a ela (prefabs/wunny_burrowdash_fx.lua). Enquanto está embaixo ninguém a mira e ela não ataca.

	Dano, morte ou qualquer coisa que a tire do estado no meio encerra a skill na hora (Abort).
]]

local SETTINGS = {
	-- Forma normal: o mergulho e o salto do buraco de minhoca. Os tempos são em quadros.
	normal = {
		enter = "jump", burst_at = 19, hide_at = 21,
		exit = "jumpout", exit_from = 0, free_at = 19,
	},
	heavy = { -- carregando peso
		enter = "heavy_jump", burst_at = 21, hide_at = 24,
		exit = "heavy_jumpout", exit_from = 0, free_at = 20,
	},
	-- Formas de bunnyman: as animações que o próprio coelho tem para cavar e brotar do chão.
	bunnyform = {
		enter = "despawn", enter_from = 6, burst_at = 17, hide_at = 21,
		exit = "spawn_pst", exit_from = 30, free_at = 22,
	},
	SHAKE_TIME = 9 * FRAMES, -- a terra treme antes de ela saltar
	EXIT_HOP = 1.6, -- velocidade do saltinho para a frente ao sair
	TRAIL_PERIOD = .22, -- torrões que ficam para trás andando
	DROP_AGGRO_DIST = 30, -- um hound em perseguição pode estar longe e ainda vindo
	SOUND = "dontstarve_DLC001/creatures/mole/",
}

local function GetAnims(inst)
	if inst:HasTag("bunnyform") then
		return SETTINGS.bunnyform
	end
	local inventory = inst.components.inventory
	return inventory ~= nil and inventory:IsHeavyLifting() and SETTINGS.heavy or SETTINGS.normal
end

--------------------------------------------------------------------------------------
-- Aparência
--------------------------------------------------------------------------------------
local function SpawnAt(inst, prefab, anim)
	local fx = SpawnPrefab(prefab)
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	if anim ~= nil then
		fx.AnimState:PlayAnimation(anim)
	end
	return fx
end

local function RemoveFx(inst, key)
	local fx = inst[key]
	inst[key] = nil
	if fx ~= nil and fx:IsValid() then
		fx:Remove()
	end
end

local function SetHidden(inst, hidden)
	inst.AnimState:SetMultColour(1, 1, 1, hidden and 0 or 1)
	if inst.DynamicShadow ~= nil then
		inst.DynamicShadow:Enable(not hidden)
	end
end

-- O que ela tem na mão some durante o mergulho (Hide/Show como nos estados do jogo).
local function SetHandsFree(inst, free)
	if inst:HasTag("bunnyform") then
		return
	end
	local inventory = inst.components.inventory
	local armed = not free and inventory ~= nil and inventory:GetEquippedItem(EQUIPSLOTS.HANDS) ~= nil
	inst.AnimState[armed and "Show" or "Hide"](inst.AnimState, "ARM_carry")
	inst.AnimState[armed and "Hide" or "Show"](inst.AnimState, "ARM_normal")
end

--------------------------------------------------------------------------------------
-- Fora da mira
--------------------------------------------------------------------------------------
-- A tag "notarget" sozinha NÃO resolve: ela só bloqueia mira nova, e quem já perseguia continuaria
-- acertando uma tela vazia. Por isso também a varredura com DropTarget (como components/repellent.lua).
local function SetNoTarget(inst, hidden)
	if not hidden then
		if inst._burrowdash_notarget then -- só tira a tag se foi esta skill que a colocou
			inst._burrowdash_notarget = nil
			inst:RemoveTag("notarget")
		end
		return
	end
	if not inst:HasTag("notarget") then
		inst:AddTag("notarget")
		inst._burrowdash_notarget = true
	end
	local x, y, z = inst.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, SETTINGS.DROP_AGGRO_DIST, { "_combat" }, { "INLIMBO", "player" })) do
		if ent.components.combat ~= nil and ent.components.combat.target == inst then
			ent.components.combat:DropTarget()
		end
	end
end

--------------------------------------------------------------------------------------
-- Trajeto
--------------------------------------------------------------------------------------
local function StopTravel(inst)
	if inst._burrowdash_task ~= nil then
		inst._burrowdash_task:Cancel()
		inst._burrowdash_task = nil
	end
	if inst.SoundEmitter ~= nil then
		inst.SoundEmitter:KillSound("wunny_burrowdash")
	end
	inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "wunny_burrowdash")
end

local function StartTravel(inst)
	inst.components.locomotor:SetExternalSpeedMultiplier(inst, "wunny_burrowdash", TUNING.WUNNY_BURROWDASH_SPEED_MULT)
	inst:PushEvent("locomote") -- refaz a fome (prefabs/wunny.lua)
	SetHidden(inst, true)
	SetNoTarget(inst, true)

	local mound = SpawnPrefab("wunny_burrowdash_mound")
	mound.entity:SetParent(inst.entity)
	inst._burrowdash_mound = mound

	local wasmoving, trail = false, 0
	inst._burrowdash_task = inst:DoPeriodicTask(2 * FRAMES, function()
		-- Trocar de forma ou de pelagem refaz a aparência; continua escondida.
		SetHidden(inst, true)
		local moving = inst.sg:HasStateTag("moving")
		if moving ~= wasmoving then
			wasmoving = moving
			if moving then
				mound.AnimState:PlayAnimation("move", true)
				inst.SoundEmitter:PlaySound(SETTINGS.SOUND .. "move", "wunny_burrowdash")
			else
				mound.AnimState:PlayAnimation("idle", true)
				inst.SoundEmitter:KillSound("wunny_burrowdash")
			end
		end
		if moving and GetTime() >= trail then
			trail = GetTime() + SETTINGS.TRAIL_PERIOD
			SpawnAt(inst, "mole_move_fx")
		end
	end)
end

--------------------------------------------------------------------------------------
-- Encerramento: último passo da saída e também qualquer interrupção à força.
--------------------------------------------------------------------------------------
local function Finish(inst)
	if not inst.is_burrowdashing then
		return
	end
	inst.is_burrowdashing = false
	StopTravel(inst)
	RemoveFx(inst, "_burrowdash_mound")
	RemoveFx(inst, "_burrowdash_hole")
	SetNoTarget(inst, false)
	SetHidden(inst, false)
	SetHandsFree(inst, false)
	if inst.components.combat ~= nil then
		inst.components.combat.canattack = true
	end
	inst:PushEvent("locomote")
end

-- Embaixo ou descendo; a partir do momento em que começa a sair, não.
local function IsUnder(inst)
	return inst.is_burrowdashing and inst.sg.currentstate.name ~= "wunny_burrow_out"
end

local function CanChangeState(inst)
	return not (inst.sg == nil or inst.sg:HasStateTag("busy") or inst.sg:HasStateTag("attack")
		or inst.components.health:IsDead() or inst:HasTag("playerghost"))
end

local function Toggle(inst)
	if not CanChangeState(inst) then
		return -- inclui estar no meio da entrada ou da saída
	elseif inst.is_burrowdashing then
		inst:ClearBufferedAction()
		inst.sg:GoToState("wunny_burrow_out")
		inst:PushEvent("wunny_burrowdash_stop")
		return
	end
	-- Não serve para fugir de briga nem para usar montada.
	local rider = inst.components.rider
	if inst.components.combat.target ~= nil or (rider ~= nil and rider:IsRiding()) then
		return
	end
	inst:ClearBufferedAction()
	inst.sg:GoToState("wunny_burrow_in")
	inst:PushEvent("wunny_burrowdash_start") -- a tropa cava junto (wunny_burrowarmy.lua)
end

--------------------------------------------------------------------------------------
-- Estados. As tags seguem o wunny_jumpwall, onde está explicado o porquê de cada uma: o estado só
-- existe no servidor, então o cliente não pode prever nada durante ele.
--------------------------------------------------------------------------------------
local TAGS = { "doing", "busy", "pausepredict", "nopredict", "nomorph", "nosleep" }

local function EnterState(inst)
	inst.components.locomotor:Stop()
	if inst.components.playercontroller ~= nil then
		inst.components.playercontroller:RemotePausePrediction()
	end
end

local function PatchStategraph(sg)
	sg.states["wunny_burrow_in"] = State{
		name = "wunny_burrow_in",
		tags = TAGS,

		onenter = function(inst)
			EnterState(inst)
			inst.is_burrowdashing = true
			inst.components.combat.canattack = false

			local anims = GetAnims(inst)
			SetHandsFree(inst, true)
			inst.AnimState:PlayAnimation(anims.enter)
			if anims.enter_from ~= nil then
				inst.AnimState:SetTime(anims.enter_from * FRAMES)
			end
			SpawnAt(inst, "wunny_burrowdash_burst", "dig")
			inst._burrowdash_hole = SpawnAt(inst, "wunny_burrowdash_hole")
			inst.SoundEmitter:PlaySound(SETTINGS.SOUND .. "emerge")
			inst.SoundEmitter:PlaySound("wanda1/wanda/jump_whoosh")

			inst.sg.statemem.burst = inst:DoTaskInTime(anims.burst_at * FRAMES, function()
				SpawnAt(inst, "wunny_burrowdash_burst")
				inst.SoundEmitter:PlaySound(SETTINGS.SOUND .. "retract")
				inst.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
			end)
			inst.sg:SetTimeout(anims.hide_at * FRAMES)
		end,

		ontimeout = function(inst)
			inst.sg.statemem.done = true
			RemoveFx(inst, "_burrowdash_hole")
			SetHandsFree(inst, false)
			StartTravel(inst)
			inst.sg:GoToState("idle")
		end,

		onexit = function(inst)
			inst.sg.statemem.burst:Cancel()
			if not inst.sg.statemem.done then
				Finish(inst)
			end
		end,
	}

	sg.states["wunny_burrow_out"] = State{
		name = "wunny_burrow_out",
		tags = TAGS,

		onenter = function(inst)
			EnterState(inst)
			StopTravel(inst)
			if inst._burrowdash_mound ~= nil then
				inst._burrowdash_mound.AnimState:PlayAnimation("shake", true)
			end
			inst.SoundEmitter:PlaySound(SETTINGS.SOUND .. "emerge")

			local anims = GetAnims(inst)
			inst.sg.statemem.anims = anims
			inst.sg:SetTimeout(SETTINGS.SHAKE_TIME + anims.free_at * FRAMES)
		end,

		timeline = {
			TimeEvent(SETTINGS.SHAKE_TIME, function(inst)
				local anims = inst.sg.statemem.anims
				RemoveFx(inst, "_burrowdash_mound")
				inst._burrowdash_hole = SpawnAt(inst, "wunny_burrowdash_hole")
				SpawnAt(inst, "wunny_burrowdash_burst")
				inst.SoundEmitter:PlaySound(SETTINGS.SOUND .. "jump")

				inst.AnimState:PlayAnimation(anims.exit)
				if anims.exit_from > 0 then
					inst.AnimState:SetTime(anims.exit_from * FRAMES)
				end
				SetHandsFree(inst, true)
				SetHidden(inst, false)
				SetNoTarget(inst, false)
				inst.Physics:SetMotorVel(SETTINGS.EXIT_HOP, 0, 0)
			end),
		},

		ontimeout = function(inst)
			inst.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
			inst.sg:GoToState("idle", true) -- true: deixa a animação do pouso terminar
		end,

		onexit = function(inst)
			inst.Physics:Stop()
			Finish(inst)
		end,
	}
end

local function Install(inst)
	inst.is_burrowdashing = false
	inst.ToggleBurrowDash = Toggle
	inst:ListenForEvent("attacked", Finish)
	inst:ListenForEvent("death", Finish)
	inst:ListenForEvent("mounted", Finish)
	inst:ListenForEvent("onremove", Finish)
end

return {
	SETTINGS = SETTINGS,
	Install = Install,
	PatchStategraph = PatchStategraph,
	IsUnder = IsUnder,
	-- peças usadas também pela tropa
	SpawnAt = SpawnAt,
	RemoveFx = RemoveFx,
	SetHidden = SetHidden,
	SetNoTarget = SetNoTarget,
	StartTravel = StartTravel,
	StopTravel = StopTravel,
}
