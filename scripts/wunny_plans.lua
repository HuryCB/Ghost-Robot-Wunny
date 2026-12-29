--[[
	PLANOS DE CONSTRUÇÃO (pré-construção), para qualquer personagem.

	No menu de fabricação, o botão da planta marca o lugar da construção em azul, mesmo sem material.
	Qualquer jogador entrega o que tiver; quando completa, a construção aparece. O fantasma usa o
	desenho de posicionamento da própria receita, então vale também para construções de outros mods.
	Entregar, terminar e desmanchar: scripts/components/wunny_plan.lua. Menu e mouse: wunny_plans.lua.
]]

local MAX_PER_PLAYER = 40
local MAX_DISTANCE = 40

local plans = {} -- servidor: todos os planos do mundo

-- Fica de fora o que não é só "material no chão": paga com vida, exige estação ou tem regra própria.
local function CanPlan(recipe)
	return recipe ~= nil and recipe.placer ~= nil and #recipe.ingredients > 0
		and #recipe.character_ingredients == 0 and #recipe.tech_ingredients == 0
		and not recipe.manufactured and recipe.canbuild == nil and recipe.limitedamount == nil
		and not recipe.unlocks_from_skin and recipe.level.ORPHANAGE == 0
end

local PLAN_TAGS = { "wunny_plan" }

-- Dois planos no mesmo lugar nunca poderiam virar construção
local function IsFreeOfPlans(pt, recipe)
	return #TheSim:FindEntities(pt.x, 0, pt.z, math.max(.5, (recipe.min_spacing or 3.2) - .05), PLAN_TAGS) == 0
end

local function CanPlaceAt(pt, recipe, rot, player)
	return TheWorld.Map:GetPlatformAtPoint(pt.x, pt.z) == nil
		and IsFreeOfPlans(pt, recipe)
		and TheWorld.Map:CanDeployRecipeAtPoint(pt, recipe, rot, player)
end

-- Servidor: pedido do cliente, então nada aqui é confiável.
local function Place(player, name, x, z, rot, skin)
	if type(name) ~= "string" or type(x) ~= "number" or type(z) ~= "number" or type(rot) ~= "number"
		or x ~= x or z ~= z or rot ~= rot or player.components.builder == nil or player:HasTag("playerghost") then
		return nil
	end
	local builder, recipe = player.components.builder, GetValidRecipe(name)
	if not CanPlan(recipe) or player:GetDistanceSqToPoint(x, 0, z) > MAX_DISTANCE * MAX_DISTANCE then
		return nil
	end
	if not builder:KnowsRecipe(recipe)
		and not (builder:CanLearn(name) and CanPrototypeRecipe(recipe.level, builder.accessible_tech_trees)) then
		return nil
	end
	local count = 0
	for plan in pairs(plans) do
		count = count + (plan.components.wunny_plan.userid == player.userid and 1 or 0)
	end
	if count >= MAX_PER_PLAYER then
		player.components.talker:Say("Já tenho planos demais. Melhor terminar alguns.")
		return nil
	end
	if not CanPlaceAt(Vector3(x, 0, z), recipe, rot, player) then
		return nil
	end
	skin = type(skin) == "string" and PREFAB_SKINS[recipe.product] ~= nil
		and ValidateRecipeSkinRequest(player.userid, recipe.product, skin) or nil
	local plan = SpawnPrefab("wunny_plan")
	plan.Transform:SetPosition(x, 0, z)
	plan.Transform:SetRotation(rot)
	plan.components.wunny_plan:Setup(recipe, skin, player)
	plan.SoundEmitter:PlaySound("dontstarve/common/place_structure_straw")
	return plan
end

return { plans = plans, CanPlan = CanPlan, CanPlaceAt = CanPlaceAt, Place = Place }
