--[[
	COELHO CARREGADOR: a Wunny entrega a Mochila-Baú (wunny_bunnypack) a um coelho que a segue e
	ele vira um "containerbunnyman", com um baú nas costas que ela abre clicando nele.

	- Não luta, não veste armadura nem cochila: segue a dona, foge de inimigo e espera com o baú aberto.
	- O que ela pega e não cabe no inventário vai para o baú dele, se estiver perto. Tirar coisas de baú não conta.
	- Nas ordens só recolhe, segue e espera, e guarda no baú o que recolhe.
	- Vai com ela para as cavernas e sai do mundo quando ela sai do servidor: é salvo junto com ela.
	- Morto, larga tudo no chão, inclusive a mochila.

	Números em TUNING.WUNNY_KIT.PACK (wunny_bunnykit.lua). Para desligar: pack.enabled = false lá.
]]

local PACK = TUNING.WUNNY_KIT.PACK
local PREFAB = "containerbunnyman"

-- Quem pode virar carregador. O sombrio some e o rei tem mais o que fazer.
local CARRIERS = { "newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "ultrabunnyman", "bunnyman" }

local ORDERS = { collect = true, follow = true, stay = true }

local function GetPacks(player)
	local packs = {}
	if player.components.leader ~= nil then
		for bunny in pairs(player.components.leader.followers) do
			if bunny.prefab == PREFAB and bunny:IsValid() and not bunny.components.health:IsDead() then
				table.insert(packs, bunny)
			end
		end
	end
	return packs
end

local function Say(player, text)
	if player.components.talker ~= nil then
		player.components.talker:Say(text)
	end
end

--------------------------------------------------------------------------------
-- Virar carregador
--------------------------------------------------------------------------------
local function Convert(bunny, giver)
	local x, y, z = bunny.Transform:GetWorldPosition()
	local pack = SpawnPrefab(PREFAB)
	pack.Transform:SetPosition(x, y, z)
	pack.Transform:SetRotation(bunny.Transform:GetRotation())
	pack.components.health:SetPercent(math.max(.25, bunny.components.health:GetPercent()))
	pack.components.named:SetName(bunny.name)

	bunny.components.inventory:DropEverything() -- roupa e arma ficam para quem quiser
	local fx = SpawnPrefab("small_puff")
	fx.Transform:SetPosition(x, y, z)
	bunny:Remove()

	giver.components.leader:AddFollower(pack)
	pack.sg:GoToState("funnyidle")
	return pack
end

local function InstallTrader(inst)
	local trader = inst.components.trader
	if trader == nil or not PACK.enabled then
		return
	end
	local _test, _onaccept = trader.test, trader.onaccept
	trader:SetAcceptTest(function(bunny, item, giver, ...)
		if item.prefab ~= "wunny_bunnypack" then
			return _test == nil or _test(bunny, item, giver, ...)
		elseif giver == nil or giver.prefab ~= "wunny" then
			return false
		elseif bunny.components.follower:GetLeader() ~= giver then
			Say(giver, "Só entrego a quem me segue.")
			return false
		elseif #GetPacks(giver) >= PACK.max then
			Say(giver, "Já tenho quem carregue as coisas.")
			return false
		end
		return true
	end)
	trader.onaccept = function(bunny, giver, item, ...)
		if item.prefab == "wunny_bunnypack" then
			item:Remove()
			Convert(bunny, giver)
		elseif _onaccept ~= nil then
			return _onaccept(bunny, giver, item, ...)
		end
	end
end

--------------------------------------------------------------------------------
-- Guardar no baú
--------------------------------------------------------------------------------
local function CanStow(pack, item)
	return not pack:IsInLimbo() and item.components.inventoryitem ~= nil
		and item.components.inventoryitem.cangoincontainer
		and pack.components.container:CanAcceptCount(item, 1) > 0
end

-- Guarda o que couber; devolve true se coube tudo.
local function Stow(pack, item)
	return CanStow(pack, item) and pack.components.container:GiveItem(item, nil, pack:GetPosition(), false)
end

-- A dona está com tudo cheio: o carregador que estiver perto recebe por ela.
local function InstallPlayer(inst)
	local inventory = inst.components.inventory
	local _GiveItem = inventory.GiveItem
	inventory.GiveItem = function(self, item, slot, src_pos, ...)
		-- ignorefull: ela está passando algo de um baú para o inventário. O que não couber volta para o baú de origem;
		-- mandá-lo ao carregador parecia sumiço.
		if slot == nil and not self.ignorefull and item ~= nil and item:IsValid() and item.components.inventoryitem ~= nil
			and not self:IsItemEquipped(item) and item ~= self.activeitem and self:CanAcceptCount(item, 1) == 0 then
			for _, pack in ipairs(GetPacks(inst)) do
				if pack:IsNear(inst, PACK.reach) and CanStow(pack, item) then
					if item.components.inventoryitem.owner ~= nil then
						item.components.inventoryitem:RemoveFromOwner(true)
					end
					if item.components.inventoryitem:OnPickup(inst, src_pos) then
						return -- sumiu ao ser pego
					end
					if pack.components.container:GiveItem(item, nil, src_pos, false) then
						inst:PushEvent("gotnewitem", { item = item, slot = nil })
						return true
					end
				end
			end
		end
		return _GiveItem(self, item, slot, src_pos, ...)
	end

	-- Troca de personagem: ele fica no mundo, com tudo o que carrega.
	inst:ListenForEvent("ms_playerreroll", function()
		for _, pack in ipairs(GetPacks(inst)) do
			pack.components.follower:StopFollowing()
		end
	end)
end

--------------------------------------------------------------------------------
-- Salvar com a dona
--------------------------------------------------------------------------------
local function GetRecords(player)
	local records = {}
	for _, pack in ipairs(GetPacks(player)) do
		table.insert(records, (pack:GetSaveRecord()))
	end
	return records
end

-- Na saída o jogo solta os seguidores e só depois salva a jogadora: o registro dos carregadores
-- tem de ser feito antes, senão eles somem com a carga.
local function OnDespawn(player)
	-- Pode rodar duas vezes (servidor fechando enquanto ela cai): vale a primeira.
	player._wunny_leaving = player._wunny_leaving or GetRecords(player)
end

local function OnSave(player, data)
	local records = player._wunny_leaving or GetRecords(player)
	data.wunny_packs = #records > 0 and records or nil
end

local function OnLoad(player, data)
	for _, record in ipairs(data ~= nil and data.wunny_packs or {}) do
		local pack = SpawnSaveRecord(record)
		if pack ~= nil then
			if player.migrationpets ~= nil then
				table.insert(player.migrationpets, pack) -- chegou por uma caverna: o jogo o leva até a saída
			end
			player.components.leader:AddFollower(pack)
		end
	end
end

-- Chamado pelo prefab: com dona, quem salva é ela, e ele sai do mundo junto com ela.
local function Install(pack)
	local owner
	local function OnOwnerGone()
		if owner ~= nil then
			owner = nil
			pack:Remove()
		end
	end
	local function Update()
		local leader = pack.components.follower:GetLeader()
		leader = leader ~= nil and leader.prefab == "wunny" and leader or nil
		if leader == owner then
			return
		end
		if owner ~= nil then
			pack:RemoveEventCallback("onremove", OnOwnerGone, owner)
		end
		owner = leader
		pack.persists = owner == nil
		if owner ~= nil then
			pack:ListenForEvent("onremove", OnOwnerGone, owner)
		end
	end
	-- A saída da dona também solta os seguidores, talvez antes do "onremove" daqui: a marca feita
	-- no OnDespawn dela diz que ele já foi salvo e não pode ficar no mundo.
	pack:ListenForEvent("leaderchanged", function()
		if owner ~= nil and owner._wunny_leaving then
			return OnOwnerGone()
		end
		Update()
	end)

	-- Sem dona (ela morreu ou trocou de personagem): segue de novo a primeira Wunny que abrir o baú.
	pack.components.container.onopenfn = function(_, data)
		local doer = data ~= nil and data.doer or nil
		if doer ~= nil and doer.prefab == "wunny" and pack.components.follower:GetLeader() == nil
			and #GetPacks(doer) < PACK.max then
			doer.components.leader:AddFollower(pack)
		end
	end
end

return {
	PREFAB = PREFAB,
	CARRIERS = CARRIERS,
	ORDERS = ORDERS,
	GetPacks = GetPacks,
	Convert = Convert,
	Stow = Stow,
	Install = Install,
	InstallTrader = InstallTrader,
	InstallPlayer = InstallPlayer,
	OnDespawn = OnDespawn,
	OnSave = OnSave,
	OnLoad = OnLoad,
}
