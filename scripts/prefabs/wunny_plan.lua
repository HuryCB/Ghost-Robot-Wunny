-- Plano de construção no mundo (regras em scripts/wunny_plans.lua). O que se vê e se clica é o
-- fantasma, criado em cada cliente a partir do desenho de posicionamento da receita.

local Plans = require("wunny_plans")

local function Tint(ent)
	if ent.AnimState ~= nil then
		ent.AnimState:SetMultColour(.4, .7, 1, .6)
		ent.AnimState:SetAddColour(0, .12, .4, 0)
		ent.AnimState:SetLightOverride(.35)
	end
end

local function RefreshGhost(inst)
	local ok, look = pcall(json.decode, inst._look:value())
	local recipe = ok and type(look) == "table" and AllRecipes[look.recipe] or nil
	if recipe == nil or recipe.placer == nil then
		return
	end
	inst.plan_recipe = recipe
	if inst.ghost ~= nil then
		inst.ghost:Remove()
	end
	local ghost = look.skin ~= nil and SpawnPrefab(recipe.placer, look.skin, nil, look.userid) or SpawnPrefab(recipe.placer)
	if ghost == nil then
		return
	end
	inst.ghost = ghost
	ghost.persists = false
	ghost:RemoveTag("NOCLICK")
	ghost:RemoveTag("CLASSIFIED")
	ghost:AddTag("NOBLOCK")
	ghost.entity:SetParent(inst.entity)
	ghost.Transform:SetPosition(0, 0, 0)
	ghost.client_forward_target = inst -- o mouse no fantasma aponta para o plano
	Tint(ghost)
	if ghost.components.placer ~= nil then
		for _, linked in ipairs(ghost.components.placer.linked) do
			Tint(linked)
		end
	end
end

local function RefreshNeeds(inst)
	local ok, needs = pcall(json.decode, inst._needs:value())
	inst.plan_needs = ok and type(needs) == "table" and needs or {}
end

local function GetRecipeName(recipe)
	return recipe.nameoverride ~= nil and STRINGS.NAMES[string.upper(recipe.nameoverride)]
		or STRINGS.NAMES[string.upper(recipe.product)] or STRINGS.NAMES[string.upper(recipe.name)] or recipe.name
end

local function DisplayName(inst)
	return inst.plan_recipe ~= nil and ("Plano: " .. GetRecipeName(inst.plan_recipe)) or "Plano"
end

local function OnRemove(inst)
	Plans.plans[inst] = nil
	if inst.ghost ~= nil and inst.ghost:IsValid() then
		inst.ghost:Remove()
	end
end

local function SetLook(inst, recipe, skin, userid)
	inst._look:set(json.encode({ recipe = recipe, skin = skin, userid = userid }))
	inst.plan_recipe = AllRecipes[recipe]
end

local function SetNeeds(inst, needs)
	local list = {}
	for _, v in ipairs(needs) do
		table.insert(list, { v.type, v.have, v.need })
	end
	inst._needs:set(json.encode(list))
	inst.plan_needs = list
end

local function fn()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddSoundEmitter()
	inst.entity:AddNetwork()

	inst:AddTag("wunny_plan")
	inst:AddTag("NOBLOCK")

	inst._look = net_string(inst.GUID, "wunny_plan._look", "wunny_planlook")
	inst._needs = net_string(inst.GUID, "wunny_plan._needs", "wunny_planneeds")
	inst.plan_needs = {}
	inst.displaynamefn = DisplayName
	inst.GetPlanName = function(i) return i.plan_recipe ~= nil and GetRecipeName(i.plan_recipe) or "" end
	inst:ListenForEvent("onremove", OnRemove)

	if not TheNet:IsDedicated() then
		inst:ListenForEvent("wunny_planlook", RefreshGhost)
		inst:ListenForEvent("wunny_planneeds", RefreshNeeds)
	end

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	Plans.plans[inst] = true
	inst.SetLook = SetLook
	inst.SetNeeds = SetNeeds
	inst:AddComponent("wunny_plan")
	return inst
end

return Prefab("wunny_plan", fn, nil, { "small_puff" })
