--[[
	PACOTE DO EXÉRCITO: torre de guarda, armaria, comedouro, lampião, enfermaria, armaduras e bastão.

	Aqui ficam números, receitas, nomes, ícones e janelas de baú. Para desligar tudo, basta tirar o
	modimport deste arquivo no modmain (os presentes e o pagamento do rei ficam em
	scripts/wunny_kinggifts.lua). Prefabs: wunny_bunnygear, wunny_bunnystructures e
	wunny_guardbunnyman. Arte: tools/gen_bunnykit_art.py.
]]

local STRINGS = GLOBAL.STRINGS
local TECH = GLOBAL.TECH
local TUNING = GLOBAL.TUNING
local Vector3 = GLOBAL.Vector3
local Ingredient = GLOBAL.Ingredient

local ATLAS = "images/wunny_bunnykit.xml"
local DAY = TUNING.TOTAL_DAY_TIME

TUNING.WUNNY_KIT = {
	-- Armaduras (o jogo gasta 'uses' de durabilidade por dano absorvido)
	ARMOR_BUNNYMAN = { uses = 400, absorb = .8, insulation = TUNING.INSULATION_SMALL },
	ARMOR_BEARDLORD = { uses = 650, absorb = .87, insulation = TUNING.INSULATION_MED, dapperness = -TUNING.DAPPERNESS_SMALL },
	-- Bastão: dano sobe da sanidade cheia até a vazia; cada golpe custa sanidade
	BAT = { min_damage = 51, max_damage = 76.5, sanity = -1, uses = 150 },
	-- Torre
	GUARD = { respawn = DAY / 2, watch = 20, leash = 12, damage = 1.25, health = 100, scale = 1.4 },
	-- Armaria
	ARMORY = { range = 14, period = 3 },
	-- Comedouro: segundos adiantados por segundo, e quantos segundos adiantados cada cenoura paga
	FEEDER = { range = 14, period = 5, boost = 1, seconds_per_carrot = 120, perish = .5 },
	-- Lampião: só gasta no escuro
	LANTERN = { seconds_per_carrot = 120, max_carrots = 6, radius = 5 },
	-- Enfermaria: quem tem menos que 'seek' da vida e está a até 'range' vai se tratar; cada remédio
	-- vale tantos pontos de cura. Abaixo de 'retreat' ele larga até a briga, se não apanha há 'calm' s.
	CLINIC = {
		range = 25, leader_range = 30, reach = 4, seek = .7, retreat = .33, calm = 4, travel_time = 15,
		beds = 5, period = 1, heal = 10, medicine = { carrot = 60, honey = 150 }, perish = .5,
	},
}

-- Combustível próprio: só cenoura crua entra no lampião.
GLOBAL.FUELTYPE.WUNNY_CARROT = "WUNNY_CARROT"
AddPrefabPostInit("carrot", function(inst)
	if GLOBAL.TheWorld.ismastersim and inst.components.fuel == nil then
		inst:AddComponent("fuel")
		inst.components.fuel.fueltype = GLOBAL.FUELTYPE.WUNNY_CARROT
		inst.components.fuel.fuelvalue = TUNING.WUNNY_KIT.LANTERN.seconds_per_carrot
	end
end)

for _, name in ipairs({ "wunny_bunnygear", "wunny_guardbunnyman", "wunny_bunnystructures" }) do
	table.insert(PrefabFiles, name)
end
table.insert(Assets, Asset("IMAGE", "images/wunny_bunnykit.tex"))
table.insert(Assets, Asset("ATLAS", ATLAS))
AddMinimapAtlas(ATLAS)

--------------------------------------------------------------------------------
-- Janelas
--------------------------------------------------------------------------------
local params = GLOBAL.require("containers").params

params.wunny_bunnyarmory = GLOBAL.deepcopy(params.treasurechest)
-- Roda também no cliente: só tags e replica.
function params.wunny_bunnyarmory.itemtestfn(container, item, slot)
	local equippable = item.replica.equippable
	if container.inst:HasTag("burnt") or equippable == nil or item:HasAnyTag("backpack", "heavy")
		or item:HasAnyTag("CHOP_tool", "MINE_tool", "DIG_tool", "HAMMER_tool") then -- ferramenta fica com a Wunny
		return false
	end
	local eslot = equippable:EquipSlot()
	return eslot == GLOBAL.EQUIPSLOTS.HEAD or eslot == GLOBAL.EQUIPSLOTS.BODY
		or (eslot == GLOBAL.EQUIPSLOTS.HANDS and item:HasTag("weapon"))
