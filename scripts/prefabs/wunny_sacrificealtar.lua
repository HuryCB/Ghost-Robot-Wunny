-- Altar de Sacrifício: ver scripts/wunny_sacrifice.lua.
require "prefabutil"

local Sacrifice = require("wunny_sacrifice")
local BANK, BUILD = "rabbitshrine", "wunny_sacrificealtar"
local assets = { Asset("ANIM", "anim/wunny_sacrificealtar.zip"), Asset("ANIM", "anim/yotr_rabbitshrine.zip") }
local prefabs = { "collapse_small", "statue_transition_2" }

local function OnHammered(inst)
	inst.components.lootdropper:DropLoot()
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial("stone")
	inst:Remove()
end

local function OnHit(inst)
	inst.AnimState:PlayAnimation("hit")
	inst.AnimState:PushAnimation("idle", true)
end

local function OnBuilt(inst)
	inst.AnimState:PlayAnimation("place")
	inst.AnimState:PushAnimation("idle", true)
	inst.SoundEmitter:PlaySound("dontstarve/common/rabbit_hutch_craft")
end

local function OnSacrificed(inst)
	inst.AnimState:PlayAnimation("use")
	inst.AnimState:PushAnimation("idle", true)
	inst.SoundEmitter:PlaySound("dontstarve/common/ghost_spawn")
	SpawnPrefab("statue_transition_2").Transform:SetPosition(inst.Transform:GetWorldPosition())
end

local function OnActivate(inst, doer)
	inst.components.activatable.inactive = true -- nunca fica "usado"
	return Sacrifice.Toggle(doer, inst)
end

local function GetActivateVerb()
	return "WUNNY_SACRIFICE"
end

local function fn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddLight()
	inst.entity:AddNetwork()

	MakeObstaclePhysics(inst, .7)
	inst.MiniMapEntity:SetIcon("wunny_sacrificealtar.tex")
	inst.AnimState:SetBank(BANK)
	inst.AnimState:SetBuild(BUILD)
	inst.AnimState:PlayAnimation("idle", true)
	inst.AnimState:Hide("offering")

	inst.Light:SetFalloff(.7)
	inst.Light:SetIntensity(.55)
	inst.Light:SetRadius(1.4)
	inst.Light:SetColour(1, 140 / 255, 60 / 255)

	inst:AddTag("structure")
	inst.GetActivateVerb = GetActivateVerb
	inst.activatable_CanActivate = Sacrifice.CanUse -- lido pelo jogo nos dois lados: só a Wunny vê a ação

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("lootdropper")
	inst.components.lootdropper.droprecipeloot = false -- a receita cheia daria lucro à Wunny, que paga menos
	inst.components.lootdropper:SetLoot({ "cutstone", "cutstone" })

	inst:AddComponent("activatable")
	inst.components.activatable.OnActivate = OnActivate
	inst.components.activatable.CanActivateFn = Sacrifice.CanUse
	inst.components.activatable.quickaction = true

	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(4)
	inst.components.workable:SetOnFinishCallback(OnHammered)
	inst.components.workable:SetOnWorkCallback(OnHit)
	inst:ListenForEvent("onbuilt", OnBuilt)
	inst:ListenForEvent("wunny_sacrificed", OnSacrificed)
	MakeHauntableWork(inst)
	return inst
end

return Prefab("wunny_sacrificealtar", fn, assets, prefabs),
	MakePlacer("wunny_sacrificealtar_placer", BANK, BUILD, "placer", nil, nil, nil, nil, nil, nil, function(inst)
		inst.AnimState:Hide("offering")
	end)
