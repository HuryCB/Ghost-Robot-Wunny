--[[
	PACOTE DO EXÉRCITO: torre de guarda, armaria, comedouro, lampião, enfermaria, ringue, altar, horta, bomba,
	armaduras e bastão.

	Aqui ficam números, receitas, nomes, ícones e janelas de baú. Para desligar tudo, basta tirar o
	modimport deste arquivo no modmain (os presentes e o pagamento do rei ficam em
	scripts/wunny_kinggifts.lua). Prefabs: wunny_bunnygear, wunny_bunnystructures,
	wunny_carrotbomb, wunny_guardbunnyman e wunny_gardenerbunnyman. Arte: tools/gen_bunnykit_art.py.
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
	-- Torre. defend: também ataca qualquer bicho que mire um jogador na área vigiada (watch)
	GUARD = { defend = true, respawn = DAY / 2, watch = 20, leash = 12, damage = 1.25, health = 100, scale = 1.4 },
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
	-- Ringue: cada nível leva 'seconds' de treino e dá vida e dano; do 0 ao máximo, 10 cenouras por coelho
	TRAINING = {
		range = 12, leader_range = 12, seats = 4, max_level = 5, seconds = 90, seconds_per_carrot = 45,
		health = 8, damage = .03, min_health = .7, blow_min = 1.6, blow_max = 3, called = 30, ring_scale = .36,
	},
	-- Altar: a oferenda escolhe a bênção, que dura um dia. haste: velocidade; mend: fração da vida
	-- máxima a cada 'period' s; harvest: chance de vir um a mais em cada colheita dos coelhos
	BLESSING = {
		time = DAY, period = 2, speed = 1.15, heal = .005, extra = .25,
		kinds = { carrot = "haste", honey = "mend", seeds = "harvest" },
		says = {
			haste = "Hoje eles vão correr como o vento!",
			mend = "Hoje as feridas deles fecham sozinhas!",
			harvest = "Hoje a colheita vai render mais!",
		},
	},
	-- Horta: 'rest' é o descanso entre duas tarefas do jardineiro, 'water' uma regada
	GARDEN = { range = 10, rest = 2, water = 25, respawn = DAY / 2, perish = .5 },
	-- Bomba: a explosão é fraca; o que ela faz é atrair os inimigos para os coelhinhos (menos chefes)
	-- Carregador: 'max' por Wunny; 'reach' é a distância em que ele recebe o que não cabe nela
	PACK = { enabled = true, max = 1, health = 300, absorb = .5, reach = 12 },
	BOMB = { damage = 40, radius = 3, decoys = 4, decoy_time = 12, decoy_health = 50, taunt = 10, stray = 5 },
	-- Livro de guerra (scripts/wunny_warbook.lua): 'reads' é quantos vêm na 1ª, 2ª e 3ª leitura
	-- seguidas (até 'chain' s entre elas), com no máximo 'cap' ao mesmo tempo ('king_cap' a mais com
	-- rei). A sanidade ainda é multiplicada pela penalidade de leitura da Wunny (2,5). 'damage' é
	-- sobre o dano do daybunnyman (44) e 'frenzy' é o extra com ela insana.
	BOOK = {
		enabled = true, uses = 5, sanity = -10, time = 60, warn = 8, chain = 45, reads = { 2, 3, 4 },
		cap = 6, king_cap = 2, health = 150, damage = .75, frenzy = 1.35, radius = 3,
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

for _, name in ipairs({ "wunny_bunnygear", "wunny_guardbunnyman", "wunny_gardenerbunnyman", "wunny_carrotbomb", "wunny_bunnystructures" }) do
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
	if container.inst:HasTag("burnt") or equippable == nil or item:HasAnyTag("backpack", "heavy", "complexprojectile")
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

-- Baú do carregador. Tipo próprio: fica aberto junto com um baú comum, para passar itens de um ao outro.
params.wunny_packbunny = GLOBAL.deepcopy(params.dragonflychest)
params.wunny_packbunny.type = "wunny_pack"
params.wunny_packbunny.widget.pos = Vector3(-330, 220, 0)

params.wunny_bunnyring = GLOBAL.deepcopy(params.wunny_carrotfeeder)

-- Horta: sementes e o que nasce delas.
local CROPS = { seeds = true, spoiled_food = true }
for _, def in pairs(GLOBAL.require("prefabs/farm_plant_defs").PLANT_DEFS) do
	if def.product ~= nil then
		CROPS[def.product] = true
	end
	if def.seed ~= nil then
		CROPS[def.seed] = true
	end
end
params.wunny_bunnygarden = GLOBAL.deepcopy(params.treasurechest)
function params.wunny_bunnygarden.itemtestfn(container, item, slot)
	return not container.inst:HasTag("burnt") and CROPS[item.prefab] == true
end

-- O treino entra antes: assim a enfermaria fica acima dele na árvore, e as ordens acima das duas.
local Training = GLOBAL.require("wunny_training")
for _, name in ipairs(Training.TRAINEES) do
	AddPrefabPostInit(name, function(inst)
		if GLOBAL.TheWorld.ismastersim then
			inst._wunny_trainee = true
			Training.Install(inst)
		end
	end)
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

AddItem("armor_bunnyman", "Bunnyman Armor", "80% dmg reduction and keeps you warm",
	{ Ingredient("manrabbit_tail", 3), Ingredient("rope", 2) }, "ARMOUR", TECH.NONE)
AddItem("armor_beardlord", "Beardlord Armor", "87% dmg reduction and keeps you warmer, but drains your sanity",
	{ Ingredient("manrabbit_tail", 3), Ingredient("rope", 2), Ingredient("beardhair", 2) }, "ARMOUR", TECH.NONE)
AddItem("beardlordbat", "Beardlord Bat", "The less sanity, the harder it hits. Each hit costs a bit more",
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
AddItem("wunny_bunnyring", "Bunny Ring", "Idle bunnymen spar here and get tougher, up to a limit. Uses up carrots",
	{ Ingredient("boards", 3), Ingredient("rope", 4), Ingredient("carrot", 6), Ingredient("goldnugget", 2) }, "STRUCTURES", TECH.SCIENCE_ONE, 5)
AddItem("wunny_carrotshrine", "Carrot Shrine", "One offering a day: carrot for speed, honey for healing, seeds for harvest",
	{ Ingredient("cutstone", 3), Ingredient("goldnugget", 4), Ingredient("carrot", 6) }, "STRUCTURES", TECH.SCIENCE_ONE, 2)
AddItem("wunny_bunnygarden", "Bunny Garden", "Home of a gardener who plants, waters and harvests the farm plots around it",
	{ Ingredient("boards", 4), Ingredient("carrot", 5), Ingredient("manrabbit_tail", 2), Ingredient("farm_hoe", 1) }, "GARDENING", TECH.SCIENCE_ONE, 2)
AddItem("wunny_carrotbomb", "Carrot Bomb", "Bursts into little bunnies that lure enemies away. Bosses don't fall for it",
	{ Ingredient("carrot", 4), Ingredient("nitre", 3), Ingredient("silk", 2) }, "WEAPONS", TECH.SCIENCE_ONE)

if TUNING.WUNNY_KIT.BOOK.enabled then
	table.insert(PrefabFiles, "wunny_warbook")
	AddItem("wunny_warbook", "War Tales", "Calls bunnymen who fight for a minute. Read again right away and even more will come",
		{ Ingredient("papyrus", 2), Ingredient("manrabbit_tail", 2), Ingredient("carrot", 6) }, "MAGIC", TECH.SCIENCE_TWO)
	STRINGS.NAMES.WUNNY_BOOKBUNNYMAN = "Storybook Bunnyman"
	STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_BOOKBUNNYMAN = "He smells like old paper."
end

if TUNING.WUNNY_KIT.PACK.enabled then
	AddItem("wunny_bunnypack", "Bunny Chest Pack", "Give it to a bunnyman who follows you: he will carry 12 slots for you",
		{ Ingredient("boards", 4), Ingredient("rope", 3), Ingredient("manrabbit_tail", 2) }, "CONTAINERS", TECH.SCIENCE_ONE)
end

local Pack = GLOBAL.require("wunny_packbunny")
for _, name in ipairs(Pack.CARRIERS) do
	AddPrefabPostInit(name, function(inst)
		if GLOBAL.TheWorld.ismastersim then
			Pack.InstallTrader(inst)
		end
	end)
end
AddPrefabPostInit("wunny", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		Pack.InstallPlayer(inst)
	end
end)

STRINGS.NAMES.WUNNY_DECOYBUNNY = "Decoy Bunny"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_DECOYBUNNY = "Look at me! Look at me!"
STRINGS.NAMES.WUNNY_GARDENERBUNNYMAN = "Gardener Bunnyman"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_GARDENERBUNNYMAN = "He even talks to the plants."
STRINGS.NAMES.WUNNY_GUARDBUNNYMAN = "Guard Bunnyman"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_GUARDBUNNYMAN = "He takes his job very seriously."
