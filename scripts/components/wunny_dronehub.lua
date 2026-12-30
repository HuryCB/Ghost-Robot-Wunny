--[[
	A estação e os robôs dela. O item nunca sai do mundo enquanto voa: ele só acompanha o robô. Assim, salvar, queimar
	a estação ou tirar o mod no meio do caminho não perde nada, ele cai onde estava.
	Longe de qualquer jogador os robôs não voam: a estação guarda um item por vez, no mesmo ritmo.
]]
local Rules = require("wunny_dronerules")

local TICK = .5
local FAR_TICKS = 6 -- longe dos jogadores: um item a cada 3 segundos
local ARRIVE = .6
local HOLD_HEIGHT = 1.3
local GIVE_UP = 12 -- segundos numa mesma viagem

local claimed = setmetatable({}, { __mode = "k" }) -- item -> estação que já o escolheu

local Hub = Class(function(self, inst)
	self.inst = inst
	self.on = true
	self.drones = {}
	self.seen = setmetatable({}, { __mode = "k" })
	self.ticks = 0
	self.version = Rules.VERSIONS[inst.prefab] or Rules.VERSIONS.wunny_dronehub
	self.task = inst:DoPeriodicTask(TICK, function() self:Update() end, math.random())
end)

function Hub:GetIgnored()
	local list = {}
	for _, item in pairs(self.inst.components.container.slots) do
		list[item.prefab] = true
	end
	return list
end

-- Parado no mesmo lugar há tempo suficiente
function Hub:IsSettled(item)
	local x, _, z = item.Transform:GetWorldPosition()
	local old, now = self.seen[item], GetTime()
	if old == nil or math.abs(old.x - x) + math.abs(old.z - z) > .1 then
		self.seen[item] = { x = x, z = z, t = now }
		return false
	end
	return now - old.t >= Rules.WAIT
end

function Hub:FindJob()
	local chests
	local ignored, platform = self:GetIgnored(), self.inst:GetCurrentPlatform()
	for _, item in ipairs(Rules.GetItems(self.inst, self.version.range)) do
		if (claimed[item] == nil or not claimed[item]:IsValid()) and Rules.CanTake(item, ignored)
			and item:GetCurrentPlatform() == platform and self:IsSettled(item) then
			chests = chests or Rules.GetChests(self.inst, self.version.range)
			if #chests == 0 then
				return
			end
			local chest = Rules.FindChest(item, chests)
			if chest ~= nil then
				return item, chest
			end
		end
	end
end

-- Guarda o que couber; o resto volta ao chão ali mesmo
local function Store(item, chest)
	local c = chest.components.container
	local size = item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
	local room = c:CanAcceptCount(item, size)
	if room <= 0 then
		return false
	end
	local part = room < size and item.components.stackable:Get(room) or item
	if not c:GiveItem(part, nil, chest:GetPosition(), false) and part:IsValid() and not part.components.inventoryitem:IsHeld() then
		if part ~= item then
			part.Transform:SetPosition(chest.Transform:GetWorldPosition())
			part.components.inventoryitem:OnDropped(true)
		end
		return false
	end
	return true
end

local function IsLoose(item)
	return item ~= nil and item:IsValid() and not item:IsInLimbo() and item.components.inventoryitem ~= nil and not item.components.inventoryitem:IsHeld()
end

-- Devolve o item ao normal, onde quer que esteja
local function Release(drone)
	local item = drone.item
	drone.item = nil
	if item ~= nil then
		claimed[item] = nil
		if drone.holding and item:IsValid() then
			item:RemoveTag("NOCLICK")
			if IsLoose(item) then
				local x, _, z = item.Transform:GetWorldPosition()
				if item.Physics ~= nil then
					item.Physics:SetActive(true)
					item.Physics:Teleport(x, .5, z)
				else
					item.Transform:SetPosition(x, 0, z)
				end
				item.components.inventoryitem:SetLanded(false, true)
			end
		end
	end
	drone.holding = false
end

local function Hold(drone)
	local item = drone.item
	drone.holding = true
	item:AddTag("NOCLICK")
	if item.Physics ~= nil then
		item.Physics:Stop()
		item.Physics:SetActive(false)
	end
	item.components.inventoryitem:SetLanded(false, false)
	drone.SoundEmitter:PlaySound("dontstarve/HUD/collect_resource", nil, .4)
