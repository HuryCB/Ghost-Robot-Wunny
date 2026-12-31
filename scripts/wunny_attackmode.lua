--[[
	ATACAR LIGADO: com o botão "Atacar" aceso, a tropa procura briga em volta da Wunny até ser desligada.

	Quem vira alvo (GetEnemies), do mais para o menos importante:
	1. o que a Wunny está batendo (ou o alvo do momento em que ela apertou o botão), seja o que for;
	2. quem está atacando a Wunny, a tropa ou outro jogador;
	3. qualquer criatura hostil por perto. Chefe que ainda não entrou na briga fica em paz: passar perto dele com
	   o botão aceso não pode começar uma luta.

	Coragem (InstallBrain): o rugido de chefe (Abelha Rainha, a cada leva de guardas) fazia todos largarem o alvo e
	correrem por uns 5 s, e o ultra se afasta entre um golpe e outro. Com o botão aceso, nem um nem outro. Ferido
	continua fugindo e indo à enfermaria.

	Roda no relógio de wunny_orders.lua, uma vez por Wunny. Só o servidor chama.
]]

local RANGE = 25 -- em volta da Wunny
local FOCUS_TIME = 12 -- segundos em que o último alvo dela continua sendo o principal
local FOCUS_BONUS = 12 -- quanto o alvo dela "parece mais perto"
local BRAVE = { PanicScared = true, Dodge = true } -- nós do cérebro que o botão desliga

local CANT_TAGS = { "INLIMBO", "player", "companion", "wall", "structure", "notarget", "wunny_decoy" }

local function IsEnemy(player, ent)
	local health = ent.components.health
	return ent:IsValid() and ent.components.combat ~= nil and health ~= nil and not health:IsDead()
		and not ent:IsInLimbo() and not ent:HasAnyTag("player", "companion", "wall")
		and require("wunny_bunnyally").IS_BUNNY[ent.prefab] == nil
		and not player.components.combat:IsAlly(ent)
end

-- sticky: escolhido pelo botão; vale até morrer ou ficar longe.
local function SetFocus(player, ent, sticky)
	player._wunny_focus = ent
	player._wunny_focusend = not sticky and GetTime() + FOCUS_TIME or nil
end

local function GetFocus(player)
	local ent = player._wunny_focus
	if ent ~= nil and (not IsEnemy(player, ent) or not player:IsNear(ent, RANGE)
		or (player._wunny_focusend ~= nil and GetTime() > player._wunny_focusend)) then
		player._wunny_focus, player._wunny_focusend = nil, nil
		return nil
	end
	return ent
end

local function GetEnemies(player, army)
	local ours = {}
	for _, bunny in ipairs(army) do
		ours[bunny] = true
	end
	local focus = GetFocus(player)
	local enemies = { focus }
	local x, y, z = player.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, RANGE, { "_combat", "_health" }, CANT_TAGS)) do
		if ent ~= focus and IsEnemy(player, ent) then
			local target = ent.components.combat.target
			if (target ~= nil and (target.isplayer or ours[target])) or (ent:HasAnyTag("hostile", "monster") and not ent:HasTag("epic")) then
				table.insert(enemies, ent)
			end
		end
	end
	return enemies, focus
end

local function Update(player, army, wake)
	local enemies, focus = GetEnemies(player, army)
	require("wunny_defend").Assign(army, enemies, wake, function(ent) return ent == focus and FOCUS_BONUS or 0 end)
end

local function IsBrave(bunny)
	local Orders = require("wunny_orders")
	local leader, order = Orders.GetWunny(bunny), bunny._wunny_order
	return leader ~= nil and Orders.GetPrefs(leader).attack and not (order ~= nil and order.type == "follow")
end

local function InstallBrain(inst, root)
	for _, node in ipairs(root.children) do
		local condition = node.children ~= nil and node.children[1] or nil
		if condition ~= nil and condition.fn ~= nil and BRAVE[condition.name] then
			local _fn = condition.fn
			condition.fn = function(...)
				return not IsBrave(inst) and _fn(...)
			end
		end
	end
end

local function InstallLeader(player)
	player:ListenForEvent("onattackother", function(_, data)
		local target = data ~= nil and data.target or nil
		if target ~= nil and IsEnemy(player, target) then
			SetFocus(player, target)
		end
	end)
end

return {
	Update = Update,
	GetEnemies = GetEnemies,
	GetFocus = GetFocus,
	SetFocus = SetFocus,
	InstallBrain = InstallBrain,
	InstallLeader = InstallLeader,
}
