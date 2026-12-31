--[[
	BRAÇO COELHO: pega de um baú, da esteira ou do chão, atrás dele, e põe na esteira, no baú ou na máquina da frente.
	Não gasta energia. Aqui: nome, receita e opção. Regras em scripts/wunny_arms.lua; peça e prévia em
	scripts/prefabs/wunny_arm.lua; arte em tools/gen_arm_art.py. Para desligar, use a opção "arm" ou tire o modimport.
]]
local STRINGS, Ingredient = GLOBAL.STRINGS, GLOBAL.Ingredient
local NAME = "wunny_arm_item"

table.insert(PrefabFiles, "wunny_arm") -- mesmo desligado: o que já existe no mundo não some
STRINGS.NAMES.WUNNY_ARM = "Bunny Arm"
STRINGS.NAMES.WUNNY_ARM_ITEM = "Bunny Arm"
STRINGS.RECIPE_DESC.WUNNY_ARM_ITEM = "Takes from behind and puts in front: chests, belts, fires and generators. Place it again to turn it"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_ARM = "It works for free. I should learn from it. Or not."
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_ARM_ITEM = "A helping paw."

if GetModConfigData("arm") ~= false and GetModConfigData("automation_look") ~= "robot" then
	AddRecipe2(NAME, { Ingredient("boards", 2), Ingredient("rope", 1), Ingredient("goldnugget", 2) }, GLOBAL.TECH.SCIENCE_ONE, {
		builder_tag = "wunny", atlas = "images/wunny_bunnykit.xml", image = NAME .. ".tex",
	}, { "CHARACTER", "STRUCTURES" })
end
