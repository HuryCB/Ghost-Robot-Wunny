--[[
	TROPA NA TOCA: quando a Wunny usa a toca-relâmpago, os coelhos que a seguem cavam junto.

	Ninguém é interrompido. Só mergulha quem está livre (CanDive): quem luta, cumpre uma ordem,
	entrega carga, come ou se trata continua o que fazia e desce quando terminar, se ela ainda
	estiver embaixo. Assim ela pode ficar escondida enquanto eles brigam.

	Embaixo eles não são vistos nem arranjam briga por conta própria. Sobem quando ela sobe, quando
	apanham ou quando recebem uma ordem (inclusive "atacar", com ela ainda escondida).

	É um nó no topo da árvore de comportamento, acima das ordens, mais dois estados próprios nos
	stategraphs do exército. A aparência é a da toca dela (wunny_burrowdash.lua). A opção
	"Cavar comigo" do painel de ordens (G) desliga tudo.
]]

local Dash = require("wunny_burrowdash")
local Orders = require("wunny_orders")

local ANIMS = Dash.SETTINGS.bunnyform
local SOUND = Dash.SETTINGS.SOUND

local JOIN_DIST = 20 -- mais longe que isto ele primeiro chega perto dela, por cima
local FOLLOW_NEAR, FOLLOW_FAR = 3.5, 5.5 -- mais perto que isso eles se empurram
local CATCH_UP_DIST, CATCH_UP = 6, 1.7 -- quem ficou para trás cava mais rápido: ela não espera
local LOST_CHECKS = 4 -- segundos embaixo sem ela até ser puxado para fora, mesmo com o cérebro parado
local MAX_DELAY = .35 -- não mergulham todos no mesmo instante

-- A Wunny que ele segue, se ela está embaixo da terra e quer companhia.
local function GetHiddenLeader(inst)
	local leader = Orders.GetWunny(inst)
	return leader ~= nil and Dash.IsUnder(leader) and not leader:HasTag("playerghost")
		and Orders.GetPrefs(leader).dig and leader or nil
end

local function HasOtherOrder(inst)
	local order = inst._wunny_order
	return order ~= nil and order.type ~= "follow" and not Orders.IsPaused(inst)
end

local function IsInTrouble(inst)
	return inst.components.combat:HasTarget() or inst.components.health:IsDead()
		or inst.components.health.takingfiredamage or inst.vampire
		or (inst.components.hauntable ~= nil and inst.components.hauntable.panic)
end

-- O jogo marca como ocupado até quem só está à toa.
local function IsStretching(inst)
	return inst.sg.currentstate.name == "funnyidle"
end

local function CanDive(inst, leader)
	return inst:IsNear(leader, JOIN_DIST)
		and not (HasOtherOrder(inst) or IsInTrouble(inst)
			or (inst.sg:HasStateTag("busy") and not IsStretching(inst)) or inst.bufferedaction ~= nil
			or Orders.HasCargo(inst) or require("wunny_clinic").GetClinic(inst) ~= nil)
end

--------------------------------------------------------------------------------
-- Sumir e voltar
--------------------------------------------------------------------------------
local function SetGone(inst, gone)
	inst:AddOrRemoveTag("NOCLICK", gone)
end

-- Último passo da saída e também qualquer interrupção à força.
local function Finish(inst)
	if not inst._wunny_burrowed then
		return
	end
	inst._wunny_burrowed = nil
	if inst._wunny_burrowwatch ~= nil then
		inst._wunny_burrowwatch:Cancel()
		inst._wunny_burrowwatch = nil
	end
	Dash.StopTravel(inst)
	Dash.RemoveFx(inst, "_burrowdash_mound")
	Dash.RemoveFx(inst, "_burrowdash_hole")
	Dash.SetNoTarget(inst, false)
	Dash.SetHidden(inst, false)
	SetGone(inst, false)

	local target = inst._wunny_burrowtarget
	inst._wunny_burrowtarget = nil
	if target ~= nil and target:IsValid() and not inst.components.health:IsDead() then
		inst.components.combat:SetTarget(target)
	end
end

