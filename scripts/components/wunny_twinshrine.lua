--[[
	Recebe a oferenda do Santuário dos Gêmeos (preços em scripts/wunny_dupe.lua). Só no servidor.
	O item fica no container da estrutura e nunca é gasto. Qualquer jogador com a janela aberta oferece uma parcela;
	o que foi dado fica guardado, mesmo que o item seja trocado. Completou, sai uma cópia e o santuário descansa.
	O cliente vê os números por inst._wunny_twin (net_vars criados no prefab).
]]
local Dupe = require("wunny_dupe")

local REST_TIMER, PERIOD = "wunny_twinrest", 1
local REACH = 3 -- mochila no chão: o jogo não deixa pô-la em janela nenhuma
local PARTS = { "sanity", "health", "gold" }

local Shrine = Class(function(self, inst)
	self.inst = inst
	self.given = { sanity = 0, health = 0, gold = 0 }
	inst:ListenForEvent("itemget", function() self:Refresh() end)
	inst:ListenForEvent("itemlose", function() self:Refresh() end)
	inst:ListenForEvent("timerdone", function(_, data)
		if data.name == REST_TIMER then
			self:Refresh()
		end
	end)
	inst:DoPeriodicTask(PERIOD, function()
		if inst.components.container:IsOpen() then
			self:Refresh()
		end
	end)
	inst:DoTaskInTime(0, function() self:Refresh() end)
end)

-- O item da janela ou, sem ele, a mochila mais perto no chão. O segundo valor diz se é a do chão.
function Shrine:GetItem()
	local item = self.inst.components.container:GetItemInSlot(1)
	if item ~= nil then
		return item, false
	end
	local x, y, z = self.inst.Transform:GetWorldPosition()
	return TheSim:FindEntities(x, y, z, REACH, { "_inventoryitem", "backpack" }, { "INLIMBO", "fire" })[1], true
end

function Shrine:GetRest()
	return self.inst.components.timer:GetTimeLeft(REST_TIMER) or 0
end

-- Conta ao cliente o que mostrar na janela.
function Shrine:Refresh()
	local net = self.inst._wunny_twin
	local item, ground = self:GetItem()
	local reason = item ~= nil and Dupe.GetRefusal(item) or nil
	local price = item ~= nil and reason == nil and Dupe.GetPrice(item.prefab) or nil
	for _, part in ipairs(PARTS) do
		net.price[part]:set(price ~= nil and price[part] or 0)
		net.given[part]:set(self.given[part])
	end
	net.reason:set(reason or 0)
	net.ground:set(item ~= nil and ground)
	net.rest:set(math.ceil(self:GetRest()))
	net.dirty:push()
end

local function Say(player, text)
	if player.components.talker ~= nil then
		player.components.talker:Say(text)
	end
end

-- Cada um devolve quanto a pessoa deu de fato.
local GIVE = {
	sanity = function(player, short)
		local sanity = player.components.sanity
		local n = sanity ~= nil and math.min(short, Dupe.STEP.sanity, math.floor(sanity.current)) or 0
		if n <= 0 then
			return 0
		end
		local before = sanity.current
		sanity:DoDelta(-n)
		return math.min(short, math.floor(math.abs(before - sanity.current) + .5))
	end,
	health = function(player, short)
		local health = player.components.health
		local n = health ~= nil and math.min(short, Dupe.STEP.health, math.floor(health.currenthealth - Dupe.FLOOR)) or 0
		if n <= 0 then
			return 0
		end
		-- Invencível e armadura não escapam do preço. A Wanda envelhece no lugar: vale igual.
		health:DoDelta(-n, false, "wunny_twinshrine", true, nil, true)
		return n
	end,
	gold = function(player, short)
		local inventory = player.components.inventory
		local _, has = inventory:Has("goldnugget", 1)
		local n = math.min(short, Dupe.STEP.gold, has)
		if n > 0 then
			inventory:ConsumeByName("goldnugget", n)
		end
		return n
	end,
}
local NAMES = { sanity = "de sanidade", health = "de vida", gold = "de ouro" }

function Shrine:Offer(player)
	local item = self:GetItem()
	local reason = item ~= nil and Dupe.GetRefusal(item) or nil
	if player.components.health == nil or player.components.health:IsDead() or player:HasTag("playerghost") or not self.inst.components.container:IsOpenedBy(player) then
		return false
	elseif item == nil then
		Say(player, "Preciso pôr um item aqui, ou uma mochila vazia no chão ao lado.")
		return false
	elseif reason ~= nil then
		Say(player, Dupe.REASONS[reason])
		return false
	elseif self:GetRest() > 0 then
		Say(player, "O santuário ainda está descansando.")
		return false
	end
	local price, texts, missing = Dupe.GetPrice(item.prefab), {}, {}
	for _, part in ipairs(PARTS) do
		local short = price[part] - self.given[part]
		if short > 0 then
			local n = GIVE[part](player, short)
			self.given[part] = self.given[part] + n
			if n > 0 then
				table.insert(texts, n .. " " .. NAMES[part])
			end
			if n < short then
				table.insert(missing, (short - n) .. " " .. NAMES[part])
			end
		end
	end
	if #missing == 0 then
		self:Finish(player, item, price)
	else
		Say(player, (#texts > 0 and "Dei " .. table.concat(texts, ", ") .. ". " or "Não tenho o que dar agora. ") .. "Faltam " .. table.concat(missing, ", ") .. ".")
		if #texts > 0 then
			self.inst.SoundEmitter:PlaySound("dontstarve/common/plant")
		end
	end
	self:Refresh()
	return #texts > 0 or #missing == 0
end

function Shrine:Finish(player, item, price)
	local copy = Dupe.Copy(item)
	if copy == nil then
		Say(player, "Não deu certo. A oferenda continua guardada.")
		return
	end
	for _, part in ipairs(PARTS) do
		self.given[part] = math.max(self.given[part] - price[part], 0)
	end
	if Dupe.REST > 0 then
		self.inst.components.timer:StartTimer(REST_TIMER, Dupe.REST * TUNING.TOTAL_DAY_TIME)
	end
	player.components.inventory:GiveItem(copy, nil, self.inst:GetPosition()) -- sem espaço, cai aos pés
	self.inst.AnimState:PlayAnimation("use")
	self.inst.AnimState:PushAnimation("idle", true)
	self.inst.SoundEmitter:PlaySound("dontstarve/common/ghost_spawn")
	local x, y, z = self.inst.Transform:GetWorldPosition()
	SpawnPrefab("statue_transition_2").Transform:SetPosition(x, y, z)
	Say(player, "Agora são dois!")
end

-- Martelado: o ouro já dado volta. Sanidade e vida, não.
function Shrine:DropGold()
	for _ = 1, self.given.gold do
		self.inst.components.lootdropper:SpawnLootPrefab("goldnugget")
	end
	self.given.gold = 0
end

function Shrine:OnSave()
	return { sanity = self.given.sanity, health = self.given.health, gold = self.given.gold }
end

function Shrine:OnLoad(data)
	for _, part in ipairs(PARTS) do
		self.given[part] = data[part] or 0
	end
end

return Shrine
