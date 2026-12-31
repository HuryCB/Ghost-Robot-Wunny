--[[
	RODA DE COELHO: um coelho corre e as máquinas da rede funcionam, sem nitro nem gemas. Cabem até 3 pilhas de cenoura e ele
	só come quando a carga pede. Sem cenoura ele dorme e recupera um pouco de fôlego sozinho. A roda em si fica em
	scripts/prefabs/wunny_wheel.lua. Para desligar, use a opção "wheel" ou tire o modimport do modmain.
	Vem depois de wunny_dronehub.lua e das máquinas: entra na mesma ajuda visual de posicionamento.
]]
local STRINGS, Vector3, Ingredient = GLOBAL.STRINGS, GLOBAL.Vector3, GLOBAL.Ingredient
local NAME = "wunny_wheel"
local FOOD = { carrot = true, carrot_cooked = true }

table.insert(PrefabFiles, NAME) -- mesmo desligada: a que já existe no mundo não some
STRINGS.NAMES.WUNNY_WHEEL = "Bunny Wheel"
STRINGS.RECIPE_DESC.WUNNY_WHEEL = "A bunny runs for carrots and powers machines. No carrots, just a nap"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_WHEEL = {
	GENERIC = "Look at him go!",
	HUNGRY = "He's running on fumes. Carrots would help.",
	SLEEPING = "Shh. He's catching his breath.",
}

GLOBAL.require("containers").params[NAME] = {
	widget = {
		slotpos = { Vector3(-72, 0, 0), Vector3(0, 0, 0), Vector3(72, 0, 0) },
		animbank = "ui_chest_3x1",
		animbuild = "ui_chest_3x1",
		pos = Vector3(0, 200, 0),
		side_align_tip = 160,
	},
	usespecificslotsforitems = true, -- para o "guardar em todos os baús" (Hury Mods) não a confundir com um baú
	type = "chest",
	itemtestfn = function(container, item)
		return FOOD[item.prefab] == true
	end,
}
GLOBAL.require("wunny_machines").AddKind(NAME, "battery_low")

if GetModConfigData("wheel") ~= false and GetModConfigData("automation_look") ~= "robot" then
	AddRecipe2(NAME, { Ingredient("boards", 8), Ingredient("rope", 4), Ingredient("goldnugget", 8), Ingredient("transistor", 4), Ingredient("carrot", 12) },
		GLOBAL.TECH.SCIENCE_TWO, {
			builder_tag = "wunny", placer = NAME .. "_placer", min_spacing = 2, atlas = "images/wunny_bunnykit.xml", image = NAME .. ".tex",
		}, { "CHARACTER", "STRUCTURES" })
end
