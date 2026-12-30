--[[
	TROPA NA ESCADA: os coelhos que seguem a Wunny atravessam com ela para a caverna, e de volta.

	Superfície e caverna são servidores separados: só passa o que é salvo dentro da jogadora. Na travessia
	cada coelho é guardado nela (vida, arma, armadura, carga e lealdade), sai deste mundo e renasce ao lado
	dela no outro. Se a travessia falhar, ela volta com eles. Fora da travessia nada muda: são do mundo.

	Ficam: quem recebeu "Esperem aqui", quem está dentro de casa e os do livro de guerra, que duram pouco.
	O carregador tem regra própria (wunny_packbunny.lua). Para desligar: opção "troop_travel" do mod.
]]
local Home = require("wunny_homecoming")

local Travel = { enabled = true }

local TROOP = table.invert({
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman", "ultrabunnyman", "bunnyman",
})

local function CanTravel(bunny)
	return TROOP[bunny.prefab] ~= nil and bunny:IsValid() and bunny.persists and not bunny:IsInLimbo()
		and not bunny.components.health:IsDead()
		and not (bunny._wunny_order ~= nil and bunny._wunny_order.type == "stay")
end

-- Antes de o jogo soltar os seguidores e salvar a jogadora. Pode rodar duas vezes: vale a primeira.
function Travel.OnDespawn(player, migrationdata)
	if not Travel.enabled or migrationdata == nil or player._wunny_troop ~= nil then
		return
	end
	local bunnies, records = {}, {}
	for bunny in pairs(player.components.leader.followers) do
		if CanTravel(bunny) then
			table.insert(bunnies, bunny)
		end
	end
	for _, bunny in ipairs(bunnies) do
		local house = Home.Leave(bunny) -- a casa espera por ele
		table.insert(records, (bunny:GetSaveRecord()))
		SpawnPrefab("small_puff").Transform:SetPosition(bunny.Transform:GetWorldPosition())
		bunny:Remove()
		if house ~= nil then
			Home.Hold(house)
		end
	end
	player._wunny_troop = records
end

function Travel.OnSave(player, data)
	local records = player._wunny_troop
	data.wunny_troop = records ~= nil and #records > 0 and records or nil
end

-- Em volta dela, e não todos no mesmo ponto.
local function Spread(bunny, x, y, z)
	local offset = FindWalkableOffset(Vector3(x, 0, z), math.random() * TWOPI, 2 + math.random() * 2, 12, true, false)
	return offset ~= nil and offset.x or 0, 0, offset ~= nil and offset.z or 0
end

function Travel.OnLoad(player, data)
	local records = data ~= nil and data.wunny_troop or nil
	if records == nil then
		return
	elseif player.is_snapshot_user_session then
		player._wunny_troop = records -- o jogo só está regravando o save dela: passa adiante sem criar ninguém
		return
	end
	for _, record in ipairs(records) do
		local bunny = SpawnSaveRecord(record)
		if bunny ~= nil then
			if player.migrationpets ~= nil then
				if bunny.components.migrationpetsoverrider == nil then
					bunny:AddComponent("migrationpetsoverrider")
				end
				bunny.components.migrationpetsoverrider:SetOffsetFromFn(Spread)
				table.insert(player.migrationpets, bunny) -- o jogo o leva até a saída da escada
			end
			bunny._wunny_friend = nil -- já está com ela
			player.components.leader:AddFollower(bunny)
			Home.Relink(bunny)
		end
	end
end

return Travel
