--[[
	ENFERMARIA: coelho ferido vai sozinho até a tenda e fica do lado dela até se curar.

	Aqui fica o lado do coelho: um nó na árvore de comportamento, instalado pelo wunny_bunnykit.lua
	logo abaixo do nó das ordens. O remédio (cenoura ou mel) e a cura em si são da tenda, em
	prefabs/wunny_bunnystructures.lua. Números em TUNING.WUNNY_KIT.CLINIC.
]]

local CLINIC = TUNING.WUNNY_KIT.CLINIC
local TAGS = { "wunny_clinic" }
local NO_TAGS = { "INLIMBO", "burnt", "fire" }

-- Os que se tratam: o exército e o guarda da torre.
local PATIENTS = {
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman",
	"ultrabunnyman", "containerbunnyman", "bunnyman", "wunny_guardbunnyman", "wunny_gardenerbunnyman",
}

local function IsBusyFighting(bunny)
	local combat = bunny.components.combat
	return combat:HasTarget() -- muito ferido e sem apanhar há pouco, ele larga a briga
		and (bunny.components.health:GetPercent() > CLINIC.retreat or GetTime() - combat.lastwasattackedtime < CLINIC.calm)
end

local function IsUsable(clinic, bunny)
	if not (clinic:IsValid() and clinic.HasMedicine ~= nil and clinic:HasMedicine() and clinic:HasRoomFor(bunny))
		or (bunny._wunny_noclinic ~= nil and GetTime() < bunny._wunny_noclinic) then
		return false
	end
	-- Seguindo alguém que foi embora: vai junto.
	local leader = bunny.components.follower ~= nil and bunny.components.follower:GetLeader() or nil
	return leader == nil or not leader.isplayer or leader:IsNear(clinic, CLINIC.leader_range)
end

-- A tenda para onde este coelho deve ir agora, ou nil.
local function GetClinic(bunny)
	local health = bunny.components.health
	local order = bunny._wunny_order
	local clinic = bunny._wunny_clinic
	bunny._wunny_clinic = nil
	if bunny:HasTag("wunny_farmbunny") or health:IsDead() or health.takingfiredamage or bunny.vampire or IsBusyFighting(bunny)
		or (bunny.components.hauntable ~= nil and bunny.components.hauntable.panic)
		or (order ~= nil and (order.type == "follow" or order.type == "stay"))
		-- quem já está em tratamento só sai curado
		or health:GetPercent() >= (clinic ~= nil and 1 or CLINIC.seek) then
		return nil
	end
	if clinic == nil or not IsUsable(clinic, bunny) or not bunny:IsNear(clinic, CLINIC.range + 5) then
		local x, y, z = bunny.Transform:GetWorldPosition()
		clinic = nil
		for _, ent in ipairs(TheSim:FindEntities(x, y, z, CLINIC.range, TAGS, NO_TAGS)) do -- já vem do mais perto
			if IsUsable(ent, bunny) then
				clinic = ent
				break
			end
		end
	end
	bunny._wunny_clinic = clinic
	return clinic
end

local HealNode = Class(BehaviourNode, function(self, inst)
	BehaviourNode._ctor(self, "WunnyClinic")
	self.inst = inst
end)

function HealNode:Halt()
	if self.moving then
		self.moving = nil
		self.inst.components.locomotor:Stop()
	end
end

function HealNode:Visit()
	local inst = self.inst
	local clinic = GetClinic(inst)
	if clinic == nil then
		self:Halt()
		self.deadline = nil
		self.status = FAILED
		return
	end
	self.status = RUNNING
	self:Sleep(.25)
	if inst.sg:HasStateTag("busy") then
		return
	elseif inst:IsNear(clinic, CLINIC.reach) then
		self:Halt()
		self.deadline = nil
	else
		self.deadline = self.deadline or GetTime() + CLINIC.travel_time
		if GetTime() > self.deadline then -- não consegue chegar (parede, água)
			inst._wunny_noclinic = GetTime() + 60
			return
		end
		self.moving = true
		inst.components.locomotor:GoToEntity(clinic, nil, true)
	end
end

local function Install(inst)
	local brainfn = inst.brainfn
	if brainfn == nil then
		return
	end
	inst:SetBrain(function()
		local brain = brainfn()
		local _OnStart = brain.OnStart
		brain.OnStart = function(self, ...)
			_OnStart(self, ...)
			local node = HealNode(self.inst)
			node.parent = self.bt.root
			table.insert(self.bt.root.children, 1, node)
		end
		return brain
	end)

	-- Bunnyman cochila de dia: em tratamento fica acordado (a tenda acorda quem dorme ferido).
	local sleeper = inst.components.sleeper
	if sleeper ~= nil then
		local _sleeptestfn, _waketestfn = sleeper.sleeptestfn, sleeper.waketestfn
		sleeper:SetSleepTest(function(...)
			return inst._wunny_clinic == nil and _sleeptestfn ~= nil and _sleeptestfn(...)
		end)
		sleeper:SetWakeTest(function(...)
			return inst._wunny_clinic ~= nil or _waketestfn == nil or _waketestfn(...)
		end)
	end
end

return {
	PATIENTS = PATIENTS,
	IsPatient = table.invert(PATIENTS),
	Install = Install,
	GetClinic = GetClinic,
}
