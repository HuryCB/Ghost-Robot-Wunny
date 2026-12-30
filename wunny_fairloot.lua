--[[
	DEVOLUÇÃO JUSTA: a Wunny paga 1/4 das receitas, e o jogo devolve metade da receita CHEIA a quem destrói. Construir e
	martelar dava lucro. Aqui a construção lembra quanto custou, e devolve metade disso.
	A conta segue quem CONSTRUIU, nunca quem destrói:
		- feita por outro jogador: devolve o normal do jogo, também quando é a Wunny que destrói;
		- feita pela Wunny com desconto: devolve metade do que ela pagou, seja quem for que destrua;
		- a que já existia no mundo: devolve o normal, menos as que só ela sabe fazer.
	Vale para martelo, fogo, inimigos e cajado de desconstrução; a marca passa do kit para a construção e de volta.
	Só no servidor. Para desligar, use a opção "fair_loot" ou tire o modimport do modmain. Sem o mod, o mundo carrega igual.
]]
if GetModConfigData("fair_loot") == false then
	return
end

local pairs, ipairs = GLOBAL.pairs, GLOBAL.ipairs
local RoundBiasedUp, GetTime, AllRecipes = GLOBAL.RoundBiasedUp, GLOBAL.GetTime, GLOBAL.AllRecipes
local NEAR = 3

-- Quanto da receita foi pago por isto (0.25), ou nil se vale o normal do jogo.
local function GetPaid(inst, recipe)
	if inst._wunny_paid ~= nil then
		return inst._wunny_paid
	elseif recipe ~= nil and recipe.builder_tag == "wunny" and inst.components.inventoryitem == nil then
		return .25 -- construção que só ela sabe fazer, de antes desta regra
	end
end

-- Só quando ela pagou menos do que o jogo devolveria. Com o amuleto verde, por exemplo, outro personagem empata: não muda.
local function Mark(inst, paid)
	if inst ~= nil and paid ~= nil and paid < TUNING.HAMMER_LOOT_PERCENT and inst.components.stackable == nil then
		inst._wunny_paid = paid
	end
end

-- A mesma lista de ingredientes, nas quantidades que ela pagou (a conta é a de Builder:GetIngredients).
local function GetPaidIngredients(recipe, paid)
	local list = {}
	for i, part in ipairs(recipe.ingredients) do
		list[i] = GLOBAL.setmetatable({ amount = part.amount > 0 and math.max(1, RoundBiasedUp(part.amount * paid)) or part.amount }, { __index = part })
	end
	return list
end

--------------------------------------------------------------------------------
-- Lembrar quanto custou
--------------------------------------------------------------------------------
AddComponentPostInit("builder", function(self)
	self._wunny_prices = {} -- o que foi pago antes de escolher o lugar, por receita
	local _RemoveIngredients = self.RemoveIngredients
	self.RemoveIngredients = function(builder, ingredients, recname, ...)
		self._wunny_prices[recname] = not builder.freebuildmode and builder.ingredientmod or 1
		return _RemoveIngredients(builder, ingredients, recname, ...)
	end
	local function OnBuild(_, data)
		if self.inst.prefab == "wunny" and data ~= nil and data.item ~= nil and data.recipe ~= nil and not data.wunny_plan then
			Mark(data.item, self._wunny_prices[data.recipe.name] or self.ingredientmod)
			self._wunny_prices[data.recipe.name] = nil
		end
	end
	self.inst:ListenForEvent("buildstructure", OnBuild)
	self.inst:ListenForEvent("builditem", OnBuild)
end)

GLOBAL.require("wunny_fairlootmark").Mark = Mark -- os planos de construção usam

-- A marca é salva junto de um componente do jogo: sem o mod, o jogo só ignora o campo.
local function Remember(self)
	local _OnSave, _OnLoad = self.OnSave, self.OnLoad
	self.OnSave = function(component, ...)
		local data, refs
		if _OnSave ~= nil then
			data, refs = _OnSave(component, ...)
		end
		if component.inst._wunny_paid ~= nil then
			data = data or {}
			data.wunny_paid = component.inst._wunny_paid
		end
		return data, refs
	end
	self.OnLoad = function(component, data, ...)
		if data ~= nil and data.wunny_paid ~= nil then
			component.inst._wunny_paid = data.wunny_paid
		end
		if _OnLoad ~= nil then
			return _OnLoad(component, data, ...)
		end
	end
end
AddComponentPostInit("inventoryitem", Remember)

-- Kit que vira construção, ou o contrário: o que nasceu ali, neste instante, herda a marca.
local function Inherit(paid, x, y, z)
	for _, ent in ipairs(GLOBAL.TheSim:FindEntities(x, y, z, NEAR)) do
		if ent.spawntime == GetTime() and ent._wunny_paid == nil and (ent.components.lootdropper ~= nil or ent.components.inventoryitem ~= nil) then
			Mark(ent, paid)
		end
	end
end
AddComponentPostInit("deployable", function(self)
	local _Deploy = self.Deploy
	self.Deploy = function(component, pt, ...)
		local paid = component.inst._wunny_paid
		local ok, reason = _Deploy(component, pt, ...)
		if ok and paid ~= nil and pt ~= nil then
			Inherit(paid, pt:Get())
		end
		return ok, reason
	end
end)
AddComponentPostInit("portablestructure", function(self)
	local _Dismantle = self.Dismantle
	self.Dismantle = function(component, ...)
		local paid = component.inst._wunny_paid
		local x, y, z = component.inst.Transform:GetWorldPosition()
		_Dismantle(component, ...)
		if paid ~= nil then
			Inherit(paid, x, y, z)
		end
	end
end)

--------------------------------------------------------------------------------
-- Devolver
--------------------------------------------------------------------------------
AddComponentPostInit("lootdropper", function(self)
	Remember(self)
	local _GetRecipeLoot = self.GetRecipeLoot
	self.GetRecipeLoot = function(component, recipe, ...)
		local paid = recipe ~= nil and not component._wunny_inside and GetPaid(component.inst, recipe) or nil
		if paid == nil then
			return _GetRecipeLoot(component, recipe, ...)
		end
		component._wunny_inside = true -- peças que o jogo abre por dentro contam inteiras
		local loot = _GetRecipeLoot(component, GLOBAL.setmetatable({ ingredients = GetPaidIngredients(recipe, paid) }, { __index = recipe }), ...)
		component._wunny_inside = nil
		return loot
	end
end)

-- O cajado lê a receita direto: durante o feitiço, ela mostra o que foi pago.
AddComponentPostInit("spellcaster", function(self)
	local _CastSpell = self.CastSpell
	self.CastSpell = function(component, target, ...)
		local recipe = target ~= nil and target.prefab ~= nil and AllRecipes[target.prefab] or nil
		local paid = recipe ~= nil and GetPaid(target, recipe) or nil
		if paid == nil then
			return _CastSpell(component, target, ...)
		end
		local full = recipe.ingredients
		recipe.ingredients = GetPaidIngredients(recipe, paid)
		local result = { GLOBAL.pcall(_CastSpell, component, target, ...) }
		recipe.ingredients = full
		if not result[1] then
			GLOBAL.error(result[2], 0)
		end
		return GLOBAL.unpack(result, 2)
	end
end)
