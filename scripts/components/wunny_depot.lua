--[[
	Toca-Depósito (só no servidor): junta numa janela o que está nos baús ligados. Os itens NUNCA saem dos baús de
	verdade: aqui só se guarda quais estão ligados, quantas ligações já foram pagas e o nível. Se a toca for
	destruída, ou o mod sair, cada baú continua com o que tinha.
	A janela aberta recebe a lista por mensagens com só o que mudou (scripts/wunny_depotview.lua).
]]
local Depot = require("wunny_depotrules")
local Near = require("wunny_nearcraft")

local PERIOD, CHUNK = .25, 30
local CANT = { "INLIMBO", "burnt", "fire" }

local Comp = Class(function(self, inst)
	self.inst = inst
	self.chests, self.paid, self.level = {}, 0, 1
	self.viewers = {} -- jogador -> { enviado = { chave -> texto }, head = texto }
	inst:ListenForEvent("onopen", function(_, data) self:StartView(data ~= nil and data.doer or nil) end)
	inst:ListenForEvent("onclose", function(_, data) self:StopView(data ~= nil and data.doer or nil) end)
	inst:ListenForEvent("itemget", function() inst:DoTaskInTime(0, function() self:Absorb() end) end)
end)

local function Say(player, text)
	if player.components.talker ~= nil then
		player.components.talker:Say(text)
	end
end

local function GetSize(item)
	return item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
end

--------------------------------------------------------------------------------
-- Ligações
--------------------------------------------------------------------------------
local function IsUsable(chest)
	return chest:IsValid() and chest.components.container ~= nil and chest.components.container.canbeopened
		and not chest.components.container.readonlycontainer and not chest:HasAnyTag("burnt", "fire")
end

-- Os baús ligados que servem agora. Os destruídos saem da lista, e a vaga paga continua valendo.
function Comp:GetChests()
	local list = {}
	for i = #self.chests, 1, -1 do
		if not self.chests[i]:IsValid() then
			table.remove(self.chests, i)
		end
	end
	for _, chest in ipairs(self.chests) do
		if IsUsable(chest) then
			table.insert(list, chest)
		end
	end
	return list
end

function Comp:GetLimit()
	return Depot.LEVELS[self.level].limit
end

local function Attach(self, chest)
	chest._wunny_depot = self.inst
	table.insert(self.chests, chest)
end

function Comp:GetCandidates(player)
	local list = {}
	local x, y, z = self.inst.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, Depot.RANGE, { "_container", "structure" }, CANT)) do -- já vem do mais perto
		local other = ent._wunny_depot
		if ent ~= self.inst and Near.IsStorage(ent, player) and (other == nil or not other:IsValid()) then
			table.insert(list, ent)
		end
	end
	return list
end

-- Paga com o que ela tem, ou com o que está guardado por perto. Tudo ou nada.
local function Pay(player, price)
	local inventory = player.components.inventory
	for _, part in ipairs(price) do
		Near.Forget(player)
		if not inventory:Has(part[1], part[2], true) then
			return false
		end
	end
	for _, part in ipairs(price) do
		for item, n in pairs(inventory:GetCraftingIngredient(part[1], part[2])) do
			for _ = 1, n do
				local one = inventory:RemoveItem(item, false, true)
				if one ~= nil then
					one:Remove()
				end
			end
		end
	end
	Near.Forget(player)
	return true
end

function Comp:Link(player)
	self:GetChests()
	if #self.chests >= self:GetLimit() then
		return Say(player, Depot.LEVELS[self.level + 1] ~= nil and "Está cheia. Dá para melhorar a toca." or "Não cabem mais baús nesta toca.")
	end
	local chest = self:GetCandidates(player)[1]
	if chest == nil then
		return Say(player, "Não há outro baú por perto para ligar.")
	elseif #self.chests >= self.paid then
		if not Pay(player, Depot.LINK) then
			return Say(player, "Falta material para ligar este baú.")
		end
		self.paid = self.paid + 1
	end
	Attach(self, chest)
	SpawnPrefab("sand_puff").Transform:SetPosition(chest.Transform:GetWorldPosition())
	self.inst.SoundEmitter:PlaySound("dontstarve/common/together/portable/cookpot/place")
end

function Comp:Upgrade(player)
	local nextlevel = Depot.LEVELS[self.level + 1]
	if nextlevel == nil then
		return
	elseif not Pay(player, nextlevel.price) then
		return Say(player, "Falta material para melhorar.")
	end
	self.level = self.level + 1
	self.inst.AnimState:PlayAnimation("use")
	self.inst.AnimState:PushAnimation("idle", true)
	self.inst.SoundEmitter:PlaySound("dontstarve/common/rabbit_hutch_craft")
	Say(player, "Agora cabem " .. nextlevel.limit .. " baús.")
end

