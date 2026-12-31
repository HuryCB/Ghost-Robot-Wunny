--[[
	EQUIPAMENTO DOS BUNNYMEN: dar, trocar e tirar chapéu, armadura e item de mão.

	Botão direito num coelho (ação WUNNY_OUTFIT, no modmain) abre um painel com três espaços
	(widgets/wunny_outfitpanel.lua). Tudo é decidido aqui, no servidor: o painel só manda qual
	botão foi apertado e desenha o estado que recebe de volta.

	Item tirado ou trocado volta para o inventário da Wunny. Entregar o item direto no coelho
	(como sempre foi) continua valendo e usa o mesmo Wear.
]]

local BUNNIES = table.invert({
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman",
	"ultrabunnyman", "containerbunnyman", "wunny_guardbunnyman", "bunnyman",
})

local OPEN_DIST = 14
local CLOSE_DIST = 20 -- folga: o coelho não para de andar enquanto o painel está aberto
local ALL_DIST = 25
local REFRESH = .5

-- Mesma ordem dos espaços no painel.
local SLOTS = { EQUIPSLOTS.HEAD, EQUIPSLOTS.BODY, EQUIPSLOTS.HANDS }

local COMMANDS = { "DressOne", "StripOne", "DressAll", "StripAll", "CarryOne", "CarryAll" }

local sessions = {} -- jogadora -> { bunny, task, sent }
local send -- function(jogadora, texto), ligada ao RPC pelo modmain

--------------------------------------------------------------------------------
-- Vale nos dois lados: decide se a ação aparece.
--------------------------------------------------------------------------------
local function CanOutfit(player, bunny)
	if not BUNNIES[bunny.prefab] or not player:HasTag("wunny") or player:HasTag("playerghost")
		or bunny:HasAnyTag("INLIMBO", "wunny_farmbunny") or not player:IsNear(bunny, OPEN_DIST) then
		return false
	end
	local health, follower = bunny.replica.health, bunny.replica.follower
	if health ~= nil and health:IsDead() then
		return false
	end
	-- Coelho que segue outro jogador é com o outro jogador.
	local leader = follower ~= nil and follower:GetLeader() or nil
	return leader == nil or leader == player or not leader:HasTag("player")
end

--------------------------------------------------------------------------------
-- Vestir e tirar
--------------------------------------------------------------------------------

-- Tira o que está no espaço e devolve à jogadora (ou deixa no chão, se não houver).
local function TakeOff(bunny, slot, player)
	local inv = bunny.components.inventory
	local item = inv:GetEquippedItem(slot)
	if item == nil or item.components.equippable:ShouldPreventUnequipping() then
		return false
	end
	if player == nil or not player.isplayer or player:HasTag("playerghost")
		or not item.components.inventoryitem.cangoincontainer then
		inv:DropItem(item, true)
		return true
	end
	inv:Unequip(slot)
	item.components.equippable:ToPocket()
	item.components.inventoryitem:RemoveFromOwner(true)
	item.prevslot, item.prevcontainer = nil, nil
	player.components.inventory:GiveItem(item, nil, bunny:GetPosition())
	return true
end

local function Wear(bunny, player, item)
	local slot = item.components.equippable.equipslot
	local inv = bunny.components.inventory
	if inv:GetEquippedItem(slot) ~= nil and not TakeOff(bunny, slot, player) then
		return false
	end
	inv:Equip(item)
	if slot == EQUIPSLOTS.HEAD and inv:GetEquippedItem(slot) ~= nil then
		bunny.AnimState:Show("hat")
	end
	return true
end

local function CanWear(bunny, item)
	return item.components.equippable ~= nil
		and item.components.itemmimic == nil
		and not item:HasTag("heavy")
		and bunny.components.trader.test(bunny, item)
end

--------------------------------------------------------------------------------
-- Vestir sozinho: o melhor equipamento de combate que a jogadora carrega
--------------------------------------------------------------------------------
local function GetScore(item, slot)
	if slot == EQUIPSLOTS.HANDS then
		local weapon = item.components.weapon
		-- Ferramenta e arma que se gasta (dardos) ficam com a Wunny; estilingue não serve ao coelho.
		if weapon == nil or weapon.projectile ~= nil or type(weapon.damage) ~= "number"
			or item.components.tool ~= nil or item.components.container ~= nil or item.components.stackable ~= nil then
			return 0
		end
		return weapon.damage
	end
	local armor = item.components.armor
	return armor ~= nil and item.components.container == nil and (armor.absorb_percent or 0) or 0
