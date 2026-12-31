--[[
	BOLSA DA BARBA E SHIFT + CLIQUE (só no cliente). Com barba, a Wunny ganha a bolsa do Wilson: só aceita comida, fica
	sempre aberta e aparece solta na borda direita da tela. Sem outro baú aberto, o shift + clique do jogo mandava a
	comida para lá, e parecia que ela tinha sumido. Aqui ele deixa de escolher a bolsa como destino; arrastar para ela
	e tirar dela com shift + clique continuam valendo.
	Para desligar, use a opção "beard_bag" ou tire o modimport do modmain.
]]
if GLOBAL.TheNet:IsDedicated() or GetModConfigData("beard_bag", true) then -- true: a escolha de cada jogador
	return
end

local function IsBeardBag(ent)
	return ent:HasTag("beard_sack_1") or ent:HasTag("beard_sack_2") or ent:HasTag("beard_sack_3")
end

local InvSlot = GLOBAL.require("widgets/invslot")
local _TradeItem = InvSlot.TradeItem
InvSlot.TradeItem = function(self, ...)
	local owner = self.owner
	local inventory = owner ~= nil and owner.prefab == "wunny" and owner.replica.inventory or nil
	local source = self.container ~= nil and self.container.inst or nil
	if inventory == nil or (source ~= nil and IsBeardBag(source)) then -- tirando da bolsa: ela precisa estar na lista
		return _TradeItem(self, ...)
	end
	-- Só durante esta escolha, a lista de baús abertos sai sem a bolsa.
	local before = GLOBAL.rawget(inventory, "GetOpenContainers")
	local _GetOpenContainers = inventory.GetOpenContainers
	inventory.GetOpenContainers = function(...)
		local list = {}
		for ent, value in GLOBAL.pairs(_GetOpenContainers(...) or {}) do
			if not IsBeardBag(ent) then
				list[ent] = value
			end
		end
		return list
	end
	local ok, err = GLOBAL.pcall(_TradeItem, self, ...)
	inventory.GetOpenContainers = before
	if not ok then
		GLOBAL.error(err, 0)
	end
end
