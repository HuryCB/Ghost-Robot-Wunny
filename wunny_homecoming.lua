-- Volta para casa e amizade entre sessões: liga scripts/wunny_homecoming.lua ao jogo.
local Home = GLOBAL.require("wunny_homecoming")
Home.Config.homecoming = GetModConfigData("bunnies_return") ~= false
Home.Config.friends = GetModConfigData("keep_friends") ~= false
Home.Config.loyal = GetModConfigData("loyal_bunnies") ~= false

AddShardModRPCHandler(modname, "wunny_homecoming_send", function(_, target, from, guid, ticket, text)
	if target == GLOBAL.tostring(GLOBAL.TheShard:GetShardId()) then
		Home.Receive(from, guid, ticket, text)
	end
end)
AddShardModRPCHandler(modname, "wunny_homecoming_done", function(_, target, guid, ticket)
	if target == GLOBAL.tostring(GLOBAL.TheShard:GetShardId()) then
		Home.Done(guid, ticket)
	end
end)
Home.SetSender(function(name, target, ...)
	SendModRPCToShard(GetShardModRPC(modname, name), target, target, ...)
end)

for _, prefab in ipairs(Home.TROOP) do
	AddPrefabPostInit(prefab, function(inst)
		if GLOBAL.TheWorld.ismastersim then
			Home.Install(inst)
		end
	end)
end
AddPrefabPostInit("wunny", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		Home.InstallPlayer(inst)
	end
end)
for _, prefab in ipairs(Home.HOUSES) do
	AddPrefabPostInit(prefab, function(inst)
		if GLOBAL.TheWorld.ismastersim then
			Home.InstallHouse(inst)
		end
	end)
end
