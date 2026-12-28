--[[
	JARDINEIRO DA HORTA: cuida da terra arada em volta da horta, uma tarefa por vez e com descanso
	entre elas (TUNING.WUNNY_KIT.GARDEN). Colhe, tira erva daninha, rega o que está seco, conversa
	com as plantas, ara e planta as sementes guardadas na horta, onde também deixa a colheita.

	De propósito ele não aduba e não toca nas plantas gigantes: isso continua com a Wunny.
]]

require "behaviours/wander"
require "behaviours/leash"
require "behaviours/panic"
require "behaviours/runaway"

local BrainCommon = require("brains/braincommon")
local Blessing = require("wunny_blessing")
local PLANT_DEFS = require("prefabs/farm_plant_defs").PLANT_DEFS

local GARDEN = TUNING.WUNNY_KIT.GARDEN
local REACH = 1.6
local STUCK_TIME = 10
local FULL = 4 -- pilhas que carrega antes de voltar à horta
local TILL = 1.3 -- espaço entre covas: 3 x 3 por quadrado de terra

local PLANT_TAGS = { "farm_plant" }
local PLANT_CANT_TAGS = { "INLIMBO", "fire", "burnt" }
local SOIL_TAGS = { "soil" }
local SOIL_CANT_TAGS = { "NOBLOCK", "NOCLICK", "INLIMBO" }
local HUNTERS = { oneoftags = { "hostile", "monster" }, notags = { "player", "INLIMBO", "companion", "manrabbit" } }

local function GetPost(inst)
	return inst.components.knownlocations:GetLocation("home")
end

-- A horta, enquanto estiver de pé.
local function GetGarden(inst)
	local home = inst.components.homeseeker ~= nil and inst.components.homeseeker.home or nil
	return home ~= nil and home:IsValid() and home.components.container ~= nil and not home:HasTag("burnt") and home or nil
end

--------------------------------------------------------------------------------
-- Tarefas: { pos, fn, valid }
--------------------------------------------------------------------------------
local function GetCargo(inst)
	local cargo = {}
	for _, item in pairs(inst.components.inventory.itemslots) do
		table.insert(cargo, item)
	end
	return cargo
end

local function DeliverJob(inst, garden)
	return {
		pos = garden:GetPosition(),
		reach = REACH + garden:GetPhysicsRadius(0),
		fn = function()
			for _, item in ipairs(GetCargo(inst)) do
				inst.components.inventory:RemoveItem(item, true)
				garden.components.container:GiveItem(item, nil, garden:GetPosition()) -- cheia: cai ao lado
			end
			garden:OnStored()
		end,
	}
end

local function PlantJob(plant, valid, fn)
	return {
		pos = plant:GetPosition(),
		key = plant,
		valid = function() return plant:IsValid() and valid(plant) end,
		fn = fn,
	}
end

local function IsRipe(plant)
	local pickable = plant.components.pickable
	return pickable ~= nil and pickable:CanBePicked() and not plant.is_oversized and not plant:HasTag("weed")
end

local function IsWeed(plant)
	return plant:HasTag("weed") and plant.components.workable ~= nil and plant.components.workable:CanBeWorked()
end

local function IsDry(plant)
	return not plant:HasTag("weed") and plant.components.farmsoildrinker ~= nil
		and not TheWorld.components.farming_manager:IsSoilMoistAtPoint(plant.Transform:GetWorldPosition())
end

local function IsLonely(plant)
	return not plant:HasTag("weed") and plant.components.farmplanttendable ~= nil and plant.components.farmplanttendable.tendable
end

-- Prefere semente da estação.
local function FindSeed(garden)
	local any
	for _, item in ipairs(garden.components.container:FindItems(function(item) return item.components.farmplantable ~= nil end)) do
		local def = PLANT_DEFS[string.gsub(item.prefab, "_seeds$", "")]
		if def ~= nil and def.good_seasons ~= nil and def.good_seasons[TheWorld.state.season] then
			return item
		end
		any = any or item
	end
	return any
end

local function FindTillSpot(inst, post, ignore)
	local map = TheWorld.Map
	local best, bestdist
	local tiles = math.ceil(GARDEN.range / TILE_SCALE)
	for i = -tiles, tiles do
		for j = -tiles, tiles do
			local cx, _, cz = map:GetTileCenterPoint(post.x + i * TILE_SCALE, 0, post.z + j * TILE_SCALE)
			if cx ~= nil and map:IsFarmableSoilAtPoint(cx, 0, cz) then
				for a = -1, 1 do
					for b = -1, 1 do
						local pt = Vector3(cx + a * TILL, 0, cz + b * TILL)
						local dist = inst:GetDistanceSqToPoint(pt)
						if distsq(pt, post) <= GARDEN.range * GARDEN.range and (best == nil or dist < bestdist)
							and ignore[tostring(pt)] == nil and map:CanTillSoilAtPoint(pt.x, 0, pt.z, false) then
							best, bestdist = pt, dist
						end
					end
				end
			end
		end
	end
	return best
end

