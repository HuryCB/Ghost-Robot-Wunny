--[[
	BALANCEAMENTO DA WUNNY: lê as opções e deixa os números em TUNING. As regras de dano e de save estão em
	scripts/wunny_balance.lua. Fome máxima 140, gastos "antigos" e dano 100% voltam ao que era antes.
]]
local OLD = GetModConfigData("hunger_costs") == "old"

TUNING.WUNNY_HUNGER = GetModConfigData("wunny_hunger") or 200
TUNING.WUNNY_DAMAGE_MULT = GetModConfigData("wunny_damage") or .5
TUNING.WUNNY_QUICK_ACTION_HUNGER = OLD and -.5 or -.25 -- colher, cozinhar, curar...; construir custa o dobro
TUNING.WUNNY_KILL_HUNGER = OLD and -5 or -1 -- cada bicho que ela mata (e que dá o saque em dobro)
TUNING.WUNNY_RECRUIT_HUNGER = OLD and -12.5 or -5 -- cada coelho que passa a segui-la
