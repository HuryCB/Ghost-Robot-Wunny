-- Bomba de Cenoura: explode de leve e solta coelhinhos que atraem os inimigos (números em wunny_bunnykit.lua).

require "behaviours/panic"
require "behaviours/leash"

local BOMB = TUNING.WUNNY_KIT.BOMB
local ATLAS = "images/wunny_bunnykit.xml"

local ENEMY_TAGS = { "_combat", "_health" }
local BLAST_CANT_TAGS = { "INLIMBO", "flight", "invisible", "notarget", "noattack", "player", "companion", "wall", "structure", "wunny_decoy" }
local TAUNT_CANT_TAGS = { "INLIMBO", "player", "companion", "epic", "wall", "structure", "wunny_decoy" } -- chefe não cai nessa

local function HasPlayerLeader(ent)
	local leader = ent.components.follower ~= nil and ent.components.follower:GetLeader() or nil
	return leader ~= nil and leader.isplayer
end

local function IsArmy(ent)
	return ent:HasTag("manrabbit") or require("wunny_outfit").IsArmyPrefab(ent.prefab) -- ultra e sombrio não têm a tag
end

--------------------------------------------------------------------------------
-- Coelhinho
--------------------------------------------------------------------------------
local DecoyBrain = Class(Brain, function(self, inst)
	Brain._ctor(self, inst)
end)

function DecoyBrain:OnStart()
	local inst = self.inst
	self.bt = BT(inst, PriorityNode({
		Leash(inst, function() return inst._center end, BOMB.stray, 1.5, true),
		Panic(inst),
	}, .25))
end

-- Chama para si quem está atacando a Wunny, os coelhos ou qualquer aliado de jogador.
local function Taunt(inst)
	local x, y, z = inst.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, BOMB.taunt, ENEMY_TAGS, TAUNT_CANT_TAGS)) do
		local combat = ent.components.combat
		local target = combat ~= nil and combat.target or nil
		if combat ~= nil and not IsArmy(ent) and not HasPlayerLeader(ent) and not ent.components.health:IsDead()
			and not (target ~= nil and target:HasTag("wunny_decoy"))
			and (target ~= nil and (target.isplayer or IsArmy(target) or HasPlayerLeader(target))
				or target == nil and ent:HasTag("hostile")) then
			combat:SetTarget(inst)
		end
	end
end

local function Vanish(inst)
	SpawnPrefab("small_puff").Transform:SetPosition(inst.Transform:GetWorldPosition())
	inst:Remove()
end

local function decoyfn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddDynamicShadow()
	inst.entity:AddNetwork()

	MakeCharacterPhysics(inst, 1, .5)
	inst.DynamicShadow:SetSize(1, .75)
	inst.Transform:SetFourFaced()

	inst.AnimState:SetBank("rabbit")
	inst.AnimState:SetBuild("rabbit_winter_build")
	inst.AnimState:PlayAnimation("idle", true)
	inst.AnimState:SetMultColour(1, .8, .55, 1)

	inst:AddTag("animal")
	inst:AddTag("smallcreature")
	inst:AddTag("companion")
	inst:AddTag("wunny_decoy")
	inst:AddTag("NOBLOCK")

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst.persists = false
	inst.sounds = { scream = "dontstarve/rabbit/scream", hurt = "dontstarve/rabbit/scream_short" }

	inst:AddComponent("locomotor")
	inst.components.locomotor.runspeed = TUNING.RABBIT_RUN_SPEED
	inst:SetStateGraph("SGrabbit")
	inst:SetBrain(DecoyBrain)

	inst:AddComponent("inspectable")
	inst:AddComponent("lootdropper")
	inst:AddComponent("health")
	inst.components.health:SetMaxHealth(BOMB.decoy_health)
	inst:AddComponent("combat")
	inst.components.combat.hiteffectsymbol = "chest"

	inst._center = inst:GetPosition()
	inst:DoTaskInTime(0, function()
		inst._center = inst:GetPosition()
	end)
	inst:DoPeriodicTask(.5, Taunt, .1)
	inst:DoTaskInTime(BOMB.decoy_time + math.random(), Vanish)
	inst:ListenForEvent("death", function()
		inst:DoTaskInTime(0, Vanish)
	end)
	return inst
end

--------------------------------------------------------------------------------
-- Bomba (o arremesso é o da bomba de mosquito do jogo)
--------------------------------------------------------------------------------
local function OnEquip(inst, owner)
	owner.AnimState:OverrideSymbol("swap_object", "swap_wunny_carrotbomb", "swap_mosquitobomb")
	owner.AnimState:Show("ARM_carry")
	owner.AnimState:Hide("ARM_normal")
end

local function OnUnequip(inst, owner)
	owner.AnimState:Hide("ARM_carry")
	owner.AnimState:Show("ARM_normal")