-- Quem manda subir é o cérebro, que para quando ele dorme, congela ou fica longe de todos.
local function StartWatch(inst)
	local lost = 0
	if inst._wunny_burrowwatch ~= nil then
		inst._wunny_burrowwatch:Cancel()
	end
	inst._wunny_burrowwatch = inst:DoPeriodicTask(1, function()
		lost = GetHiddenLeader(inst) == nil and lost + 1 or 0
		if lost >= LOST_CHECKS then
			Finish(inst)
			if inst.sg:HasStateTag("wunny_burrow") then
				inst.sg:GoToState("idle")
			end
		end
	end)
end

local function PatchStategraph(sg)
	local function Add(state)
		sg.states[state.name] = state
	end

	Add(State{
		name = "wunny_burrow_in",
		tags = { "busy", "nosleep", "wunny_burrow" },

		onenter = function(inst)
			inst.components.locomotor:Stop()
			inst._wunny_burrowed = true
			StartWatch(inst)
			inst.AnimState:PlayAnimation(ANIMS.enter)
			inst.AnimState:SetTime(ANIMS.enter_from * FRAMES)
			Dash.SpawnAt(inst, "wunny_burrowdash_burst", "dig")
			inst._burrowdash_hole = Dash.SpawnAt(inst, "wunny_burrowdash_hole")
			inst.sg:SetTimeout(ANIMS.hide_at * FRAMES)
		end,

		timeline = {
			TimeEvent(ANIMS.burst_at * FRAMES, function(inst)
				Dash.SpawnAt(inst, "wunny_burrowdash_burst")
				inst.SoundEmitter:PlaySound(SOUND .. "retract")
			end),
		},

		ontimeout = function(inst)
			inst.sg.statemem.done = true
			Dash.RemoveFx(inst, "_burrowdash_hole")
			Dash.StartTravel(inst)
			inst._burrowdash_mound.Transform:SetScale(1, 1, 1) -- já cresce com o tamanho dele
			SetGone(inst, true)
			inst.sg:GoToState("idle")
		end,

		onexit = function(inst)
			if not inst.sg.statemem.done then
				Finish(inst)
			end
		end,
	})

	Add(State{
		name = "wunny_burrow_out",
		tags = { "busy", "nosleep", "wunny_burrow" },

		onenter = function(inst)
			inst.components.locomotor:Stop()
			Dash.StopTravel(inst)
			if inst._burrowdash_mound ~= nil then
				inst._burrowdash_mound.AnimState:PlayAnimation("shake", true)
			end
			inst.sg:SetTimeout(Dash.SETTINGS.SHAKE_TIME + ANIMS.free_at * FRAMES)
		end,

		timeline = {
			TimeEvent(Dash.SETTINGS.SHAKE_TIME, function(inst)
				Finish(inst)
				Dash.SpawnAt(inst, "wunny_burrowdash_burst")
				inst._burrowdash_hole = Dash.SpawnAt(inst, "wunny_burrowdash_hole")
				inst.SoundEmitter:PlaySound(SOUND .. "jump")
				inst.AnimState:PlayAnimation(ANIMS.exit)
				inst.AnimState:SetTime(ANIMS.exit_from * FRAMES)
			end),
		},

		ontimeout = function(inst)
			inst.sg:GoToState("idle")
		end,

		onexit = function(inst)
			Finish(inst)
			Dash.RemoveFx(inst, "_burrowdash_hole")
		end,
	})
end

local function Surface(inst)
	if inst._wunny_burrowed and not inst.sg:HasStateTag("wunny_burrow") then
		inst.sg:GoToState("wunny_burrow_out")
	end
end

-- Manda subir já e atacar (se ainda está descendo, sobe assim que terminar).
local function SurfaceToAttack(inst, target)
	inst._wunny_burrowtarget = target
	Surface(inst)
end

--------------------------------------------------------------------------------
-- Nó da árvore de comportamento
--------------------------------------------------------------------------------
local BurrowNode = Class(BehaviourNode, function(self, inst)
	BehaviourNode._ctor(self, "WunnyBurrow")
	self.inst = inst
end)

