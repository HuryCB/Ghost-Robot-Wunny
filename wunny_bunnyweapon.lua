--[[
	ARMA NA MÃO DO COELHO. No jogo, a arma substitui o golpe do bicho: uma lança (34) deixava pior um coelho que já
	bate 40. Aqui o golpe dele continua valendo e ganha SHARE do dano da arma; nunca fica abaixo da arma sozinha.
	O dano a mais do coelho barbudo entra junto, e rei, cetro e ringue multiplicam o total, como antes.
	Arma de atirar fica de fora: a mordida não vai longe.
	Para desligar, use a opção "bunny_weapon" ou tire o modimport do modmain.
]]
if not GetModConfigData("bunny_weapon") then
	return
end

local SHARE = .5
local math = GLOBAL.math

local function GetMult(inst, target, weapon)
	local cmp = weapon ~= nil and weapon.components.weapon or nil
	if cmp == nil or cmp:CanRangedAttack() then
		return 1
	end
	local damage = cmp:GetDamage(inst, target) or 0
	if damage <= 0 then
		return 1
	end
	return math.max(1, (inst.components.combat.defaultdamage or 0) / damage + SHARE)
end

for prefab in GLOBAL.pairs(GLOBAL.require("wunny_outfit").BUNNIES) do
	AddPrefabPostInit(prefab, function(inst)
		local combat = GLOBAL.TheWorld.ismastersim and inst.components.combat or nil
		if combat == nil then
			return
		end
		local _fn = combat.customdamagemultfn
		combat.customdamagemultfn = function(bunny, target, weapon, ...)
			return GetMult(bunny, target, weapon) * (_fn ~= nil and _fn(bunny, target, weapon, ...) or 1)
		end
	end)
end
