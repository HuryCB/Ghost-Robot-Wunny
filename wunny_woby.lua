--[[
	Formas do Woby (regras em scripts/wunny_wobyforms.lua): janela de 12 espaços e ligação com o jogo.
	Para desligar, use a opção "woby_forms" do mod ou tire o modimport deste arquivo do modmain.
]]

local Vector3 = GLOBAL.Vector3
local containers = GLOBAL.require("containers")
local WobyForms = GLOBAL.require("wunny_wobyforms")

local when = GetModConfigData("woby_forms")
WobyForms.SETTINGS.enabled = when ~= "off"
WobyForms.SETTINGS.fullmoon = when ~= "anytime"

table.insert(Assets, Asset("ANIM", "anim/ui_woby_3x4.zip"))

-- A bolsa de 9 do jogo com uma fileira a mais embaixo
local params = containers.params
if params.wobysmall ~= nil then
	local big = GLOBAL.deepcopy(params.wobysmall)
	local slots = big.widget.slotpos
	local step = slots[1].y - slots[4].y
	for i = 1, 3 do
		table.insert(slots, Vector3(slots[6 + i].x, slots[6 + i].y - step, 0))
	end
	big.widget.animbank = "ui_woby_3x4"
	big.widget.animbuild = "ui_woby_3x4"
	params.wunny_woby12 = big

	-- O cliente monta a bolsa pelo nome do prefab, igual para todo Woby: aqui ele olha a tag
	local _widgetsetup = containers.widgetsetup
	containers.widgetsetup = function(container, prefab, data, ...)
		if prefab == nil and data == nil and container.inst ~= nil and container.inst:HasTag("wunny_woby_shadow") then
			prefab = "wunny_woby12"
		end
		return _widgetsetup(container, prefab, data, ...)
	end
end

for _, name in ipairs({ "wobysmall", "wobybig" }) do
	AddPrefabPostInit(name, function(inst)
		WobyForms.InstallName(inst)
		if GLOBAL.TheWorld.ismastersim then
			WobyForms.Install(inst)
		end
	end)
end
AddPrefabPostInit("wunny", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		WobyForms.InstallPlayer(inst)
	end
end)
