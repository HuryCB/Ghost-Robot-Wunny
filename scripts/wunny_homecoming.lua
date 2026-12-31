--[[
	DE VOLTA PARA CASA: nenhum coelho do exército fica perdido, e a amizade sobrevive à saída da Wunny.

	1. Volta (Config.homecoming). Longe de todo jogador o jogo congela o coelho, e a casa não cria outro enquanto
	   ele viver. Quem está assim, sem dona e longe de casa, reaparece ao lado dela com tudo o que veste e carrega.
	   Sem casa (demolida, queimada), adota uma vazia do mesmo tipo.
	2. Amizade (Config.friends). Ao sair a Wunny deixa em cada seguidor uma marca com o tempo de lealdade que
	   restava, parado enquanto ela está fora. Ao entrar, todos voltam para ela, até de dentro de casa. Quem
	   recebeu "Esperem aqui" volta ao posto, também quando ela retorna da caverna.
	3. Caverna. Quem viaja (wunny_travel.lua) lembra a casa que deixou, e ela o espera por HOLD antes de criar
	   outro. Perdido no outro mundo, ele é mandado de volta de servidor a servidor, e só some de lá depois que
	   o lado de cá confirma.

	4. Lealdade (Config.loyal). Quem segue a Wunny não vai embora com o tempo. Se ela morre, a tropa volta quando
	   ela revive. Quem se soltou de outro jeito (_wunny_last) volta quando ela chama: ver Recall.
	5. Porta (InstallHouse). Quem segue alguém não entra em casa, e casa nenhuma segura o morador fora da hora: a do
	   sombrio só abria de manhã, quando ele quer entrar, e a do diurno pedia claridade, que não há na caverna.

	Fora daqui: carregador (vai salvo com a dona), casa de criação, livro de guerra e quem está em toca ou limbo.
]]
local Orders = require("wunny_orders")

local Home = { Config = { homecoming = true, friends = true, loyal = true } }
local Config = Home.Config

local TROOP = {
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman", "ultrabunnyman", "bunnyman",
}
local HOUSES = {
	"newbunnyhouse", "daybunnyhouse", "dwarfbunnyhouse", "everythingbunnyhouse", "shadowbunnyhouse", "ultrabunnyhouse",
	"wunnyrabbithouse", "bunnyhouse", "rabbithouse",
}
Home.TROOP, Home.HOUSES = TROOP, HOUSES

local CHECK = 20 -- de quantos em quantos segundos cada um se olha; volta na segunda vez seguida em que se vê perdido
local FAR = 35 -- mais perto que isto da casa é passeio normal
local HOLD = 5 * TUNING.TOTAL_DAY_TIME -- quanto a casa espera por quem viajou
local LOST = 40 -- seguidor mais longe que isto vem na hora quando ela chama
local DOOR = 5 -- de quantos em quantos segundos a casa confere a porta; abre na segunda vez seguida
local REJOIN = 1 -- depois de a Wunny entrar, já no lugar certo

local bunnies, houses = {}, {}
local received = {} -- quem já chegou do outro mundo: se a mensagem repetir, não vira dois
local send -- function(nome, mundo, ...), ligada às mensagens entre servidores pelo modmain

local function GetShard()
	return tostring(TheShard:GetShardId())
end

--------------------------------------------------------------------------------
-- Casa
--------------------------------------------------------------------------------
local function IsGoodHouse(house)
	return house ~= nil and house:IsValid() and house.components.spawner ~= nil and not house:HasTag("burnt")
		and not (house.components.burnable ~= nil and house.components.burnable:IsBurning())
end

local function GetHouse(bunny)
	local seeker = bunny.components.homeseeker
	return seeker ~= nil and IsGoodHouse(seeker.home) and seeker.home or nil
end

local function IsEmptyFor(house, bunny)
	return IsGoodHouse(house) and house.components.spawner.child == nil and house.components.spawner.childname == bunny.prefab
end

local function Settle(bunny, house)
	house.components.spawner:CancelSpawning()
	house.components.spawner:TakeOwnership(bunny)
	bunny._wunny_home = nil
	return house
end

-- A casa que ele deixou neste mundo, se ainda o espera.
local function Relink(bunny)
	local home = bunny._wunny_home
	if home == nil or home.shard ~= GetShard() then
		return
	end
	for house in pairs(houses) do
		if IsEmptyFor(house, bunny) and house:GetDistanceSqToPoint(home.x, 0, home.z) < 1 then
			return Settle(bunny, house)
		end
	end
