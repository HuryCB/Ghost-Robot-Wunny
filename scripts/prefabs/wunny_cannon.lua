-- Canhão de Coelhos: ver wunny_cannon.lua, na raiz do mod.
require "prefabutil"
local Rules = require("wunny_cannonrules")

local assets = { Asset("ANIM", "anim/wunny_cannon.zip"), Asset("ANIM", "anim/wunny_robocannon.zip"), Asset("ANIM", "anim/boat_cannon.zip"), Asset("ANIM", "anim/firefighter_placement.zip") }

local function OnHammered(inst)
	inst.components.lootdropper:DropLoot()
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial("metal")
	inst:Remove()
end

local function OnHit(inst)
	inst.AnimState:PlayAnimation("hit")
	inst.AnimState:PushAnimation("idle", true)
	inst.SoundEmitter:PlaySound("monkeyisland/cannon/hit")
end

local function OnBuilt(inst)
	inst.AnimState:PlayAnimation("place")
	inst.AnimState:PushAnimation("idle", true)
	inst.SoundEmitter:PlaySound("monkeyisland/cannon/place")
end

local function OnRiderDirty(inst)
	if inst.OnRider ~= nil then
		inst.OnRider(inst, inst._rider:value())
	end
end

local function MakeCannon(name)
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddNetwork()

	MakeObstaclePhysics(inst, .4)
	inst.MiniMapEntity:SetIcon(name .. ".tex")
	inst.Transform:SetEightFaced()
	inst.AnimState:SetBank("boat_cannon")
	inst.AnimState:SetBuild(name)
	inst.AnimState:PlayAnimation("idle", true)
	inst.AnimState:HideSymbol("cannon_flap_down")
	inst:AddTag("structure")
	inst._rider = net_entity(inst.GUID, "wunny_cannon._rider", "wunny_riderdirty")
	if not TheNet:IsDedicated() then
		inst:ListenForEvent("wunny_riderdirty", OnRiderDirty)
	end

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("lootdropper")
	inst:AddComponent("savedrotation")
	inst:AddComponent("wunny_cannon")
	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(4)
	inst.components.workable:SetOnFinishCallback(OnHammered)
	inst.components.workable:SetOnWorkCallback(OnHit)
	inst:ListenForEvent("onbuilt", OnBuilt)
	MakeHauntableWork(inst)
	return inst
end

local function MakeCannonPlacer(name)
	return MakePlacer(name .. "_placer", "boat_cannon", name, "idle", nil, nil, nil, nil, nil, "eight", function(inst)
		inst.AnimState:HideSymbol("cannon_flap_down")
		local ring = CreateEntity()
		ring.persists = false
		ring.entity:AddTransform()
		ring.entity:AddAnimState()
		ring:AddTag("CLASSIFIED")
		ring:AddTag("NOCLICK")
		ring:AddTag("placer")
		ring.AnimState:SetBank("firefighter_placement")
		ring.AnimState:SetBuild("firefighter_placement")
		ring.AnimState:PlayAnimation("idle")
		ring.AnimState:SetLightOverride(1)
		ring.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
		ring.AnimState:SetLayer(LAYER_BACKGROUND)
		ring.AnimState:SetSortOrder(1)
		local scale = Rules.RANGE * 1.55 / 15
		ring.Transform:SetScale(scale, scale, scale)
		ring.entity:SetParent(inst.entity)
		inst.components.placer:LinkEntity(ring)
	end)
end

local prefabs = {}
for _, name in ipairs({ "wunny_cannon", "wunny_robocannon" }) do -- cada aparência é um prefab com as mesmas regras
	table.insert(prefabs, Prefab(name, function() return MakeCannon(name) end, assets, { "collapse_small", "dirt_puff", "reticuleaoe" }))
	table.insert(prefabs, MakeCannonPlacer(name))
end
return unpack(prefabs)
