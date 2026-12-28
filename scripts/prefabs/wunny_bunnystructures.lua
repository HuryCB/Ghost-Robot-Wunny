-- Torre de guarda, armaria, comedouro, lampião e enfermaria (números e receitas em wunny_bunnykit.lua).

require "prefabutil"
require "worldsettingsutil"

local KIT = TUNING.WUNNY_KIT

--------------------------------------------------------------------------------
-- O que elas têm em comum
--------------------------------------------------------------------------------
local function OnHammered(inst)
	if inst.components.burnable ~= nil and inst.components.burnable:IsBurning() then
		inst.components.burnable:Extinguish()
	end
	inst.components.lootdropper:DropLoot()
	if inst.components.container ~= nil then
		inst.components.container:DropEverything()
	end
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial(inst._material)
	inst:Remove()
end

local function OnHit(inst)
	if not inst:HasTag("burnt") then
		inst.AnimState:PlayAnimation("hit")
		inst.AnimState:PushAnimation("idle")
	end
end

local function OnBuilt(inst)
	inst.AnimState:PlayAnimation("place")
	inst.AnimState:PushAnimation("idle")
	inst.SoundEmitter:PlaySound("dontstarve/common/rabbit_hutch_craft")
end

local function OnSave(inst, data)
	if inst:HasTag("burnt") or (inst.components.burnable ~= nil and inst.components.burnable:IsBurning()) then
		data.burnt = true
	end
end

local function OnLoad(inst, data)
	if data ~= nil and data.burnt and inst.components.burnable ~= nil then
		inst.components.burnable.onburnt(inst)
	end
end

local function MakeStructure(name, def)
	local function fn()
		local inst = CreateEntity()
		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddMiniMapEntity()
		inst.entity:AddNetwork()

		MakeObstaclePhysics(inst, def.radius)
		inst.MiniMapEntity:SetIcon(name .. ".tex")

		inst.AnimState:SetBank(def.bank)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("idle", true)
		if def.hide ~= nil then
			inst.AnimState:Hide(def.hide)
		end

		inst:AddTag("structure")
		if def.common ~= nil then
			def.common(inst)
		end
		MakeSnowCoveredPristine(inst)

		inst.entity:SetPristine()
		if not TheWorld.ismastersim then
			return inst
		end

		inst._material = def.material
		inst:AddComponent("inspectable")
		inst:AddComponent("lootdropper")
		inst:AddComponent("workable")
		inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
		inst.components.workable:SetWorkLeft(4)
		inst.components.workable:SetOnFinishCallback(OnHammered)
		inst.components.workable:SetOnWorkCallback(OnHit)
		inst:ListenForEvent("onbuilt", OnBuilt)

		inst.OnSave = OnSave
		inst.OnLoad = OnLoad

		def.master(inst)

		if def.material == "wood" then
			MakeMediumBurnable(inst, nil, nil, true)
			MakeMediumPropagator(inst)
		end
		MakeHauntableWork(inst)
		MakeSnowCovered(inst)
		return inst
	end

	local assets = { Asset("ANIM", "anim/" .. name .. ".zip"), Asset("ANIM", "anim/" .. def.bank .. ".zip") }
	return Prefab(name, fn, assets, def.prefabs),
		MakePlacer(name .. "_placer", def.bank, name, def.placer, nil, nil, nil, nil, nil, nil,
			function(inst)
				inst.AnimState:Hide("UPGRADED") -- armaria
				inst.AnimState:Hide("flag") -- torre: só com rei
			end)
end

local function IsWorking(inst)
	return not inst:HasTag("burnt") and not (inst.components.burnable ~= nil and inst.components.burnable:IsBurning())
end

--------------------------------------------------------------------------------
-- Torre: um guarda por torre; a bandeira sobe enquanto houver rei
--------------------------------------------------------------------------------
local function UpdateFlag(inst, instant)
	local king = require("wunny_globalfunctions").HasLivingKing()
	if inst._flag == king or inst:HasTag("burnt") then
		return
	end
	inst._flag = king
	if king then
		inst.AnimState:Show("flag")
	end
	if instant then
		if not king then
			inst.AnimState:Hide("flag")
		end
	else
		inst.AnimState:PlayAnimation(king and "flagup" or "flagdown")
		inst.AnimState:PushAnimation("idle", true)
	end
