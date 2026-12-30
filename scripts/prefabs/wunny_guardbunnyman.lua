--[[
	GUARDA DA TORRE (wunny_bunnytower): um everythingbunnyman que não dorme, não segue ninguém e
	defende os arredores do posto: ataca os monstros que chegam e, antes deles, qualquer bicho que esteja
	mirando um jogador dentro da área (GUARD.defend). Bicho pacífico fica em paz. Reaproveita o prefab pronto e só troca o que é diferente.
]]

local GUARD = TUNING.WUNNY_KIT.GUARD
local BUILD = "manrabbit_enforcer_build"

local brain = require("brains/wunny_guardbunnymanbrain")

local BunnyAlly = require("wunny_bunnyally")

local KEEP = 8 -- quanto além da área vigiada ele ainda briga
local RETARGET_MUST_TAGS = { "_combat", "_health" }
local RETARGET_CANT_TAGS = { "INLIMBO", "player" }
local RETARGET_ONEOF_TAGS = { "monster", "pirate", "wonkey" }

-- O posto é a torre; sem ela (martelada), onde ele estiver.
local function GetPost(inst)
	return inst.components.knownlocations:GetLocation("home") or inst:GetPosition()
end

-- Este bicho está atrás de um jogador vivo que está na área da torre?
local function IsAfterPlayer(guy, post)
	local target = guy.components.combat ~= nil and guy.components.combat.target or nil
	return target ~= nil and target.isplayer and target:IsValid() and not target:HasTag("playerghost")
		and target:GetDistanceSqToPoint(post) < GUARD.watch * GUARD.watch
end

-- Os nossos ficam de fora, mesmo zangados: coelhos, casa de criação e quem segue um jogador.
local function IsOurs(guy)
	local leader = guy.components.follower ~= nil and guy.components.follower:GetLeader() or nil
	return BunnyAlly.BelongsToWunny(guy) or guy:HasTag("wunny_farmbunny") or (leader ~= nil and leader.isplayer)
end

local function FindAttacker(inst, post)
	local best, bestdist
	for _, guy in ipairs(TheSim:FindEntities(post.x, 0, post.z, GUARD.watch + KEEP, RETARGET_MUST_TAGS, RETARGET_CANT_TAGS)) do
		if guy ~= inst and IsAfterPlayer(guy, post) and not IsOurs(guy) and inst.components.combat:CanTarget(guy) then
			local dist = inst:GetDistanceSqToInst(guy)
			if bestdist == nil or dist < bestdist then
				best, bestdist = guy, dist
			end
		end
	end
	return best
end

local function Retarget(inst)
	if inst:IsInLimbo() then
		return
	end
	local post = GetPost(inst)
	if GUARD.defend then
		local current = inst.components.combat.target
		if current ~= nil and current:IsValid() and IsAfterPlayer(current, post) then
			return -- já está defendendo alguém: termina este antes
		end
		local attacker = FindAttacker(inst, post)
		if attacker ~= nil then
			inst._wunny_defending = attacker
			return attacker, true -- larga o que estiver fazendo
		end
	end
	local best, bestdist
	for _, guy in ipairs(TheSim:FindEntities(post.x, 0, post.z, GUARD.watch, RETARGET_MUST_TAGS, RETARGET_CANT_TAGS, RETARGET_ONEOF_TAGS)) do
		local dist = inst:GetDistanceSqToInst(guy)
		if (bestdist == nil or dist < bestdist) and inst.components.combat:CanTarget(guy) then
			best, bestdist = guy, dist
		end
	end
	return best
end

local function KeepTarget(inst, target)
	local range = GUARD.watch + KEEP
	-- Entrou na briga só para defender alguém, e o bicho desistiu de todos: deixa ir.
	if target == inst._wunny_defending and target.components.combat ~= nil and target.components.combat.target == nil
		and not target:HasAnyTag(RETARGET_ONEOF_TAGS) then
		inst._wunny_defending = nil
		return false
	end
	return not (target.sg ~= nil and target.sg:HasStateTag("hiding"))
		and inst.components.combat:CanTarget(target)
		and target:GetDistanceSqToPoint(GetPost(inst)) < range * range
end

local function fn()
	local inst = Prefabs.everythingbunnyman.fn()

	inst.Transform:SetScale(GUARD.scale, GUARD.scale, GUARD.scale)
	inst.AnimState:SetBuild(BUILD)
	inst.AnimState:SetClientsideBuildOverride("insane", BUILD, "manrabbit_beard_build")

	if not TheWorld.ismastersim then
		return inst
	end

	-- Se já há rei, o prefab de base se vestiu de royal com a escala dele: refaz com a do guarda.
	inst._royal_basescale = GUARD.scale
	if inst._royal_look then
		local scale = GUARD.scale * require("wunny_royal").BUNNY_SCALE
		inst.Transform:SetScale(scale, scale, scale)
	end
	inst:ListenForEvent("timerdone", function(_, data)
		if data ~= nil and data.name == "forcenightmare" and not inst.components.timer:TimerExists("forcenightmare") then
			inst.AnimState:SetBuild(BUILD)
		end
	end)

	inst.components.health:SetMaxHealth(inst.components.health.maxhealth + GUARD.health)
	inst.components.combat.externaldamagemultipliers:SetModifier("wunny_guard", GUARD.damage)
	inst.components.combat:SetRetargetFunction(2, Retarget)
	inst.components.combat:SetKeepTargetFunction(KeepTarget)

	-- Dorme só se for forçado (dardo, flauta).
	inst.components.sleeper:SetSleepTest(function() return false end)
	inst.components.sleeper:SetWakeTest(function() return true end)

	-- Aceita equipamento, mas não cenoura: não larga o posto para seguir ninguém.
	local test = inst.components.trader.test
	inst.components.trader:SetAcceptTest(function(guard, item, ...)
		return item.components.equippable ~= nil and test(guard, item, ...)
	end)

	inst:SetBrain(brain)
	return inst
end

return Prefab("wunny_guardbunnyman", fn, { Asset("ANIM", "anim/manrabbit_enforcer_build.zip") }, { "everythingbunnyman" })
