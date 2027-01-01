--[[
	ALTAR DE SACRIFÍCIO: cada item oferecido melhora um atributo da Wunny para sempre, sem limite de nível. O preço cresce:
	a cada GROWTH níveis, o próximo pede mais um item. Ganho que aumenta soma; ganho que reduz (fome, dano recebido, clima)
	tira uma parte DO QUE RESTA, então nunca chega a zero.
	Aqui: a lista, os preços, os efeitos, o save e a janela aberta. Opções, receita e mensagens em wunny_sacrifice.lua (raiz),
	altar em prefabs/wunny_sacrificealtar.lua, janela em widgets/wunny_sacrificepanel.lua, arte em tools/gen_sacrifice_art.py.
]]
local ALTAR = "wunny_sacrificealtar"
local KEY = "wunny_sacrifice"
local OPEN_DIST, CLOSE_DIST, GROUND_DIST, REFRESH = 5, 7, 5, .5

local Sacrifice = { ALTAR = ALTAR, ENABLED = true, GROWTH = 10, GAIN = 1 }
local STEP = .01 -- 1% por nível (ou 1 ponto, nos máximos), vezes GAIN
local REGEN_PERIOD = 10

local sessions = {} -- jogadora -> { altar, task, sent }
local send -- function(jogadora, texto), ligada à mensagem de rede na raiz

--------------------------------------------------------------------------------
-- Efeitos (só no servidor). `value` já vem pronto: multiplicador, ou pontos a mais no máximo.
--------------------------------------------------------------------------------
-- Soma a diferença ao máximo sem encher nem esvaziar o que ela tem agora.
local MAX = {
	health = function(inst, diff)
		local health = inst.components.health
		local current = health.currenthealth
		health:SetMaxHealth(health.maxhealth + diff)
		health:SetCurrentHealth(math.clamp(current + diff, 1, health:GetMaxWithPenalty()))
		health:ForceUpdateHUD(true)
	end,
	hunger = function(inst, diff)
		local hunger = inst.components.hunger
		local current = hunger.current
		hunger:SetMax(hunger.max + diff)
		hunger:SetCurrent(current + diff)
	end,
	sanity = function(inst, diff)
		local sanity = inst.components.sanity
		sanity.max = sanity.max + diff -- SetMax encheria a sanidade e a Wunny mudaria de aparência por um instante
		sanity:DoDelta(diff)
	end,
}

local WORK = { "CHOP", "MINE", "DIG", "HAMMER" }

-- A ordem vai pela rede e pela janela: atributo novo entra no fim. `id` vai para o save: não mudar.
-- how: "up" soma, "down" reduz o que resta, "max" pontos no máximo, "day" pontos por dia de jogo (`rate` por nível).
local KINDS = {
	{ id = "speed", item = "cane", label = "Velocidade", how = "up",
		apply = function(inst, value) inst.components.locomotor:SetExternalSpeedMultiplier(inst, KEY, value) end },
	{ id = "thrift", item = "armorslurper", label = "Gasto de fome", how = "down",
		apply = function(inst, value) inst.components.hunger.burnratemodifiers:SetModifier(inst, value, KEY) end },
	{ id = "hunger", tag = "oversized_veggie", label = "Fome máxima", how = "max", name = "Colheita gigante", icon = "carrot_oversized",
		tip = "Traga nas costas ou deixe no chão, perto do altar. Podre não vale." },
	{ id = "health", item = "amulet", label = "Vida máxima", how = "max" },
	{ id = "sanity", item = "walrushat", label = "Sanidade máxima", how = "max" },
	{ id = "damage", item = "nightsword", label = "Dano", how = "up",
		apply = function(inst, value) inst.components.combat.externaldamagemultipliers:SetModifier(inst, value, KEY) end },
	{ id = "defense", item = "armorruins", label = "Dano recebido", how = "down",
		apply = function(inst, value) inst.components.combat.externaldamagetakenmultipliers:SetModifier(inst, value, KEY) end },
	{ id = "work", item = "multitool_axe_pickaxe", label = "Força no trabalho", how = "up",
		apply = function(inst, value)
			for _, action in ipairs(WORK) do
				inst.components.workmultiplier:AddMultiplier(ACTIONS[action], value, KEY)
			end
		end },
	{ id = "climate", item = "trunkvest_winter", label = "Frio e calor", how = "down",
		apply = function(inst, value) inst._wunny_climate = value end }, -- usado em InstallClimate
	{ id = "calm", item = "sweatervest", label = "Sanidade aos poucos", how = "day", rate = 1,
		apply = function(inst, value) inst.components.sanity.externalmodifiers:SetModifier(inst, value / TUNING.TOTAL_DAY_TIME, KEY) end },
	{ id = "regen", item = "jellybean", label = "Vida aos poucos", how = "day", rate = .5,
		apply = function(inst, value)
			if value > 0 then
				inst.components.health:AddRegenSource(inst, value * REGEN_PERIOD / TUNING.TOTAL_DAY_TIME, REGEN_PERIOD, KEY)
			else
				inst.components.health:RemoveRegenSource(inst, KEY)
			end
		end },
}
Sacrifice.KINDS = KINDS

