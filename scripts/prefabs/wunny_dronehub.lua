-- Estação de robôs coletores e os robôs: ver wunny_dronehub.lua, na raiz do mod.
require "prefabutil"
local Rules = require("wunny_dronerules")

local BANK = "rabbitshrine"
local RING = 1.55 / 15 -- o desenho "firefighter_placement" tem 15 de raio nesta escala

local function OnHammered(inst)
	inst.components.lootdropper:DropLoot()
	inst.components.container:DropEverything()
	local fx = SpawnPrefab("collapse_big")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial("metal")
	inst:Remove()
end

local function OnHit(inst)
	if not inst:HasTag("burnt") then
		inst.AnimState:PlayAnimation("hit")
		inst.AnimState:PushAnimation("idle", true)
		inst.components.container:Close()
	end
end

local function OnBuilt(inst)
	inst.AnimState:PlayAnimation("place")
	inst.AnimState:PushAnimation("idle", true)
	inst.SoundEmitter:PlaySound("dontstarve/common/together/battery/place")
end

local function GetStatus(inst)
	return not inst.components.wunny_dronehub.on and "OFF" or nil
end

local function MakeRing(parent, range)
	local ring = CreateEntity()
	ring.entity:SetCanSleep(false)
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
	ring.AnimState:SetAddColour(0, .2, .5, 0)
	ring.Transform:SetScale(range * RING, range * RING, range * RING)
	ring.entity:SetParent(parent.entity)
	return ring
end

local function MakeHub(name, version)
	local assets = { Asset("ANIM", "anim/" .. name .. ".zip"), Asset("ANIM", "anim/yotr_rabbitshrine.zip"), Asset("ANIM", "anim/firefighter_placement.zip") }

	local function ShowRange(inst, on)
		if on and inst.helper == nil then
			inst.helper = MakeRing(inst, version.range)
		elseif not on and inst.helper ~= nil then
			inst.helper:Remove()
			inst.helper = nil
		end
	end

	local function fn()
		local inst = CreateEntity()
		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddMiniMapEntity()
		inst.entity:AddNetwork()

		MakeObstaclePhysics(inst, .7)
		inst.MiniMapEntity:SetIcon(name .. ".tex")
		inst.AnimState:SetBank(BANK)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("idle", true)
		inst.AnimState:Hide("offering")
		inst:AddTag("structure")
		inst:AddTag("wunny_dronehub")
		inst._wunny_on = net_bool(inst.GUID, "wunny_dronehub._wunny_on")
		inst._wunny_on:set(true)

		if not TheNet:IsDedicated() then
			inst:AddComponent("deployhelper")
			for hub in pairs(Rules.VERSIONS) do
				inst.components.deployhelper:AddRecipeFilter(hub)
			end
			for _, chest in ipairs({ "treasurechest", "icebox", "dragonflychest", "wunny_carrotchest", "wunny_royalchest", "wunnyicebox", "saltbox" }) do
				inst.components.deployhelper:AddRecipeFilter(chest)
			end
			inst.components.deployhelper.onenablehelper = ShowRange
		end

		inst.entity:SetPristine()
		if not TheWorld.ismastersim then
			return inst
		end

		inst:AddComponent("inspectable")
		inst.components.inspectable.getstatus = GetStatus
		inst:AddComponent("lootdropper")
		inst:AddComponent("container")
		inst.components.container:WidgetSetup(name)
		inst.components.container.excludefromcrafting = true
		inst:AddComponent("preserver") -- a amostra não pode apodrecer: a lista perderia o item
		inst.components.preserver:SetPerishRateMultiplier(0)
		inst:AddComponent("wunny_dronehub")
		inst.components.wunny_dronehub.version = version

		inst:AddComponent("workable")
		inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
		inst.components.workable:SetWorkLeft(5)
		inst.components.workable:SetOnFinishCallback(OnHammered)
		inst.components.workable:SetOnWorkCallback(OnHit)
		inst:ListenForEvent("onbuilt", OnBuilt)
		MakeHauntableWork(inst)
		return inst
	end

	return Prefab(name, fn, assets, { version.drone, "collapse_big" }),
		MakePlacer(name .. "_placer", BANK, name, "placer", nil, nil, nil, nil, nil, nil, function(inst)
			inst.AnimState:Hide("offering")
			inst.components.placer:LinkEntity(MakeRing(inst, version.range))
		end)
end

local function MakeDrone(name)
	local assets = { Asset("ANIM", "anim/" .. name .. ".zip"), Asset("ANIM", "anim/wx_scanner.zip") }
	return Prefab(name, function()
		local inst = CreateEntity()
		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddDynamicShadow()
		inst.entity:AddNetwork()

		MakeTinyFlyingCharacterPhysics(inst, 1, .3)
		inst.DynamicShadow:SetSize(1, .6)
		inst.Transform:SetFourFaced()
		inst.Transform:SetScale(.75, .75, .75)
		inst.AnimState:SetBank("scanner")
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("walk_loop", true)
		inst.AnimState:Hide("top_light")
		inst.AnimState:Hide("bottom_light")
		inst:AddTag("flying")
		inst:AddTag("ignorewalkableplatformdrowning")
		inst:AddTag("NOCLICK")
		inst:AddTag("NOBLOCK")
		inst:AddTag("notarget")

		inst.entity:SetPristine()
		if not TheWorld.ismastersim then
			return inst
		end
		inst.persists = false
		inst:AddComponent("updatelooper")
		return inst
	end, assets)
end

local list = {}
for name, version in pairs(Rules.VERSIONS) do
	for _, prefab in ipairs({ MakeHub(name, version) }) do
		table.insert(list, prefab)
	end
	table.insert(list, MakeDrone(version.drone))
end
return unpack(list)
