--[[
	SHIFT + CLIQUE VESTE O COELHO: com o painel de equipar aberto, o item de vestir vai para o coelho do painel, e o
	que ele usava volta para a Wunny. O resto (comida, material) segue o caminho normal do jogo.
	Aqui só se escolhe o destino, no cliente; quem confere e veste é WearItem, em scripts/wunny_outfit.lua.
	Para desligar, use a opção "outfit_click" ou tire o modimport do modmain (depois do painel e da bolsa da barba).
]]
local modname = env.modname
local Outfit = GLOBAL.require("wunny_outfit")

AddModRPCHandler(modname, "wunny_outfit_wear", function(player, item)
	if player.prefab == "wunny" then
		Outfit.WearItem(player, item)
	end
end)

if GLOBAL.TheNet:IsDedicated() or not GetModConfigData("outfit_click", true) then
	return
end

-- O painel aberto recebe este item?
local function GoesToPanel(owner, item)
	local controls = owner.HUD ~= nil and owner.HUD.controls or nil
	local panel = controls ~= nil and controls.wunny_outfitpanel or nil
	local equippable = item ~= nil and item.replica.equippable or nil
	return panel ~= nil and panel.shown and equippable ~= nil and not item:HasTag("heavy")
		and panel:Accepts(Outfit.GetSlotIndex(equippable:EquipSlot()))
end

local InvSlot = GLOBAL.require("widgets/invslot")
local _TradeItem = InvSlot.TradeItem
InvSlot.TradeItem = function(self, ...)
	local owner, container = self.owner, self.container
	if owner ~= nil and owner.prefab == "wunny" and container ~= nil
		and not (container.IsReadOnlyContainer ~= nil and container:IsReadOnlyContainer()) then
		local item = container:GetItemInSlot(self.num)
		if GoesToPanel(owner, item) then
			SendModRPCToServer(GetModRPC(modname, "wunny_outfit_wear"), item)
			GLOBAL.TheFocalPoint.SoundEmitter:PlaySound("dontstarve/HUD/click_object")
			return
		end
	end
	return _TradeItem(self, ...)
end
