--[[
	TOCA-DEPÓSITO: liga os baús por perto e mostra tudo numa janela só. Os itens continuam nos baús de verdade.
	Custa caro para construir, um pagamento único por baú ligado e melhorias para ligar mais. Nada é cobrado depois.
	Aqui: opções, receita, janela e mensagens. Regras em scripts/components/wunny_depot.lua, números em
	scripts/wunny_depotrules.lua, janela em scripts/widgets/wunny_depotpanel.lua, arte em tools/gen_depot_art.py.
	Para desligar, use a opção "depot" ou tire o modimport do modmain.
]]
local STRINGS = GLOBAL.STRINGS
local Vector3 = GLOBAL.Vector3
local Ingredient = GLOBAL.Ingredient
local Depot = GLOBAL.require("wunny_depotrules")
local View = GLOBAL.require("wunny_depotview")
local NAME = "wunny_depot"

local option = GetModConfigData("depot")
if option == "cheap" then
	Depot.LINK = {}
	View.LINK = Depot.LINK
end

table.insert(PrefabFiles, NAME) -- mesmo desligada: a que já existe no mundo não some
STRINGS.NAMES.WUNNY_DEPOT = "Storage Burrow"
STRINGS.RECIPE_DESC.WUNNY_DEPOT = "Links nearby chests and shows everything in one window"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_DEPOT = "It knows where everything is. I sure don't."

GLOBAL.require("containers").params[NAME] = {
	widget = {
		slotpos = { Vector3(-250, -146, 0) },
		slotscale = .8,
		bgatlas = "images/global.xml", bgimage = "square.tex", -- o fundo é o da janela
		pos = Vector3(-80, 110, 0), -- entre o painel de objetivos e o minimapa do Hury Mods
		side_align_tip = 0,
	},
	usespecificslotsforitems = true, -- para o "guardar em todos os baús" (Hury Mods) não a confundir com um baú
	type = "chest",
	itemtestfn = function() return true end,
}

AddClientModRPCHandler(NAME, "sync", View.Receive)
AddModRPCHandler(NAME, "ask", function(player, inst, action, a, b)
	if GLOBAL.checkentity(inst) and inst.prefab == NAME and inst.components.wunny_depot ~= nil and GLOBAL.type(action) == "string" then
		inst.components.wunny_depot:Do(player, action, a, b)
	end
end)
Depot.Send = function(player, text)
	if player == GLOBAL.ThePlayer then
		View.Receive(text) -- quem hospeda
	else
		SendModRPCToClient(GetClientModRPC(NAME, "sync"), player.userid, text)
	end
end

AddClassPostConstruct("widgets/containerwidget", function(self)
	local _Open, _Close = self.Open, self.Close
	self.Open = function(widget, container, doer, ...)
		_Open(widget, container, doer, ...)
		if container.prefab == NAME then
			widget.bgimage:Hide()
			local panel = GLOBAL.require("widgets/wunny_depotpanel")(container, function(action, a, b)
				if GLOBAL.TheWorld.ismastersim then
					container.components.wunny_depot:Do(doer, action, a, b)
				else
					SendModRPCToServer(GetModRPC(NAME, "ask"), container, action, a, b)
				end
			end)
			widget._wunny_depotpanel = widget:AddChild(panel)
			panel:MoveToBack()
		end
	end
	self.Close = function(widget, ...)
		if widget._wunny_depotpanel ~= nil then
			widget._wunny_depotpanel:Close()
			widget._wunny_depotpanel = nil
		end
		return _Close(widget, ...)
	end
end)

if option ~= "off" then
	AddRecipe2(NAME, { Ingredient("boards", 20), Ingredient("rope", 12), Ingredient("goldnugget", 40), Ingredient("gears", 4), Ingredient("manrabbit_tail", 12) },
		GLOBAL.TECH.SCIENCE_TWO, {
			builder_tag = "wunny",
			placer = NAME .. "_placer",
			min_spacing = 2,
			no_deconstruction = true,
			atlas = "images/wunny_bunnykit.xml",
			image = NAME .. ".tex",
		}, { "CHARACTER", "CONTAINERS", "STRUCTURES" })
end