end
Home.Relink = Relink

-- Só os da Wunny procuram outra casa: coelho comum sem casa, sem nada vestido, pode ser do próprio mundo.
local function Adopt(bunny)
	if bunny.prefab == "bunnyman" and next(bunny.components.inventory.equipslots) == nil then
		return
	end
	local best, bestdist
	for house in pairs(houses) do
		local dist = IsEmptyFor(house, bunny) and bunny:GetDistanceSqToInst(house) or nil
		if dist ~= nil and (best == nil or dist < bestdist) then
			best, bestdist = house, dist
		end
	end
	return best ~= nil and Settle(bunny, best) or nil
end

local function PlaceNear(bunny, pos, radius)
	local offset = FindWalkableOffset(pos, math.random() * TWOPI, radius, 12, true, false) or Vector3(0, 0, 0)
	bunny.components.combat:SetTarget(nil)
	bunny.Physics:Teleport(pos.x + offset.x, 0, pos.z + offset.z)
end

--------------------------------------------------------------------------------
-- Perdido
--------------------------------------------------------------------------------
local function IsStray(bunny)
	return bunny:IsAsleep() and not bunny:IsInLimbo() and not bunny:HasTag("wunny_farmbunny") and not bunny._wunny_burrowed
		and bunny.components.follower:GetLeader() == nil and not bunny.components.health:IsDead()
end

local function SendAway(bunny)
	local home, friend = bunny._wunny_home, bunny._wunny_friend
	if friend ~= nil or send == nil or not Shard_IsWorldAvailable(home.shard) then
		return -- a dona saiu do jogo aqui e volta aqui; ou o outro mundo está fora do ar
	end
	bunny._wunny_ticket = bunny._wunny_ticket or string.format("%s-%d-%d", GetShard(), bunny.GUID, os.time())
	send("wunny_homecoming_send", home.shard, GetShard(), bunny.GUID, bunny._wunny_ticket, DataDumper((bunny:GetSaveRecord()), nil, true))
end

local function Check(bunny)
	if not Config.homecoming or not IsStray(bunny) then
		bunny._wunny_lost = nil
		return
	elseif not bunny._wunny_lost then
		bunny._wunny_lost = true
		return
	end
	local house = GetHouse(bunny)
	if house == nil then
		local home = bunny._wunny_home
		if home ~= nil and home.shard ~= GetShard() then
			return SendAway(bunny)
		end
		house = Relink(bunny) or Adopt(bunny)
	end
	if house ~= nil and not bunny:IsNear(house, FAR) then
		PlaceNear(bunny, house:GetPosition(), 3)
	end
end

-- Chegou alguém perdido no outro mundo.
function Home.Receive(from, guid, ticket, text)
	local function Confirm()
		TheWorld:DoTaskInTime(0, function() send("wunny_homecoming_done", from, guid, ticket) end)
	end
	if received[ticket] then
		return Confirm()
	end
	local ok, record = RunInSandboxSafe(text)
	if not ok or type(record) ~= "table" or not table.contains(TROOP, record.prefab) then
		return
	end
	local bunny = SpawnSaveRecord(record)
	if bunny == nil then
		return
	end
	local home = bunny._wunny_home
	if home ~= nil then
		bunny.Physics:Teleport(home.x, 0, home.z)
	end
	local house = Relink(bunny) or Adopt(bunny)
	PlaceNear(bunny, house ~= nil and house:GetPosition() or bunny:GetPosition(), 3)
	received[ticket] = true
	Confirm()
end

function Home.Done(guid, ticket)
	local bunny = Ents[guid]
	if bunny ~= nil and bunnies[bunny] and bunny._wunny_ticket == ticket then
		bunny:Remove()
	end
end

function Home.SetSender(fn)
	send = fn
end

--------------------------------------------------------------------------------
-- Viagem (chamado por wunny_travel.lua)
--------------------------------------------------------------------------------
-- Antes de guardá-lo. Devolve a casa, para fazê-la esperar depois que ele sair do mundo.
function Home.Leave(bunny)
	local house = GetHouse(bunny)
	if house ~= nil and house.components.spawner.child == bunny then
		local x, _, z = house.Transform:GetWorldPosition()
		bunny._wunny_home = { shard = GetShard(), x = x, z = z }
		return house
	end
end

