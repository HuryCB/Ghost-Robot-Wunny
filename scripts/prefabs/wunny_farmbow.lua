-- Laço de criação: o item e o enfeite que aparece na casa (regras em scripts/wunny_farm.lua).

local assets = {
	Asset("ANIM", "anim/books.zip"),
	Asset("ANIM", "anim/wunny_farmbow.zip"),
}

local function common()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()
	inst.AnimState:SetBank("books")
	inst.AnimState:SetBuild("wunny_farmbow")
	inst.AnimState:PlayAnimation("book_tentacles")
	return inst
end

local function fn()
	local inst = common()
	MakeInventoryPhysics(inst)
	MakeInventoryFloatable(inst, "small", .1)

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("wunny_farmbow")
	inst:AddComponent("inspectable")
	inst:AddComponent("stackable")
	inst.components.stackable.maxsize = TUNING.STACK_SIZE_SMALLITEM
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = "images/wunny_bunnykit.xml"
	inst.components.inventoryitem.imagename = "wunny_farmbow"

	MakeSmallBurnable(inst, TUNING.SMALL_BURNTIME)
	MakeSmallPropagator(inst)
	MakeHauntableLaunch(inst)
	return inst
end

local function Attach(inst, house)
	inst.entity:SetParent(house.entity)
	-- Acima da porta: em pixels a partir da base do desenho da casa
	inst.Follower:FollowSymbol(house.GUID, "rabbit_house", 0, -400, 0)
end

local function fxfn()
	local inst = common()
	inst.entity:AddFollower()
	inst.AnimState:SetScale(1.3, 1.3)
	inst.AnimState:SetFinalOffset(1)
	inst:AddTag("FX")
	inst:AddTag("NOCLICK")

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst.persists = false
	inst.Attach = Attach
	return inst
end

return Prefab("wunny_farmbow", fn, assets, { "wunny_farmbow_fx" }),
	Prefab("wunny_farmbow_fx", fxfn, assets)
