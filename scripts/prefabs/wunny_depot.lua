-- Toca-Depósito: ver wunny_depot.lua, na raiz do mod.
require "prefabutil"

local BANK = "rabbitshrine"
local assets = { Asset("ANIM", "anim/wunny_depot.zip"), Asset("ANIM", "anim/yotr_rabbitshrine.zip") }
local prefabs = { "collapse_big", "sand_puff" }

local function OnHammered(inst)
	inst.components.lootdropper:DropLoot()
	inst.components.container:DropEverything()
	local fx = SpawnPrefab("collapse_big")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial("wood")
	inst:Remove()
end

local function OnHit(inst)
	inst.AnimState:PlayAnimation("hit")
	inst.AnimState:PushAnimation("idle", true)
	inst.components.container:Close()
end

local function OnBuilt(inst)
	inst.AnimState:PlayAnimation("place")
	inst.AnimState:PushAnimation("idle", true)
	inst.SoundEmitter:PlaySound("dontstarve/common/rabbit_hutch_craft")
end

local function fn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddNetwork()

	MakeObstaclePhysics(inst, .8)
	inst.MiniMapEntity:SetIcon("wunny_depot.tex")
	inst.AnimState:SetBank(BANK)
	inst.AnimState:SetBuild("wunny_depot")
	inst.AnimState:PlayAnimation("idle", true)
	inst.AnimState:Hide("offering")
	inst:AddTag("structure")

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("lootdropper")
	-- Menos do que a Wunny paga: com a receita cheia, martelar daria lucro a ela.
	inst.components.lootdropper.droprecipeloot = false
	inst.components.lootdropper:SetLoot({ "boards", "boards", "rope", "goldnugget", "goldnugget", "goldnugget", "goldnugget", "goldnugget", "manrabbit_tail" })
	inst:AddComponent("container")
	inst.components.container:WidgetSetup("wunny_depot")
	inst.components.container.excludefromcrafting = true
	inst:AddComponent("wunny_depot")

	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(6)
	inst.components.workable:SetOnFinishCallback(OnHammered)
	inst.components.workable:SetOnWorkCallback(OnHit)
	inst:ListenForEvent("onbuilt", OnBuilt)
	MakeHauntableWork(inst)
	return inst
end

return Prefab("wunny_depot", fn, assets, prefabs),
	MakePlacer("wunny_depot_placer", BANK, "wunny_depot", "placer", nil, nil, nil, nil, nil, nil, function(inst)
		inst.AnimState:Hide("offering")
	end)
