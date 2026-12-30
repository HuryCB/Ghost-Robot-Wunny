-- Santuário dos Gêmeos: ver wunny_twinshrine.lua, na raiz do mod.
require "prefabutil"

local BANK = "rabbitshrine"
local assets = { Asset("ANIM", "anim/wunny_twinshrine.zip"), Asset("ANIM", "anim/yotr_rabbitshrine.zip") }
local prefabs = { "collapse_small", "goldnugget", "statue_transition_2" }

local function MakeNet(inst)
	local net = { price = {}, given = {} }
	for _, part in ipairs({ "sanity", "health", "gold" }) do
		net.price[part] = net_ushortint(inst.GUID, "wunny_twin.price_" .. part)
		net.given[part] = net_ushortint(inst.GUID, "wunny_twin.given_" .. part)
	end
	net.reason = net_tinybyte(inst.GUID, "wunny_twin.reason")
	net.rest = net_ushortint(inst.GUID, "wunny_twin.rest")
	net.ground = net_bool(inst.GUID, "wunny_twin.ground")
	net.dirty = net_event(inst.GUID, "wunny_twindirty")
	return net
end

local function OnHammered(inst)
	inst.components.wunny_twinshrine:DropGold()
	inst.components.lootdropper:DropLoot()
	inst.components.container:DropEverything()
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

local function fn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddLight()
	inst.entity:AddNetwork()

	MakeObstaclePhysics(inst, .7)
	inst.MiniMapEntity:SetIcon("wunny_twinshrine.tex")
	inst.AnimState:SetBank(BANK)
	inst.AnimState:SetBuild("wunny_twinshrine")
	inst.AnimState:PlayAnimation("idle", true)
	inst.AnimState:Hide("offering")

	inst.Light:SetFalloff(.7)
	inst.Light:SetIntensity(.5)
	inst.Light:SetRadius(1)
	inst.Light:SetColour(180 / 255, 150 / 255, 1)

	inst:AddTag("structure")
	inst._wunny_twin = MakeNet(inst)

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("lootdropper")
	inst.components.lootdropper.droprecipeloot = false -- a receita cheia daria lucro à Wunny, que paga menos
	inst.components.lootdropper:SetLoot({ "cutstone", "goldnugget" })
	inst:AddComponent("timer")
	inst:AddComponent("container")
	inst.components.container:WidgetSetup("wunny_twinshrine")
	inst.components.container.excludefromcrafting = true -- fabricar por perto não gasta o original
	inst.components.container.skipclosesnd, inst.components.container.skipopensnd = true, true
	inst:AddComponent("preserver")
	inst.components.preserver:SetPerishRateMultiplier(0)
	inst:AddComponent("wunny_twinshrine")

	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(4)
	inst.components.workable:SetOnFinishCallback(OnHammered)
	inst.components.workable:SetOnWorkCallback(OnHit)
	inst:ListenForEvent("onbuilt", OnBuilt)
	MakeHauntableWork(inst)
	return inst
end

return Prefab("wunny_twinshrine", fn, assets, prefabs),
	MakePlacer("wunny_twinshrine_placer", BANK, "wunny_twinshrine", "placer", nil, nil, nil, nil, nil, nil, function(inst)
		inst.AnimState:Hide("offering")
	end)
