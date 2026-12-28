-- Coelho carregador: fica junto da dona, espera com o baú aberto e foge de inimigo (wunny_packbunny.lua).

require "behaviours/follow"
require "behaviours/panic"
require "behaviours/runaway"
require "behaviours/standstill"

local BrainCommon = require("brains/braincommon")

local MIN_DIST, TARGET_DIST, MAX_DIST = 0, 2.5, 5
local SEE_ENEMY, SAFE_DIST = 6, 10
local STRAY = 12 -- fugindo, não se afasta da dona mais que isto

local ENEMIES = { oneoftags = { "hostile", "monster" }, notags = { "player", "INLIMBO", "companion", "manrabbit", "NOCLICK" } }

local function GetLeader(inst)
	return inst.components.follower:GetLeader()
end

local function MayFlee(hunter, inst)
	local leader = GetLeader(inst)
	return leader == nil or inst:IsNear(leader, STRAY)
end

local PackBrain = Class(Brain, function(self, inst)
	Brain._ctor(self, inst)
end)

function PackBrain:OnStart()
	local inst = self.inst
	self.bt = BT(inst, PriorityNode({
		BrainCommon.PanicWhenScared(inst, .25, "RABBIT_PANICBOSS"),
		WhileNode(function() return inst.components.hauntable ~= nil and inst.components.hauntable.panic end, "PanicHaunted", Panic(inst)),
		WhileNode(function() return inst.components.health.takingfiredamage end, "OnFire", Panic(inst)),
		WhileNode(function() return inst.components.container:IsOpen() end, "ChestOpen", StandStill(inst)),
		RunAway(inst, ENEMIES, SEE_ENEMY, SAFE_DIST, MayFlee),
		Follow(inst, GetLeader, MIN_DIST, TARGET_DIST, MAX_DIST),
		StandStill(inst),
	}, .25))
end

return PackBrain
