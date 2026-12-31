--[[
	CANHÃO DE COELHOS: qualquer jogador entra, escolhe um ponto até o alcance da máquina de neve e é disparado para lá, com os
	coelhos que o seguem. Passa por cima de água, muro e bicho; ao cair machuca só quem é hostil. Não gasta nada.
	Aqui: opção, receita, a ação de entrar e os pedidos do cliente. Números e voo em scripts/wunny_cannonrules.lua, a mira em
	scripts/wunny_cannonaim.lua. Para desligar, use a opção "cannon" ou tire o modimport do modmain.
]]
local STRINGS, Ingredient = GLOBAL.STRINGS, GLOBAL.Ingredient
local NAME = "wunny_cannon"
local Rules = GLOBAL.require("wunny_cannonrules")

table.insert(PrefabFiles, NAME) -- mesmo desligado: o que já existe no mundo não some
STRINGS.NAMES.WUNNY_CANNON = "Bunny Cannon"
STRINGS.RECIPE_DESC.WUNNY_CANNON = "Anyone can climb in and fly, bunnies included"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_CANNON = "What's the worst that could happen?"

local enter = AddAction("WUNNY_CANNONENTER", "Entrar no canhão", function(act)
	local cannon = act.target ~= nil and act.target.components.wunny_cannon or nil
	return cannon ~= nil and cannon:Enter(act.doer)
end)
enter.priority = 1
for _, sg in GLOBAL.ipairs({ "wilson", "wilson_client" }) do
	AddStategraphActionHandler(sg, GLOBAL.ActionHandler(enter, "doshortaction"))
end
AddComponentAction("SCENE", NAME, function(inst, doer, actions, right)
	if not right and inst:HasTag("wunny_cannon_ready") and doer:HasTag("player") then
		table.insert(actions, enter)
	end
end)
AddStategraphPostInit("wilson", Rules.PatchStategraph)

local function Get(inst)
	return GLOBAL.checkentity(inst) and inst.components.wunny_cannon or nil
end
AddModRPCHandler(NAME, "fire", function(player, inst, x, z)
	local num = function(v) return GLOBAL.type(v) == "number" and v == v and math.abs(v) < 1e5 end
	if Get(inst) ~= nil and num(x) and num(z) then
		Get(inst):Fire(player, x, z)
	end
end)
AddModRPCHandler(NAME, "leave", function(player, inst)
	if Get(inst) ~= nil then
		Get(inst):Leave(player)
	end
end)

if not GLOBAL.TheNet:IsDedicated() then
	local Aim = GLOBAL.require("wunny_cannonaim")
	local function WatchRider(inst)
		inst.OnRider = function(_, rider)
			local aim = Aim.Get()
			if rider ~= nil and rider == GLOBAL.ThePlayer and rider.HUD ~= nil then
				Aim.Start(inst, rider, function(x, z)
					SendModRPCToServer(GetModRPC(NAME, "fire"), inst, x, z)
				end, function()
					SendModRPCToServer(GetModRPC(NAME, "leave"), inst)
				end)
			elseif aim ~= nil and aim.cannon == inst then
				Aim.Stop()
			end
		end
	end
	AddPrefabPostInit(NAME, WatchRider)
	AddPrefabPostInit("wunny_robocannon", WatchRider)
end

if GetModConfigData("cannon") ~= false and GetModConfigData("automation_look") ~= "robot" then
	AddRecipe2(NAME, { Ingredient("boards", 16), Ingredient("goldnugget", 16), Ingredient("gunpowder", 4), Ingredient("rope", 8), Ingredient("manrabbit_tail", 4) },
		GLOBAL.TECH.SCIENCE_TWO, {
			builder_tag = "wunny", placer = NAME .. "_placer", min_spacing = 2, atlas = "images/wunny_bunnykit.xml", image = NAME .. ".tex",
		}, { "CHARACTER", "STRUCTURES" })
end
