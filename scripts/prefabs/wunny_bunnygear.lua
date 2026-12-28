-- Armadura de Bunnyman, armadura de Beardlord e bastão de Beardlord (números em wunny_bunnykit.lua).

local ATLAS = "images/wunny_bunnykit.xml"

local function MakeInventoryItem(inst, name)
	inst:AddComponent("inspectable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = ATLAS
	inst.components.inventoryitem.imagename = name
end

local function MakeArmor(name, bank, tuning)
	local function OnBlocked(owner)
		owner.SoundEmitter:PlaySound("dontstarve/wilson/hit_armour")
	end

	local function OnEquip(inst, owner)
		owner.AnimState:OverrideSymbol("swap_body", name, "swap_body")
		inst:ListenForEvent("blocked", OnBlocked, owner)
	end

	local function OnUnequip(inst, owner)
		owner.AnimState:ClearOverrideSymbol("swap_body")
		inst:RemoveEventCallback("blocked", OnBlocked, owner)
	end

	local function fn()
		local inst = CreateEntity()
		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddNetwork()

		MakeInventoryPhysics(inst)

		inst.AnimState:SetBank(bank)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("anim")

		inst.foleysound = "dontstarve/movement/foley/trunksuit"
		MakeInventoryFloatable(inst, "small", .2, .8)

		inst.entity:SetPristine()
		if not TheWorld.ismastersim then
			return inst
		end

		MakeInventoryItem(inst, name)
		inst:AddComponent("tradable")

		inst:AddComponent("armor")
		inst.components.armor:InitCondition(tuning.uses, tuning.absorb)

		inst:AddComponent("insulator")
		inst.components.insulator:SetInsulation(tuning.insulation)

		inst:AddComponent("equippable")
		inst.components.equippable.equipslot = EQUIPSLOTS.BODY
		inst.components.equippable.dapperness = tuning.dapperness or 0
		inst.components.equippable:SetOnEquip(OnEquip)
		inst.components.equippable:SetOnUnequip(OnUnequip)

		MakeSmallBurnable(inst, TUNING.SMALL_BURNTIME)
		MakeSmallPropagator(inst)
		MakeHauntableLaunch(inst)
		return inst
	end

	return Prefab(name, fn, { Asset("ANIM", "anim/" .. name .. ".zip"), Asset("ANIM", "anim/" .. bank .. ".zip") })
end

--------------------------------------------------------------------------------
-- Bastão
--------------------------------------------------------------------------------
local BAT = TUNING.WUNNY_KIT.BAT

-- O dano fica num número (não numa função): o painel de equipar compara armas por ele.
local function UpdateDamage(inst, owner)
	local madness = 0
	if owner ~= nil and owner.components.sanity ~= nil then
		madness = 1 - owner.components.sanity:GetPercent()
	elseif owner ~= nil and owner.beardlord then -- bunnyman em pesadelo
		madness = 1
	end
	inst.components.weapon:SetDamage(Lerp(BAT.min_damage, BAT.max_damage, madness))
end

local function OnBatEquip(inst, owner)
	owner.AnimState:OverrideSymbol("swap_object", "swap_beardlordbat", "swap_ham_bat")
	owner.AnimState:Show("ARM_carry")
	owner.AnimState:Hide("ARM_normal")
	inst._onsanity = function() UpdateDamage(inst, owner) end
	inst:ListenForEvent("sanitydelta", inst._onsanity, owner)
	UpdateDamage(inst, owner)
end

local function OnBatUnequip(inst, owner)
	owner.AnimState:Hide("ARM_carry")
	owner.AnimState:Show("ARM_normal")
	inst:RemoveEventCallback("sanitydelta", inst._onsanity, owner)
	UpdateDamage(inst)
end

local function OnBatAttack(inst, attacker)
	if attacker ~= nil and attacker.components.sanity ~= nil then
		attacker.components.sanity:DoDelta(BAT.sanity) -- "sanitydelta" atualiza o dano
	else
		UpdateDamage(inst, attacker)
	end
end

local function BatFn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("ham_bat")
	inst.AnimState:SetBuild("beardlordbat")
	inst.AnimState:PlayAnimation("idle")

	inst:AddTag("weapon")
	MakeInventoryFloatable(inst, "med", nil, { 1, .5, 1 }, true, -13, { sym_build = "swap_beardlordbat", sym_name = "swap_ham_bat", bank = "ham_bat" })

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	MakeInventoryItem(inst, "beardlordbat")

	inst:AddComponent("weapon")
	inst.components.weapon:SetDamage(BAT.min_damage)
	inst.components.weapon:SetOnAttack(OnBatAttack)

	inst:AddComponent("finiteuses")
	inst.components.finiteuses:SetMaxUses(BAT.uses)
	inst.components.finiteuses:SetUses(BAT.uses)
	inst.components.finiteuses:SetOnFinished(inst.Remove)

	inst:AddComponent("equippable")
	inst.components.equippable:SetOnEquip(OnBatEquip)
	inst.components.equippable:SetOnUnequip(OnBatUnequip)

	MakeHauntableLaunch(inst)
	return inst
end

return MakeArmor("armor_bunnyman", "armor_trunkvest_winter", TUNING.WUNNY_KIT.ARMOR_BUNNYMAN),
	MakeArmor("armor_beardlord", "armor_grass", TUNING.WUNNY_KIT.ARMOR_BEARDLORD),
	Prefab("beardlordbat", BatFn, {
		Asset("ANIM", "anim/ham_bat.zip"),
		Asset("ANIM", "anim/beardlordbat.zip"),
		Asset("ANIM", "anim/swap_beardlordbat.zip"),
	})
