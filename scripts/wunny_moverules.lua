--[[
	Regras do Saco de Mudança. Só entra o que alguém poderia ter construído (tem receita e desenho de posicionamento),
	inclusive de outros mods. A construção vira o mesmo registro que o jogo grava ao salvar: conteúdo, aparência,
	combustível, comida no fogo e quanto foi pago vão junto. O morador que está por perto entra em casa antes, e sai
	ao montar. Se mesmo assim há algo dela solto pelo mundo (morador longe, seguindo alguém ou lutando, bicho
	amarrado), o saco recusa, porque essa ligação se perderia.
]]
local Rules = {
	USES = 5,
	SPEED = .4, -- andando com a construção nas costas
	MAX_DISTANCE = 40,
	HOME_RANGE = 30, -- até onde o morador escuta o chamado
	BLOCKED = {}, -- prefab -> true: nunca entra
	LOOSE_OK = { wunny_depot = true }, -- a toca só guarda quais baús ligou: desliga, e as vagas pagas continuam
}

local by_product -- produto -> receita com posicionamento; montado no primeiro uso, com todos os mods carregados

function Rules.GetRecipe(prefab)
	if by_product == nil then
		by_product = {}
		for name, recipe in pairs(AllRecipes) do
			if recipe.placer ~= nil and recipe.product ~= nil and (by_product[recipe.product] == nil or name == recipe.product) then
				by_product[recipe.product] = recipe
			end
		end
	end
	return prefab ~= nil and not Rules.BLOCKED[prefab] and by_product[prefab] or nil
end

function Rules.CanTry(target) -- também no cliente
	return Rules.GetRecipe(target.prefab) ~= nil and not target:HasAnyTag("burnt", "INLIMBO", "player", "_inventoryitem")
end

local function HasUnique(container)
	for _, item in pairs(container.slots) do
		if item:HasTag("irreplaceable") or (item.components.container ~= nil and HasUnique(item.components.container)) then
			return true
		end
	end
	return false
end

-- O morador que está na rua, se puder vir agora
local function GetResident(target)
	local spawner = target.components.spawner
	local child = spawner ~= nil and not spawner:IsOccupied() and spawner.child or nil
	if child == nil or not child:IsValid() or child:IsInLimbo() or not child:IsNear(target, Rules.HOME_RANGE) then
		return nil
	end
	local c = child.components
	local busy = (c.health ~= nil and c.health:IsDead()) or (c.combat ~= nil and c.combat:HasTarget())
		or (c.follower ~= nil and c.follower:GetLeader() ~= nil) or (c.burnable ~= nil and c.burnable:IsBurning())
		or (c.freezable ~= nil and c.freezable:IsFrozen())
	return not busy and child or nil
end

-- registro da construção e se o morador foi chamado para dentro; ou nil e o motivo
function Rules.GetRecord(target)
	local c = target.components
	if not Rules.CanTry(target) then
		return nil, "Isso não dá para levar."
	elseif c.burnable ~= nil and (c.burnable:IsBurning() or c.burnable:IsSmoldering()) then
		return nil, "Com fogo, não!"
	elseif c.sleepingbag ~= nil and c.sleepingbag:InUse() then
		return nil, "Tem gente dormindo aí."
	elseif target:GetCurrentPlatform() ~= nil then
		return nil, "Do barco eu não tiro."
	elseif c.container ~= nil and HasUnique(c.container) then
		return nil, "Tem algo único aí dentro. Melhor tirar antes."
	end
	local resident = GetResident(target)
	if resident ~= nil then
		c.spawner:GoHome(resident)
	end
	local ok, record, loose = pcall(target.GetSaveRecord, target)
	local why = nil
	if not ok or type(record) ~= "table" or not target.persists then
		why = "Isso não dá para levar."
	elseif loose ~= nil and next(loose) ~= nil and not Rules.LOOSE_OK[target.prefab] then
		why = "Falta alguém. Só levo com todos por perto."
	end
	if why ~= nil then
		if resident ~= nil then
			c.spawner:ReleaseChild()
		end
		return nil, why
	end
	return record, resident ~= nil
end

function Rules.CanPlaceAt(recipe, pt, rot, player)
	return recipe ~= nil and TheWorld.Map:GetPlatformAtPoint(pt.x, pt.z) == nil
		and TheWorld.Map:CanDeployRecipeAtPoint(pt, recipe, rot, player)
end

return Rules