end

local function FlyTo(self, drone, pt, near)
	local x, _, z = drone.Transform:GetWorldPosition()
	local dx, dz = pt.x - x, pt.z - z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist <= near then
		drone.Physics:Stop()
		return true
	end
	drone.Transform:SetRotation(math.atan2(-dz, dx) * RADIANS)
	drone.Physics:SetMotorVel(math.min(self.version.speed, math.max(1.5, dist * 4)), 0, 0)
	return false
end

function Hub:Send(drone, item, chest)
	drone.item, drone.chest, drone.holding, drone.started = item, chest, false, GetTime()
	claimed[item] = self.inst
end

function Hub:UpdateDrone(drone)
	local item = drone.item
	if item ~= nil then
		local gone = not IsLoose(item) or (drone.holding and item:HasTag("fire")) or not self.on
		if gone or GetTime() - drone.started > GIVE_UP then
			Release(drone)
		elseif not drone.holding then
			if FlyTo(self, drone, item:GetPosition(), ARRIVE) then
				Hold(drone)
				drone.started = GetTime()
			end
		else
			local chest = drone.chest
			if chest == nil or not chest:IsValid() or chest:HasTag("burnt") or not chest.components.container:CanAcceptCount(item, 1) or chest.components.container:CanAcceptCount(item, 1) <= 0 then
				drone.chest = Rules.FindChest(item, Rules.GetChests(self.inst, self.version.range))
				if drone.chest == nil then
					Release(drone)
				end
			elseif FlyTo(self, drone, chest:GetPosition(), ARRIVE + chest:GetPhysicsRadius(0)) then
				item:RemoveTag("NOCLICK")
				if Store(item, chest) then
					drone.SoundEmitter:PlaySound("dontstarve/wilson/chest_close", nil, .3)
				end
				Release(drone)
			end
		end
	end
	if drone.item == nil then
		local home = self.inst:GetPosition()
		local angle = (drone.index / self.version.drones) * TWOPI
		FlyTo(self, drone, Vector3(home.x + math.cos(angle) * 1.4, 0, home.z + math.sin(angle) * 1.4), .3)
	end
end

function Hub:SpawnDrones()
	local x, _, z = self.inst.Transform:GetWorldPosition()
	for i = 1, self.version.drones do
		if self.drones[i] == nil or not self.drones[i]:IsValid() then
			local drone = SpawnPrefab(self.version.drone)
			drone.index = i
			drone.Transform:SetPosition(x, 0, z)
			drone:DoPeriodicTask(.1, function() self:UpdateDrone(drone) end, math.random() * .1)
			drone.components.updatelooper:AddOnUpdateFn(function() -- o item vai pendurado embaixo
				if drone.holding and IsLoose(drone.item) then
					local dx, _, dz = drone.Transform:GetWorldPosition()
					drone.item.Transform:SetPosition(dx, HOLD_HEIGHT, dz)
				end
			end)
			drone:ListenForEvent("onremove", function() Release(drone) end)
			self.drones[i] = drone
		end
	end
end

function Hub:RemoveDrones()
	for i, drone in pairs(self.drones) do
		self.drones[i] = nil
		if drone:IsValid() then
			drone:Remove() -- solta o item no onremove
		end
	end
end

function Hub:Update()
	self.ticks = self.ticks + 1
	if self.inst:HasTag("burnt") then
		self:RemoveDrones()
		self.task:Cancel()
		return
	elseif self.inst:IsAsleep() then
		self:RemoveDrones()
		if self.on and self.ticks % FAR_TICKS == 0 then
			local item, chest = self:FindJob()
			if item ~= nil then
				Store(item, chest)
			end
		end
		return
	end
	self:SpawnDrones()
	if self.on then
		for _, drone in ipairs(self.drones) do
			if drone.item == nil then
				local item, chest = self:FindJob()
				if item == nil then
					break
				end
				self:Send(drone, item, chest)
			end
		end
	end
end

function Hub:SetOn(on)
	self.on = on
	self.inst._wunny_on:set(on)
end

function Hub:OnSave()
	return { off = not self.on or nil }
end

function Hub:OnLoad(data)
	if data ~= nil and data.off then
		self:SetOn(false)
	end
end

function Hub:OnRemoveEntity()
	self:RemoveDrones()
end

return Hub