end

params.wunny_carrotfeeder = GLOBAL.deepcopy(params.offering_pot)
params.wunny_carrotfeeder.widget.slotbg = nil -- fundo de alga
params.wunny_carrotfeeder.acceptsstacks = nil
params.wunny_carrotfeeder.type = "chest"
function params.wunny_carrotfeeder.itemtestfn(container, item, slot)
	return not container.inst:HasTag("burnt") and item.prefab == "carrot"
end

params.wunny_bunnyclinic = GLOBAL.deepcopy(params.treasurechest)
function params.wunny_bunnyclinic.itemtestfn(container, item, slot)
	return not container.inst:HasTag("burnt") and TUNING.WUNNY_KIT.CLINIC.medicine[item.prefab] ~= nil
end

local Clinic = GLOBAL.require("wunny_clinic")
for _, name in ipairs(Clinic.PATIENTS) do
	AddPrefabPostInit(name, function(inst)
		if GLOBAL.TheWorld.ismastersim then
			Clinic.Install(inst)
		end
	end)
end

--------------------------------------------------------------------------------
-- Receitas e textos
--------------------------------------------------------------------------------
local function AddItem(name, title, desc, ingredients, filter, tech, structure)
	local upper = string.upper(name)
	STRINGS.NAMES[upper] = title
	STRINGS.RECIPE_DESC[upper] = desc
	STRINGS.CHARACTERS.GENERIC.DESCRIBE[upper] = desc
	AddRecipe2(name, ingredients, tech, {
		builder_tag = "wunny",
		placer = structure and name .. "_placer" or nil,
		min_spacing = structure or nil,
		atlas = ATLAS,
		image = name .. ".tex",
	}, { "CHARACTER", filter })
end

AddItem("armor_bunnyman", "Bunnyman armor", "80% dmg reduction and keeps you warm",
	{ Ingredient("manrabbit_tail", 3), Ingredient("rope", 2) }, "ARMOUR", TECH.NONE)
AddItem("armor_beardlord", "Beardlord armor", "87% dmg reduction and keeps you warmer, but drains your sanity",
	{ Ingredient("manrabbit_tail", 3), Ingredient("rope", 2), Ingredient("beardhair", 2) }, "ARMOUR", TECH.NONE)
AddItem("beardlordbat", "Beardlord bat", "The less sanity, the harder it hits. Each hit costs a bit more",
	{ Ingredient("manrabbit_tail", 1), Ingredient("twigs", 2), Ingredient("meat", 2), Ingredient("beardhair", 2) }, "WEAPONS", TECH.SCIENCE_TWO)
AddItem("wunny_bunnytower", "Bunny Watchtower", "Home of a guard who never sleeps nor leaves his post",
	{ Ingredient("boards", 4), Ingredient("carrot", 5), Ingredient("manrabbit_tail", 2), Ingredient("spear", 1) }, "STRUCTURES", TECH.SCIENCE_ONE, 3)
AddItem("wunny_bunnyarmory", "Bunny Armory", "Nearby bunnymen take hats, armor and weapons from it",
	{ Ingredient("boards", 4), Ingredient("carrot", 3), Ingredient("rope", 2) }, "STRUCTURES", TECH.SCIENCE_ONE, 2)
AddItem("wunny_carrotfeeder", "Carrot Feeder", "Bunnymen come back twice as fast to nearby houses, while there are carrots",
	{ Ingredient("cutstone", 2), Ingredient("carrot", 4), Ingredient("boards", 1) }, "STRUCTURES", TECH.SCIENCE_ONE, 2)
AddItem("wunny_carrotlantern", "Carrot Lantern", "Lights up in the dark. Burns carrots",
	{ Ingredient("cutstone", 1), Ingredient("carrot", 3), Ingredient("goldnugget", 1) }, "LIGHT", TECH.SCIENCE_ONE, 1.5)
AddItem("wunny_bunnyclinic", "Bunny Infirmary", "Wounded bunnymen come here to heal. Uses up carrots or honey",
	{ Ingredient("silk", 6), Ingredient("twigs", 4), Ingredient("carrot", 4), Ingredient("honey", 2) }, "STRUCTURES", TECH.SCIENCE_ONE, 3)

STRINGS.NAMES.WUNNY_GUARDBUNNYMAN = "Guard Bunnyman"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_GUARDBUNNYMAN = "He takes his job very seriously."
