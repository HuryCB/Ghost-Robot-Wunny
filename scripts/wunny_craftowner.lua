--[[
	De que personagem é cada receita, pelo que o próprio jogo diz dela: a habilidade ("wilson_alchemy_1") ou a marca de
	quem pode fabricar ("bookbuilder"). As receitas da Wunny que copiam a de alguém ("wunny_mermhat", "wunnytransmute_log")
	contam como desse alguém. Devolve o nome do personagem, "wunny" ou "mod" (de outro mod).
]]
local ORDER = {
	"wunny", "wilson", "willow", "wolfgang", "wendy", "wx78", "wickerbottom", "woodie", "wes", "waxwell",
	"wathgrithr", "webber", "winona", "warly", "walter", "wortox", "wormwood", "wurt", "wanda", "mod",
}

local OF_TAG = {
	balloonomancer = "wes", battlesinger = "wathgrithr", valkyrie = "wathgrithr", bookbuilder = "wickerbottom", clockmaker = "wanda",
	elixirbrewer = "wendy", ghostlyfriend = "wendy", handyperson = "winona", portableengineer = "winona", masterchef = "warly",
	professionalchef = "warly", merm_builder = "wurt", pebblemaker = "walter", pinetreepioneer = "walter", plantkin = "wormwood",
	pyromaniac = "willow", shadowmagic = "waxwell", spiderwhisperer = "webber", strongman = "wolfgang",
	upgrademoduleowner = "wx78", werehuman = "woodie", soulstealer = "wortox",
}

local OWN = { lucy = "woodie" } -- receitas da Wunny sem uma parecida no jogo

local known = {}
for _, name in ipairs(ORDER) do
	known[name] = true
end

local function FromGame(recipe)
	local skill = type(recipe.builder_skill) == "string" and string.match(recipe.builder_skill, "^([^_]+)_") or nil
	if skill ~= nil and known[skill] then
		return skill
	end
	return OF_TAG[recipe.builder_tag]
end

local products -- o que cada personagem do jogo fabrica -> personagem
local function OfProduct(product)
	if products == nil then
		products = {}
		for _, recipe in pairs(AllRecipes) do
			local owner = FromGame(recipe)
			if owner ~= nil and recipe.product ~= nil then
				products[recipe.product] = owner
			end
		end
	end
	return products[product]
end

local cache = {}
local function GetOwner(recipe)
	local owner = cache[recipe.name]
	if owner == nil then
		owner = FromGame(recipe)
		if owner == nil and recipe.builder_tag == "wunny" then
			local base = string.gsub(recipe.name, "^wunny_?", "")
			local like = AllRecipes[base] or AllRecipes["winona_" .. base]
			owner = OWN[recipe.name] or (like ~= nil and like ~= recipe and FromGame(like)) or OfProduct(recipe.product) or "wunny"
		end
		owner = owner or "mod"
		cache[recipe.name] = owner
	end
	return owner
end

return { ORDER = ORDER, GetOwner = GetOwner }
