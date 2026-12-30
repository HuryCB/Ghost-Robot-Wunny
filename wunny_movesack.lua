--[[
	SACO DE MUDANÇA: leva uma construção nas costas, com tudo o que há dentro, e monta em outro lugar.
	O custo é o saco: cada mudança gasta 1 uso, seja um baú ou uma máquina cara, e no fim ele rasga. Quem carrega
	anda devagar e sem mochila. Aqui: opção, receita, ações e o botão de montar. O que pode ir e as regras ficam em
	scripts/wunny_moverules.lua, embalar e montar em scripts/components/wunny_movesack.lua, arte em
	tools/gen_movesack_art.py. Para desligar, use a opção "move_sack" ou tire o modimport do modmain.
]]
local STRINGS = GLOBAL.STRINGS
local Ingredient = GLOBAL.Ingredient
local Rules = GLOBAL.require("wunny_moverules")
local Placement = GLOBAL.require("wunny_placement")
local NAME, FULL = "wunny_movesack", "wunny_movesack_full"

local option = GetModConfigData("move_sack")
if option == "strong" then
	Rules.USES = 10
end

table.insert(PrefabFiles, NAME) -- mesmo desligado: a construção que está num saco não pode sumir
STRINGS.NAMES.WUNNY_MOVESACK = "Moving Sack"
STRINGS.NAMES.WUNNY_MOVESACK_FULL = "Moving Sack"
STRINGS.RECIPE_DESC.WUNNY_MOVESACK = "Carry a structure on your back, contents and all"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_MOVESACK = "Bigger on the inside, I hope."
STRINGS.CHARACTERS.GENERIC.DESCRIBE.WUNNY_MOVESACK_FULL = "My back hurts just looking at it."

local pack = AddAction("WUNNY_MOVEPACK", "Embalar", function(act)
	local sack = act.invobject ~= nil and act.invobject.components.wunny_movesack or nil
	return sack ~= nil and act.target ~= nil and act.target:IsValid() and (sack:Pack(act.doer, act.target) or true)
end)
pack.priority = 3

local function GetWorn(player)
	local inventory = player.components.inventory or player.replica.inventory
	local item = inventory ~= nil and inventory:GetEquippedItem(GLOBAL.EQUIPSLOTS.BODY) or nil
	return item ~= nil and item.prefab == FULL and item or nil
end

local place = AddAction("WUNNY_MOVEPLACE", "Montar aqui", function(act)
	local inst = act.target or GetWorn(act.doer)
	if inst == nil or inst.components.wunny_movesack == nil then
		return false
	end
	local pt = act.target ~= nil and inst:GetPosition() or act:GetActionPoint()
	if pt ~= nil then
		inst.components.wunny_movesack:Place(act.doer, pt, act.rotation)
	end
	return true
end)
place.distance = 2
place.encumbered_valid = true

for _, action in GLOBAL.ipairs({ pack, place }) do
	for _, sg in GLOBAL.ipairs({ "wilson", "wilson_client" }) do
		AddStategraphActionHandler(sg, GLOBAL.ActionHandler(action, "dolongaction"))
	end
end
AddComponentAction("USEITEM", NAME, function(inst, doer, target, actions)
	if inst.prefab == NAME and Rules.CanTry(target) then
		GLOBAL.table.insert(actions, pack)
	end
end)
AddComponentAction("SCENE", NAME, function(inst, doer, actions, right) -- no chão: monta ali mesmo (também no controle)
	if inst.prefab == FULL and not right then
		GLOBAL.table.insert(actions, place)
	end
end)

-- Pedido do cliente: nada aqui é confiável. As regras são conferidas de novo quando a pessoa chega ao lugar.
AddModRPCHandler(modname, "wunny_move_place", function(player, x, z, rot)
	local num = function(v) return GLOBAL.type(v) == "number" and v == v and math.abs(v) < 1e5 end
	if not (num(x) and num(z) and num(rot)) or player:HasTag("playerghost") or player.components.locomotor == nil
		or GetWorn(player) == nil or player:GetDistanceSqToPoint(x, 0, z) > Rules.MAX_DISTANCE * Rules.MAX_DISTANCE then
		return
	end
	player.components.locomotor:PushAction(GLOBAL.BufferedAction(player, nil, place, nil, GLOBAL.Vector3(x, 0, z), nil, nil, nil, rot), true)
end)

AddClassPostConstruct("widgets/controls", function(self)
	self.inst:DoTaskInTime(0, function()
		local owner = self.owner
		if owner == nil or owner.HUD == nil or owner.HUD.wunny_movebutton ~= nil then
			return
		end
		owner.HUD.wunny_movebutton = owner.HUD:AddChild(GLOBAL.require("widgets/wunny_movebutton")(owner, function(sack)
			local recipe = sack ~= nil and sack:IsValid() and Rules.GetRecipe(sack.movesack_what:value()) or nil
			if recipe == nil then
				return
			end
			local skin = sack.movesack_skin:value()
			Placement.Start(owner, recipe, skin ~= "" and skin or nil, function(pt, rot)
				return Rules.CanPlaceAt(recipe, pt, rot, owner)
			end, function(pt, rot)
				SendModRPCToServer(GetModRPC(modname, "wunny_move_place"), pt.x, pt.z, rot)
			end)
		end))
		owner.HUD.wunny_movebutton:MoveToBack()
	end)
end)

if option ~= "off" then
	-- A Wunny paga um quarto: 3 cordas, 4 sedas e 2 tufos.
	AddRecipe2(NAME, { Ingredient("rope", 12), Ingredient("silk", 16), Ingredient("manrabbit_tail", 8) },
		GLOBAL.TECH.SCIENCE_TWO, {
			builder_tag = "wunny",
			no_deconstruction = true,
			atlas = "images/wunny_bunnykit.xml",
			image = NAME .. ".tex",
		}, { "CHARACTER", "TOOLS", "CONTAINERS" })
end
