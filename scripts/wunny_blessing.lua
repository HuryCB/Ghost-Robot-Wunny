--[[
	ALTAR DA CENOURA: uma oferenda por dia abençoa a tropa que segue a Wunny.

	O que se oferece decide o bônus (TUNING.WUNNY_KIT.BLESSING.kinds). Só uma bênção vale por vez no
	mundo, não importa quantos altares haja. O altar guarda a bênção e o tempo que falta
	(prefabs/wunny_bunnystructures.lua); aqui fica o que ela faz.
]]

local BLESSING = TUNING.WUNNY_KIT.BLESSING
local HOLD = 3 -- segundos que a velocidade sobrevive sem ser renovada pelo altar

local function GetKind()
	local shrine = TheWorld._wunny_shrine
	return shrine ~= nil and shrine:IsValid() and shrine._blessing or nil
end

local function EndHaste(bunny)
	bunny._wunny_hastetask = nil
	bunny.components.locomotor:RemoveExternalSpeedMultiplier(bunny, "wunny_blessing")
end

local TICK = {
	haste = function(bunny)
		if bunny._wunny_hastetask ~= nil then
			bunny._wunny_hastetask:Cancel()
		end
		bunny.components.locomotor:SetExternalSpeedMultiplier(bunny, "wunny_blessing", BLESSING.speed)
		bunny._wunny_hastetask = bunny:DoTaskInTime(HOLD, EndHaste)
	end,
	mend = function(bunny)
		local health = bunny.components.health
		if health:IsHurt() then
			health:DoDelta(health.maxhealth * BLESSING.heal, true, "wunny_carrotshrine")
		end
	end,
}

-- Chamado pelo altar a cada BLESSING.period segundos.
local function Tick()
	local fn = TICK[GetKind()]
	if fn == nil then
		return
	end
	local Orders = require("wunny_orders")
	for _, player in ipairs(AllPlayers) do
		if player.prefab == "wunny" then
			for _, bunny in ipairs(Orders.GetArmy(player)) do
				fn(bunny)
			end
		end
	end
end

-- Um coelho colheu: com a bênção da colheita, às vezes vem um a mais.
local function OnHarvest(bunny, loot)
	if GetKind() ~= "harvest" or type(loot) ~= "table" or math.random() >= BLESSING.extra then
		return
	end
	for _, item in ipairs(loot) do
		if item.prefab ~= nil and not string.match(item.prefab, "seeds$") then
			local extra = SpawnPrefab(item.prefab)
			if extra ~= nil and extra.components.inventoryitem ~= nil then
				bunny.components.inventory:GiveItem(extra, nil, bunny:GetPosition())
			elseif extra ~= nil then
				extra:Remove()
			end
			return
		end
	end
end

return {
	GetKind = GetKind,
	Tick = Tick,
	OnHarvest = OnHarvest,
}
