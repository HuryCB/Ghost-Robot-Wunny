--[[
	NOME DOS ITENS DA WUNNY: todo item que é só dela mostra "Wunny's ...", então pesquisar "wunny"
	no menu de criação lista esses itens e deixa de fora os que ela copia de outros personagens
	(a pesquisa do jogo olha o nome, a descrição e o prefab do produto).

	Para trocar o identificador, mude o FORMAT. Para voltar aos nomes simples, tire o modimport
	deste arquivo no modmain. Item novo: ponha o nome normal dele onde quiser e a chave aqui.
]]

local FORMAT = "Wunny's %s"

local NAMES = GLOBAL.STRINGS.NAMES

-- Receitas cujo produto tem outro nome: valem só no menu de criação
NAMES.WUNNY_RABBITHOLE = "Rabbit Hole"
NAMES.WUNNYPICKLUCYCANE = "Lucy Pick Axe Cane"

local ITEMS = {
	-- Casas e plantação
	"newbunnyhouse", "daybunnyhouse", "dwarfbunnyhouse", "everythingbunnyhouse", "shadowbunnyhouse",
	"ultrabunnyhouse", "bunnykinghouse", "wunnyrabbithouse", "wunny_burrow", "wunny_rabbithole", "cinnabunnfarm",
	-- Exército
	"wunny_bunnytower", "wunny_bunnyarmory", "wunny_carrotfeeder", "wunny_carrotlantern", "wunny_bunnyclinic",
	"wunny_bunnyring", "wunny_carrotshrine", "wunny_twinshrine", "wunny_sacrificealtar", "wunny_depot", "wunny_bunnygarden", "wunny_carrotbomb",
	"armor_bunnyman", "armor_beardlord", "beardlordbat", "wunny_warbook", "wunny_farmbow",
	-- Vestir e carregar
	"birchnuthat", "beardlordhat", "coolerpack", "beardlordpack", "wunny_bunnypack", "wunny_carrotchest", "wunny_royalchest", "rabbitamulet",
	-- Ferramentas, armas e máquinas
	"wunnypickcane", "wunnyaxecane", "wunnypickaxecane", "wunnypickaxecanelantern", "wunnypicklucycane",
	"wunnyslingshot", "bunnybat", "wunnyicebox",
	"wunny_catapult", "wunny_battery_low", "wunny_battery_high", "wunny_spotlight",
	"wunny_royalcatapult", "wunny_royalbattery_low", "wunny_royalbattery_high", "wunny_royalspotlight",
	"wunny_dronehub", "wunny_royaldronehub", "wunny_wheel", "wunny_cannon", "wunny_belt", "wunny_belt_item", "wunny_arm", "wunny_arm_item",
	"wunny_robohub", "wunny_robohub2", "wunny_robowheel", "wunny_robocannon", "wunny_robobelt", "wunny_robobelt_item", "wunny_roboarm", "wunny_roboarm_item",
}

for _, item in ipairs(ITEMS) do
	local key = string.upper(item)
	local name = NAMES[key]
	if name == nil then
		print("[Wunny] item sem nome em wunny_itemnames.lua: " .. item)
	elseif string.find(string.lower(name), "wunny", 1, true) == nil then
		NAMES[key] = string.format(FORMAT, name)
	end
end