end

local function OnThrown(inst)
	inst:AddTag("NOCLICK")
	inst.persists = false
	inst.AnimState:PlayAnimation("spin_loop", true)
	inst.SoundEmitter:PlaySound("meta4/mosquito_bomb/spin_lp", "toss")

	inst.Physics:SetMass(1)
	inst.Physics:SetFriction(0)
	inst.Physics:SetDamping(0)
	inst.Physics:SetCollisionGroup(COLLISION.CHARACTERS)
	inst.Physics:SetCollisionMask(COLLISION.GROUND, COLLISION.OBSTACLES, COLLISION.ITEMS)
	inst.Physics:SetCapsule(.2, .2)
end

local function OnHit(inst, attacker)
	inst.SoundEmitter:KillSound("toss")
	inst.SoundEmitter:PlaySound("meta4/mosquito_bomb/explode")
	attacker = attacker ~= nil and attacker:IsValid() and attacker or nil

	local x, _, z = inst.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, 0, z, BOMB.radius, ENEMY_TAGS, BLAST_CANT_TAGS)) do
		if ent:IsValid() and ent.components.combat ~= nil and not IsArmy(ent) and not HasPlayerLeader(ent)
			and not ent.components.health:IsDead() then
			ent.components.combat:GetAttacked(attacker or inst, BOMB.damage)
		end
	end

	local start = math.random() * TWOPI
	for i = 1, BOMB.decoys do
		local angle = start + i * TWOPI / BOMB.decoys
		local dx, dz = math.cos(angle) * 1.2, math.sin(angle) * 1.2
		if TheWorld.Map:IsPassableAtPoint(x + dx, 0, z + dz) then
			SpawnPrefab("wunny_decoybunny").Transform:SetPosition(x + dx, 0, z + dz)
		end
	end

	inst.AnimState:PlayAnimation("used")
	inst:ListenForEvent("animover", inst.Remove)
	inst:DoTaskInTime(3, inst.Remove)
end

local function ReticuleTargetFn()
	local pos = Vector3()
	for r = 6.5, 3.5, -.25 do
		pos.x, pos.y, pos.z = ThePlayer.entity:LocalToWorldSpace(r, 0, 0)
		if TheWorld.Map:IsPassableAtPoint(pos:Get()) and not TheWorld.Map:IsGroundTargetBlocked(pos) then
			return pos
		end
	end
	return pos
end

local function bombfn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddNetwork()

	inst.Transform:SetTwoFaced()
	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("mosquitobomb")
	inst.AnimState:SetBuild("wunny_carrotbomb")
	inst.AnimState:PlayAnimation("idle")

	inst:AddComponent("reticule")
	inst.components.reticule.targetfn = ReticuleTargetFn
	inst.components.reticule.twinstickcheckscheme = true
	inst.components.reticule.twinstickmode = 1
	inst.components.reticule.twinstickrange = 8
	inst.components.reticule.ease = true

	MakeInventoryFloatable(inst, "small", .23, 1.15)

	-- tags dos componentes weapon e complexprojectile
	inst:AddTag("weapon")
	inst:AddTag("projectile")
	inst:AddTag("complexprojectile")

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = ATLAS
	inst.components.inventoryitem.imagename = "wunny_carrotbomb"
	inst:AddComponent("locomotor")
	inst:AddComponent("stackable")

	inst:AddComponent("complexprojectile")
	inst.components.complexprojectile:SetHorizontalSpeed(15)
	inst.components.complexprojectile:SetGravity(-35)
	inst.components.complexprojectile:SetLaunchOffset(Vector3(.25, 1, 0))
	inst.components.complexprojectile:SetOnLaunch(OnThrown)
	inst.components.complexprojectile:SetOnHit(OnHit)

	inst:AddComponent("weapon")
	inst.components.weapon:SetDamage(0)
	inst.components.weapon:SetRange(8, 10)

	inst:AddComponent("equippable")
	inst.components.equippable:SetOnEquip(OnEquip)
	inst.components.equippable:SetOnUnequip(OnUnequip)
	inst.components.equippable.equipstack = true

	MakeHauntableLaunch(inst)
	return inst
end

return Prefab("wunny_carrotbomb", bombfn, {
		Asset("ANIM", "anim/mosquitobomb.zip"),
		Asset("ANIM", "anim/wunny_carrotbomb.zip"),
		Asset("ANIM", "anim/swap_wunny_carrotbomb.zip"),
	}, { "wunny_decoybunny", "reticule", "reticuleaoe", "reticuleaoeping" }),
	Prefab("wunny_decoybunny", decoyfn, {
		Asset("ANIM", "anim/ds_rabbit_basic.zip"),
		Asset("ANIM", "anim/rabbit_winter_build.zip"),
	}, { "small_puff" })
