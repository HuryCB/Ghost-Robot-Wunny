--[[
	ME DEFENDER: os coelhos atacam quem escolheu a Wunny (ou um deles) como alvo, antes do primeiro golpe.

	Sem isto cada tipo só caça o que está na lista dele, e o anão, o das sombras e o ultra não
	caçam monstros: ficavam olhando os cães chegarem até alguém apanhar.

	Roda uma vez por Wunny (não por coelho), a partir do relógio de wunny_orders.lua. A opção
	"Me defender" do painel liga e desliga; "Lutar: não" vale mais que ela. Só o servidor chama.
	Com "Atacar" aceso quem escolhe os alvos é wunny_attackmode.lua, que também usa o Assign daqui.
]]

local RANGE = 25 -- em volta da Wunny
local REACH = 30 -- do coelho até o inimigo; quem espera num lugar não sai correndo pelo mapa
local CROWD = 3 -- cada colega já no alvo conta como esta distância, para dividir a tropa

local CANT_TAGS = { "INLIMBO", "player", "companion", "wall", "structure", "notarget" }

local function GetThreats(player, army)
	local ours = { [player] = true }
	for _, bunny in ipairs(army) do
		ours[bunny] = true
	end
	local IS_BUNNY = require("wunny_bunnyally").IS_BUNNY -- treino e brigas entre eles não contam
	local x, y, z = player.Transform:GetWorldPosition()
	local threats = {}
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, RANGE, { "_combat", "_health" }, CANT_TAGS)) do
		if ent.components.combat ~= nil and ours[ent.components.combat.target] and IS_BUNNY[ent.prefab] == nil
			and ent.components.health ~= nil and not ent.components.health:IsDead()
			and not player.components.leader:IsFollower(ent) then
			table.insert(threats, ent)
		end
	end
	return threats
end

local function IsFree(bunny)
	local order, health = bunny._wunny_order, bunny.components.health
	return not bunny.components.combat:HasTarget()
		and not bunny._wunny_burrowed
		and not (order ~= nil and order.type == "follow") -- "parar e seguir" larga até a briga
		and not health.takingfiredamage
		and health:GetPercent() >= TUNING.BUNNYMAN_PANIC_THRESH -- ferido foge; mandá-lo só o faria ir e voltar
end

-- Divide os inimigos entre os coelhos livres. army: a tropa já sem o carregador; wake: acorda um coelho;
-- bonusfn(inimigo): quanto ele "parece mais perto" (nil: nada).
local function Assign(army, threats, wake, bonusfn)
	if #threats == 0 then
		return
	end
	local crowd = {}
	for _, bunny in ipairs(army) do
		local target = bunny.components.combat.target
		if target ~= nil then
			crowd[target] = (crowd[target] or 0) + 1
		end
	end
	for _, bunny in ipairs(army) do
		if IsFree(bunny) then
			local best, bestscore
			for _, ent in ipairs(threats) do
				local dist = math.sqrt(bunny:GetDistanceSqToInst(ent))
				local score = dist + CROWD * (crowd[ent] or 0) - (bonusfn ~= nil and bonusfn(ent) or 0)
				if dist <= REACH and (bestscore == nil or score < bestscore) and bunny.components.combat:CanTarget(ent) then
					best, bestscore = ent, score
				end
			end
			if best ~= nil then
				wake(bunny)
				bunny.components.combat:SetTarget(best)
				if bunny.components.combat.target == best then
					crowd[best] = (crowd[best] or 0) + 1
				end
			end
		end
	end
end

local function Update(player, army, wake)
	Assign(army, GetThreats(player, army), wake)
end

return { Update = Update, Assign = Assign, GetThreats = GetThreats }