--------------------------------------------------------------------------------
-- Contas: valem nos dois lados
--------------------------------------------------------------------------------
function Sacrifice.GetPrice(level)
	return Sacrifice.GROWTH > 0 and math.floor(level / Sacrifice.GROWTH) + 1 or 1
end

function Sacrifice.GetValue(kind, level)
	local step = STEP * Sacrifice.GAIN
	if kind.how == "up" then
		return 1 + step * level
	elseif kind.how == "down" then
		return (1 - step) ^ level
	elseif kind.how == "day" then
		return kind.rate * Sacrifice.GAIN * level
	end
	return math.floor(Sacrifice.GAIN * level)
end

-- "+12%", "-11,4%", "+12" ou "+12,5/dia"
function Sacrifice.GetText(kind, level)
	local value = Sacrifice.GetValue(kind, level)
	if kind.how == "max" then
		return "+" .. value
	elseif kind.how == "day" then
		return "+" .. (string.gsub(tostring(value), "%.", ",")) .. "/dia"
	end
	local percent = math.floor(math.abs(value - 1) * 1000 + .5) / 10
	return (kind.how == "up" and "+" or "-") .. string.gsub(tostring(percent), "%.", ",") .. "%"
end

function Sacrifice.GetItemName(kind)
	return kind.name or STRINGS.NAMES[string.upper(kind.item)] or kind.item
end

--------------------------------------------------------------------------------
-- Níveis
--------------------------------------------------------------------------------
local function GetData(inst)
	if inst._wunny_sacrifice == nil then
		inst._wunny_sacrifice = { levels = {}, applied = {} } -- applied: pontos já somados a cada máximo
	end
	return inst._wunny_sacrifice
end

local function IsAlive(inst)
	return not inst.components.health:IsDead() and not inst:HasTag("playerghost")
end

function Sacrifice.Apply(inst)
	local data = GetData(inst)
	for _, kind in ipairs(KINDS) do
		local value = Sacrifice.GetValue(kind, Sacrifice.ENABLED and data.levels[kind.id] or 0)
		if kind.apply ~= nil then
			kind.apply(inst, value)
		elseif IsAlive(inst) then -- mexer no máximo de quem morreu ressuscitaria a vida dela; fica para quando voltar
			local diff = value - (data.applied[kind.id] or 0)
			if diff ~= 0 then
				data.applied[kind.id] = value
				MAX[kind.id](inst, diff)
			end
		end
	end
end

-- O clima muda a temperatura dela mais devagar: o isolamento sobe o bastante para multiplicar o tempo por 1 / value.
local function InstallClimate(inst)
	local temperature = inst.components.temperature
	local _GetInsulation = temperature.GetInsulation
	temperature.GetInsulation = function(self, ...)
		local winter, summer = _GetInsulation(self, ...)
		local value, base = inst._wunny_climate or 1, TUNING.SEG_TIME
		return (base + winter) / value - base, (base + summer) / value - base
	end
end

function Sacrifice.Install(inst)
	InstallClimate(inst)
	inst:ListenForEvent("ms_respawnedfromghost", Sacrifice.Apply)
	inst:ListenForEvent("onremove", function() sessions[inst] = nil end)
	-- Portal: escolhendo a Wunny de novo, os níveis vão junto. Virando outro personagem, eles se perdem.
	local _Save, _Load = inst.SaveForReroll, inst.LoadForReroll
	if _Save ~= nil and _Load ~= nil then
		inst.SaveForReroll = function(...)
			local data = _Save(...) or {}
			data.wunny_sacrifice = shallowcopy(GetData(inst).levels)
			return data
		end
		inst.LoadForReroll = function(self, data, ...)
			_Load(self, data, ...)
			if data ~= nil and data.wunny_sacrifice ~= nil then
				GetData(inst).levels = data.wunny_sacrifice
				Sacrifice.Apply(inst)
			end
		end
	end
end

function Sacrifice.OnSave(inst, data)
	if next(GetData(inst).levels) ~= nil then
		data.wunny_sacrifice = { levels = shallowcopy(GetData(inst).levels), applied = shallowcopy(GetData(inst).applied) }
	end
end

-- Depois dos máximos do save, que já trazem os pontos de `applied`.
function Sacrifice.OnLoad(inst, data)
	local saved = data ~= nil and data.wunny_sacrifice or nil
	if saved ~= nil then
		inst._wunny_sacrifice = { levels = shallowcopy(saved.levels or {}), applied = shallowcopy(saved.applied or {}) }
		Sacrifice.Apply(inst)
	end
