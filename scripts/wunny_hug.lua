--[[
	ABRAÇO: a Wunny vai até um coelho que a segue, abraça por uns segundos e recupera um pouco de
	sanidade. Levar dano interrompe, e aí não gasta a recarga.

	Números em TUNING.WUNNY_HUG. A ideia é só compensar o que ela perde num dia longe da toca
	(cerca de 11), sem tomar o lugar de comida, roupa e sono.
]]

TUNING.WUNNY_HUG = {
	sanity = 8,       -- com um coelho
	per_bunny = 2,    -- a mais por outro coelho que a segue e está perto
	max = 14,
	near = 8,         -- distância desses outros
	reach = 12,       -- até onde ela vai buscar um abraço
	time = 3,         -- segundos
	side = 1.3,       -- distância entre os dois
	cooldown = TUNING.TOTAL_DAY_TIME,
}
local HUG = TUNING.WUNNY_HUG

local function Say(player, text)
	player.components.talker:Say(text)
end

local function GetWait(player)
	return math.max(0, (player._wunny_hugready or 0) - GetTime())
end

local function CanHug(player, bunny)
	return bunny ~= nil and bunny:IsValid() and not bunny:IsInLimbo()
		and not bunny.components.health:IsDead()
		and bunny.components.follower ~= nil and bunny.components.follower:GetLeader() == player
		and (bunny.components.combat == nil or bunny.components.combat.target == nil)
end

-- Todos os que podem ser abraçados até `range`, do mais perto ao mais longe.
local function FindBunnies(player, range)
	local list = {}
	for _, bunny in ipairs(require("wunny_orders").GetArmy(player)) do
		if CanHug(player, bunny) and player:IsNear(bunny, range) then
			table.insert(list, bunny)
		end
	end
	table.sort(list, function(a, b) return player:GetDistanceSqToInst(a) < player:GetDistanceSqToInst(b) end)
	return list
end

-- Um dos lados do coelho na tela de quem joga: atrás dele, que é bem maior, ela sumiria.
-- rx, rz: para onde é a direita na câmera dela.
local function GetSpot(player, bunny, rx, rz)
	if type(rx) ~= "number" or type(rz) ~= "number" or not (rx * rx + rz * rz > .01) then
		rx, rz = 1, -1
	end
	local length = math.sqrt(rx * rx + rz * rz)
	local x, _, z = bunny.Transform:GetWorldPosition()
	local px, _, pz = player.Transform:GetWorldPosition()
	local side = (px - x) * rx + (pz - z) * rz >= 0 and 1 or -1
	for _, sign in ipairs({ side, -side }) do
		local pt = Vector3(x + rx / length * sign * HUG.side, 0, z + rz / length * sign * HUG.side)
		if TheWorld.Map:IsPassableAtPoint(pt.x, 0, pt.z) then
			return pt
		end
	end
end

-- Tecla. O cliente só pede; tudo é conferido aqui, no servidor.
local function TryHug(player, rx, rz)
	if player.prefab ~= "wunny" or player:HasTag("playerghost") or player.sg == nil or player.sg:HasStateTag("busy")
		or player.is_burrowdashing or require("wunny_bunnyform").IsInForm(player)
		or player.components.rider:IsRiding() or player.components.inventory:IsHeavyLifting() then
		return false
	end
	if GetWait(player) > 0 then
		local days = GetWait(player) / TUNING.TOTAL_DAY_TIME
		Say(player, days > .5 and "Já ganhei abraço hoje." or "Daqui a pouco peço outro abraço.")
		return false
	end
	local bunny = FindBunnies(player, HUG.reach)[1]
	if bunny == nil then
		Say(player, "Nenhum coelho livre por perto para abraçar.")
		return false
	end
	bunny.components.locomotor:Stop()
	local act = BufferedAction(player, bunny, ACTIONS.WUNNY_HUG)
	local spot = GetSpot(player, bunny, rx, rz)
	if spot ~= nil then
		act.arrivedist = .2
		player.components.locomotor:GoToPoint(spot, act, true)
	else
		player.components.locomotor:PushAction(act, true)
	end
	return true
end

-- Fim do abraço (função da ação).
local function Finish(act)
	local player, bunny = act.doer, act.target
	if player == nil or player.prefab ~= "wunny" or GetWait(player) > 0 or not CanHug(player, bunny) then
		return false
	end
	local others = #FindBunnies(player, HUG.near) - 1
	player._wunny_hugready = GetTime() + HUG.cooldown
	player.components.sanity:DoDelta(math.min(HUG.max, HUG.sanity + HUG.per_bunny * math.max(0, others)))
	return true
end

local function MakeState()
	return State{
		name = "wunny_hug",
		tags = { "doing", "busy", "pausepredict" },

		onenter = function(inst)
			inst.components.locomotor:Stop()
			if inst.components.playercontroller ~= nil then
				inst.components.playercontroller:RemotePausePrediction()
			end
			local bunny = inst.bufferedaction ~= nil and inst.bufferedaction.target or nil
			if GetWait(inst) > 0 or not CanHug(inst, bunny) then
				inst:ClearBufferedAction()
				inst.sg:GoToState("idle")
				return
			end
			inst:ForceFacePoint(bunny.Transform:GetWorldPosition())
			inst.AnimState:PlayAnimation("pet_big", true)

			bunny.components.locomotor:Stop()
			require("wunny_orders").WakeUp(bunny)
			bunny:ForceFacePoint(inst.Transform:GetWorldPosition())
			if not bunny.sg:HasStateTag("busy") then
				bunny.sg:GoToState("funnyidle")
			end
			local fx = SpawnPrefab("emote_fx")
			fx.entity:SetParent(bunny.entity)
			fx.entity:AddFollower()
			fx.Follower:FollowSymbol(bunny.GUID, "pig_torso", 0, -140, 0)

			inst.sg.statemem.bunny = bunny
			inst.sg:SetTimeout(HUG.time)
		end,

		onupdate = function(inst)
			-- O coelho saiu de perto ou entrou numa briga: não vale.
			local bunny = inst.sg.statemem.bunny
			if bunny ~= nil and not (CanHug(inst, bunny) and inst:IsNear(bunny, 4)) then
				inst.sg:GoToState("idle")
			end
		end,

		ontimeout = function(inst)
			inst:PerformBufferedAction()
			inst.sg:GoToState("idle")
		end,

		onexit = function(inst)
			if inst.bufferedaction ~= nil and inst.bufferedaction.action == ACTIONS.WUNNY_HUG then
				inst:ClearBufferedAction()
			end
		end,
	}
end

local function OnSave(player, data)
	local wait = GetWait(player)
	data.wunny_hugwait = wait > 0 and wait or nil
end

local function OnLoad(player, data)
	if data ~= nil and data.wunny_hugwait ~= nil then
		player._wunny_hugready = GetTime() + data.wunny_hugwait
	end
end

return { TryHug = TryHug, Finish = Finish, MakeState = MakeState, GetWait = GetWait, OnSave = OnSave, OnLoad = OnLoad }
