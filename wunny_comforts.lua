--[[
	Teclas, RPCs e painel dos itens recusados (scripts/wunny_refuse.lua) e do abraço
	(scripts/wunny_hug.lua). Para desligar os dois, tire o modimport deste arquivo do modmain.
]]

local require = GLOBAL.require
local TheInput = GLOBAL.TheInput
local Refuse = require("wunny_refuse")
local Hug = require("wunny_hug")

--------------------------------------------------------------------------------
-- Teclas: se duas escolhas baterem, a de baixo na lista fica com a primeira livre.
--------------------------------------------------------------------------------
local taken = { V = true, R = true, B = true, H = true }
local function PickKey(name, default)
	local key = GetModConfigData(name, true) or default
	if taken[key] then
		for _, other in ipairs({ "N", "Z", "J", "K", "G" }) do
			if not taken[other] then
				key = other
				break
			end
		end
	end
	taken[key] = true
	return key
end
PickKey("orders_key", "G")
local REFUSE_KEY = PickKey("refuse_key", "N")
local HUG_KEY = PickKey("hug_key", "Z")

GLOBAL.TUNING.WUNNY_KEYS = { refuse = REFUSE_KEY, hug = HUG_KEY } -- para a barra e a ajuda

--------------------------------------------------------------------------------
-- Itens recusados
--------------------------------------------------------------------------------
local function SendList(player)
	SendModRPCToClient(GetClientModRPC(modname, "wunny_refuse_list"), player.userid, GLOBAL.json.encode(Refuse.GetList(player)))
end

AddModRPCHandler(modname, "wunny_refuse_toggle", function(player, prefab)
	if Refuse.Toggle(player, prefab) then
		SendList(player)
	end
end)
AddModRPCHandler(modname, "wunny_refuse_sync", function(player)
	if player.prefab == "wunny" then
		SendList(player)
	end
end)
AddClientModRPCHandler(modname, "wunny_refuse_list", function(data)
	local player = GLOBAL.ThePlayer
	if player == nil then
		return
	end
	local list = GLOBAL.json.decode(data)
	Refuse.SetList(player, list)
	local panel = player.HUD ~= nil and player.HUD.controls ~= nil and player.HUD.controls.wunny_refusepanel or nil
	if panel ~= nil then
		panel:SetList(list)
	end
end)

Refuse.InstallActionButton()
if GLOBAL.TheNet:GetIsServer() then
	Refuse.InstallHarvests()
end
AddPrefabPostInit("wunny", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		Refuse.InstallPlayer(inst)
	end
end)

-- O item debaixo do mouse: numa casa do inventário ou de um baú, ou no chão.
local function GetPointedItem()
	local ent = TheInput:GetHUDEntityUnderMouse()
	local widget = ent ~= nil and ent.widget or nil
	while widget ~= nil do
		local tile = widget.tile or widget
		if type(tile) == "table" and type(tile.item) == "table" and tile.item.prefab ~= nil then
			return tile.item
		end
		widget = widget.parent
	end
	ent = TheInput:GetWorldEntityUnderMouse()
	return ent ~= nil and ent.replica ~= nil and ent.replica.inventoryitem ~= nil and ent or nil
end

--------------------------------------------------------------------------------
-- Abraço
--------------------------------------------------------------------------------
local action = AddAction("WUNNY_HUG", "Abraçar", Hug.Finish)
action.distance = 1.6
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(action, "wunny_hug"))
AddStategraphState("wilson", Hug.MakeState())

AddModRPCHandler(modname, "wunny_hug", function(player, rx, rz)
	Hug.TryHug(player, rx, rz)
end)

--------------------------------------------------------------------------------
-- Teclado e HUD
--------------------------------------------------------------------------------
local function GetControls()
	local player = GLOBAL.ThePlayer
	if player == nil or player.prefab ~= "wunny" or player.HUD == nil or player.HUD:HasInputFocus() then
		return nil
	end
	return player.HUD.controls
end

local function Flash(controls, key)
	if controls.wunny_hotkeybar ~= nil then
		controls.wunny_hotkeybar:Flash(key)
	end
end

TheInput:AddKeyDownHandler(GLOBAL["KEY_" .. REFUSE_KEY], function()
	local controls = GetControls()
	if controls == nil then
		return
	end
	Flash(controls, REFUSE_KEY)
	local item = GetPointedItem()
	local panel = controls.wunny_refusepanel
	if item ~= nil then
		SendModRPCToServer(GetModRPC(modname, "wunny_refuse_toggle"), item.prefab)
	elseif panel ~= nil then
		if panel.shown then
			panel:Hide()
		else
			-- Mesmo lugar dos painéis de ordens e de equipamento.
			if controls.wunny_orderspanel ~= nil then
				controls.wunny_orderspanel:Hide()
			end
			if controls.wunny_outfitpanel ~= nil and controls.wunny_outfitpanel.shown then
				SendModRPCToServer(GetModRPC(modname, "wunny_outfit_close"))
			end
			panel:Show()
		end
	end
end)

TheInput:AddKeyDownHandler(GLOBAL["KEY_" .. HUG_KEY], function()
	local controls = GetControls()
	if controls ~= nil then
		Flash(controls, HUG_KEY)
		local right = GLOBAL.TheCamera:GetRightVec()
		SendModRPCToServer(GetModRPC(modname, "wunny_hug"), right.x, right.z)
	end
end)

AddClassPostConstruct("widgets/controls", function(self)
	if self.owner == nil or self.owner.prefab ~= "wunny" then
		return
	end
	local RefusePanel = require("widgets/wunny_refusepanel")
	local panel = self.bottom_root:AddChild(RefusePanel(REFUSE_KEY, function(prefab)
		SendModRPCToServer(GetModRPC(modname, "wunny_refuse_toggle"), prefab)
	end))
	self.wunny_refusepanel = panel

	-- Os três painéis dividem o lugar: abrir um dos outros fecha este.
	for _, name in ipairs({ "wunny_orderspanel", "wunny_outfitpanel" }) do
		local other = self[name]
		if other ~= nil then
			local _Show = other.Show
			other.Show = function(...)
				panel:Hide()
				return _Show(...)
			end
		end
	end

	self.owner:DoTaskInTime(1, function()
		SendModRPCToServer(GetModRPC(modname, "wunny_refuse_sync"))
	end)
end)
