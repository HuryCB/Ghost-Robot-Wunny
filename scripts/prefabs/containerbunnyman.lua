--[[
	COELHO CARREGADOR: um newbunnyman com um baú nas costas. As regras (como nasce, quem segue, o
	que recebe) estão em scripts/wunny_packbunny.lua e a arte em tools/gen_packbunny_art.py.
]]

local PACK = TUNING.WUNNY_KIT.PACK
local BUILD = "wunny_packbunnyman_build"

local assets = {
	Asset("ANIM", "anim/" .. BUILD .. ".zip"),
	Asset("ANIM", "anim/royal_" .. BUILD .. ".zip"),
	Asset("ANIM", "anim/ui_chester_shadow_3x4.zip"),
}

local brain = require("brains/wunny_packbrain")

local function OnDeath(inst)
	inst.components.container:Close()
	inst.components.container:DropEverything()
	local pack = SpawnPrefab("wunny_bunnypack")
	pack.Transform:SetPosition(inst.Transform:GetWorldPosition())
	pack.components.inventoryitem:OnDropped(true)
end

local function fn()
	local inst = Prefabs.newbunnyman.fn()

	inst:AddTag("NOBLOCK") -- anda colado na dona: não pode atrapalhar construção
	inst:RemoveTag("trader")

	if not TheWorld.ismastersim then
		inst.OnEntityReplicated = function() inst.replica.container:WidgetSetup("wunny_packbunny") end
		return inst
	end

	inst.AnimState:SetBuild(require("wunny_royal").GetBunnyBuild(inst, BUILD))

	inst:RemoveComponent("trader") -- o chapéu ele recebe pelo painel de roupas
	inst:RemoveComponent("inventoryitem") -- cheio de coisas, não cabe no bolso
	inst.has_nightmare_state = nil -- o pesadelo troca o build e sumiria com o baú

	inst:AddComponent("container")
	inst.components.container:WidgetSetup("wunny_packbunny")

	local health = inst.components.health
	health:SetMaxHealth(health.maxhealth + PACK.health - TUNING.BUNNYMAN_HEALTH) -- o rei já pode ter somado o dele
	health:SetAbsorptionAmount(PACK.absorb)

	local combat = inst.components.combat
	combat:SetRetargetFunction(nil, nil)
	combat:SetKeepTargetFunction(function() return false end)
	combat.SetTarget = function() end

	inst.components.sleeper:SetSleepTest(function() return false end)
	inst.components.sleeper:SetWakeTest(function() return true end)

	inst.components.follower.maxfollowtime = nil -- não vai embora

	inst:SetBrain(brain)
	inst:ListenForEvent("death", OnDeath)
	require("wunny_packbunny").Install(inst)
	return inst
end

--------------------------------------------------------------------------------
-- A mochila-baú, antes de ser entregue
--------------------------------------------------------------------------------
local function packfn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("chest")
	inst.AnimState:SetBuild("wunny_bunnypack")
	inst.AnimState:PlayAnimation("closed")
	inst.AnimState:SetScale(.7, .7)
	MakeInventoryFloatable(inst, "med", .1, .8)

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("tradable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = "images/wunny_bunnykit.xml"
	inst.components.inventoryitem.imagename = "wunny_bunnypack"
	MakeHauntableLaunch(inst)
	return inst
end

return Prefab("containerbunnyman", fn, assets, { "newbunnyman", "wunny_bunnypack", "small_puff" }),
	Prefab("wunny_bunnypack", packfn, { Asset("ANIM", "anim/wunny_bunnypack.zip"), Asset("ANIM", "anim/treasure_chest.zip") }, { "containerbunnyman" })
