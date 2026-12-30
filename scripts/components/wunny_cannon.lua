-- Canhão de Coelhos: quem está dentro, disparar e recarregar. O voo fica em scripts/wunny_cannonrules.lua.
local Rules = require("wunny_cannonrules")
local READY = "wunny_cannon_ready"

local Cannon = Class(function(self, inst)
	self.inst = inst
	inst:AddTag(READY)
	self._onriderleft = function() self:SetRider(nil) end
end)

function Cannon:SetRider(player)
	if self.rider ~= nil then
		self.inst:RemoveEventCallback("onremove", self._onriderleft, self.rider)
	end
	self.rider = player
	self.inst._rider:set(player)
	if player ~= nil then
		self.inst:ListenForEvent("onremove", self._onriderleft, player)
	end
	self.inst:AddOrRemoveTag(READY, player == nil and self.reloading == nil)
end

function Cannon:Enter(player)
	if self.rider ~= nil or self.reloading ~= nil or player.sg == nil or player.sg.sg.states.wunny_incannon == nil then
		return false
	end
	self:SetRider(player)
	player.sg:GoToState("wunny_incannon", self.inst)
	return true
end

function Cannon:IsRiding(player)
	return player ~= nil and self.rider == player and player.sg.currentstate.name == "wunny_incannon"
end

function Cannon:Fire(player, x, z)
	if not self:IsRiding(player) or not Rules.CanLand(self.inst, player, x, z) then
		return false
	end
	self.inst:ForceFacePoint(x, 0, z)
	Rules.Fire(self.inst, player, x, z)
	self.reloading = self.inst:DoTaskInTime(Rules.RELOAD, function()
		self.reloading = nil
		self.inst:AddOrRemoveTag(READY, self.rider == nil)
		self.inst.AnimState:PlayAnimation("load")
		self.inst.AnimState:PushAnimation("idle", true)
	end)
	self:SetRider(nil)
	self.inst.AnimState:PlayAnimation("shoot")
	self.inst.AnimState:PushAnimation("idle", true)
	self.inst.SoundEmitter:PlaySound("monkeyisland/cannon/shoot")
	return true
end

function Cannon:Leave(player)
	if self:IsRiding(player) then
		player.sg:GoToState("idle")
	end
end

function Cannon:OnRemoveEntity()
	local player = self.rider
	if player ~= nil and player:IsValid() then
		self.rider = nil
		self.inst:RemoveEventCallback("onremove", self._onriderleft, player)
	end
end

return Cannon