function Home.Hold(house)
	house.components.spawner:CancelSpawning()
	house.components.spawner:SpawnWithDelay(HOLD)
end

--------------------------------------------------------------------------------
-- Amizade
--------------------------------------------------------------------------------
local function MakeMark(bunny, leader)
	local follower, order = bunny.components.follower, bunny._wunny_order
	local post = order ~= nil and order.type == "stay" and bunny._wunny_post or nil
	return {
		id = leader.userid,
		left = follower.targettime ~= nil and math.max(1, math.floor(follower.targettime - GetTime())) or nil,
		x = post ~= nil and post.x or nil, z = post ~= nil and post.z or nil,
	}
end

local function MarkAll(player)
	if player.userid == nil then
		return
	end
	for bunny in pairs(player.components.leader.followers) do
		if bunnies[bunny] and bunny:IsValid() and not bunny:HasTag("wunny_farmbunny") then
			bunny._wunny_friend = MakeMark(bunny, player)
		end
	end
end

-- Antes de o jogo soltar os seguidores: na saída e na viagem (então só restam os que esperam).
function Home.OnDespawn(player)
	if Config.friends then
		MarkAll(player)
	end
end

-- Traz estes para ela, até de dentro de casa. Quem tinha posto ("Esperem aqui") volta a ele.
local function Gather(player, list)
	local waiting = {}
	for _, bunny in ipairs(list) do
		local friend, follower = bunny._wunny_friend or {}, bunny.components.follower
		bunny._wunny_friend = nil
		local house = bunny.entity:GetParent()
		if house ~= nil and house.components.spawner ~= nil and house.components.spawner.child == bunny then
			house.components.spawner:ReleaseChild()
		end
		if bunny:IsValid() and not bunny:IsInLimbo() then
			local post = friend.x ~= nil and Vector3(friend.x, 0, friend.z) or nil
			if post ~= nil then
				if bunny:GetDistanceSqToPoint(post) > 16 then
					PlaceNear(bunny, post, 1)
				end
				waiting[bunny] = post
			elseif not bunny:IsNear(player, 12) then
				PlaceNear(bunny, player:GetPosition(), 3 + math.random() * 2)
			end
			player.components.leader:AddFollower(bunny)
			follower:CancelLoyaltyTask()
			follower.targettime = nil
			if friend.left ~= nil then
				follower:AddLoyaltyTime(friend.left / (player.components.leader.loyaltyeffectiveness or 1))
			end
		end
	end
	if next(waiting) ~= nil then
		Orders.Hold(player, waiting)
	end
end

local function CanGather(player)
	return player:IsValid() and not player:HasTag("playerghost") and player.userid ~= nil
end

local function Rejoin(player)
	if not CanGather(player) then
		return
	end
	local list = {}
	for bunny in pairs(bunnies) do
		local friend = bunny._wunny_friend
		if friend ~= nil and friend.id == player.userid and bunny:IsValid() and not bunny.components.health:IsDead() then
			table.insert(list, bunny)
		end
	end
	Gather(player, list)
end

-- "Parar e seguir": quem é dela e se perdeu neste mundo reaparece perto. Devolve quantos vieram.
function Home.Recall(player)
	if not Config.loyal or not CanGather(player) then
		return 0
	end
	local list = {}
	for bunny in pairs(bunnies) do
		if bunny:IsValid() and not bunny.components.health:IsDead() and not bunny:HasTag("wunny_farmbunny") then
			local leader, friend = bunny.components.follower:GetLeader(), bunny._wunny_friend
			local lost
			if leader == player then
				lost = bunny:IsInLimbo() or not bunny:IsNear(player, LOST)
			else
				lost = leader == nil and (bunny._wunny_last == player.userid or (friend ~= nil and friend.id == player.userid))
			end
			if lost then
				if friend ~= nil then
					friend.x = nil -- ela chamou: larga o posto
				end
				table.insert(list, bunny)
			end
		end
	end
	Gather(player, list)
	return #list
end

-- Na Wunny: ao morrer o jogo solta todos; ao reviver eles voltam.
function Home.InstallPlayer(player)
	local leader = player.components.leader
	local _RemoveAll = leader.RemoveAllFollowersOnDeath
	leader.RemoveAllFollowersOnDeath = function(self, ...)
		if Config.loyal then
			MarkAll(player)
		end
		return _RemoveAll(self, ...)
	end
	player:ListenForEvent("ms_respawnedfromghost", function()
		if Config.loyal then
			player:DoTaskInTime(REJOIN, Rejoin)
		end
	end)
