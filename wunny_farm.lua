--[[
	Casa de criação: receita, ação de amarrar e ligação com as casas (regras em scripts/wunny_farm.lua).
	Para desligar, tire o modimport deste arquivo do modmain.
]]

local STRINGS = GLOBAL.STRINGS
local Ingredient = GLOBAL.Ingredient
local Farm = GLOBAL.require("wunny_farm")

table.insert(PrefabFiles, "wunny_farmbow")

STRINGS.NAMES.WUNNY_FARMBOW = "Farm Bow"
STRINGS.RECIPE_DESC.WUNNY_FARMBOW = "Tie it to a rabbit house: its bunnymen stay wild. One hammer hit takes it off"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_FARMBOW = "The bunnymen of a house with this won't follow anyone."

AddRecipe2("wunny_farmbow", { Ingredient("rope", 1), Ingredient("manrabbit_tail", 1), Ingredient("petals", 4) }, GLOBAL.TECH.SCIENCE_ONE, {
	builder_tag = "wunny",
	atlas = "images/wunny_bunnykit.xml",
	image = "wunny_farmbow.tex",
}, { "CHARACTER", "STRUCTURES" })

local action = AddAction("WUNNY_TIEBOW", "Amarrar laço", function(act)
	local item, house = act.invobject, act.target
	return item ~= nil and house ~= nil and house:IsValid() and Farm.Tie(house, item)
end)
action.priority = 2
for _, sg in ipairs({ "wilson", "wilson_client" }) do
	AddStategraphActionHandler(sg, GLOBAL.ActionHandler(action, "dolongaction"))
end
AddComponentAction("USEITEM", "wunny_farmbow", function(inst, doer, target, actions, right)
	if Farm.CanTie(target) then
		table.insert(actions, action)
	end
end)

for house in pairs(Farm.HOUSES) do
	AddPrefabPostInit(house, function(inst)
		if GLOBAL.TheWorld.ismastersim then
			Farm.Install(inst)
		end
	end)
end
