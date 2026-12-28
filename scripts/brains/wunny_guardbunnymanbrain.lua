require "behaviours/wander"
require "behaviours/faceentity"
require "behaviours/chaseandattack"
require "behaviours/leash"
require "behaviours/panic"
require "behaviours/chattynode"

local BrainCommon = require("brains/braincommon")

local GUARD = TUNING.WUNNY_KIT.GUARD
local TRADE_DIST = 20
local MAX_CHASE_TIME = 15
local WANDER_DIST = 6
local PLAYER_TAGS = { "player" }

local function GetTrader(inst)
	return FindEntity(inst, TRADE_DIST, function(target)
		return inst.components.trader:IsTryingToTradeWithMe(target)
	end, PLAYER_TAGS)
end

local function KeepTrader(inst, target)
	return inst.components.trader:IsTryingToTradeWithMe(target)
end

local function GetPost(inst)
	return inst.components.knownlocations:GetLocation("home")
end

local GuardBunnymanBrain = Class(Brain, function(self, inst)
	Brain._ctor(self, inst)
end)

function GuardBunnymanBrain:OnStart()
	local inst = self.inst
	self.bt = BT(inst, PriorityNode({
		BrainCommon.PanicWhenScared(inst, .25, "RABBIT_PANICBOSS"),
		WhileNode(function() return inst.components.hauntable ~= nil and inst.components.hauntable.panic end, "PanicHaunted",
			ChattyNode(inst, "RABBIT_PANICHAUNT", Panic(inst))),
		WhileNode(function() return inst.components.health.takingfiredamage end, "OnFire",
			ChattyNode(inst, "RABBIT_PANICFIRE", Panic(inst))),
		ChaseAndAttack(inst, MAX_CHASE_TIME, GUARD.watch + 10),
		FaceEntity(inst, GetTrader, KeepTrader),
		Leash(inst, GetPost, GUARD.leash, WANDER_DIST - 2, true),
		Wander(inst, GetPost, WANDER_DIST),
	}, .5))
end

return GuardBunnymanBrain