end

--------------------------------------------------------------------------------
-- O que ela tem para oferecer
--------------------------------------------------------------------------------
local function GetWear(item)
	local c = item.components
	local part = c.armor or c.finiteuses or c.fueled or c.perishable
	return part ~= nil and part.GetPercent ~= nil and part:GetPercent() or 1
end

local function Matches(kind, item)
	if item.components.inventoryitem == nil or item.components.itemmimic ~= nil or item.components.inventoryitem.islockedinslot then
		return false
	elseif kind.tag ~= nil then
		return item:HasTag(kind.tag) and string.match(item.prefab, "_rotten$") == nil
	end
	local equippable = item.components.equippable
	return item.prefab == kind.item and not (equippable ~= nil and equippable:IsEquipped()) -- o que ela está usando não entra
end

-- Os mais gastos primeiro. Colheita gigante não cabe no inventário: vale a das costas e a do chão.
local function FindOffers(player, altar, kind)
	local list = player.components.inventory:FindItems(function(item) return Matches(kind, item) end)
	if kind.tag ~= nil then
		local x, y, z = altar.Transform:GetWorldPosition()
		for _, item in ipairs(TheSim:FindEntities(x, y, z, GROUND_DIST, { kind.tag }, { "INLIMBO", "fire" })) do
			if Matches(kind, item) then
				table.insert(list, item)
			end
		end
	end
	local wear = {}
	for _, item in ipairs(list) do
		wear[item] = GetWear(item)
	end
	table.sort(list, function(a, b)
		if wear[a] ~= wear[b] then
			return wear[a] < wear[b]
		end
		return a.GUID < b.GUID
	end)
	return list
end

local function GetSize(item)
	return item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
end

local function Count(list)
	local n = 0
	for _, item in ipairs(list) do
		n = n + GetSize(item)
	end
	return n
end

local function Consume(list, n)
	for _, item in ipairs(list) do
		if n <= 0 then
			return
		end
		local size = GetSize(item)
		if size > n then
			item.components.stackable:SetStackSize(size - n)
		else
			if item.components.inventoryitem.owner ~= nil then
				item.components.inventoryitem:RemoveFromOwner(true)
			end
			item:Remove()
		end
		n = n - size
	end
end

--------------------------------------------------------------------------------
-- Janela aberta
--------------------------------------------------------------------------------
function Sacrifice.Close(player)
	local session = sessions[player]
	if session ~= nil then
		session.task:Cancel()
		sessions[player] = nil
		send(player, "")
	end
end

local function Refresh(player)
	local session = sessions[player]
	if session == nil then
		return
	elseif not session.altar:IsValid() or not IsAlive(player) or not player:IsNear(session.altar, CLOSE_DIST) then
		Sacrifice.Close(player)
		return
	end
	local state = { levels = {}, have = {} }
	for i, kind in ipairs(KINDS) do
		state.levels[i] = GetData(player).levels[kind.id] or 0
		state.have[i] = Count(FindOffers(player, session.altar, kind))
	end
	local text = json.encode(state)
	if text ~= session.sent then
		session.sent = text
		send(player, text)
	end
end

-- Abre; no mesmo altar de novo, fecha.
function Sacrifice.Toggle(player, altar)
	local session = sessions[player]
	local same = session ~= nil and session.altar == altar
	Sacrifice.Close(player)
	if not same and Sacrifice.CanUse(altar, player) and player:IsNear(altar, OPEN_DIST) then
		sessions[player] = { altar = altar, task = player:DoPeriodicTask(REFRESH, Refresh) }
		Refresh(player)
	end
	return true
end

-- Vale nos dois lados: decide se a ação aparece.
function Sacrifice.CanUse(altar, player)
	return Sacrifice.ENABLED and player.prefab == "wunny" and not player:HasTag("playerghost")
end

function Sacrifice.Offer(player, index)
	Refresh(player) -- fecha se ela se afastou
	local session, kind = sessions[player], KINDS[index]
	if session == nil or kind == nil then
		return false
	end
	local data = GetData(player)
	local level = data.levels[kind.id] or 0
	local price, list = Sacrifice.GetPrice(level), FindOffers(player, session.altar, kind)
	local have = Count(list)
	if have < price then
		player.components.talker:Say("Faltam " .. (price - have) .. " para este sacrifício.")
		Refresh(player)
		return false
	end
	Consume(list, price)
	data.levels[kind.id] = level + 1
	Sacrifice.Apply(player)
	session.altar:PushEvent("wunny_sacrificed")
	player.components.talker:Say(kind.label .. ": " .. Sacrifice.GetText(kind, level + 1) .. ".")
	Refresh(player)
	return true
end

function Sacrifice.SetSender(fn)
	send = fn
end

return Sacrifice
