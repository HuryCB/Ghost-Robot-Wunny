--[[
	STATUS DOS OUTROS JOGADORES: vida, fome e sanidade de todos do mundo, inclusive de quem está longe ou nas cavernas.
	O jogo não manda isso ao cliente; o servidor daqui manda um resumo, só quando muda, no máximo uma vez por segundo.
	Vale para qualquer personagem. Em PvP não manda nada.
	Para desligar: opção "team_status" (cada jogador escolhe) ou tire o modimport do modmain.
	A conta está em scripts/wunny_teamstatus.lua; a tela, em scripts/widgets/wunny_teamstatus.lua.
]]
local Team = GLOBAL.require("wunny_teamstatus")
local NAME = "wunny_teamstatus"

AddClientModRPCHandler(NAME, "all", Team.Receive)
AddShardModRPCHandler(NAME, "shard", Team.ReceiveShard)

Team.SendClients = function(text)
	SendModRPCToClient(GetClientModRPC(NAME, "all"), nil, text)
end
Team.SendShards = function(text)
	SendModRPCToShard(GetShardModRPC(NAME, "shard"), nil, text)
end

AddPrefabPostInit("world", function(inst)
	if inst.ismastersim then
		inst:DoPeriodicTask(Team.PERIOD, Team.Tick)
	end
end)

if GLOBAL.TheNet:IsDedicated() then
	return
end

local mode = GetModConfigData("team_status", true) or "always"
if mode ~= "off" then
	AddClassPostConstruct("widgets/controls", function(self)
		self.wunny_teamstatus = self.topleft_root:AddChild(GLOBAL.require("widgets/wunny_teamstatus")(self.owner, mode, GetModConfigData("hotkey_bar", true) == "left"))
	end)
end
