--[[
	Mostra quais baús (e bolsas, bichos...) estão no alcance de fabricar, com o menu de fabricação aberto.
	Para desligar: opção "near_glow" do mod, ou tire o modimport do modmain. O resto está em scripts/wunny_nearglow.lua.
]]
local Glow = GLOBAL.require("wunny_nearglow")
local NAME = "wunny_nearglow"

-- Canal próprio: quem ainda não atualizou continua entrando.
AddClientModRPCHandler(NAME, "show", Glow.Receive)
AddModRPCHandler(NAME, "ask", function(player, recipe)
	if GLOBAL.type(recipe) == "string" and GLOBAL.GetTime() - (player._wunny_glowasked or -1) > .1 then
		player._wunny_glowasked = GLOBAL.GetTime()
		SendModRPCToClient(GetClientModRPC(NAME, "show"), player.userid, Glow.Describe(player, recipe))
	end
end)

if GetModConfigData("near_glow") == false or GLOBAL.require("wunny_nearcraft").RANGE <= 0 then
	return
end

local function Ask(recipe)
	if GLOBAL.TheWorld.ismastersim then
		Glow.Receive(Glow.Describe(GLOBAL.ThePlayer, recipe)) -- quem hospeda
	else
		SendModRPCToServer(GetModRPC(NAME, "ask"), recipe)
	end
end

AddClassPostConstruct("widgets/controls", function(self)
	local watcher = self:AddChild(GLOBAL.require("widgets/widget")("WunnyNearGlow"))
	watcher.OnUpdate = function()
		local hud = self.owner ~= nil and self.owner.HUD or nil
		if hud ~= nil and hud.controls == self then
			Glow.Update(hud, Ask)
		end
	end
	watcher:StartUpdating()
end)
