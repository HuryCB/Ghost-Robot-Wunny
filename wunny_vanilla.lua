--[[
	O que mudamos em coisas do próprio jogo. Só por cima (AddPrefabPostInit): um arquivo nosso com o mesmo nome em
	scripts/prefabs esconde o do jogo para todo mundo, e fica velho a cada atualização dele.
]]
local GLOBAL = GLOBAL

-- Asa de borboleta conta como guloseima, que a Wunny come.
AddPrefabPostInit("butterflywings", function(inst)
	if inst.components.edible ~= nil then
		inst.components.edible.foodtype = GLOBAL.FOODTYPE.GOODIES
	end
end)

-- O bunnyman das casas comuns também pode ir no colo (wunny_carry.lua diz quando) e não dispara armadilhas.
AddPrefabPostInit("bunnyman", function(inst)
	inst:AddTag("notraptrigger")
	if GLOBAL.TheWorld.ismastersim and inst.components.inventoryitem == nil then
		GLOBAL.require("wunny_globalfunctions").PickUpRabbit(inst)
	end
end)
