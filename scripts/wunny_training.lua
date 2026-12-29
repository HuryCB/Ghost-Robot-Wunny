--[[
	RINGUE: coelho livre perto do ringue treina com os colegas, gastando cenouras, e sobe de nível.

	Cada nível dá um pouco de vida e de dano para sempre (é salvo com ele; morreu, perdeu). Os
	coelhos que seguem a Wunny só treinam enquanto ela está por perto, e qualquer outra coisa
	(briga, ordem, tratamento, toca) vem antes: o treino continua depois de onde parou.

	Aqui fica o lado do coelho, um nó logo abaixo do da enfermaria. As vagas e as cenouras são do
	ringue, em prefabs/wunny_bunnystructures.lua. Números em TUNING.WUNNY_KIT.TRAINING.
]]

local TRAINING = TUNING.WUNNY_KIT.TRAINING
local TAGS = { "wunny_ring" }
local NO_TAGS = { "INLIMBO", "burnt", "fire" }

local TRAINEES = {
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman",
	"ultrabunnyman", "bunnyman",
}

local function GetLevel(bunny)
	return bunny._wunny_level or 0
end

-- keep: ao carregar o jogo a vida salva vem depois, então não há porcentagem a manter.
local function SetLevel(bunny, level, keep)
	local health = bunny.components.health
	local percent = health:GetPercent()
	health:SetMaxHealth(health.maxhealth + (level - GetLevel(bunny)) * TRAINING.health)
	if not keep then
		health:SetPercent(percent)
	end
	bunny._wunny_level = level
	bunny.components.combat.externaldamagemultipliers:SetModifier("wunny_training", 1 + level * TRAINING.damage)
end

local function Train(bunny, dt)
	bunny._wunny_trained = (bunny._wunny_trained or 0) + dt
	if bunny._wunny_trained >= TRAINING.seconds then
		bunny._wunny_trained = 0
		SetLevel(bunny, GetLevel(bunny) + 1)
		SpawnPrefab("carnival_confetti_fx").Transform:SetPosition(bunny.Transform:GetWorldPosition())
	end
end

-- Recebeu uma ordem. Quem foi chamado de volta não corre para o ringue de novo logo em seguida.
local function Interrupt(bunny, called)
	bunny._wunny_ring = nil
	bunny._wunny_notrain = called and GetTime() + TRAINING.called or nil
end

local function CanTrain(bunny)
	local health = bunny.components.health
	if bunny:HasTag("wunny_farmbunny") or GetLevel(bunny) >= TRAINING.max_level or health:IsDead() or health.takingfiredamage or bunny.vampire
		or health:GetPercent() < TRAINING.min_health or bunny.components.combat:HasTarget()
		or bunny._wunny_order ~= nil or bunny._wunny_burrowed
		or (bunny._wunny_notrain ~= nil and GetTime() < bunny._wunny_notrain)
		or (bunny.components.hauntable ~= nil and bunny.components.hauntable.panic) then
		return false
	end
	local leader = bunny.components.follower:GetLeader()
	return leader == nil or leader.prefab == "wunny"
end

-- O ringue em que este coelho deve treinar agora, ou nil.
local function GetRing(bunny)
	local ring = bunny._wunny_ring
	bunny._wunny_ring = nil
	if not CanTrain(bunny) then
		return nil
	end
	local leader = bunny.components.follower:GetLeader()
	local function usable(ent)
		return ent:IsValid() and ent.GetSeat ~= nil and not ent:HasTag("burnt")
			and (leader == nil or leader:IsNear(ent, TRAINING.leader_range))
			and ent:HasFood(bunny) and ent:GetSeat(bunny) ~= nil
	end
	if ring == nil or not usable(ring) then
		local x, y, z = bunny.Transform:GetWorldPosition()
		ring = nil
		for _, ent in ipairs(TheSim:FindEntities(x, y, z, TRAINING.range, TAGS, NO_TAGS)) do
			if usable(ent) then
				ring = ent
				break
			end
		end
	end
	bunny._wunny_ring = ring
	bunny._wunny_ringtime = GetTime()
	return ring