end

local tower = {
	bank = "merm_guard_tower", placer = "idle", radius = 1, material = "wood",
	prefabs = { "wunny_guardbunnyman", "collapse_small" },
	master = function(inst)
		inst:AddComponent("spawner")
		WorldSettings_Spawner_SpawnDelay(inst, KIT.GUARD.respawn, TUNING.RABBITHOUSE_ENABLED)
		inst.components.spawner:Configure("wunny_guardbunnyman", KIT.GUARD.respawn)
		inst.OnPreLoad = function(_, data)
			WorldSettings_Spawner_PreLoad(inst, data, KIT.GUARD.respawn)
		end
		-- Guarda perdido sem avisar a torre: recomeça a contagem em vez de ficar vazia para sempre.
		inst:DoTaskInTime(1, function()
			local spawner = inst.components.spawner
			if spawner ~= nil and spawner.child == nil and not spawner:IsSpawnPending() then
				spawner:SpawnWithDelay(spawner.delay)
			end
		end)

		inst:ListenForEvent("onbunnykingcreated", function() UpdateFlag(inst) end, TheWorld)
		inst:ListenForEvent("onbunnykingdestroyed", function() UpdateFlag(inst) end, TheWorld)
		inst:ListenForEvent("animover", function()
			if inst._flag == false and inst.AnimState:IsCurrentAnimation("flagdown") then
				inst.AnimState:Hide("flag")
			end
		end)
		UpdateFlag(inst, true)
	end,
}

--------------------------------------------------------------------------------
-- Armaria: veste quem está por perto com espaço vazio
--------------------------------------------------------------------------------
local BUNNY_TAGS = { "manrabbit" }
local NO_TAGS = { "INLIMBO" }

local function DressNearby(inst)
	if not IsWorking(inst) or inst.components.container:IsEmpty() or inst.components.container:IsOpen() then
		return
	end
	local Outfit = require("wunny_outfit")
	local x, y, z = inst.Transform:GetWorldPosition()
	local used = false
	for _, bunny in ipairs(TheSim:FindEntities(x, y, z, KIT.ARMORY.range, BUNNY_TAGS, NO_TAGS)) do
		if Outfit.DressFromContainer(bunny, inst.components.container) > 0 then
			used = true
		end
	end
	if used then
		inst.AnimState:PlayAnimation("use")
		inst.AnimState:PushAnimation("idle", true)
		inst.SoundEmitter:PlaySound("dontstarve/common/rabbit_hutch_door")
	end
end

local armory = {
	bank = "merm_armory", placer = "placer", radius = .5, material = "wood", hide = "UPGRADED",
	prefabs = { "collapse_small" },
	master = function(inst)
		inst:AddComponent("container")
		inst.components.container:WidgetSetup("wunny_bunnyarmory")
		inst:DoPeriodicTask(KIT.ARMORY.period, DressNearby, math.random() * KIT.ARMORY.period)
	end,
}

--------------------------------------------------------------------------------
-- Comedouro: adianta o relógio das casas de coelho em volta
--------------------------------------------------------------------------------
local SPAWN_TIMER = "Spawner_SpawnDelay" -- nome usado por worldsettingsutil
local HOUSE_TAGS = { "structure" }
local PILE = { 1, 3, 8, 16, 28, 40 } -- cenouras para mostrar cada camada do monte

local function CountCarrots(inst)
	local _, count = inst.components.container:Has("carrot", 1)
	return count
end

local function UpdatePile(inst)
	if inst.components.container ~= nil then
		local count = CountCarrots(inst)
		for i, needed in ipairs(PILE) do
			if count >= needed then
				inst.AnimState:Show("kelp_" .. i)
			else
				inst.AnimState:Hide("kelp_" .. i)
			end
		end
	end
end

