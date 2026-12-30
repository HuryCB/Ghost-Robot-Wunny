-- Saco de Mudança, vazio e cheio: ver wunny_movesack.lua, na raiz do mod. Usa a animação do saco de batatas do jogo.
local Rules = require("wunny_moverules")

local assets = { Asset("ANIM", "anim/wunny_movesack.zip"), Asset("ANIM", "anim/potato_sack.zip") }
local ATLAS = "images/wunny_bunnykit.xml"

local function common(anim)
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddNetwork()
	inst.AnimState:SetBank("potato_sack_empty")
	inst.AnimState:SetBuild("wunny_movesack")
	inst.AnimState:PlayAnimation(anim)
	return inst
end

local function empty()
	local inst = common("xxx_idle_empty")
	MakeInventoryPhysics(inst)
	inst.AnimState:SetScale(.7, .7)
	MakeInventoryFloatable(inst)

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = ATLAS
	inst.components.inventoryitem.imagename = "wunny_movesack"
	inst:AddComponent("finiteuses")
	inst.components.finiteuses:SetMaxUses(Rules.USES)
	inst.components.finiteuses:SetUses(Rules.USES)
	inst:AddComponent("wunny_movesack")
	MakeHauntableLaunch(inst)
	return inst
end

local function GetName(inst)
	local what = inst.movesack_what:value()
	return STRINGS.NAMES.WUNNY_MOVESACK_FULL .. (what ~= "" and " (" .. (STRINGS.NAMES[string.upper(what)] or what) .. ")" or "")
end

-- Não queima, não quebra e não vai para as cavernas sem o dono: a construção não pode sumir.
local function full()
	local inst = common("idle_full")
	inst.entity:AddMiniMapEntity()
	inst.MiniMapEntity:SetIcon("wunny_movesack_full.tex")
	inst.MiniMapEntity:SetPriority(5)
	MakeHeavyObstaclePhysics(inst, .45)
	inst:SetPhysicsRadiusOverride(.45)
	inst:AddTag("heavy")
	inst:AddTag("irreplaceable")
	inst:AddTag("NOBLOCK") -- dá para montar no lugar em que ele está
	inst.movesack_what = net_string(inst.GUID, "wunny_movesack.what")
	inst.movesack_skin = net_string(inst.GUID, "wunny_movesack.skin")
	inst.displaynamefn = GetName

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("heavyobstaclephysics")
	inst.components.heavyobstaclephysics:SetRadius(.45)
	inst:AddComponent("inspectable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.cangoincontainer = false
	inst.components.inventoryitem.atlasname = ATLAS
	inst.components.inventoryitem.imagename = "wunny_movesack_full"
	inst:AddComponent("equippable")
	inst.components.equippable.equipslot = EQUIPSLOTS.BODY
	inst.components.equippable:SetOnEquip(function(_, owner) owner.AnimState:OverrideSymbol("swap_body", "wunny_movesack", "swap_body") end)
	inst.components.equippable:SetOnUnequip(function(_, owner) owner.AnimState:ClearOverrideSymbol("swap_body") end)
	inst.components.equippable.walkspeedmult = Rules.SPEED
	inst:AddComponent("wunny_movesack")
	return inst
end

return Prefab("wunny_movesack", empty, assets, { "wunny_movesack_full", "sand_puff" }),
	Prefab("wunny_movesack_full", full, assets, { "wunny_movesack", "sand_puff" })