local function FindJob(inst, garden, ignore)
	local post = garden:GetPosition()
	local cargo = #GetCargo(inst)
	if cargo >= FULL then
		return DeliverJob(inst, garden)
	end

	local plants = TheSim:FindEntities(post.x, 0, post.z, GARDEN.range, PLANT_TAGS, PLANT_CANT_TAGS)
	local x, _, z = inst.Transform:GetWorldPosition()
	table.sort(plants, function(a, b) return a:GetDistanceSqToPoint(x, 0, z) < b:GetDistanceSqToPoint(x, 0, z) end)
	local function First(test)
		for _, plant in ipairs(plants) do
			if ignore[plant] == nil and test(plant) then
				return plant
			end
		end
	end

	local plant = First(IsRipe)
	if plant ~= nil then
		return PlantJob(plant, IsRipe, function()
			local picked, loot = plant.components.pickable:Pick(inst)
			if picked then
				Blessing.OnHarvest(inst, loot)
			end
		end)
	elseif cargo > 0 then
		return DeliverJob(inst, garden)
	end

	plant = First(IsWeed)
	if plant ~= nil then
		return PlantJob(plant, IsWeed, function() plant.components.workable:WorkedBy(inst, 1) end)
	end
	plant = First(IsDry)
	if plant ~= nil then
		return PlantJob(plant, IsDry, function()
			local px, py, pz = plant.Transform:GetWorldPosition()
			TheWorld.components.farming_manager:AddSoilMoistureAtPoint(px, py, pz, GARDEN.water)
			inst.SoundEmitter:PlaySound("farming/common/watering_can/use")
		end)
	end
	plant = First(IsLonely)
	if plant ~= nil then
		return PlantJob(plant, IsLonely, function() plant.components.farmplanttendable:TendTo(inst) end)
	end

	if FindSeed(garden) == nil then
		return nil
	end
	for _, soil in ipairs(TheSim:FindEntities(post.x, 0, post.z, GARDEN.range, SOIL_TAGS, SOIL_CANT_TAGS)) do
		if ignore[soil] == nil then
			return PlantJob(soil, function() return soil:HasTag("soil") and FindSeed(garden) ~= nil end, function()
				local seed = garden.components.container:RemoveItem(FindSeed(garden))
				if not seed.components.farmplantable:Plant(soil, inst) then
					garden.components.container:GiveItem(seed)
				end
			end)
		end
	end
	local spot = FindTillSpot(inst, post, ignore)
	return spot ~= nil and {
		pos = spot,
		key = tostring(spot),
		valid = function() return TheWorld.Map:CanTillSoilAtPoint(spot.x, 0, spot.z, false) end,
		fn = function()
			TheWorld.Map:CollapseSoilAtPoint(spot.x, 0, spot.z)
			SpawnPrefab("farm_soil").Transform:SetPosition(spot.x, 0, spot.z)
			inst.SoundEmitter:PlaySound("dontstarve/wilson/dig")
		end,
	} or nil
end

--------------------------------------------------------------------------------
-- Nó: anda até a tarefa, faz, descansa
--------------------------------------------------------------------------------
local WorkNode = Class(BehaviourNode, function(self, inst)
	BehaviourNode._ctor(self, "WunnyGardening")
	self.inst = inst
	self.ignore = {} -- o que ele não conseguiu alcançar
	self.rest = 0
end)

function WorkNode:Quit()
	if self.moving then
		self.moving = nil
		self.inst.components.locomotor:Stop()
	end
	self.job = nil
	self.status = FAILED
end

function WorkNode:Visit()
	local inst = self.inst
	local garden = GetGarden(inst)
	if garden == nil or GetTime() < self.rest then
		return self:Quit()
	end
	if inst.sg:HasStateTag("busy") then
		self.status = RUNNING
		self:Sleep(.2)
		return
	end

	local job = self.job
	if job == nil or (job.valid ~= nil and not job.valid()) then
		job = FindJob(inst, garden, self.ignore)
		if job == nil then
			self.rest = GetTime() + GARDEN.rest * 2
			return self:Quit()
		end
		self.job, self.deadline = job, GetTime() + STUCK_TIME
	end

	self.status = RUNNING
	self:Sleep(.2)
	local reach = job.reach or REACH
	if inst:GetDistanceSqToPoint(job.pos) <= reach * reach then
		self:Quit()
		self.rest = GetTime() + GARDEN.rest
		inst:FacePoint(job.pos)
		inst.sg:GoToState("wunny_order", {
			anim = "pig_pickup",
			fn = function()
				if garden:IsValid() and garden.components.container ~= nil and (job.valid == nil or job.valid()) then
					job.fn()
				end
			end,
		})
	elseif GetTime() > self.deadline then
		if job.key ~= nil then
			self.ignore[job.key] = true
			inst:DoTaskInTime(60, function() self.ignore[job.key] = nil end)
		else
			self.rest = GetTime() + STUCK_TIME
		end
		self:Quit()
	else
		self.moving = true
		inst.components.locomotor:GoToPoint(job.pos, nil, true)
	end
end

--------------------------------------------------------------------------------

local GardenerBrain = Class(Brain, function(self, inst)
	Brain._ctor(self, inst)
end)

function GardenerBrain:OnStart()
	local inst = self.inst
	self.bt = BT(inst, PriorityNode({
		BrainCommon.PanicWhenScared(inst, .25, "RABBIT_PANICBOSS"),
		WhileNode(function() return inst.components.hauntable ~= nil and inst.components.hauntable.panic end, "PanicHaunted", Panic(inst)),
		WhileNode(function() return inst.components.health.takingfiredamage end, "OnFire", Panic(inst)),
		RunAway(inst, HUNTERS, 6, 10),
		WorkNode(inst),
		Leash(inst, GetPost, GARDEN.range + 2, 3, true),
		Wander(inst, GetPost, 5),
	}, .5))
end

return GardenerBrain
