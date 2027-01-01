--[[
	FOME E DANO DA WUNNY. Os números vêm das opções "wunny_hunger", "hunger_costs" e "wunny_damage" (wunny_balance.lua, na
	raiz) e ficam em TUNING. O dano reduzido vale só para ela em pessoa: nas formas de coelho quem manda é a forma.
]]
local OLD_HUNGER = 140 -- a fome máxima de quando o save ainda não a anotava
local OLD_BEARDLORD = 1.2

local function GetDamageMult(inst)
	local mult = TUNING.WUNNY_DAMAGE_MULT
	if inst._bunnyform_prev ~= nil or mult >= 1 then -- na forma, ou com a opção em 100%: como sempre foi
		return inst.isbeardlord and OLD_BEARDLORD or 1
	end
	return inst.isbeardlord and 1 or mult
end

-- Chamado ao nascer, ao cruzar o limite de sanidade e ao entrar e sair de uma forma (UpdateFrailty).
local function UpdateDamage(inst)
	if inst.components.combat ~= nil then
		inst.components.combat.externaldamagemultipliers:SetModifier("wunnyDamageMultiplier", GetDamageMult(inst))
	end
end

-- O save guarda a fome máxima pronta (com rei e circuitos). Trocar a opção soma só a diferença da base.
local function GetSavedMax(data)
	return math.max(1, data.maxHunger + TUNING.WUNNY_HUNGER - (data.baseHunger or OLD_HUNGER))
end

return { UpdateDamage = UpdateDamage, GetDamageMult = GetDamageMult, GetSavedMax = GetSavedMax }
