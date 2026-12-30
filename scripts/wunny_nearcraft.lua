--[[
	Fabricar com o que está guardado por perto, sem abrir: as contas (quem liga nos componentes é wunny_nearcraft.lua, na raiz).
	Vale tudo o que serve para GUARDAR, até RANGE da pessoa: baú, geladeira, Chester, Hutch, Woby, coelho carregador,
	mochila no chão, e também a bolsa que ela carrega fechada e a montaria.
	Fica de fora o que está EM USO (panela, varal, lampião, altar, comedouro...), o queimado ou pegando fogo, o restrito
	a outro personagem, a mochila vestida por outro e o baú de armadilha ainda não aberto.
	Gasta primeiro o que está com a pessoa; depois, do mais perto para o mais longe.
]]
local Near = { RANGE = 16, ALL = true } -- ALL = false: só construções

local CANT = { "INLIMBO", "burnt", "fire" }
local PERIOD, CHUNK = .5, 40
local IN_USE = { cooker = true, hand_inv = true, side_inv_behind = true, inv = true, top_rack = true } -- tipos de janela
local NEVER = { -- o que está lá dentro é dos coelhos, ou anda sozinho
	wunny_carrotfeeder = true, wunny_bunnyarmory = true, wunny_bunnyclinic = true, wunny_bunnyring = true, wunny_bunnygarden = true,
	wx78_backupbody = true, wx78_drone_delivery = true, wx78_drone_delivery_small = true,
}
local known = {} -- cliente: { prefab -> quantos }, como o servidor contou
local ingredients -- { prefab -> true } do que alguma receita usa, de fabricar ou de panela

local function GetSize(item)
	return item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
end

-- Serve para guardar? (aberto ou não)
function Near.IsStorage(ent, player)
	local container = ent.components.container
	return container ~= nil and container.widget ~= nil and container.canbeopened and not IN_USE[container.type] and not NEVER[ent.prefab]
		and container.acceptsstacks ~= false and not container.usespecificslotsforitems
		and not container.excludefromcrafting and not container.readonlycontainer
		and (Near.ALL or (ent:HasTag("structure") and not container:IsSideWidget()))
		and not container:IsRestricted(player) and ent.components.scenariorunner == nil
end

local function IsChest(ent, player)
	return Near.IsStorage(ent, player) and not ent.components.container:IsOpenedBy(player) -- o aberto o jogo já conta
end

-- Bolsas fechadas no inventário e na mochila dela, e o que a montaria leva.
local function AddCarried(list, player)
	local inventory, rider = player.components.inventory, player.components.rider
	local pack = inventory ~= nil and inventory:GetOverflowContainer() or nil
	for _, slots in ipairs({ inventory ~= nil and inventory.itemslots or {}, pack ~= nil and pack.slots or {} }) do
		for _, item in pairs(slots) do
			if IsChest(item, player) then
				table.insert(list, item)
			end
		end
	end
	local mount = rider ~= nil and rider:GetMount() or nil
	if mount ~= nil and IsChest(mount, player) then
		table.insert(list, mount)
	end
end

function Near.GetChests(player)
	local list = {}
	if Near.RANGE <= 0 or not player:IsValid() or player:HasTag("playerghost") then
		return list
	end
	if Near.ALL then
		AddCarried(list, player)
	end
	local x, y, z = player.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, Near.RANGE, { "_container" }, CANT)) do -- já vem do mais perto
		if IsChest(ent, player) then
			table.insert(list, ent)
		end
	end
	return list
end

-- { prefab -> quantos }. Uma vez por quadro: o menu de fabricação pergunta centenas de vezes seguidas.
function Near.GetCounts(player)
	local cache = player._wunny_near
	if cache ~= nil and cache.time == GetTime() then
		return cache.counts
	end
	local counts = {}
	for _, chest in ipairs(Near.GetChests(player)) do
		for _, item in pairs(chest.components.container.slots) do
			if not item:HasTag("nocrafting") then
				counts[item.prefab] = (counts[item.prefab] or 0) + GetSize(item)
			end
		end
	end
	player._wunny_near = { time = GetTime(), counts = counts }
	return counts
end

function Near.Forget(player)
	player._wunny_near = nil
end

-- Completa `found` ({ item -> quantos }) com o que está nos baús.
function Near.AddIngredients(player, found, prefab, amount)
	local short = amount
	for _, n in pairs(found) do
		short = short - n
	end
	if short <= 0 then
		return found
	end
	for _, chest in ipairs(Near.GetChests(player)) do
		for item, n in pairs(chest.components.container:GetCraftingIngredient(prefab, short, true)) do
			found[item] = n
			short = short - n
		end
		if short <= 0 then
			break
		end
	end
	return found
end

-- O baú de onde este item sairia: só se for um baú fechado, que o jogo não alcança sozinho.
function Near.GetChestOf(player, item)
	local owner = item ~= nil and item.components.inventoryitem ~= nil and item.components.inventoryitem.owner or nil
	return owner ~= nil and owner ~= player and IsChest(owner, player) and owner or nil
end

--------------------------------------------------------------------------------
-- Do servidor para o cliente
--------------------------------------------------------------------------------
local function IsIngredient(prefab)
	if ingredients == nil then
		ingredients = {}
		for _, recipe in pairs(AllRecipes) do
			for _, ingredient in ipairs(recipe.ingredients or {}) do
				ingredients[ingredient.type] = true
			end
		end
		for prefab in pairs(require("cooking").ingredients) do
			ingredients[prefab] = true
		end
	end
	return ingredients[prefab]
end

-- Manda só o que mudou, em pedaços. send(texto); o primeiro pedaço da vida deste personagem limpa o que havia.
function Near.Sync(player, send)
	local last = player._wunny_near_sent
	local changed, n, reset = {}, 0, last == nil
	last = last or {}
	local function Flush()
		if n > 0 or reset then
			send(json.encode({ reset = reset or nil, items = changed }))
			changed, n, reset = {}, 0, false
		end
	end
	local function Put(prefab, count)
		changed[prefab], n = count, n + 1
		if n >= CHUNK then
			Flush()
		end
	end
	local counts, now = Near.GetCounts(player), {}
	for prefab, count in pairs(counts) do
		if IsIngredient(prefab) then
			now[prefab] = count
			if last[prefab] ~= count then
				Put(prefab, count)
			end
		end
	end
	for prefab in pairs(last) do
		if now[prefab] == nil then
			Put(prefab, 0)
		end
	end
	Flush()
	player._wunny_near_sent = now
end

function Near.Receive(text)
	local ok, data = pcall(json.decode, text)
	if not ok or type(data) ~= "table" then
		return
	end
	if data.reset then
		known = {}
	end
	for prefab, n in pairs(type(data.items) == "table" and data.items or {}) do
		known[prefab] = n > 0 and n or nil
	end
	if ThePlayer ~= nil then
		ThePlayer:PushEvent("refreshcrafting")
	end
end

-- Quantos há nos baús fechados por perto, do lado de quem pergunta.
function Near.Count(player, prefab)
	if TheWorld ~= nil and TheWorld.ismastersim then
		return Near.GetCounts(player)[prefab] or 0
	end
	return player == ThePlayer and known[prefab] or 0
end

-- { prefab -> quantos } do lado de quem pergunta; só para ler.
function Near.GetKnown(player)
	if TheWorld ~= nil and TheWorld.ismastersim and player ~= nil then
		return Near.GetCounts(player)
	end
	return known
end

Near.PERIOD = PERIOD
return Near
