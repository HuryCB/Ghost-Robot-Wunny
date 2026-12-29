-- Baús da Wunny (números e receitas em wunny_chests.lua, arte em tools/gen_chests_art.py).
require "prefabutil"

local function onopen(inst)
	if not inst:HasTag("burnt") then
		inst.AnimState:PlayAnimation("open")
		inst.SoundEmitter:PlaySound("dontstarve/wilson/chest_open")
	end
end

local function onclose(inst)
	if not inst:HasTag("burnt") then
		inst.AnimState:PlayAnimation("close")
		inst.AnimState:PushAnimation("closed", false)
		inst.SoundEmitter:PlaySound("dontstarve/wilson/chest_close")
	end
end

local function onhammered(inst)
	if inst.components.burnable ~= nil and inst.components.burnable:IsBurning() then
		inst.components.burnable:Extinguish()
	end
	inst.components.lootdropper:DropLoot()
	if inst.components.container ~= nil then
		inst.components.container:DropEverything()
	end
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial("wood")
	inst:Remove()
end

local function onhit(inst)
	if not inst:HasTag("burnt") then
		if inst.components.container ~= nil then
			inst.components.container:DropEverything()
			inst.components.container:Close()
		end
		inst.AnimState:PlayAnimation("hit")
		inst.AnimState:PushAnimation("closed", false)
	end
end

local function onbuilt(inst)
	inst.AnimState:PlayAnimation("place")
	inst.AnimState:PushAnimation("closed", false)
	inst.SoundEmitter:PlaySound("dontstarve/common/chest_craft")
end

local function onsave(inst, data)
	if inst:HasTag("burnt") or (inst.components.burnable ~= nil and inst.components.burnable:IsBurning()) then
		data.burnt = true
	end
end

local function onload(inst, data)
	if data ~= nil and data.burnt then
		inst.components.burnable.onburnt(inst)
	end
end

local function MakeChest(name, scale)
	local assets = {
		Asset("ANIM", "anim/treasure_chest.zip"),
		Asset("ANIM", "anim/" .. name .. ".zip"),
		Asset("ANIM", "anim/ui_chester_shadow_3x4.zip"),
		Asset("ANIM", "anim/ui_tacklecontainer_3x5.zip"),
	}

	local function fn()
		local inst = CreateEntity()
		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddMiniMapEntity()
		inst.entity:AddNetwork()

		inst.MiniMapEntity:SetIcon(name .. ".tex")
		inst:SetDeploySmartRadius(.5)

		inst:AddTag("structure")
		inst:AddTag("chest")

		inst.AnimState:SetBank("chest")
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("closed")
		inst.Transform:SetScale(scale, scale, scale)
		MakeSnowCoveredPristine(inst)

		inst.entity:SetPristine()
		if not TheWorld.ismastersim then
			return inst
		end

		inst:AddComponent("inspectable")
		inst:AddComponent("container")
		inst.components.container:WidgetSetup(name)
		inst.components.container.onopenfn = onopen
		inst.components.container.onclosefn = onclose
		inst.components.container.skipclosesnd = true
		inst.components.container.skipopensnd = true

		inst:AddComponent("lootdropper")
		inst:AddComponent("workable")
		inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
		inst.components.workable:SetWorkLeft(2)
		inst.components.workable:SetOnFinishCallback(onhammered)
		inst.components.workable:SetOnWorkCallback(onhit)

		MakeSmallBurnable(inst, nil, nil, true)
		MakeMediumPropagator(inst)

		inst:AddComponent("hauntable")
		inst.components.hauntable:SetHauntValue(TUNING.HAUNT_TINY)

		inst:ListenForEvent("onbuilt", onbuilt)
		MakeSnowCovered(inst)
		inst.OnSave = onsave
		inst.OnLoad = onload
		return inst
	end

	return Prefab(name, fn, assets, { "collapse_small" }),
		MakePlacer(name .. "_placer", "chest", name, "closed", nil, nil, nil, scale)
end

local prefabs = {}
for _, def in ipairs(TUNING.WUNNY_CHESTS) do
	for _, prefab in ipairs({ MakeChest(def.name, def.scale) }) do
		table.insert(prefabs, prefab)
	end
end
return unpack(prefabs)