end

-- source: componente inventory ou container; player: a quem devolver (nil na armaria).
local function DressFrom(bunny, source, player)
	local count = 0
	for _, slot in ipairs(SLOTS) do
		if bunny.components.inventory:GetEquippedItem(slot) == nil then
			local best, bestscore
			for _, item in ipairs(source:FindItems(function(item)
				return item.components.equippable ~= nil and item.components.equippable.equipslot == slot
			end)) do
				local score = GetScore(item, slot)
				if score > (bestscore or 0) and CanWear(bunny, item) then
					best, bestscore = item, score
				end
			end
			if best ~= nil and Wear(bunny, player, best) then
				count = count + 1
			end
		end
	end
	return count
end

local function DressFromBag(bunny, player)
	return DressFrom(bunny, player.components.inventory, player)
end

-- Armaria (wunny_bunnystructures.lua): veste os espaços vazios do coelho.
local function DressFromContainer(bunny, container)
	if not BUNNIES[bunny.prefab] or bunny:HasTag("wunny_farmbunny") or bunny:IsInLimbo() or bunny.components.health:IsDead() then
		return 0
	end
	return DressFrom(bunny, container)
end

-- Coelho de alguma casa do exército (as do mod e a comum)?
local function IsArmyPrefab(prefab)
	return prefab == "bunnyman" or BUNNIES[prefab] ~= nil
end

local function Strip(bunny, player)
	local count = 0
	for _, slot in ipairs(SLOTS) do
		if TakeOff(bunny, slot, player) then
			count = count + 1
		end
	end
	return count
end

local function ForArmy(player, fn)
	local count = 0
	for bunny in pairs(player.components.leader.followers) do
		if BUNNIES[bunny.prefab] and not bunny:IsInLimbo() and not bunny.components.health:IsDead()
			and player:IsNear(bunny, ALL_DIST) then
			count = count + fn(bunny, player)
		end
	end
	return count
end

--------------------------------------------------------------------------------
-- Painel aberto
--------------------------------------------------------------------------------
local function GetPercent(item)
	local c = item.components
	local part = c.armor or c.finiteuses or c.fueled or c.perishable
	return part ~= nil and part.GetPercent ~= nil and math.ceil(part:GetPercent() * 100) or nil
end

local function Describe(bunny)
	local level = require("wunny_training").GetLevel(bunny)
	local name = bunny:GetDisplayName()
	local state = { name = level > 0 and (name .. " (treino " .. level .. ")") or name, slots = {} }
	for i, slot in ipairs(SLOTS) do
		local item = bunny.components.inventory:GetEquippedItem(slot)
		if item ~= nil then
			state.slots[i] = {
				name = item:GetDisplayName(),
				atlas = item.replica.inventoryitem:GetAtlas(),
				image = item.replica.inventoryitem:GetImage(),
				percent = GetPercent(item),
				count = item.components.stackable ~= nil and item.components.stackable:StackSize() or 1,
			}
		else
			state.slots[i] = { locked = bunny.prefab == "containerbunnyman" and slot ~= EQUIPSLOTS.HEAD }
		end
	end
	return json.encode(state)
end

local function Close(player)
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
	end
	local bunny = session.bunny
	if not bunny:IsValid() or bunny:IsInLimbo() or bunny.components.health:IsDead()
		or player:HasTag("playerghost") or not player:IsNear(bunny, CLOSE_DIST) then
		Close(player)
		return
	end
	local state = Describe(bunny)
	if state ~= session.sent then
		session.sent = state
		send(player, state)
	end
end

-- Abre; no mesmo coelho de novo, fecha.
local function Toggle(player, bunny)
	local session = sessions[player]
	local same = session ~= nil and session.bunny == bunny
	Close(player)
	if same then
		return true
	elseif not CanOutfit(player, bunny) then
		return false
	end
	sessions[player] = { bunny = bunny, task = player:DoPeriodicTask(REFRESH, Refresh) }
	if not player._wunny_outfit_cleanup then
		player._wunny_outfit_cleanup = true
		player:ListenForEvent("onremove", function() sessions[player] = nil end)
	end
	Refresh(player)
	return true