end

local TrainNode = Class(BehaviourNode, function(self, inst)
	BehaviourNode._ctor(self, "WunnyTraining")
	self.inst = inst
end)

function TrainNode:Halt()
	if self.moving then
		self.moving = nil
		self.inst.components.locomotor:Stop()
	end
end

function TrainNode:Spar(partner)
	local inst = self.inst
	inst.sg:GoToState("wunny_order", {
		anim = "atk",
		fn = function()
			inst.SoundEmitter:PlaySound("dontstarve/wilson/attack_whoosh")
			if partner ~= nil and partner:IsValid() and not partner.sg:HasStateTag("busy") and not partner.components.health:IsDead() then
				partner.sg:GoToState("wunny_order", { anim = "hit", fn = function() end })
			end
		end,
	})
end

function TrainNode:Visit()
	local inst = self.inst
	local ring = GetRing(inst)
	if ring == nil then
		self:Halt()
		self.last = nil
		self.status = FAILED
		return
	end
	self.status = RUNNING
	self:Sleep(.2)

	local seat, partner = ring:GetSeat(inst)
	local now = GetTime()
	if self.last ~= nil and now - self.last > 1.5 then
		self.last = nil -- esteve fora (briga, toca): volta ao lugar, e esse tempo não conta
	end
	if self.last ~= nil or inst:GetDistanceSqToPoint(seat) < .25 then
		self:Halt()
		if inst:GetDistanceSqToPoint(seat) > 2.25 then
			self.last = nil -- empurrado para fora do lugar
			return
		end
		if self.last ~= nil and ring:TakeFood(inst, now - self.last) then
			Train(inst, now - self.last)
		end
		self.last = now
		if not inst.sg:HasStateTag("busy") then
			inst:FacePoint(partner ~= nil and partner:GetPosition() or ring:GetCenter())
			if now >= (self.next_blow or 0) then
				self.next_blow = now + GetRandomMinMax(TRAINING.blow_min, TRAINING.blow_max)
				self:Spar(partner)
			end
		end
	elseif not inst.sg:HasStateTag("busy") then
		self.moving = true
		inst.components.locomotor:GoToPoint(seat, nil, true)
	end
end

local function Install(inst)
	local brainfn = inst.brainfn
	if brainfn == nil or inst.components.follower == nil then
		return
	end
	inst:SetBrain(function()
		local brain = brainfn()
		local _OnStart = brain.OnStart
		brain.OnStart = function(self, ...)
			_OnStart(self, ...)
			local node = TrainNode(self.inst)
			node.parent = self.bt.root
			table.insert(self.bt.root.children, 1, node)
		end
		return brain
	end)

	local sleeper = inst.components.sleeper
	if sleeper ~= nil then
		local _sleeptestfn = sleeper.sleeptestfn
		sleeper:SetSleepTest(function(...)
			return inst._wunny_ring == nil and _sleeptestfn ~= nil and _sleeptestfn(...)
		end)
	end

	local _OnSave, _OnPreLoad = inst.OnSave, inst.OnPreLoad
	inst.OnSave = function(_, data)
		data.wunny_level, data.wunny_trained = inst._wunny_level, inst._wunny_trained
		if _OnSave ~= nil then
			return _OnSave(inst, data)
		end
	end
	-- Antes dos componentes: a vida máxima já tem de estar certa quando a vida salva entrar.
	inst.OnPreLoad = function(_, data, ...)
		if _OnPreLoad ~= nil then
			_OnPreLoad(inst, data, ...)
		end
		if data ~= nil and data.wunny_level ~= nil then
			SetLevel(inst, math.min(data.wunny_level, TRAINING.max_level), true)
		end
		inst._wunny_trained = data ~= nil and data.wunny_trained or nil
	end
end

return {
	TRAINEES = TRAINEES,
	Install = Install,
	GetLevel = GetLevel,
	SetLevel = SetLevel,
	GetRing = GetRing,
	Interrupt = Interrupt,
}
