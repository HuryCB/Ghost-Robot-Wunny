-- Coelho do livro de guerra: só luta e acompanha a Wunny. Não foge ferido, não come, não trabalha.
require "behaviours/wander"
require "behaviours/follow"
require "behaviours/faceentity"
require "behaviours/chaseandattack"
require "behaviours/panic"
require "behaviours/chattynode"

local MAX_CHASE_TIME, MAX_CHASE_DIST = 15, 30
local MIN_FOLLOW, TARGET_FOLLOW, MAX_FOLLOW = 2, 5, 9

local function GetLeader(inst)
	return inst.components.follower:GetLeader()
end

local function KeepFacing(inst, target)
	return GetLeader(inst) == target
end

local BookBunnymanBrain = Class(Brain, function(self, inst)
	Brain._ctor(self, inst)
end)

function BookBunnymanBrain:OnStart()
	local inst = self.inst
	self.bt = BT(inst, PriorityNode({
		WhileNode(function() return inst.components.hauntable ~= nil and inst.components.hauntable.panic end, "PanicHaunted",
			ChattyNode(inst, "RABBIT_PANICHAUNT", Panic(inst))),
		WhileNode(function() return inst.components.health.takingfiredamage end, "OnFire",
			ChattyNode(inst, "RABBIT_PANICFIRE", Panic(inst))),
		ChaseAndAttack(inst, MAX_CHASE_TIME, MAX_CHASE_DIST),
		Follow(inst, GetLeader, MIN_FOLLOW, TARGET_FOLLOW, MAX_FOLLOW),
		FaceEntity(inst, GetLeader, KeepFacing),
		Wander(inst),
	}, .5))
end

return BookBunnymanBrain
