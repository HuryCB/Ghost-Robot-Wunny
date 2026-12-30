--[[
	MÁQUINAS DA WUNNY: nomes e receitas. O que elas têm de diferente fica em scripts/wunny_machines.lua e o código delas é
	gerado do jogo por tools/gen_machines.py. A versão real é feita a partir do kit da comum.
	A receita entrega o kit; quem é destruída devolve conforme a receita de mesmo nome.
]]
local STRINGS, Ingredient, TECH = GLOBAL.STRINGS, GLOBAL.Ingredient, GLOBAL.TECH
local ATLAS = "images/wunny_bunnykit.xml"
local FILTERS = { "CHARACTER", "STRUCTURES" }

-- A Wunny paga um quarto do que está aqui
local LIST = {
	{ kind = "catapult", title = "Catapult",
		text = "Always awake, shoots farther and faster than Winona's. Click it to take it along",
		royal_text = "Twice as sturdy, with the longest shot of all",
		cost = { Ingredient("sewing_tape", 1), Ingredient("twigs", 3), Ingredient("rocks", 15) },
		royal = { Ingredient("gears", 4), Ingredient("transistor", 4), Ingredient("moonrocknugget", 8), Ingredient("purplegem", 4) }, tech = TECH.MAGIC_TWO },
	{ kind = "battery_low", title = "Generator",
		text = "Powers Wunny's and Winona's machines. Click it to take it along",
		royal_text = "Holds twice the fuel and burns half of it",
		cost = { Ingredient("sewing_tape", 1), Ingredient("log", 2), Ingredient("nitre", 2) },
		royal = { Ingredient("gears", 4), Ingredient("transistor", 4), Ingredient("nitre", 12), Ingredient("goldnugget", 16) }, tech = TECH.SCIENCE_TWO },
	{ kind = "battery_high", title = "G.E.M.erator",
		text = "Gem power for Wunny's and Winona's machines. Click it to take it along",
		royal_text = "Gems last twice as long, with longer wires",
		cost = { Ingredient("sewing_tape", 1), Ingredient("boards", 2), Ingredient("transistor", 2) },
		royal = { Ingredient("gears", 4), Ingredient("purplegem", 4), Ingredient("moonrocknugget", 8), Ingredient("goldnugget", 16) }, tech = TECH.MAGIC_TWO },
	{ kind = "spotlight", title = "Spotlight",
		text = "A wider light that follows from farther away. Click it to take it along",
		royal_text = "The widest light, with longer wires",
		cost = { Ingredient("sewing_tape", 1), Ingredient("goldnugget", 2), Ingredient("fireflies", 2) },
		royal = { Ingredient("transistor", 4), Ingredient("yellowgem", 2), Ingredient("fireflies", 4), Ingredient("goldnugget", 16) }, tech = TECH.MAGIC_TWO },
}

local function AddMachine(name, kind, title, text, ingredients, tech)
	local key, model = string.upper(name), "WINONA_" .. string.upper(kind)
	STRINGS.NAMES[key], STRINGS.NAMES[key .. "_ITEM"] = title, title
	STRINGS.RECIPE_DESC[key] = text
	for _, speech in GLOBAL.pairs(STRINGS.CHARACTERS) do -- cada um comenta como comenta a da Winona
		if speech.DESCRIBE ~= nil and speech.DESCRIBE[key] == nil then
			speech.DESCRIBE[key] = speech.DESCRIBE[model]
			speech.DESCRIBE[key .. "_ITEM"] = speech.DESCRIBE[model .. "_ITEM"] or speech.DESCRIBE[model]
		end
	end
	AddRecipe2(name, ingredients, tech, {
		builder_tag = "wunny", product = name .. "_item", atlas = ATLAS, image = name .. ".tex",
		nameoverride = name, description = name,
	}, FILTERS)
end

for _, m in GLOBAL.ipairs(LIST) do
	local common = "wunny_" .. m.kind
	AddMachine(common, m.kind, "Wunny's " .. m.title, m.text, m.cost, TECH.NONE)
	table.insert(m.royal, 1, Ingredient(common .. "_item", 1, ATLAS, nil, common .. ".tex"))
	AddMachine("wunny_royal" .. m.kind, m.kind, "Wunny's Royal " .. m.title, m.royal_text, m.royal, m.tech)
end

-- O menu arredonda o desconto para baixo e mostrava "0/0" no material que custa 1; o jogo cobra pelo menos 1.
AddClassPostConstruct("widgets/ingredientui", function(self, atlas, image, quantity, on_hand, has_enough, name, owner, recipe_type)
	local builder = owner ~= nil and owner.replica ~= nil and owner.replica.builder or nil
	if self.quant ~= nil and builder ~= nil and quantity ~= nil and quantity > 0 and not GLOBAL.IsCharacterIngredient(recipe_type)
		and GLOBAL.RoundBiasedUp(quantity * builder:IngredientMod()) < 1 then
		self.quant:SetString((on_hand > 999 and "999+" or string.format("%d", on_hand)) .. "/1")
	end
end)