local function FeedHouses(inst)
	UpdatePile(inst)
	if not IsWorking(inst) then
		return
	end
	local container = inst.components.container
	-- cenoura estragada vira comida podre e trancaria o espaço
	container:DropEverythingByFilter(function(_, item) return item.prefab ~= "carrot" end)

	local Outfit = require("wunny_outfit")
	local saved = KIT.FEEDER.period * KIT.FEEDER.boost
	local x, y, z = inst.Transform:GetWorldPosition()
	for _, house in ipairs(TheSim:FindEntities(x, y, z, KIT.FEEDER.range, HOUSE_TAGS, NO_TAGS)) do
		local spawner, timer = house.components.spawner, house.components.worldsettingstimer
		if spawner ~= nil and timer ~= nil and Outfit.IsArmyPrefab(spawner.childname)
			and timer:ActiveTimerExists(SPAWN_TIMER) and not timer:IsPaused(SPAWN_TIMER)
			and house._wunny_fed ~= GetTick() then -- dois comedouros não somam
			if (inst._meal or 0) <= 0 then
				if CountCarrots(inst) == 0 then
					return
				end
				container:ConsumeByName("carrot", 1)
				inst._meal = (inst._meal or 0) + KIT.FEEDER.seconds_per_carrot
			end
			inst._meal = inst._meal - saved
			house._wunny_fed = GetTick()
			timer:SetTimeLeft(SPAWN_TIMER, timer:GetTimeLeft(SPAWN_TIMER) - saved)
		end
	end
end

local feeder = {
	bank = "offering_pot", placer = "placer", radius = .5, material = "stone",
	prefabs = { "collapse_small" },
	master = function(inst)
		inst:AddComponent("container")
		inst.components.container:WidgetSetup("wunny_carrotfeeder")
		inst:AddComponent("preserver")
		inst.components.preserver:SetPerishRateMultiplier(KIT.FEEDER.perish)
		inst:ListenForEvent("itemget", UpdatePile)
		inst:ListenForEvent("itemlose", UpdatePile)
		inst.components.container.onclosefn = UpdatePile -- somar a uma pilha não avisa o container
		UpdatePile(inst)
		inst:DoPeriodicTask(KIT.FEEDER.period, FeedHouses)

		inst.OnSave = function(_, data) data.meal = inst._meal end
		inst.OnLoad = function(_, data) inst._meal = data ~= nil and data.meal or nil end
	end,
}

--------------------------------------------------------------------------------
-- Lampião: acende sozinho no escuro e só então gasta cenoura
--------------------------------------------------------------------------------
local function UpdateLantern(inst)
	local fueled = inst.components.fueled
	local lit = not TheWorld.state.isday and not fueled:IsEmpty() -- na caverna nunca é dia
	if lit then
		fueled:StartConsuming()
	else
		fueled:StopConsuming()
	end
	if lit == (inst._fire ~= nil) then
		return
	end
	inst.Light:Enable(lit)
	if lit then
		inst._fire = SpawnPrefab("torchfire")
		inst._fire.entity:SetParent(inst.entity)
		inst._fire.entity:AddFollower()
		inst._fire.Follower:FollowSymbol(inst.GUID, "firefx")
		inst._fire:AttachLightTo(inst)
	else
		inst._fire:Remove()
		inst._fire = nil
	end
end

local lantern = {
	bank = "yotr_decor_2", placer = "placer", radius = .25, material = "stone",
	prefabs = { "torchfire", "collapse_small" },
	common = function(inst)
		inst.entity:AddLight()
		inst.Light:SetFalloff(.7)
		inst.Light:SetIntensity(.7)
		inst.Light:SetRadius(KIT.LANTERN.radius)
		inst.Light:SetColour(1, .72, .38)
		inst.Light:Enable(false)
	end,
	master = function(inst)
		local max = KIT.LANTERN.max_carrots * KIT.LANTERN.seconds_per_carrot
		inst:AddComponent("fueled")
		inst.components.fueled.fueltype = FUELTYPE.WUNNY_CARROT
		inst.components.fueled.accepting = true
		inst.components.fueled.maxfuel = max
		inst.components.fueled:InitializeFuelLevel(max / 2) -- vem com metade
		inst.components.fueled:SetDepletedFn(UpdateLantern)
		inst.components.fueled:SetTakeFuelFn(function()
			inst.SoundEmitter:PlaySound("dontstarve/common/fireAddFuel")
			UpdateLantern(inst)
		end)
		inst:WatchWorldState("isday", UpdateLantern)
		inst:DoTaskInTime(0, UpdateLantern)
	end,
}

--------------------------------------------------------------------------------
-- Enfermaria: cura quem veio se tratar (quem decide vir é o coelho, em wunny_clinic.lua)
--------------------------------------------------------------------------------
local CLINIC = KIT.CLINIC