end

function Home.OnLoad(player)
	if not player.is_snapshot_user_session and Config.friends then
		player:DoTaskInTime(REJOIN, Rejoin)
	end
end

--------------------------------------------------------------------------------
-- A hora de estar na rua, a mesma que o cérebro de cada um usa para ir para casa.
local function ShouldBeOut(bunny)
	if bunny.components.follower ~= nil and bunny.components.follower:GetLeader() ~= nil then
		return true
	elseif bunny.prefab == "daybunnyman" then
		return TheWorld.state.isday
	end
	return bunny.prefab == "ultrabunnyman" or not TheWorld.state.iscaveday
end

local function CheckDoor(house)
	local spawner = house.components.spawner
	if spawner == nil or not spawner:IsOccupied() or house:HasTag("burnt") or not ShouldBeOut(spawner.child) then
		house._wunny_stuck = nil
	elseif not house._wunny_stuck then
		house._wunny_stuck = true
	else
		house._wunny_stuck = nil
		spawner:ReleaseChild()
	end
end

function Home.InstallHouse(house)
	houses[house] = true
	house:ListenForEvent("onremove", function() houses[house] = nil end)
	local spawner = house.components.spawner
	if spawner == nil then
		return
	end
	house:DoPeriodicTask(DOOR, CheckDoor, math.random() * DOOR)
	-- Chamado no meio do caminho de casa, ele ainda terminava de entrar.
	local _GoHome = spawner.GoHome
	spawner.GoHome = function(self, child, ...)
		if child ~= nil and child.components.follower ~= nil and child.components.follower:GetLeader() ~= nil then
			child:PushEvent("gohomefailed", house)
			return false
		end
		return _GoHome(self, child, ...)
	end
end

-- O tempo de lealdade não tira ninguém da Wunny. Com outro jogador vale o do jogo.
local function InstallLoyalty(bunny)
	local follower = bunny.components.follower
	local function Stays()
		return Config.loyal and Orders.GetWunny(bunny) ~= nil
	end
	local _StopFollowing = follower.StopFollowing
	follower.StopFollowing = function(self, ...)
		if Stays() then
			self:CancelLoyaltyTask()
			return
		end
		return _StopFollowing(self, ...)
	end
	local _LongUpdate = follower.LongUpdate
	follower.LongUpdate = function(self, dt, ...)
		if self.targettime ~= nil and self.targettime - GetTime() - dt < 0 and Stays() then
			self:CancelLoyaltyTask()
		end
		return _LongUpdate(self, dt, ...)
	end
end

function Home.Install(bunny)
	if bunny.components.follower == nil or bunny.components.inventory == nil then
		return
	end
	bunnies[bunny] = true
	InstallLoyalty(bunny)
	bunny:ListenForEvent("onremove", function() bunnies[bunny] = nil end)
	bunny:DoPeriodicTask(CHECK, Check, math.random() * CHECK)
	bunny:ListenForEvent("leaderchanged", function(_, data)
		local friend, leader = bunny._wunny_friend, data ~= nil and data.new or nil
		if friend ~= nil and leader ~= nil and leader.userid ~= friend.id then
			bunny._wunny_friend = nil -- fez outro amigo
		end
		local old = data ~= nil and data.old or nil
		if leader ~= nil then
			bunny._wunny_last = nil
		elseif old ~= nil and old.prefab == "wunny" then
			bunny._wunny_last = old.userid
		end
	end)

	local _OnSave, _OnLoad = bunny.OnSave, bunny.OnLoad
	bunny.OnSave = function(_, data)
		local leader = Orders.GetWunny(bunny)
		data.wunny_home, data.wunny_last = bunny._wunny_home, bunny._wunny_last
		-- Com a Wunny no jogo a marca também é salva: o servidor pode cair sem ela sair.
		data.wunny_friend = leader ~= nil and leader.userid ~= nil and Config.friends and MakeMark(bunny, leader) or bunny._wunny_friend
		if _OnSave ~= nil then
			return _OnSave(bunny, data)
		end
	end
	bunny.OnLoad = function(_, data, ...)
		if data ~= nil then
			bunny._wunny_home, bunny._wunny_friend, bunny._wunny_last = data.wunny_home, data.wunny_friend, data.wunny_last
		end
		if _OnLoad ~= nil then
			return _OnLoad(bunny, data, ...)
		end
	end
end

return Home
