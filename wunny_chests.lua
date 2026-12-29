--[[
	BAÚS DA WUNNY: 10 e 12 espaços. Para desligar, tire o modimport deste arquivo do modmain.

	O custo é sempre o cheio; a Wunny paga menos porque constrói tudo com desconto. Espaço a mais num
	baú só vale mais do que dois baús (menos chão, menos cliques), então cada espaço acima dos 9 do
	baú comum (3 tábuas) custa bem mais que os 9 primeiros. O de 12 empata com o baú de escamas do
	jogo, que pede um chefe: aqui são muitas tábuas, ouro e rabos de coelho.
]]

local STRINGS = GLOBAL.STRINGS
local TECH = GLOBAL.TECH
local Vector3 = GLOBAL.Vector3
local Ingredient = GLOBAL.Ingredient

GLOBAL.TUNING.WUNNY_CHESTS = {
	{
		name = "wunny_carrotchest", slots = 10, scale = 1.1, tech = TECH.SCIENCE_ONE, spacing = 1.25,
		title = "Carrot Chest", desc = "Holds 10 stacks: one more than a common chest",
		ingredients = { Ingredient("boards", 6), Ingredient("rope", 2), Ingredient("carrot", 4) },
	},
	{
		name = "wunny_royalchest", slots = 12, scale = 1.25, tech = TECH.SCIENCE_TWO, spacing = 1.5,
		title = "Royal Bunny Chest", desc = "Holds 12 stacks. A lot of wood, gold and bunny tails",
		ingredients = { Ingredient("boards", 12), Ingredient("goldnugget", 10), Ingredient("manrabbit_tail", 4) },
	},
}

local params = GLOBAL.require("containers").params
local LAYOUTS = { [10] = { 2, 3, 3, 2 }, [12] = { 3, 3, 3, 3 } } -- espaços por linha da janela 3x4

table.insert(PrefabFiles, "wunny_chests")
for _, def in ipairs(GLOBAL.TUNING.WUNNY_CHESTS) do
	local base = GLOBAL.deepcopy(params.shadowchester)
	local grid, slots = base.widget.slotpos, {}
	for row, count in ipairs(LAYOUTS[def.slots]) do
		local left, right = grid[row * 3 - 2], grid[row * 3]
		local step = (right.x - left.x) / 2
		for i = 1, count do
			table.insert(slots, Vector3((left.x + right.x) / 2 + (i - (count + 1) / 2) * step, left.y, 0))
		end
	end
	base.widget.slotpos = slots
	base.type = "chest"
	params[def.name] = base

	local upper = string.upper(def.name)
	STRINGS.NAMES[upper] = def.title
	STRINGS.RECIPE_DESC[upper] = def.desc
	STRINGS.CHARACTERS.GENERIC.DESCRIBE[upper] = def.desc
	AddRecipe2(def.name, def.ingredients, def.tech, {
		builder_tag = "wunny",
		placer = def.name .. "_placer",
		min_spacing = def.spacing,
		atlas = "images/wunny_bunnykit.xml",
		image = def.name .. ".tex",
	}, { "CHARACTER", "CONTAINERS", "STRUCTURES" })
end
