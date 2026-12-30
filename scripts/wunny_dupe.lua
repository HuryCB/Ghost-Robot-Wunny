--[[
	SANTUÁRIO DOS GÊMEOS: quanto custa duplicar cada item, e o que não pode ser duplicado.
	Quem recebe a oferenda é o componente wunny_twinshrine; receita, janela e opções em wunny_twinshrine.lua, na raiz.

	O valor de um item é o da origem mais fácil dele:
	  - queda: o esforço da fonte (vida do bicho, e um tanto a mais se é chefe) dividido por quantos ela larga em média
	  - receita: a soma dos ingredientes. Receita que só um personagem faz não conta
	  - origem incerta (o álbum do jogo só diz que vem de um baú, estátua ou panela): preço fixo e alto (UNSURE), e só
	    quando não há queda nem receita. Muita coisa das ruínas é assim, e sairia de graça
	Item sem origem conhecida não tem preço, e o santuário o recusa: melhor recusar do que sair barato.

	Do valor saem as três partes: sanidade, vida e ouro (SHARE). Item de outro mod entra sozinho se o bicho dele
	usa as tabelas de queda do jogo ou se tem receita.
]]
local Dupe = {
	COST = 1, -- multiplicador (opção "dupe_cost")
	REST = 1, -- dias de descanso depois de cada cópia (opção "dupe_rest")
	SHARE = { sanity = .6, health = .4, gold = .1 },
	MIN = 15, MAX = 2000, -- valor mínimo: senão vira fábrica de carne
	FLOOR = 25, -- a oferenda nunca deixa ninguém com menos vida do que isto
	STEP = { sanity = 25, health = 20, gold = 20 }, -- quanto se dá por clique
}

local BOSS, BOSS_HEALTH, MOB, MOB_HEALTH, THING, MAX_HEALTH = 40, 80, 2, 50, 4, 30000
local GUESS = .5 -- chance suposta quando o Scrapbook diz que o bicho larga, mas não quanto

local UNSURE, UNSURE_FOOD = 80, 20

-- Valores à mão: o que não cai de nada, ou cuja conta engana.
local FIXED = {
	mandrake = 150, cookedmandrake = 150, mandrakesoup = 150, -- não renasce
	opalpreciousgem = 200, opalstaff = 280, -- lua cheia e cajado
	alterguardianhat = 500, alterguardianhatshard = 100, thulecite = 36, blueprint = 60, shadowheart = 200, atrium_key = 300, hermit_pearl = 400, hermit_cracked_pearl = 400,
	dreadstone = 25, voidcloth = 30, horrorfuel = 30, purebrilliance = 30, wagpunk_bits = 20, gears = 20,
	manrabbit_tail = 12, beefalowool = 5, pigskin = 12, honey = 4, honeycomb = 30, royal_jelly = 55, jellybean = 55,
	malbatross_feather = 12, antliontrinket = 60, livinglog = 14, nightmarefuel = 8, moonrockcrater = 60,
	cutgrass = 2, twigs = 2, flint = 2, rocks = 2, log = 2, petals = 2, nitre = 4, marble = 8, ice = 2, charcoal = 2, cutreeds = 4,
	thulecite_pieces = 6, moonrocknugget = 10, goldnugget = 4, froglegs = 5, red_cap = 3, blue_cap = 4, green_cap = 4,
	carrot = 2, seeds = 1, berries = 2, berries_juicy = 2, silk = 4, meat = 4, foliage = 3, kelp = 2, rope = 6, saltrock = 6,
	redgem = 15, bluegem = 15, fossil_piece = 30, cutlichen = 6, fireflies = 10, pinecone = 2, acorn = 3,
}
-- Quebrar isto não é um jeito de conseguir o item: acaba, ou é o próprio item desmontado.
local NOT_SOURCE = { ancient_altar = true, ancient_altar_broken = true, atrium_gate = true, eyeturret = true }

local values, drops, unsure = {}, nil, {}

local function GetEffort(source)
	local data = require("screens/redux/scrapbookdata")[source]
	if data == nil then
		return MOB + 300 / MOB_HEALTH
	end
	local health = math.min(tonumber(data.health) or 0, MAX_HEALTH)
	return data.type == "giant" and BOSS + health / BOSS_HEALTH or data.type == "creature" and MOB + health / MOB_HEALTH or THING
end

