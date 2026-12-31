-- Esteira: a peça no chão, o item que a coloca e a prévia. As regras ficam em scripts/wunny_belts.lua.
local Belts = require("wunny_belts")

-- Cada aparência é um par de prefabs com as mesmas regras; peças diferentes se emendam
local LOOKS = {
	{ name = "wunny_belt", fx = "wood" },
	{ name = "wunny_robobelt", fx = "metal" },
}

local function MakeBelt(look)
	local name, item = look.name, look.name .. "_item"
	local assets = {
		Asset("ANIM", "anim/" .. name .. ".zip"),
		Asset("ATLAS", "images/wunny_bunnykit.xml"),
		Asset("IMAGE", "images/wunny_bunnykit.tex"),
	}

	local function Flat(inst)
		inst.AnimState:SetBank(name)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("straight", true)
		inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
		inst.AnimState:SetLayer(LAYER_BACKGROUND)
		inst.AnimState:SetSortOrder(1)
	end

	local function OnHammered(inst)
		local x, y, z = inst.Transform:GetWorldPosition()
		inst.components.lootdropper:SpawnLootPrefab(item)
		local fx = SpawnPrefab("collapse_small")
		fx.Transform:SetPosition(x, y, z)
		fx:SetMaterial(look.fx)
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
		if Belts.Place(pt.x, pt.z, deployer, rot, name) then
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
		inst.components.inventoryitem.imagename = item

		inst:AddComponent("deployable")
		inst.components.deployable.ondeploy = OnDeploy
		inst.components.deployable.keep_in_inventory_on_deploy = true -- girar não gasta: só OnDeploy tira a peça
		inst.components.deployable:SetDeployMode(DEPLOYMODE.CUSTOM)
		inst.components.deployable:SetDeploySpacing(DEPLOYSPACING.NONE)

		if look.fx == "wood" then
			inst:AddComponent("fuel")
			inst.components.fuel.fuelvalue = TUNING.SMALL_FUEL
			MakeSmallBurnable(inst, TUNING.SMALL_BURNTIME)
			MakeSmallPropagator(inst)
		end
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

	return Prefab(name, fn, assets, { item, "collapse_small" }),
		Prefab(item, itemfn, assets, { name }),
		MakePlacer(item .. "_placer", name, name, "straight", true, nil, true, nil, nil, nil, PlacerPostInit)
end

local prefabs = {}
for _, look in ipairs(LOOKS) do
	for _, prefab in ipairs({ MakeBelt(look) }) do
		table.insert(prefabs, prefab)
	end
end
return unpack(prefabs)