--------------------------------------------------------------------------------
-- Guardar
--------------------------------------------------------------------------------
-- Leva o item ao melhor baú. true se coube tudo; senão o que sobrou continua no próprio item.
function Comp:Put(item)
	local food, ranked = item.components.perishable ~= nil, {}
	for i, chest in ipairs(self:GetChests()) do
		local container = chest.components.container
		if container:CanTakeItemInSlot(item) then
			local rank = container:Has(item.prefab, 1) and 1 or (chest.components.preserver ~= nil or chest:HasTag("fridge")) == food and 2 or 3
			table.insert(ranked, { container = container, rank = rank * 100 + i })
		end
	end
	table.sort(ranked, function(a, b) return a.rank < b.rank end)
	for _, entry in ipairs(ranked) do
		if entry.container:GiveItem(item, nil, nil, false) then
			return true
		end
	end
	return false
end

-- O que foi posto na casa da janela.
function Comp:Absorb()
	local container = self.inst.components.container
	local item = container:GetItemInSlot(1)
	if item == nil or #self:GetChests() == 0 then
		return
	end
	item = container:RemoveItemBySlot(1)
	if not self:Put(item) then
		container:GiveItem(item, 1, nil, false) -- não coube: fica na casa, à vista
	end
end

function Comp:GetKinds()
	local kinds = {}
	for _, chest in ipairs(self:GetChests()) do
		for _, item in pairs(chest.components.container.slots) do
			kinds[item.prefab] = true
		end
	end
	return kinds
end

-- boxes: { inv = { casas }, pack = { casas } }, escolhidas pelo cliente (que sabe o que está travado no Hury Mods).
function Comp:Store(player, boxes)
	local inventory, kinds, moved, full = player.components.inventory, self:GetKinds(), 0, false
	for name, box in pairs({ inv = inventory, pack = inventory:GetOverflowContainer() }) do
		for _, slot in ipairs(type(boxes[name]) == "table" and boxes[name] or {}) do
			local item = type(slot) == "number" and box:GetItemInSlot(slot) or nil
			if item ~= nil and kinds[item.prefab] and not item.components.inventoryitem.islockedinslot then
				local before = GetSize(item)
				item = box:RemoveItemBySlot(slot)
				if item == nil then
					-- não quis sair: fica onde está
				elseif self:Put(item) then
					moved = moved + before
				else
					moved, full = moved + before - GetSize(item), true
					box:GiveItem(item, slot)
				end
			end
		end
	end
	Say(player, moved > 0 and "Guardei " .. moved .. (full and ", e encheu." or ".") or full and "Os baús estão cheios." or "Não tenho nada igual ao que está guardado.")
end

--------------------------------------------------------------------------------
-- Pegar
--------------------------------------------------------------------------------
local function GetImage(item)
	return item.components.inventoryitem.imagename or item.prefab
end

local function GetKey(item)
	if item.components.stackable ~= nil and item.components.named == nil then
		return item.prefab .. ":" .. GetImage(item)
	end
	return "#" .. item.GUID
end

local function GetFresh(item)
	return item.components.perishable ~= nil and item.components.perishable:GetPercent() or 1
end

-- how: "stack", "half" ou "one"
function Comp:Take(player, key, how)
	local found, total = {}, 0
	for _, chest in ipairs(self:GetChests()) do
		for _, item in pairs(chest.components.container.slots) do
			if GetKey(item) == key and not item.components.inventoryitem.islockedinslot then
				table.insert(found, { item = item, container = chest.components.container, n = GetSize(item) })
				total = total + GetSize(item)
			end
		end
	end
	if found[1] == nil then
		return
	end
	-- Primeiro o que estraga antes; depois as pilhas menores, para liberar casas.
	table.sort(found, function(a, b)
		local fa, fb = GetFresh(a.item), GetFresh(b.item)
		if fa ~= fb then return fa < fb end
		if a.n ~= b.n then return a.n < b.n end
		return a.item.GUID < b.item.GUID
	end)
	local stackable = found[1].item.components.stackable
	local want = math.min(total, stackable ~= nil and (stackable.originalmaxsize or stackable.maxsize) or 1)
	want = how == "one" and 1 or how == "half" and math.ceil(want / 2) or want
	want = math.min(want, player.components.inventory:CanAcceptCount(found[1].item, want))
	if want <= 0 then
		return Say(player, "Não tenho espaço.")
	end
	for _, entry in ipairs(found) do
		if want <= 0 then
			break
		end
		local n = math.min(entry.n, want)
		local got
		if n == entry.n then
			got = entry.container:RemoveItem(entry.item, true)
		else
			got = entry.item.components.stackable:Get(n)
		end
		if got ~= nil then
			got.prevcontainer, got.prevslot = nil, nil
			player.components.inventory:GiveItem(got, nil, self.inst:GetPosition())
		end
		want = want - n
	end
end

