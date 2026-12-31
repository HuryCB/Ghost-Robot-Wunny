--[[
	AUTOMAÇÃO ROBÓTICA: esteira, braço, estações de robôs, roda e canhão em aço, cobre e fios, sem nada de coelho.
	As regras são as mesmas da versão coelho e as peças das duas funcionam juntas; só mudam o desenho, o material e o que o
	dínamo queima. Aqui: nomes, receitas e a janela do dínamo. Arte em tools/gen_robot_art.py.
	A opção "automation_look" escolhe quais versões dá para fabricar; as opções de cada máquina valem para as duas.
]]
local STRINGS, Ingredient, TECH = GLOBAL.STRINGS, GLOBAL.Ingredient, GLOBAL.TECH
local params = GLOBAL.require("containers").params
local ATLAS = "images/wunny_bunnykit.xml"
local ENABLED = GetModConfigData("automation_look") ~= "bunny"

-- nome, descrição na receita, o que os personagens dizem
local TEXTS = {
	wunny_robobelt = { "Steel Conveyor", nil, "Follow the arrows." },
	wunny_robobelt_item = { "Steel Conveyor", "Carries items along the ground and into the chest at its end. Joins the wooden one", "Follow the arrows." },
	wunny_roboarm = { "Mechanical Arm", nil, "It never drops anything. Show-off." },
	wunny_roboarm_item = { "Mechanical Arm", "Takes from behind and puts in front: chests, belts, fires and generators. Place it again to turn it", "Some assembly required." },
	wunny_robohub = { "Drone Station", "2 drones put away what lies on the ground. Place samples inside of what they should ignore",
		{ GENERIC = "Beep boop. They clean up.", OFF = "Standing by." } },
	wunny_robohub2 = { "Drone Station Mk. II", "4 faster drones and a wider area", { GENERIC = "Twice the beep, twice the boop.", OFF = "Standing by." } },
	wunny_robowheel = { "Clockwork Dynamo", "A wind-up mouse powers machines on charcoal or nitre. No fuel, just a pause",
		{ GENERIC = "Someone wound him up good.", HUNGRY = "The tank is almost dry. Charcoal or nitre would help.", SLEEPING = "He's winding himself back up." } },
	wunny_robocannon = { "Steel Cannon", "Anyone can climb in and fly, followers included", "The safety manual is one page: don't." },
	wunny_robodrone = { "Collector Drone" },
	wunny_robodrone2 = { "Collector Drone Mk. II" },
}
for prefab, text in GLOBAL.pairs(TEXTS) do
	local key = string.upper(prefab)
	STRINGS.NAMES[key], STRINGS.RECIPE_DESC[key] = text[1], text[2]
	STRINGS.CHARACTERS.GENERIC.DESCRIBE[key] = text[3]
end

local FUEL = { charcoal = true, nitre = true }
params.wunny_robowheel = GLOBAL.shallowcopy(params.wunny_wheel)
params.wunny_robowheel.itemtestfn = function(container, item)
	return FUEL[item.prefab] == true
end
GLOBAL.require("wunny_machines").AddKind("wunny_robowheel", "battery_low")

local function Add(option, off, name, ingredients, tech, filter, kit)
	if ENABLED and GetModConfigData(option) ~= off then
		AddRecipe2(name, ingredients, tech, {
			builder_tag = "wunny", atlas = ATLAS, image = name .. ".tex", numtogive = kit,
			placer = kit == nil and name .. "_placer" or nil, min_spacing = kit == nil and 2 or nil,
		}, filter)
	end
end

local STRUCTURE, STORAGE = { "CHARACTER", "STRUCTURES" }, { "CHARACTER", "CONTAINERS", "STRUCTURES" }
Add("belt", false, "wunny_robobelt_item", { Ingredient("cutstone", 2), Ingredient("goldnugget", 1) }, TECH.SCIENCE_ONE, STRUCTURE,
	GLOBAL.require("wunny_belts").PER_CRAFT)
Add("arm", false, "wunny_roboarm_item", { Ingredient("cutstone", 2), Ingredient("transistor", 1), Ingredient("goldnugget", 1) }, TECH.SCIENCE_ONE, STRUCTURE, 1)
Add("drones", "off", "wunny_robohub", { Ingredient("transistor", 8), Ingredient("gears", 4), Ingredient("cutstone", 8), Ingredient("goldnugget", 12) },
	TECH.SCIENCE_TWO, STORAGE)
Add("drones", "off", "wunny_robohub2", { Ingredient("transistor", 16), Ingredient("gears", 12), Ingredient("goldnugget", 40), Ingredient("purplegem", 4),
	Ingredient("moonrocknugget", 16) }, TECH.MAGIC_THREE, STORAGE)
Add("wheel", false, "wunny_robowheel", { Ingredient("cutstone", 8), Ingredient("gears", 1), Ingredient("goldnugget", 8), Ingredient("transistor", 4),
	Ingredient("charcoal", 12) }, TECH.SCIENCE_TWO, STRUCTURE)
Add("cannon", false, "wunny_robocannon", { Ingredient("cutstone", 16), Ingredient("goldnugget", 16), Ingredient("gunpowder", 4), Ingredient("transistor", 4),
	Ingredient("gears", 1) }, TECH.SCIENCE_TWO, STRUCTURE)
