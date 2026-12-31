--[[
	ESTEIRA: leva pelo chão o que estiver em cima, faz curva sozinha e entrega no baú da ponta. Não gasta energia.
	Aqui: nome, receita e opção. Números, sentido e transporte em scripts/wunny_belts.lua; peça e prévia em
	scripts/prefabs/wunny_belt.lua; arte em tools/gen_belt_art.py. Para desligar, use a opção "belt" ou tire o modimport.
]]
local STRINGS, Ingredient = GLOBAL.STRINGS, GLOBAL.Ingredient
local Belts = GLOBAL.require("wunny_belts")
local NAME = "wunny_belt_item"

local option = GetModConfigData("belt")
Belts.WALK = option ~= "items"

table.insert(PrefabFiles, "wunny_belt") -- mesmo desligada: a que já existe no mundo não some
STRINGS.NAMES.WUNNY_BELT = "Conveyor Belt"
STRINGS.NAMES.WUNNY_BELT_ITEM = "Conveyor Belt"
STRINGS.RECIPE_DESC.WUNNY_BELT_ITEM = "Carries items along the ground and into the chest at its end. Place it again on a piece to turn it"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_BELT_ITEM = "Follow the carrots."

if option ~= false and GetModConfigData("automation_look") ~= "robot" then
	AddRecipe2(NAME, { Ingredient("boards", 2), Ingredient("rope", 1) }, GLOBAL.TECH.SCIENCE_ONE, {
		builder_tag = "wunny", numtogive = Belts.PER_CRAFT, atlas = "images/wunny_bunnykit.xml", image = NAME .. ".tex",
	}, { "CHARACTER", "STRUCTURES" })
end