local function IsMedicine(item)
	return CLINIC.medicine[item.prefab] ~= nil
end

local function HasMedicine(inst)
	return IsWorking(inst) and ((inst._dose or 0) > 0 or inst.components.container:FindItem(IsMedicine) ~= nil)
end

local function HasRoomFor(inst, bunny)
	local others = 0
	for patient in pairs(inst._patients) do
		if not patient:IsValid() or patient._wunny_clinic ~= inst or patient:IsInLimbo() then
			inst._patients[patient] = nil
		elseif patient ~= bunny then
			others = others + 1
		end
	end
	if others >= CLINIC.beds then
		return false
	end
	inst._patients[bunny] = true
	return true
end

local function TakeDose(inst)
	if (inst._dose or 0) <= 0 then
		local item = inst.components.container:FindItem(IsMedicine)
		if item == nil then
			return false
		end
		inst._dose = CLINIC.medicine[item.prefab]
		inst.components.container:RemoveItem(item):Remove() -- só um da pilha
	end
	return true
end

local function TreatPatients(inst)
	local container = inst.components.container
	if container ~= nil then -- o que estragou trancaria o espaço
		container:DropEverythingByFilter(function(_, item) return not IsMedicine(item) end)
	end
	if not HasMedicine(inst) then
		return
	end
	-- Quem dorme ferido não pensa: a tenda chama.
	local Clinic = require("wunny_clinic")
	local x, y, z = inst.Transform:GetWorldPosition()
	for _, bunny in ipairs(TheSim:FindEntities(x, y, z, CLINIC.range, BUNNY_TAGS, NO_TAGS)) do
		local sleeper = bunny.components.sleeper
		if sleeper ~= nil and sleeper:IsAsleep() and bunny.components.health ~= nil
			and bunny.components.health:GetPercent() < CLINIC.seek and Clinic.IsPatient[bunny.prefab]
			and Clinic.GetClinic(bunny) ~= nil then
			sleeper:WakeUp()
		end
	end

	local working = false
	for bunny in pairs(inst._patients) do
		if bunny:IsValid() and bunny._wunny_clinic == inst and bunny:IsNear(inst, CLINIC.reach + .5)
			and bunny.components.health:IsHurt() and not bunny.components.health:IsDead() then
			if not TakeDose(inst) then
				break
			end
			local heal = math.min(CLINIC.heal, inst._dose)
			inst._dose = inst._dose - heal
			bunny.components.health:DoDelta(heal, nil, inst.prefab)
			SpawnPrefab("spider_heal_target_fx").Transform:SetPosition(bunny.Transform:GetWorldPosition())
			working = true
		end
	end
	if working and not inst.AnimState:IsCurrentAnimation("enter") then
		inst.AnimState:PlayAnimation("enter")
		inst.AnimState:PushAnimation("idle", true)
	end
end

local clinic = {
	bank = "tent", placer = "idle", radius = 1, material = "wood",
	prefabs = { "collapse_small", "spider_heal_target_fx" },
	common = function(inst)
		inst:AddTag("wunny_clinic")
	end,
	master = function(inst)
		inst._patients = {}
		inst.HasMedicine = HasMedicine
		inst.HasRoomFor = HasRoomFor
		inst:AddComponent("container")
		inst.components.container:WidgetSetup("wunny_bunnyclinic")
		inst:AddComponent("preserver")
		inst.components.preserver:SetPerishRateMultiplier(CLINIC.perish)
		inst:DoPeriodicTask(CLINIC.period, TreatPatients)

		local _OnSave, _OnLoad = inst.OnSave, inst.OnLoad
		inst.OnSave = function(_, data)
			_OnSave(inst, data)
			data.dose = inst._dose
		end
		inst.OnLoad = function(_, data)
			inst._dose = data ~= nil and data.dose or nil
			_OnLoad(inst, data)
		end
	end,
}

local prefabs = {}
for name, def in pairs({
	wunny_bunnytower = tower, wunny_bunnyarmory = armory,
	wunny_carrotfeeder = feeder, wunny_carrotlantern = lantern, wunny_bunnyclinic = clinic,
}) do
	for _, prefab in ipairs({ MakeStructure(name, def) }) do
		table.insert(prefabs, prefab)
	end
end
return unpack(prefabs)
