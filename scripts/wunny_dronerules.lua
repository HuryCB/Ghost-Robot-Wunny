--[[
	Estação de robôs: números e regras do que os robôs pegam e onde guardam. O voo fica em
	scripts/components/wunny_dronehub.lua; opções, receitas e janela em wunny_dronehub.lua, na raiz.
	O alcance padrão é o da máquina de neve. Nada aqui gasta energia.
]]
local Rules = {
	VERSIONS = {
		wunny_dronehub = { drones = 2, speed = 6, range = TUNING.FIRE_DETECTOR_RANGE, drone = "wunny_drone" },
		wunny_royaldronehub = { drones = 4, speed = 9, range = TUNING.FIRE_DETECTOR_RANGE * 1.5, drone = "wunny_royaldrone" },
		-- as mesmas, em versão robótica (wunny_robotics.lua)
		wunny_robohub = { drones = 2, speed = 6, range = TUNING.FIRE_DETECTOR_RANGE, drone = "wunny_robodrone" },
		wunny_robohub2 = { drones = 4, speed = 9, range = TUNING.FIRE_DETECTOR_RANGE * 1.5, drone = "wunny_robodrone2" },
	},
	SLOTS = 9, -- espaços da lista de itens a ignorar
	WAIT = 4, -- segundos parado no chão antes de um robô ir buscar: quem largou ainda pode mudar de ideia
	TAKE_GEAR = false, -- true: pega também o que se equipa
}

local CHEST_MUST = { "_container", "structure" }
local CHEST_CANT = { "INLIMBO", "burnt", "fire", "NOCLICK", "FX", "companion", "mermonly", "mastercookware", "wunny_dronehub" }
local ITEM_MUST = { "_inventoryitem" }
local ITEM_CANT = { "INLIMBO", "NOCLICK", "irreplaceable", "knockbackdelayinteraction", "event_trigger", "mineactive",
	"minesprung", "catchable", "fire", "smolder", "cursed", "heavy", "outofreach", "structure", "_container", "_health",
	"spider", "portableitem", "storagerobot", "projectile", "nosteal" }

local function Family(item)
	local edible = item.components.edible
	if item:HasTag("gem") then
		return "gem"
	elseif item.components.deployable ~= nil and (item:HasTag("deployedplant") or item:HasTag("deployedfarmplant")) then
		return "plant"
	elseif edible ~= nil and edible.foodtype ~= FOODTYPE.WOOD and edible.foodtype ~= FOODTYPE.ELEMENTAL
		and edible.foodtype ~= FOODTYPE.ROUGHAGE and edible.foodtype ~= FOODTYPE.GEARS then
		return "food"
	end
	return "material"
end

Rules.CHEST_MUST, Rules.CHEST_CANT = CHEST_MUST, CHEST_CANT

function Rules.IsChest(ent)
	local c = ent.components.container
	return c ~= nil and c.type == "chest" and c.canbeopened and c.acceptsstacks ~= false and not c.usespecificslotsforitems
		and not c.readonlycontainer and c.restrictedtag == nil and ent.components.inventoryitem == nil
		and ent.components.dryingrack == nil and ent.components.scenariorunner == nil
end

-- 1: completa uma pilha; 2: já tem o mesmo item; 3: geladeira, para comida; 4: baú do mesmo tipo de coisa; 5: baú vazio.
-- Sem nenhum desses o item fica no chão, para não bagunçar um baú arrumado. Devolve a nota e quantos cabem.
local function Rate(item, chest)
	local c = chest.components.container
	local size = item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
	local room = c:CanAcceptCount(item, size)
	if room <= 0 then
		return
	end
	local same, open, family, kinds, used = false, false, Family(item), 0, 0
	for _, other in pairs(c.slots) do
		used = used + 1
		if other.prefab == item.prefab then
			same = true
			open = open or (item.components.stackable ~= nil and item.components.stackable:CanStackWith(other) and not other.components.stackable:IsFull())
		end
		if Family(other) == family then
			kinds = kinds + 1
		end
	end
	if open then
		return 1, room
	elseif same then
		return 2, room
	elseif chest:HasTag("fridge") then
		return family == "food" and item.components.perishable ~= nil and 3 or nil, room
	elseif used == 0 then
		return 5, room
	elseif kinds * 2 > used then
		return 4, room
	end
end

function Rules.GetChests(hub, range)
	local x, y, z = hub.Transform:GetWorldPosition()
	local list, platform = {}, hub:GetCurrentPlatform()
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, range, CHEST_MUST, CHEST_CANT)) do
		if Rules.IsChest(ent) and ent:GetCurrentPlatform() == platform then
			table.insert(list, ent)
		end
	end
	return list
end

function Rules.FindChest(item, chests, avoid)
	local best, rank, room
	for _, chest in ipairs(chests) do -- do mais perto ao mais longe
		if chest ~= avoid and chest:IsValid() and Rules.IsChest(chest) and not chest:HasAnyTag("burnt", "fire") then
			local r, n = Rate(item, chest)
			if r ~= nil and (rank == nil or r < rank) then
				best, rank, room = chest, r, n
			end
		end
	end
	return best, rank, room
end

-- Guarda o que couber; o resto volta ao chão ali mesmo
function Rules.Store(item, chest)
	local c = chest.components.container
	local size = item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
	local room = c:CanAcceptCount(item, size)
	if room <= 0 then
		return false
	end
	local part = room < size and item.components.stackable:Get(room) or item
	if not c:GiveItem(part, nil, chest:GetPosition(), false) and part:IsValid() and not part.components.inventoryitem:IsHeld() then
		if part ~= item then
			part.Transform:SetPosition(chest.Transform:GetWorldPosition())
			part.components.inventoryitem:OnDropped(true)
		end
		return false
	end
	return true
end

function Rules.CanTake(item, ignored)
	local own, c = item.components.inventoryitem, item.components
	return own ~= nil and not item.wunny_onbelt -- quem está na esteira já tem destino
		and own.canbepickedup and own.cangoincontainer and not own:IsHeld()
		and not ignored[item.prefab]
		and (Rules.TAKE_GEAR or c.equippable == nil)
		and c.trap == nil and c.mine == nil and (c.bait == nil or c.bait.trap == nil)
		and not (c.burnable ~= nil and (c.burnable:IsBurning() or c.burnable:IsSmoldering()))
		and item:IsOnPassablePoint(true)
end

function Rules.GetItems(hub, range)
	local x, y, z = hub.Transform:GetWorldPosition()
	return TheSim:FindEntities(x, y, z, range, ITEM_MUST, ITEM_CANT)
end

return Rules
