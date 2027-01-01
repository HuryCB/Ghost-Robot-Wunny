--[[
	ALTAR DE SACRIFÍCIO: opções, receita, mensagens de rede e a janela na tela. Regras em scripts/wunny_sacrifice.lua.
	Para desligar, use a opção "sacrifice" (os níveis ficam guardados, sem efeito) ou tire o modimport do modmain, o OnSave e
	o OnLoad de prefabs/wunny.lua.
]]
local STRINGS = GLOBAL.STRINGS
local Ingredient = GLOBAL.Ingredient
local Sacrifice = GLOBAL.require("wunny_sacrifice")
local NAME = Sacrifice.ALTAR

Sacrifice.ENABLED = GetModConfigData("sacrifice") ~= false
Sacrifice.GROWTH = GetModConfigData("sacrifice_growth") or 10
Sacrifice.GAIN = GetModConfigData("sacrifice_gain") or 1

table.insert(PrefabFiles, NAME) -- mesmo desligado: o altar que já existe no mundo não some
STRINGS.NAMES.WUNNY_SACRIFICEALTAR = "Sacrifice Altar"
STRINGS.RECIPE_DESC.WUNNY_SACRIFICEALTAR = "Give up good gear to grow stronger, forever"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_SACRIFICEALTAR = "It looks hungry for expensive things."
STRINGS.ACTIONS.ACTIVATE.WUNNY_SACRIFICE = "Sacrificar"

AddPrefabPostInit("wunny", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		Sacrifice.Install(inst)
	end
end)

for name, fn in GLOBAL.pairs({ offer = Sacrifice.Offer, close = Sacrifice.Close }) do
	AddModRPCHandler(NAME, name, function(player, index)
		if player.prefab == "wunny" then
			fn(player, index)
		end
	end)
end

local function GetControls()
	local player = GLOBAL.ThePlayer
	return player ~= nil and player.HUD ~= nil and player.HUD.controls or nil
end

AddClientModRPCHandler(NAME, "state", function(state)
	local controls = GetControls()
	if controls ~= nil and controls.wunny_sacrificepanel ~= nil then
		controls.wunny_sacrificepanel:SetState(state ~= "" and GLOBAL.json.decode(state) or nil)
	end
end)
Sacrifice.SetSender(function(player, state)
	SendModRPCToClient(GetClientModRPC(NAME, "state"), player.userid, state)
end)

if not GLOBAL.TheNet:IsDedicated() then
	local function Close()
		SendModRPCToServer(GetModRPC(NAME, "close"))
	end

	AddClassPostConstruct("widgets/controls", function(self)
		if self.owner == nil or self.owner.prefab ~= "wunny" then
			return
		end
		local panel = self.bottom_root:AddChild(GLOBAL.require("widgets/wunny_sacrificepanel")(function(index)
			SendModRPCToServer(GetModRPC(NAME, "offer"), index)
		end, Close))
		self.wunny_sacrificepanel = panel

		-- Os painéis dividem o lugar: abrir um fecha os outros.
		local others = {}
		for _, name in GLOBAL.ipairs({ "wunny_orderspanel", "wunny_outfitpanel", "wunny_refusepanel" }) do
			local other = self[name]
			if other ~= nil then
				table.insert(others, other)
				local _Show = other.Show
				other.Show = function(...)
					if panel.shown then
						Close()
						panel:Hide()
					end
					return _Show(...)
				end
			end
		end
		panel.onopen = function()
			for _, other in GLOBAL.ipairs(others) do
				if other == self.wunny_outfitpanel and other.shown then
					SendModRPCToServer(GetModRPC(modname, "wunny_outfit_close"))
				end
				other:Hide()
			end
		end
	end)
end

if Sacrifice.ENABLED then
	AddRecipe2(NAME, { Ingredient("cutstone", 8), Ingredient("nightmarefuel", 8), Ingredient("redgem", 1), Ingredient("manrabbit_tail", 4) },
		GLOBAL.TECH.MAGIC_TWO, {
			builder_tag = "wunny",
			placer = NAME .. "_placer",
			min_spacing = 2,
			no_deconstruction = true,
			atlas = "images/wunny_bunnykit.xml",
			image = NAME .. ".tex",
		}, { "CHARACTER", "STRUCTURES", "MAGIC" })
end
