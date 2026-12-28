--[[
	ITENS RECUSADOS: a Wunny escolhe itens que não entram mais sozinhos no inventário dela.

	- Colheita (à mão ou dos coelhos): o item recusado cai no chão.
	- Barra de espaço: pula o item recusado que está no chão.
	- Coelhos com ordem não recolhem o item.
	- De propósito continua valendo: clicar no item, tirar de baú, fabricar, cozinhar.

	A lista é de cada jogadora: fica em player._wunny_refused (prefab -> true) no servidor, é salva com
	ela e copiada para o cliente, que precisa dela para a barra de espaço e o painel.
	Teclas, RPCs e painel: wunny_comforts.lua. Para desligar, tire o modimport de lá do modmain.
]]

local MAX = 48 -- o que cabe no painel

local function IsRefused(player, prefab)
	return player ~= nil and player._wunny_refused ~= nil and player._wunny_refused[prefab] == true
end

local function GetList(player)
	local list = {}
	for prefab in pairs(player._wunny_refused or {}) do
		table.insert(list, prefab)
	end
	table.sort(list)
	return list
end

local function SetList(player, list)
	player._wunny_refused = {}
	for i, prefab in ipairs(list or {}) do
		if i <= MAX and type(prefab) == "string" then
			player._wunny_refused[prefab] = true
		end
	end
end

local function GetName(prefab)
	return STRINGS.NAMES[string.upper(prefab)] or prefab
end

-- Servidor. `prefab` vem do cliente: só aceita o que existe.
local function Toggle(player, prefab)
	if player.prefab ~= "wunny" or type(prefab) ~= "string" or Prefabs[prefab] == nil then
		return false
	end
	player._wunny_refused = player._wunny_refused or {}
	local line
	if player._wunny_refused[prefab] then
		player._wunny_refused[prefab] = nil
		line = "Volto a aceitar: %s."
	elseif #GetList(player) >= MAX then
		line = "A lista está cheia, não cabe: %s."
	else
		player._wunny_refused[prefab] = true
		line = "Não quero mais: %s."
	end
	player.components.talker:Say(string.format(line, GetName(prefab)))
	return true
end

-- Tudo o que for entregue a `player` durante fn() chegou sozinho, e a lista vale.
local function Automatic(player, fn, ...)
	if player == nil or player._wunny_refused == nil or next(player._wunny_refused) == nil then
		return fn(...)
	end
	local before = player._wunny_automatic
	player._wunny_automatic = true
	local results = { fn(...) }
	player._wunny_automatic = before
	return unpack(results, 1, table.maxn(results))
end

-- Servidor, por jogadora. Instalar por último: tem de decidir antes do coelho carregador.
local function InstallPlayer(inst)
	local inventory = inst.components.inventory
	local _GiveItem = inventory.GiveItem
	inventory.GiveItem = function(self, item, slot, src_pos, ...)
		if inst._wunny_automatic and item ~= nil and item:IsValid() and IsRefused(inst, item.prefab)
			and item.components.inventoryitem ~= nil and item.components.inventoryitem.owner == nil then
			local pos = src_pos or inst:GetPosition()
			item.Transform:SetPosition(pos.x, 0, pos.z)
			item.components.inventoryitem:OnDropped(true)
			return true -- resolvido: quem entregou não deve largar de novo
		end
		return _GiveItem(self, item, slot, src_pos, ...)
	end
end

-- Uma vez, no servidor: as colheitas passam a contar como automáticas.
local function InstallHarvests()
	for component, method in pairs({ pickable = "Pick", harvestable = "Harvest", crop = "Harvest" }) do
		local class = require("components/" .. component)
		local _fn = class[method]
		class[method] = function(self, picker, ...)
			return Automatic(picker, _fn, self, picker, ...)
		end
	end
end

-- Uma vez, nos dois lados: a barra de espaço não enxerga o item recusado.
local function InstallActionButton()
	local PlayerController = require("components/playercontroller")
	local _GetActionButtonAction = PlayerController.GetActionButtonAction
	PlayerController.GetActionButtonAction = function(self, ...)
		self.inst._wunny_actionbutton = true
		local action = _GetActionButtonAction(self, ...)
		self.inst._wunny_actionbutton = nil
		return action
	end

	local InventoryItem = require("components/inventoryitem_replica")
	local _CanBePickedUp = InventoryItem.CanBePickedUp
	InventoryItem.CanBePickedUp = function(self, doer, ...)
		if doer ~= nil and doer._wunny_actionbutton and IsRefused(doer, self.inst.prefab) then
			return false
		end
		return _CanBePickedUp(self, doer, ...)
	end
end

local function OnSave(player, data)
	local list = GetList(player)
	data.wunny_refused = #list > 0 and list or nil
end

local function OnLoad(player, data)
	if data ~= nil and data.wunny_refused ~= nil then
		SetList(player, data.wunny_refused)
	end
end

return {
	MAX = MAX,
	IsRefused = IsRefused,
	GetList = GetList,
	SetList = SetList,
	GetName = GetName,
	Toggle = Toggle,
	Automatic = Automatic,
	InstallPlayer = InstallPlayer,
	InstallHarvests = InstallHarvests,
	InstallActionButton = InstallActionButton,
	OnSave = OnSave,
	OnLoad = OnLoad,
}
