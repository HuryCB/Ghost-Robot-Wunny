-- Esteira: a peça no chão, o item que a coloca e a prévia. As regras ficam em scripts/wunny_belts.lua.
local Belts = require("wunny_belts")

local assets = {
	Asset("ANIM", "anim/wunny_belt.zip"),
	Asset("ATLAS", "images/wunny_bunnykit.xml"),
	Asset("IMAGE", "images/wunny_bunnykit.tex"),
}

local function Flat(inst)
	inst.AnimState:SetBank("wunny_belt")
	inst.AnimState:SetBuild("wunny_belt")
	inst.AnimState:PlayAnimation("straight", true)
	inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
	inst.AnimState:SetLayer(LAYER_BACKGROUND)
	inst.AnimState:SetSortOrder(1)
end

local function OnHammered(inst)
	local x, y, z = inst.Transform:GetWorldPosition()
	inst.components.lootdropper:SpawnLootPrefab("wunny_belt_item")
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(x, y, z)
	fx:SetMaterial("wood")
	inst:Remove()
end

local function OnSave(inst, data)
	data.dir = inst.belt_dir
end

local function OnLoad(inst, data)
	if data ~= nil and data.dir ~= nil then
		inst.Transform:SetRotation(data.dir * 90)
	end
end

local function fn()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddNetwork()

	Flat(inst)
	inst:SetDeploySmartRadius(.5)

	inst:AddTag("structure")
	inst:AddTag("wunny_belt")

	inst.entity:SetPristine()

	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("lootdropper")
	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(1)
	inst.components.workable:SetOnFinishCallback(OnHammered)

	inst.OnSave = OnSave
	inst.OnLoad = OnLoad
	inst.OnRemoveEntity = Belts.Unregister
	inst:DoTaskInTime(0, function()
		if inst.belt_x == nil then
			Belts.Register(inst)
		end
	end)

	return inst
end

local function CanDeploy(inst, pt)
	return Belts.CanPlace(pt.x, pt.z)
end

local function OnDeploy(inst, pt, deployer, rot)
	if Belts.Place(pt.x, pt.z, deployer, rot) then
		inst.components.stackable:Get():Remove()
	end
end

local function itemfn()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("wunny_belt")
	inst.AnimState:SetBuild("wunny_belt")
	inst.AnimState:PlayAnimation("item")

	MakeInventoryFloatable(inst, "med", .1, .75)

	inst:AddTag("deploykititem") -- "Place" no lugar de "Plant"
	inst._custom_candeploy_fn = CanDeploy

	inst.entity:SetPristine()

	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("stackable")
	inst.components.stackable.maxsize = TUNING.STACK_SIZE_SMALLITEM

	inst:AddComponent("inspectable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = "images/wunny_bunnykit.xml"
	inst.components.inventoryitem.imagename = "wunny_belt_item"

	inst:AddComponent("deployable")
	inst.components.deployable.ondeploy = OnDeploy
	inst.components.deployable.keep_in_inventory_on_deploy = true -- girar não gasta: só OnDeploy tira a peça
	inst.components.deployable:SetDeployMode(DEPLOYMODE.CUSTOM)
	inst.components.deployable:SetDeploySpacing(DEPLOYSPACING.NONE)

	inst:AddComponent("fuel")
	inst.components.fuel.fuelvalue = TUNING.SMALL_FUEL
	MakeSmallBurnable(inst, TUNING.SMALL_BURNTIME)
	MakeSmallPropagator(inst)
	MakeHauntableLaunch(inst)

	return inst
end

-- A prévia já mostra para onde a peça vai andar
local function PlacerPostInit(inst)
	inst.AnimState:SetLayer(LAYER_BACKGROUND)
	inst.AnimState:SetSortOrder(3)
	inst.components.placer.onupdatetransform = function()
		if ThePlayer ~= nil then
			local x, _, z = inst.Transform:GetWorldPosition()
			inst.Transform:SetRotation(Belts.Suggest(x, z, ThePlayer, Belts.Pointing(ThePlayer, x, z)) * 90)
		end
	end
end

return Prefab("wunny_belt", fn, assets, { "wunny_belt_item", "collapse_small" }),
	Prefab("wunny_belt_item", itemfn, assets, { "wunny_belt" }),
	MakePlacer("wunny_belt_item_placer", "wunny_belt", "wunny_belt", "straight", true, nil, true, nil, nil, nil, PlacerPostInit)
