--[[
	BAÚS DA WUNNY: 12 e 15 espaços. Para desligar, tire o modimport deste arquivo do modmain.

	O custo é sempre o cheio; a Wunny paga menos porque constrói tudo com desconto. Espaço a mais num
	baú só vale mais do que dois baús (menos chão, menos cliques), então cada espaço acima dos 9 do
	baú comum (3 tábuas) custa bem mais que os 9 primeiros. O de 12 tem os espaços do baú de escamas
	do jogo sem pedir um chefe: por isso leva bastante madeira. O de 15 pede também ouro e rabos.
]]

local STRINGS = GLOBAL.STRINGS
local TECH = GLOBAL.TECH
local Ingredient = GLOBAL.Ingredient

GLOBAL.TUNING.WUNNY_CHESTS = {
	{
		name = "wunny_carrotchest", slots = 12, scale = 1.1, tech = TECH.SCIENCE_TWO, spacing = 1.25,
		title = "Carrot Chest", desc = "Holds 12 stacks: three more than a common chest",
		ingredients = { Ingredient("boards", 10), Ingredient("rope", 4), Ingredient("carrot", 8) },
	},
	{
		name = "wunny_royalchest", slots = 15, scale = 1.25, tech = TECH.SCIENCE_TWO, spacing = 1.5,
		title = "Royal Bunny Chest", desc = "Holds 15 stacks. A lot of wood, gold and bunny tails",
		ingredients = { Ingredient("boards", 18), Ingredient("goldnugget", 15), Ingredient("manrabbit_tail", 6) },
	},
}

local params = GLOBAL.require("containers").params
local WINDOWS = { [12] = "shadowchester", [15] = "supertacklecontainer" } -- janelas do jogo, 3x4 e 3x5

table.insert(PrefabFiles, "wunny_chests")
for _, def in ipairs(GLOBAL.TUNING.WUNNY_CHESTS) do
	local base = GLOBAL.deepcopy(params[WINDOWS[def.slots]])
	base.itemtestfn, base.priorityfn = nil, nil -- a segunda é da caixa de pesca: só aceitava iscas
	base.type = "chest"
	GLOBAL.assert(#base.widget.slotpos == def.slots)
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
