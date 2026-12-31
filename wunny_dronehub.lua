--[[
	ESTAÇÃO DE ROBÔS: robozinhos que pegam o que está no chão por perto e guardam nos baús, completando primeiro as pilhas
	que já existem. Não gastam nada. Não pegam o que se equipa (armas, armaduras, chapéus, mochilas), iscas, armadilhas
	nem os itens da lista: ponha uma amostra de cada item a ignorar dentro da estação. O botão pausa e liga.
	Aqui: opção, receitas, janela e o botão. Números e regras em scripts/wunny_dronerules.lua, voo em
	scripts/components/wunny_dronehub.lua, arte em tools/gen_automation_art.py. Para desligar, use a opção "drones" ou
	tire o modimport do modmain.
]]
local STRINGS, Vector3, Ingredient, TECH = GLOBAL.STRINGS, GLOBAL.Vector3, GLOBAL.Ingredient, GLOBAL.TECH
local Rules = GLOBAL.require("wunny_dronerules")
local NAME, ROYAL = "wunny_dronehub", "wunny_royaldronehub"

local option = GetModConfigData("drones")
Rules.TAKE_GEAR = option == "gear"

table.insert(PrefabFiles, NAME) -- mesmo desligada: a que já existe no mundo não some
STRINGS.NAMES.WUNNY_DRONEHUB = "Drone Burrow"
STRINGS.NAMES.WUNNY_ROYALDRONEHUB = "Royal Drone Burrow"
STRINGS.NAMES.WUNNY_DRONE = "Bunny Drone"
STRINGS.NAMES.WUNNY_ROYALDRONE = "Royal Bunny Drone"
STRINGS.RECIPE_DESC.WUNNY_DRONEHUB = "2 drones put away what lies on the ground. Place samples inside of what they should ignore"
STRINGS.RECIPE_DESC.WUNNY_ROYALDRONEHUB = "4 faster drones and a wider area"
for _, name in GLOBAL.ipairs({ "WUNNY_DRONEHUB", "WUNNY_ROYALDRONEHUB" }) do
	STRINGS.CHARACTERS.GENERIC.DESCRIBE[name] = { GENERIC = "They clean up after me. Finally, someone does.", OFF = "They're taking a break." }
end

local function Toggle(inst)
	inst.components.wunny_dronehub:SetOn(not inst.components.wunny_dronehub.on)
end
AddModRPCHandler(NAME, "toggle", function(player, inst)
	if GLOBAL.checkentity(inst) and inst.components.wunny_dronehub ~= nil and inst.components.container:IsOpenedBy(player) then
		Toggle(inst)
	end
end)

local slots = {}
for y = 1, -1, -1 do
	for x = -1, 1 do
		table.insert(slots, Vector3(80 * x, 80 * y + 10, 0))
	end
end
for name in GLOBAL.pairs(Rules.VERSIONS) do
	GLOBAL.require("containers").params[name] = {
		widget = {
			slotpos = slots,
			animbank = "ui_chest_3x3",
			animbuild = "ui_chest_3x3",
			pos = Vector3(0, 200, 0),
			side_align_tip = 160,
			buttoninfo = {
				text = "Pausar",
				position = Vector3(0, -150, 0),
				fn = function(inst)
					if GLOBAL.TheWorld.ismastersim then
						Toggle(inst)
					else
						SendModRPCToServer(GetModRPC(NAME, "toggle"), inst)
					end
				end,
			},
		},
		acceptsstacks = false, -- uma amostra de cada
		usespecificslotsforitems = true, -- para o "guardar em todos os baús" (Hury Mods) não a confundir com um baú
		type = "chest",
		itemtestfn = function(container, item)
			return not item:HasTag("irreplaceable") and not item:HasTag("_container")
		end,
	}
end

-- A janela diz para que serve e se está ligada
AddClassPostConstruct("widgets/containerwidget", function(self)
	local _Open = self.Open
	self.Open = function(widget, container, doer, ...)
		_Open(widget, container, doer, ...)
		if Rules.VERSIONS[container.prefab] ~= nil and container._wunny_on ~= nil then
			local Text = GLOBAL.require("widgets/text")
			local text = widget:AddChild(Text(GLOBAL.CHATFONT, 26, ""))
			text:SetPosition(0, 146)
			local function Refresh()
				local on = container._wunny_on:value()
				text:SetString(on and "Não pegar estes itens" or "Pausada")
				if widget.button ~= nil then
					widget.button:SetText(on and "Pausar" or "Ligar")
				end
			end
			Refresh()
			local task = text.inst:DoPeriodicTask(.2, Refresh)
			widget._wunny_dronetext = text
			widget.inst:ListenForEvent("onremove", function() task:Cancel() end)
		end
	end
	local _Close = self.Close
	self.Close = function(widget, ...)
		if widget._wunny_dronetext ~= nil then
			widget._wunny_dronetext:Kill()
			widget._wunny_dronetext = nil
		end
		return _Close(widget, ...)
	end
end)

if option ~= "off" and GetModConfigData("automation_look") ~= "robot" then
	local function Add(name, ingredients, tech)
		AddRecipe2(name, ingredients, tech, {
			builder_tag = "wunny", placer = name .. "_placer", min_spacing = 2, atlas = "images/wunny_bunnykit.xml", image = name .. ".tex",
		}, { "CHARACTER", "CONTAINERS", "STRUCTURES" })
	end
	Add(NAME, { Ingredient("transistor", 8), Ingredient("gears", 4), Ingredient("boards", 8), Ingredient("goldnugget", 12) }, TECH.SCIENCE_TWO)
	Add(ROYAL, { Ingredient("transistor", 16), Ingredient("gears", 12), Ingredient("goldnugget", 40), Ingredient("purplegem", 4), Ingredient("moonrocknugget", 16) }, TECH.MAGIC_THREE)
end
