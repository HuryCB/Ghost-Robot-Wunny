--[[
	SANTUÁRIO DOS GÊMEOS: duplica um item em troca de sanidade, vida e um pouco de ouro, pagos por todos, aos poucos.
	Aqui: opções, receita, janela e a mensagem do botão. Preços em scripts/wunny_dupe.lua, oferenda em
	scripts/components/wunny_twinshrine.lua, prefab em scripts/prefabs/wunny_twinshrine.lua, arte em tools/gen_twinshrine_art.py.
	Para desligar, use a opção "dupe_cost" ou tire o modimport do modmain.
]]
local STRINGS = GLOBAL.STRINGS
local Vector3 = GLOBAL.Vector3
local Ingredient = GLOBAL.Ingredient
local Dupe = GLOBAL.require("wunny_dupe")
local NAME = "wunny_twinshrine"

local cost, rest = GetModConfigData("dupe_cost"), GetModConfigData("dupe_rest")
local enabled = cost ~= 0 and cost ~= false
Dupe.COST = enabled and GLOBAL.tonumber(cost) or 1
Dupe.REST = GLOBAL.tonumber(rest) or 1

table.insert(PrefabFiles, NAME) -- mesmo desligado: o que já existe no mundo não some
STRINGS.NAMES.WUNNY_TWINSHRINE = "Twin Shrine"
STRINGS.RECIPE_DESC.WUNNY_TWINSHRINE = "Doubles an item for sanity, health and a bit of gold. Everyone can chip in"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_TWINSHRINE = "Two bunnies, one wish. It takes a bit of whoever asks."

local params = GLOBAL.require("containers").params
params[NAME] = {
	widget = {
		slotpos = { Vector3(0, 78, 0) },
		animbank = "ui_chest_3x3", animbuild = "ui_chest_3x3",
		pos = Vector3(0, 200, 0),
		side_align_tip = 160,
		buttoninfo = {
			text = "Oferecer",
			position = Vector3(0, -145, 0),
			fn = function(inst, doer)
				if doer.components.inventory ~= nil then -- quem hospeda
					inst.components.wunny_twinshrine:Offer(doer)
				else
					SendModRPCToServer(GetModRPC(NAME, "offer"), inst)
				end
			end,
		},
	},
	acceptsstacks = false,
	usespecificslotsforitems = true, -- "guardar em todos os baús" (Hury Mods) não o confunde com um baú
	type = "chest",
	itemtestfn = function() return true end,
}

AddModRPCHandler(NAME, "offer", function(player, inst)
	if GLOBAL.checkentity(inst) and inst.prefab == NAME and inst.components.wunny_twinshrine ~= nil then
		inst.components.wunny_twinshrine:Offer(player)
	end
end)

AddClassPostConstruct("widgets/containerwidget", function(self)
	local _Open, _Close = self.Open, self.Close
	self.Open = function(widget, container, ...)
		_Open(widget, container, ...)
		if container.prefab == NAME and container._wunny_twin ~= nil then
			widget._wunny_twininfo = widget:AddChild(GLOBAL.require("widgets/wunny_twininfo")(container))
			widget._wunny_twininfo:SetPosition(0, 5)
		end
	end
	self.Close = function(widget, ...)
		if widget._wunny_twininfo ~= nil then
			widget._wunny_twininfo:Kill()
			widget._wunny_twininfo = nil
		end
		return _Close(widget, ...)
	end
end)

if enabled then
	AddRecipe2(NAME, { Ingredient("cutstone", 4), Ingredient("goldnugget", 8), Ingredient("purplegem", 1), Ingredient("manrabbit_tail", 2) },
		GLOBAL.TECH.MAGIC_TWO, {
			builder_tag = "wunny",
			placer = NAME .. "_placer",
			min_spacing = 2,
			no_deconstruction = true,
			atlas = "images/wunny_bunnykit.xml",
			image = NAME .. ".tex",
		}, { "CHARACTER", "STRUCTURES", "MAGIC" })
end