-- { item -> menor valor entre as quedas }
local function GetDrops()
	if drops ~= nil then
		return drops
	end
	drops = {}
	local seen = {}
	local function Add(source, item, n)
		if n > 0 and not NOT_SOURCE[source] and AllRecipes[source] == nil then
			seen[item] = true
			drops[item] = math.min(drops[item] or math.huge, GetEffort(source) / n)
		end
	end
	local known = require("wunny_dupedata")
	for source, items in pairs(known) do
		for item, n in pairs(items) do
			Add(source, item, n)
		end
	end
	for source, rows in pairs(LootTables) do -- bichos de outros mods
		if known[source] == nil then
			local sum = {}
			for _, row in ipairs(rows) do
				if type(row[1]) == "string" and type(row[2]) == "number" then
					sum[row[1]] = (sum[row[1]] or 0) + row[2]
				end
			end
			for item, n in pairs(sum) do
				Add(source, item, n)
			end
		end
	end
	local sure = shallowcopy(seen)
	for source, data in pairs(require("screens/redux/scrapbookdata")) do
		if data.type ~= "item" and data.type ~= "food" then
			for _, item in ipairs(data.deps or {}) do
				if sure[item] then
					-- já se sabe quanto cai
				elseif data.type == "creature" or data.type == "giant" then
					Add(source, item, GUESS)
				else
					unsure[item] = true
				end
			end
		end
	end
	return drops
end

local function Find(prefab, path)
	if FIXED[prefab] ~= nil then
		return FIXED[prefab]
	elseif values[prefab] ~= nil then
		return values[prefab] or nil
	elseif path[prefab] then
		return nil -- receita em círculo
	end
	path[prefab] = true
	local best, cut = GetDrops()[prefab], false
	for _, recipe in pairs(AllRecipes) do
		if recipe.product == prefab and recipe.builder_tag == nil and recipe.builder_skill == nil and not recipe.is_deconstruction_recipe then
			local sum = 0
			for _, ingredient in ipairs(recipe.ingredients) do
				local value = Find(ingredient.type, path)
				if value == nil then
					cut = cut or path[ingredient.type] ~= nil
					sum = nil
					break
				end
				sum = sum + value * ingredient.amount
			end
			if sum ~= nil and #recipe.ingredients > 0 then
				sum = sum / math.max(recipe.numtogive or 1, 1)
				best = math.min(best or sum, sum)
			end
		end
	end
	path[prefab] = nil
	if best == nil and unsure[prefab] then
		local data = require("screens/redux/scrapbookdata")[prefab]
		best = data ~= nil and data.type == "food" and UNSURE_FOOD or UNSURE
	end
	if not cut then -- com um círculo no meio, a resposta só vale para esta pergunta
		values[prefab] = best or false
	end
	return best
end

function Dupe.GetValue(prefab)
	return Find(prefab, {})
end

-- { sanity, health, gold }, ou nil se não há preço.
function Dupe.GetPrice(prefab)
	local value = Dupe.GetValue(prefab)
	if value == nil then
		return
	end
	value = math.clamp(value, Dupe.MIN, Dupe.MAX) * Dupe.COST
	return {
		sanity = math.floor(value * Dupe.SHARE.sanity + .5), health = math.floor(value * Dupe.SHARE.health + .5), gold = math.ceil(value * Dupe.SHARE.gold),
	}
end

-- Receita que só um personagem faz.
local function IsExclusive(prefab)
	for _, recipe in pairs(AllRecipes) do
		if recipe.product == prefab and (recipe.builder_tag ~= nil or recipe.builder_skill ~= nil) then
			return true
		end
	end
	return false
end

-- Por que este item não pode: número de Dupe.REASONS, ou nil se pode.
function Dupe.GetRefusal(item)
	local c = item.components
	if item.prefab == "goldnugget" then
		return 1
	elseif c.health ~= nil then
		return 2
	elseif c.inventory ~= nil or c.unwrappable ~= nil or (c.container ~= nil and not c.container:IsEmpty()) then
		return 3
	elseif item:HasAnyTag("irreplaceable", "nonpotatable", "personal_possession") or c.curseditem ~= nil or c.leader ~= nil
		or (c.inventoryitem ~= nil and c.inventoryitem.canonlygoinpocket) then
		return 4
	elseif Dupe.GetValue(item.prefab) == nil then
		return IsExclusive(item.prefab) and 6 or 5
	end
end

Dupe.REASONS = {
	"Ouro é o pagamento: não dá para duplicar.",
	"Seres vivos não podem ser duplicados.",
	"Esvazie o item primeiro.",
	"Este item é único: só pode existir um.",
	"Não se sabe de onde este item vem.",
	"Este item é exclusivo de um personagem.",
}

-- Uma unidade igual à original: mesmo desgaste, mesma validade, mesma aparência.
function Dupe.Copy(item)
	local copy = SpawnSaveRecord((item:GetSaveRecord()))
	if copy ~= nil and copy.components.stackable ~= nil then
		copy.components.stackable:SetStackSize(1)
	end
	return copy
end

return Dupe
