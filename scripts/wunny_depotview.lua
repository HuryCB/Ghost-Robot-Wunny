-- O que o cliente sabe da Toca-Depósito aberta, e o que a janela pergunta a ele.
local Depot = require("wunny_depotrules")

local View = { items = {}, head = nil, version = 0 }

function View.Receive(text)
	local ok, data = pcall(json.decode, text)
	if not ok or type(data) ~= "table" then
		return
	end
	if data.reset then
		View.items, View.head = {}, nil
	end
	if data.head ~= nil then
		View.head = json.decode(data.head)
	end
	for key, entry in pairs(type(data.items) == "table" and data.items or {}) do
		View.items[key] = entry or nil
	end
	View.version = View.version + 1
end

function View.GetName(entry)
	local name = entry.l or STRINGS.NAMES[string.upper(entry.p)]
	return type(name) == "string" and name or entry.p
end

local function Plain(text) -- sem acento nem maiúscula, para a busca
	text = string.lower(text)
	local swaps = { "á", "a", "à", "a", "â", "a", "ã", "a", "é", "e", "ê", "e", "í", "i", "ó", "o", "ô", "o", "õ", "o", "ú", "u", "ç", "c",
		"Á", "a", "À", "a", "Â", "a", "Ã", "a", "É", "e", "Ê", "e", "Í", "i", "Ó", "o", "Ô", "o", "Õ", "o", "Ú", "u", "Ç", "c" }
	for i = 1, #swaps, 2 do
		text = string.gsub(text, swaps[i], swaps[i + 1])
	end
	return text
end

-- Lista na ordem da tela. sort: "name" ou "count".
function View.GetList(search, sort)
	local list = {}
	search = Plain(search or "")
	for key, entry in pairs(View.items) do
		local name = View.GetName(entry)
		if search == "" or string.find(Plain(name), search, 1, true) ~= nil or string.find(entry.p, search, 1, true) ~= nil then
			table.insert(list, { key = key, entry = entry, name = name })
		end
	end
	table.sort(list, function(a, b)
		if sort == "count" and a.entry.n ~= b.entry.n then return a.entry.n > b.entry.n end
		if a.name ~= b.name then return a.name < b.name end
		return a.key < b.key
	end)
	return list
end

-- Quanto disto ela pode gastar agora, contando o que está guardado por perto.
function View.CanPay(price)
	for _, part in ipairs(price) do
		if not ThePlayer.replica.inventory:Has(part[1], part[2], true) then
			return false
		end
	end
	return true
end

-- As casas dela que podem ir: o que está travado no Hury Mods fica.
function View.GetStorable()
	local stash = package.loaded["ajudantebau/stash"]
	local inventory = ThePlayer.replica.inventory
	local boxes = {}
	for name, box in pairs({ inv = inventory, pack = inventory:GetOverflowContainer() }) do
		boxes[name] = {}
		for slot, item in pairs(box:GetItems()) do
			local free = item.replica.equippable == nil and not item:HasTag("irreplaceable")
			if free and type(stash) == "table" and type(stash.CanLeave) == "function" then
				local source = name == "inv" and inventory or box.inst ~= nil and box.inst.replica ~= nil and box.inst.replica.container or box
				local ok, can = pcall(stash.CanLeave, source, slot, item)
				free = not ok or can
			end
			if free then
				table.insert(boxes[name], slot)
			end
		end
	end
	return json.encode(boxes)
end

View.LINK, View.LEVELS = Depot.LINK, Depot.LEVELS
return View