--------------------------------------------------------------------------------
-- Janela
--------------------------------------------------------------------------------
-- { chave -> { p prefab, n quantos, i imagem, a atlas, l nome, q porcento, k "f" fresco ou "u" uso } }
function Comp:Describe()
	local list, used, total = {}, 0, 0
	for _, chest in ipairs(self:GetChests()) do
		local container = chest.components.container
		total = total + container.numslots
		for _, item in pairs(container.slots) do
			used = used + 1
			local key, c = GetKey(item), item.components
			local entry = list[key]
			if entry == nil then
				local image = GetImage(item)
				local name = c.stackable == nil and item:GetBasicDisplayName() or nil
				entry = { p = item.prefab, n = 0, i = image ~= item.prefab and image or nil, a = c.inventoryitem.atlasname,
					l = name ~= STRINGS.NAMES[string.upper(item.prefab)] and name or nil }
				list[key] = entry
			end
			entry.n = entry.n + GetSize(item)
			local part = c.perishable or c.finiteuses or c.armor or c.fueled
			if part ~= nil then
				entry.q = math.min(entry.q or 100, math.ceil(part:GetPercent() * 100))
				entry.k = part == c.perishable and "f" or "u"
			end
		end
	end
	return list, used, total
end

function Comp:GetHead(player, used, total)
	local ids = {}
	for _, chest in ipairs(self:GetChests()) do
		table.insert(ids, chest.Network:GetNetworkID())
	end
	return { level = self.level, links = #self.chests, limit = self:GetLimit(), free = self.paid > #self.chests or nil,
		more = #self:GetCandidates(player), used = used, total = total, ids = ids }
end

function Comp:Sync()
	local list, used, total = self:Describe()
	local texts = {}
	for key, entry in pairs(list) do
		texts[key] = json.encode(entry)
	end
	for player, view in pairs(self.viewers) do
		if not player:IsValid() or not self.inst.components.container:IsOpenedBy(player) then
			self.viewers[player] = nil
		else
			local head = json.encode(self:GetHead(player, used, total))
			local packet, n, sent = {}, 0, false
			local function Flush()
				if n > 0 or view.head ~= head then
					Depot.Send(player, json.encode({ reset = view.head == nil or nil, head = head ~= view.head and head or nil, items = packet }))
					view.head, packet, n = head, {}, 0
				end
			end
			for key, text in pairs(texts) do
				if view.sent[key] ~= text then
					view.sent[key], packet[key], n = text, list[key], n + 1
					if n >= CHUNK then
						Flush()
					end
				end
			end
			for key in pairs(view.sent) do
				if texts[key] == nil then
					view.sent[key], packet[key], n = nil, false, n + 1
					if n >= CHUNK then
						Flush()
					end
				end
			end
			Flush()
		end
	end
	if next(self.viewers) == nil and self.task ~= nil then
		self.task:Cancel()
		self.task = nil
	end
end

function Comp:StartView(player)
	if player == nil or not player:HasTag("player") then
		return
	end
	self.viewers[player] = { sent = {} }
	if self.task == nil then
		self.task = self.inst:DoPeriodicTask(PERIOD, function()
			self:Absorb() -- abriu espaço: o que sobrou na casa entra agora
			self:Sync()
		end, 0)
	end
end

function Comp:StopView(player)
	if player ~= nil then
		self.viewers[player] = nil
	end
end

local ACTIONS_OF = {
	link = function(self, player) self:Link(player) end,
	upgrade = function(self, player) self:Upgrade(player) end,
	take = function(self, player, key, how) self:Take(player, key, how) end,
	store = function(self, player, text)
		local ok, boxes = pcall(json.decode, text)
		if ok and type(boxes) == "table" then
			self:Store(player, boxes)
		end
	end,
}

-- Um clique na janela. Só vale para quem está com ela aberta.
function Comp:Do(player, name, a, b)
	local fn = ACTIONS_OF[name]
	if fn == nil or (a ~= nil and type(a) ~= "string") or player:HasTag("playerghost") or not self.inst.components.container:IsOpenedBy(player) then
		return
	end
	fn(self, player, a, b)
	self:Sync()
end

--------------------------------------------------------------------------------
function Comp:OnSave()
	local ids = {}
	for _, chest in ipairs(self.chests) do
		if chest:IsValid() then
			table.insert(ids, chest.GUID)
		end
	end
	return { paid = self.paid, level = self.level, chests = ids }, ids
end

function Comp:OnLoad(data)
	self.paid = data.paid or 0
	self.level = Depot.LEVELS[data.level] ~= nil and data.level or 1
end

function Comp:LoadPostPass(newents, data)
	for _, id in ipairs(data.chests or {}) do
		local saved = newents[id]
		if saved ~= nil and saved.entity ~= nil and saved.entity.components.container ~= nil then
			Attach(self, saved.entity)
		end
	end
end

return Comp