function BurrowNode:Visit()
	local inst = self.inst
	local leader = GetHiddenLeader(inst)
	self.status = RUNNING
	self:Sleep(.1)

	if inst.sg:HasStateTag("wunny_burrow") then
		return -- entrando ou saindo
	elseif not inst._wunny_burrowed then
		if leader == nil or not CanDive(inst, leader) then
			self.dive_at = nil
			self.status = FAILED
			return
		end
		self.dive_at = self.dive_at or GetTime() + math.random() * MAX_DELAY
		if GetTime() >= self.dive_at then
			self.dive_at = nil
			inst.sg:GoToState("wunny_burrow_in")
		end
		return
	end

	if leader == nil or inst._wunny_burrowtarget ~= nil or HasOtherOrder(inst) or IsInTrouble(inst) then
		self.moving = nil
		Surface(inst)
	elseif not inst:IsNear(leader, self.moving and FOLLOW_NEAR or FOLLOW_FAR) then
		self.moving = true
		if IsStretching(inst) then
			inst.sg:GoToState("idle") -- espreguiçar-se debaixo da terra pode esperar
		end
		inst.components.locomotor:SetExternalSpeedMultiplier(inst, "wunny_burrowdash",
			TUNING.WUNNY_BURROWDASH_SPEED_MULT * (inst:IsNear(leader, CATCH_UP_DIST) and 1 or CATCH_UP))
		inst.components.locomotor:GoToEntity(leader, nil, true)
	elseif self.moving then
		self.moving = nil
		inst.components.locomotor:Stop()
	end
end

--------------------------------------------------------------------------------
-- Instalação
--------------------------------------------------------------------------------
local function Install(inst)
	local brainfn = inst.brainfn
	if brainfn == nil or inst.components.follower == nil then
		return
	end
	inst:SetBrain(function()
		local brain = brainfn()
		local _OnStart = brain.OnStart
		brain.OnStart = function(self, ...)
			_OnStart(self, ...)
			local node = BurrowNode(self.inst)
			node.parent = self.bt.root
			table.insert(self.bt.root.children, 1, node)
		end
		return brain
	end)

	-- Escondido não arranja briga.
	local combat = inst.components.combat
	local _SetTarget = combat.SetTarget
	combat.SetTarget = function(self, target, ...)
		if target ~= nil and inst._wunny_burrowed then
			return
		end
		return _SetTarget(self, target, ...)
	end

	local sleeper = inst.components.sleeper
	if sleeper ~= nil then
		local _sleeptestfn = sleeper.sleeptestfn
		sleeper:SetSleepTest(function(...)
			return GetHiddenLeader(inst) == nil and _sleeptestfn ~= nil and _sleeptestfn(...)
		end)
	end

	inst:ListenForEvent("attacked", function(_, data)
		if inst._wunny_burrowed then
			Finish(inst)
			if data ~= nil and data.attacker ~= nil and data.attacker:IsValid() then
				combat:SetTarget(data.attacker) -- o revide normal foi recusado, ele ainda estava escondido
			end
		end
	end)
	for _, event in ipairs({ "death", "gotosleep", "freeze", "enterlimbo", "onremove" }) do
		inst:ListenForEvent(event, Finish)
	end
end

local function ThinkNow(bunny)
	if bunny.brain ~= nil then
		bunny.brain:ForceUpdate()
	end
end

-- Na Wunny: quem cochila perto dela acorda para ir junto, e ninguém espera o próximo pensamento.
local function InstallLeader(player)
	player:ListenForEvent("wunny_burrowdash_start", function()
		if not Orders.GetPrefs(player).dig then
			return
		end
		for _, bunny in ipairs(Orders.GetArmy(player)) do
			if bunny:IsNear(player, JOIN_DIST) and not HasOtherOrder(bunny) then
				Orders.WakeUp(bunny)
				ThinkNow(bunny)
			end
		end
	end)
	player:ListenForEvent("wunny_burrowdash_stop", function()
		for _, bunny in ipairs(Orders.GetArmy(player)) do
			if bunny._wunny_burrowed then
				ThinkNow(bunny)
			end
		end
	end)
end

return {
	PatchStategraph = PatchStategraph,
	Install = Install,
	InstallLeader = InstallLeader,
	SurfaceToAttack = SurfaceToAttack,
}
