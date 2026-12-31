-- Braço: a peça no chão, o item que a coloca e a prévia. As regras ficam em scripts/wunny_arms.lua.
local Belts = require("wunny_belts")
local Arms = require("wunny_arms")

-- Cada aparência é um par de prefabs com as mesmas regras
local LOOKS = {
	{ name = "wunny_arm", fx = "wood" },
	{ name = "wunny_roboarm", fx = "metal" },
}

local function MakeArm(look)
	local name, item = look.name, look.name .. "_item"
	local assets = {
		Asset("ANIM", "anim/" .. name .. ".zip"),
		Asset("ATLAS", "images/wunny_bunnykit.xml"),
		Asset("IMAGE", "images/wunny_bunnykit.tex"),
	}

	local function OnHammered(inst)
		Arms.Drop(inst)
		inst.components.lootdropper:SpawnLootPrefab(item)
		local fx = SpawnPrefab("collapse_small")
		fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
		fx:SetMaterial(look.fx)
		inst:Remove()
	end

	local function OnSave(inst, data)
		data.dir = inst.arm_dir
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

		inst.AnimState:SetBank(name)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("wait", true)
		inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
		inst.AnimState:SetLayer(LAYER_BACKGROUND)
		inst.AnimState:SetSortOrder(3) -- a pata passa por cima da esteira

		inst:SetDeploySmartRadius(.5)

		inst:AddTag("structure")
		inst:AddTag("wunny_arm")

		inst.entity:SetPristine()

		if not TheWorld.ismastersim then
			return inst
		end

		inst:AddComponent("inspectable")
		inst:AddComponent("inventory")
		inst.components.inventory.maxslots = 1
		inst.components.inventory.ignoresound = true

		inst:AddComponent("lootdropper")
		inst:AddComponent("workable")
		inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
		inst.components.workable:SetWorkLeft(1)
		inst.components.workable:SetOnFinishCallback(OnHammered)

		inst.OnSave = OnSave
		inst.OnLoad = OnLoad
		inst:DoTaskInTime(0, function()
			if inst.arm_task == nil then
				Arms.Start(inst)
			end
		end)

		return inst
	end

	local function CanDeploy(inst, pt)
		return Arms.CanPlace(pt.x, pt.z)
	end

	local function OnDeploy(inst, pt, deployer, rot)
		if Arms.Place(name, pt.x, pt.z, rot) then
			inst.components.stackable:Get():Remove()
		end
	end

	local function itemfn()
		local inst = CreateEntity()

		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddNetwork()

		MakeInventoryPhysics(inst)

		inst.AnimState:SetBank(name)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("item")

		MakeInventoryFloatable(inst, "med", .1, .75)

		inst:AddTag("deploykititem")
		inst._custom_candeploy_fn = CanDeploy

		inst.entity:SetPristine()

		if not TheWorld.ismastersim then
			return inst
		end

		inst:AddComponent("stackable")
		inst.components.stackable.maxsize = TUNING.STACK_SIZE_MEDITEM

		inst:AddComponent("inspectable")
		inst:AddComponent("inventoryitem")
		inst.components.inventoryitem.atlasname = "images/wunny_bunnykit.xml"
		inst.components.inventoryitem.imagename = item

		inst:AddComponent("deployable")
		inst.components.deployable.ondeploy = OnDeploy
		inst.components.deployable.keep_in_inventory_on_deploy = true -- girar não gasta
		inst.components.deployable:SetDeployMode(DEPLOYMODE.CUSTOM)
		inst.components.deployable:SetDeploySpacing(DEPLOYSPACING.NONE)

		MakeHauntableLaunch(inst)

		return inst
	end

	local function PlacerPostInit(inst)
		inst.AnimState:SetLayer(LAYER_BACKGROUND)
		inst.AnimState:SetSortOrder(4)
		inst.components.placer.onupdatetransform = function()
			if ThePlayer ~= nil then
				local x, _, z = inst.Transform:GetWorldPosition()
				inst.Transform:SetRotation(Arms.Suggest(x, z, Belts.Pointing(ThePlayer, x, z)) * 90)
			end
		end
	end

	return Prefab(name, fn, assets, { item, "collapse_small" }),
		Prefab(item, itemfn, assets, { name }),
		MakePlacer(item .. "_placer", name, name, "wait", true, nil, true, nil, nil, nil, PlacerPostInit)
end

local prefabs = {}
for _, look in ipairs(LOOKS) do
	for _, prefab in ipairs({ MakeArm(look) }) do
		table.insert(prefabs, prefab)
	end
end
return unpack(prefabs)
