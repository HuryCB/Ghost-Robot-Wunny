--[[
	COELHO NO COLO: pôr um coelho no inventário, só pelos botões do painel de equipar.

	No chão o coelho fica sempre com canbepickedup = false, então nem a barra de espaço nem o
	clique o pegam por acidente. Aqui o servidor entrega o coelho direto ao inventário.
	Na opção "carry_bunnies" do mod dá para voltar ao jeito antigo (usar o chapéu de palha).
]]

local CARRY = { hat = false, reach = 8 }

local function Say(player, text)
	player.components.talker:Say(text)
end

local function HasRoom(player)
	local inventory = player.components.inventory
	local overflow = inventory:GetOverflowContainer()
	return not inventory:IsFull() or (overflow ~= nil and not overflow:IsFull())
end

-- Por que este coelho não pode ir para o colo agora, ou nil.
local function GetProblem(player, bunny)
	local item = bunny.components.inventoryitem
	if item == nil then
		return "Esse é grande demais para o meu colo."
	elseif item.owner ~= nil or bunny:IsInLimbo() or bunny._wunny_burrowed or bunny.components.health:IsDead() then
		return "Agora não dá."
	elseif bunny.components.burnable ~= nil and bunny.components.burnable:IsBurning() then
		return "Ele está pegando fogo!"
	elseif bunny.components.freezable ~= nil and bunny.components.freezable:IsFrozen() then
		return "Ele está congelado."
	elseif bunny.components.combat:HasTarget() then
		return "Ele está no meio de uma briga."
	elseif not player:IsNear(bunny, CARRY.reach) then
		return "Preciso chegar mais perto."
	elseif not HasRoom(player) then
		return "Não tenho espaço para ele."
	end
end

local function Take(player, bunny)
	local pos = bunny:GetPosition()
	bunny._wunny_order = nil -- ao voltar para o chão ele começa livre
	bunny.components.inventoryitem.canbepickedup = false
	bunny.components.locomotor:Stop()
	bunny.components.inventoryitem:OnPickup(player, pos)
	player.components.inventory:GiveItem(bunny, nil, pos)
end

local function TakeOne(player, bunny)
	local problem = GetProblem(player, bunny)
	if problem ~= nil then
		Say(player, problem)
		return false
	end
	Take(player, bunny)
	return true
end

-- Os que seguem a Wunny e estão ao alcance, enquanto houver espaço. `accept(bunny)` filtra.
local function TakeAll(player, accept)
	local count, left = 0, 0
	local list = {}
	for bunny in pairs(player.components.leader.followers) do
		if accept(bunny) and bunny.components.inventoryitem ~= nil and not bunny:IsInLimbo() then
			table.insert(list, bunny)
		end
	end
	for _, bunny in ipairs(list) do
		if GetProblem(player, bunny) == nil then
			Take(player, bunny)
			count = count + 1
		else
			left = left + 1
		end
	end
	Say(player, count == 0 and "Não consegui pegar nenhum."
		or "No colo: " .. count .. (left > 0 and ". Ficaram " .. left .. "." or "."))
	return count
end

return {
	CARRY = CARRY,
	TakeOne = TakeOne,
	TakeAll = TakeAll,
}
