--[[
	Quem sabe os status é o servidor de cada mundo (superfície e cavernas). Cada um conta os seus aos outros e
	manda aos seus jogadores a lista de todos: { [userid] = { vida, máx, fome, máx, sanidade, máx, fantasma, mundo } }.
]]
local Team = { PERIOD = 1, BEAT = 5, FORGET = 16 } -- BEAT: repete mesmo sem mudança, para quem acabou de entrar

--------------------------------------------------------------------------------
-- Servidor
--------------------------------------------------------------------------------
local shards = {} -- mundo -> { list, time }
local sent, sentown, beat = nil, nil, 0

local function Describe(player)
	local c = player.components
	if player.userid == nil or player.userid == "" or c.health == nil or c.hunger == nil or c.sanity == nil then
		return nil
	end
	return {
		math.ceil(c.health.currenthealth), math.ceil(c.health.maxhealth),
		math.ceil(c.hunger.current), math.ceil(c.hunger.max),
		math.ceil(c.sanity.current), math.ceil(c.sanity.max),
		player:HasTag("playerghost") and 1 or 0, tostring(TheShard:GetShardId()),
	}
end

-- Texto sempre na mesma ordem: igual ao anterior quer dizer que nada mudou.
local function Encode(list)
	local ids, parts = {}, {}
	for id in pairs(list) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		table.insert(parts, json.encode({ id, unpack(list[id]) }))
	end
	return "[" .. table.concat(parts, ",") .. "]"
end

local function Decode(text)
	local ok, data = pcall(json.decode, text)
	if not ok or type(data) ~= "table" then
		return nil
	end
	local list = {}
	for _, entry in ipairs(data) do
		if type(entry) == "table" and type(entry[1]) == "string" and #entry >= 9 then
			list[entry[1]] = { unpack(entry, 2) }
		end
	end
	return list
end
Team.Encode, Team.Decode = Encode, Decode

function Team.ReceiveShard(from, text)
	local list = tostring(from) ~= tostring(TheShard:GetShardId()) and Decode(text) or nil
	if list ~= nil then
		shards[tostring(from)] = { list = list, time = GetStaticTime() }
	end
end

function Team.Tick()
	if TheNet:GetPVPEnabled() then
		return
	end
	local now, own, all, count = GetStaticTime(), {}, {}, 0
	for shard, data in pairs(shards) do
		if now - data.time > Team.FORGET then
			shards[shard] = nil -- caiu ou foi desligado
		else
			for id, entry in pairs(data.list) do
				all[id] = entry
			end
		end
	end
	for _, player in ipairs(AllPlayers) do
		local entry = Describe(player)
		if entry ~= nil then
			own[player.userid], all[player.userid] = entry, entry -- quem está aqui vale mais que o recado de lá
		end
	end
	for _ in pairs(all) do
		count = count + 1
	end
	local owntext, text, again = Encode(own), Encode(all), now - beat >= Team.BEAT
	if owntext ~= sentown or again then
		sentown = owntext
		Team.SendShards(owntext)
	end
	if #AllPlayers > 0 and count > 1 and (text ~= sent or again) then
		sent = text
		Team.SendClients(text)
	end
	if again then
		beat = now
	end
end

--------------------------------------------------------------------------------
-- Cliente
--------------------------------------------------------------------------------
Team.list, Team.version, Team.heard = {}, 0, nil

function Team.Receive(text)
	local list = Decode(text)
	if list ~= nil then
		Team.list, Team.version, Team.heard = list, Team.version + 1, GetStaticTime()
	end
end

-- Os outros, na ordem da lista de jogadores do jogo, com nome, cor e personagem.
function Team.GetPeople()
	local people = {}
	if Team.heard == nil or GetStaticTime() - Team.heard > Team.FORGET then
		return people -- ninguém mais por aqui, ou servidor sem isto
	end
	local me = ThePlayer ~= nil and ThePlayer.userid or nil
	for _, client in ipairs(TheNet:GetClientTable() or {}) do
		local entry = client.userid ~= me and Team.list[client.userid] or nil
		if entry ~= nil then
			table.insert(people, {
				id = client.userid, name = client.name or "?", prefab = client.prefab or "", colour = client.colour or { 1, 1, 1, 1 },
				flags = client.userflags or 0, skin = client.base_skin,
				health = entry[1], maxhealth = entry[2], hunger = entry[3], maxhunger = entry[4], sanity = entry[5], maxsanity = entry[6],
				ghost = entry[7] == 1, away = entry[8] ~= tostring(TheShard:GetShardId()),
			})
		end
	end
	return people
end

return Team