end

local function Say(player, text)
	player.components.talker:Say(text)
end

-- Clique num espaço: com um item no cursor, veste; de mão vazia, tira.
local function ClickSlot(player, index)
	Refresh(player)
	local session = sessions[player]
	local slot = SLOTS[index]
	if session == nil or slot == nil then
		return
	end
	local held = player.components.inventory:GetActiveItem()
	if held == nil then
		TakeOff(session.bunny, slot, player)
	elseif CanWear(session.bunny, held) then
		Wear(session.bunny, player, held)
	else
		Say(player, "Isso ele não veste.")
	end
	Refresh(player)
end

local function GetSlotIndex(eslot)
	for i, slot in ipairs(SLOTS) do
		if slot == eslot then
			return i
		end
	end
end

-- Shift + clique (wunny_outfitclick.lua): veste direto do inventário, da mochila ou de um baú aberto. `item` vem do cliente.
local function WearItem(player, item)
	Refresh(player)
	local session = sessions[player]
	local invitem = type(item) == "table" and item.IsValid ~= nil and item:IsValid() and item.components.inventoryitem or nil
	if session == nil or invitem == nil or item.components.equippable == nil or invitem.islockedinslot then
		return
	end
	local owner, slot = invitem.owner, GetSlotIndex(item.components.equippable.equipslot)
	local box = owner ~= nil and (owner == player and player.components.inventory or owner.components.container) or nil
	if slot == nil or box == nil or box.readonlycontainer or not box:IsOpenedBy(player) then
		return
	end
	local bunny = session.bunny
	local worn = bunny.components.inventory:GetEquippedItem(SLOTS[slot])
	if not CanWear(bunny, item) or item.components.equippable:IsRestricted(bunny)
		or (worn ~= nil and worn.components.equippable:ShouldPreventUnequipping()) then
		Say(player, "Isso ele não veste.")
		return
	end
	-- Sai do lugar antes da troca: com tudo cheio, é nele que cabe o que o coelho devolve.
	local index = box:GetItemSlot(item)
	item = invitem:RemoveFromOwner(item.components.equippable.equipstack) or item
	if not Wear(bunny, player, item) then
		box:GiveItem(item, index)
	end
	Refresh(player)
end

local ACTIONS_FN = {
	DressOne = function(player, bunny)
		if DressFromBag(bunny, player) == 0 then
			Say(player, "Não tenho nada melhor para dar a ele.")
		end
	end,
	StripOne = function(player, bunny) Strip(bunny, player) end,
	DressAll = function(player)
		local count = ForArmy(player, DressFromBag)
		Say(player, count > 0 and ("Tropa equipada: " .. count .. (count == 1 and " item." or " itens.")) or "Não sobrou nada para distribuir.")
	end,
	StripAll = function(player)
		local count = ForArmy(player, Strip)
		Say(player, count > 0 and ("Recolhi " .. count .. (count == 1 and " item." or " itens.")) or "Ninguém está com nada.")
	end,
	CarryOne = function(player, bunny) require("wunny_carry").TakeOne(player, bunny) end,
	CarryAll = function(player)
		require("wunny_carry").TakeAll(player, function(bunny) return BUNNIES[bunny.prefab] ~= nil end)
	end,
}

local function Command(player, index)
	Refresh(player)
	local session = sessions[player]
	local fn = ACTIONS_FN[COMMANDS[index]]
	if session ~= nil and fn ~= nil then
		fn(player, session.bunny)
		Refresh(player)
	end
end

return {
	COMMANDS = COMMANDS,
	BUNNIES = BUNNIES,
	CanOutfit = CanOutfit,
	Wear = Wear,
	DressFromContainer = DressFromContainer,
	IsArmyPrefab = IsArmyPrefab,
	Toggle = Toggle,
	Close = Close,
	ClickSlot = ClickSlot,
	GetSlotIndex = GetSlotIndex,
	WearItem = WearItem,
	Command = Command,
	SetSender = function(fn) send = fn end,
}
