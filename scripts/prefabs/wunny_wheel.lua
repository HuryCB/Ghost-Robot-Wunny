--[[
	Roda de coelho: gera energia para as máquinas da Wunny e da Winona, no lugar dos geradores.
	Ela guarda carga e só come uma cenoura quando a carga pede. Sem cenoura ninguém morre nem vai embora: o coelho dorme, e
	dormindo recupera sozinho um pouco de fôlego (FREE_LIMIT), que ele gasta correndo antes de descansar outra vez.
	Opção e receita em wunny_wheel.lua, na raiz; arte em tools/gen_automation_art.py.
]]
require "prefabutil"
local Machines = require("wunny_machines")

local BANK = "carrat_gym_speed"
local DAY = TUNING.TOTAL_DAY_TIME
local CAPACITY = DAY * 2 -- com carga 1 na rede
local CARROT = DAY / 4 -- quanto rende cada cenoura
local FREE_LIMIT, FREE_RATE = .25, CAPACITY * .25 / DAY -- sem comer: recupera 1/4 da roda em um dia dormindo
local WAKE_AT = .1
local PERIOD = .5

-- Cada aparência é um prefab com as mesmas regras. O que cada uma come está em wunny_wheel.lua e wunny_robotics.lua, na raiz.
local LOOKS = {
	{ name = "wunny_wheel", fx = "wood", eat = "dontstarve/creatures/together/bunnyman/eat", built = "dontstarve/common/rabbit_hutch_craft" },
	{ name = "wunny_robowheel", fx = "metal", eat = "dontstarve/common/fireAddFuel", built = "dontstarve/common/together/battery/place" },
}

local assets = {
	Asset("ANIM", "anim/wunny_wheel.zip"), Asset("ANIM", "anim/wunny_wheelrunner.zip"),
	Asset("ANIM", "anim/wunny_robowheel.zip"), Asset("ANIM", "anim/wunny_robowheelrunner.zip"),
	Asset("ANIM", "anim/yotc_carrat_gym_speed.zip"), Asset("ANIM", "anim/winona_battery_placement.zip"),
}
local RUNNER = { "carrat_tail", "carrat_ear", "carrat_leg", "carrat_feet", "carrat_body", "carrat_head", "carrat_whiskers", "carrat_eye" }

local function Notify(inst)
	inst.components.circuitnode:ForEachNode(function(_, node) node:PushEvent("engineeringcircuitchanged") end)
end

-- Quanto a rede puxa agora. Máquina parada não gasta, como com as habilidades da Winona.
local function UpdateLoad(inst)
	local total = 0
	if inst.components.fueled.consuming then
		inst.components.circuitnode:ForEachNode(function(_, node)
			local power, load = node.components.powerload, 1
			if power ~= nil then
				load = power:IsIdle() and 0 or power:GetLoad()
			end
			if load > 0 then
				local batteries = 0
				node.components.circuitnode:ForEachNode(function(_, battery)
					if battery.components.fueled ~= nil and battery.components.fueled.consuming then
						batteries = batteries + 1
					end
				end)
				total = total + load / math.max(1, batteries)
			end
		end)
	end
	inst.components.fueled.rate = total
end

local function OnCircuitChanged(inst)
	if inst._loadtask == nil then
		inst._loadtask = inst:DoTaskInTime(0, function()
			inst._loadtask = nil
			UpdateLoad(inst)
		end)
	end
end

local function SetRunning(inst, on, now)
	if inst._running == on then
		return
	end
	inst._running = on
	if on then
		inst.components.fueled:StartConsuming()
		inst.AnimState:PlayAnimation("active_pre")
		inst.AnimState:PushAnimation("active_loop", true)
		inst.SoundEmitter:PlaySound("dontstarve/common/together/battery/on_LP", "loop", .5)
	else
		inst.components.fueled:StopConsuming()
		inst.SoundEmitter:KillSound("loop")
		if now then
			inst.AnimState:PlayAnimation("idle_rat_sleeping", true)
		else
			inst.AnimState:PlayAnimation("active_pst")
			inst.AnimState:PushAnimation("idle_rat_sleep_pre", false)
			inst.AnimState:PushAnimation("idle_rat_sleeping", true)
		end
	end
	Notify(inst)
	UpdateLoad(inst)
end

local function Eat(inst)
	for slot, item in pairs(inst.components.container.slots) do
		local one = inst.components.container:RemoveItem(item, false)
		if one ~= nil then
			one:Remove()
			inst.components.fueled:DoDelta(CARROT)
			if not inst:IsAsleep() then
				inst.SoundEmitter:PlaySound(inst.look.eat, nil, .4)
			end
			return true
		end
	end
end

local function Tick(inst)
	local fueled = inst.components.fueled
	if fueled.currentfuel <= CAPACITY - CARROT * 2 then
		Eat(inst)
	end
	if inst._running then
		if fueled:IsEmpty() then
			SetRunning(inst, false)
		else
			inst.components.circuitnode:ForEachNode(function(_, node)
				node:AddBatteryPower(PERIOD + math.random(2, 6) * FRAMES)
			end)
		end
	else
		if fueled:GetPercent() < FREE_LIMIT then
			fueled:DoDelta(FREE_RATE * PERIOD)
		end
		if fueled:GetPercent() >= WAKE_AT then
			SetRunning(inst, true)
		end
	end
end

local function ConsumeBatteryAmount(inst, cost, share)
	inst.components.fueled:DoDelta(-cost.fuel / (share or 1))
end

local function GetStatus(inst)
	return not inst._running and "SLEEPING" or inst.components.container:IsEmpty() and "HUNGRY" or nil
end

local function OnHammered(inst)
	inst.components.lootdropper:DropLoot()
	inst.components.container:DropEverything()
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx:SetMaterial(inst.look.fx)
	inst:Remove()
end

local function OnHit(inst)
	inst.components.container:Close()
	inst.SoundEmitter:PlaySound("dontstarve/common/together/catapult/hit")
end

local function OnBuilt(inst)
	inst.SoundEmitter:PlaySound(inst.look.built)
end

local function MakeRing(parent, placerinst)
	local ring = CreateEntity()
	ring.entity:SetCanSleep(false)
	ring.persists = false
	ring.entity:AddTransform()
	ring.entity:AddAnimState()
	ring:AddTag("CLASSIFIED")
	ring:AddTag("NOCLICK")
	ring:AddTag("placer")
	ring.AnimState:SetBank("winona_battery_placement")
	ring.AnimState:SetBuild("winona_battery_placement")
	ring.AnimState:PlayAnimation("idle")
	ring.AnimState:SetLightOverride(1)
	ring.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
	ring.AnimState:SetLayer(LAYER_BACKGROUND)
	ring.AnimState:SetSortOrder(1)
	ring.AnimState:SetScale(1.5, 1.5)
	ring.entity:SetParent(parent.entity)
	return ring
end

local function ShowRange(inst, on)
	if on and inst.helper == nil then
		inst.helper = MakeRing(inst)
	elseif not on and inst.helper ~= nil then
		inst.helper:Remove()
		inst.helper = nil
	end
end

local function MakeWheel(look)
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddNetwork()

	inst:SetPhysicsRadiusOverride(.7)
	MakeObstaclePhysics(inst, .7)
	inst.MiniMapEntity:SetIcon(look.name .. ".tex")
	inst.AnimState:SetBank(BANK)
	inst.AnimState:SetBuild(look.name)
	for _, symbol in ipairs(RUNNER) do
		inst.AnimState:OverrideSymbol(symbol, look.name .. "runner", symbol)
	end
	inst.AnimState:PlayAnimation("idle_rat_sleeping", true)
	inst.look = look
	inst:AddTag("structure")
	inst:AddTag("engineering")
	inst:AddTag("engineeringbattery")

	if not TheNet:IsDedicated() then
		inst:AddComponent("deployhelper")
		Machines.AddFilters(inst)
		inst.components.deployhelper:AddKeyFilter("winona_battery_engineering")
		inst.components.deployhelper.onenablehelper = ShowRange
	end

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inspectable")
	inst.components.inspectable.getstatus = GetStatus
	inst:AddComponent("lootdropper")
	inst:AddComponent("container")
	inst.components.container:WidgetSetup(look.name)
	inst.components.container.excludefromcrafting = true

	inst:AddComponent("fueled") -- só guarda a carga: quem come é a roda, uma cenoura por vez
	inst.components.fueled.maxfuel = CAPACITY
	inst.components.fueled:InitializeFuelLevel(CAPACITY)
	inst.components.fueled:SetPercent(FREE_LIMIT)
	inst.components.fueled.rate = 0
	inst.components.fueled.accepting = false

	inst:AddComponent("circuitnode")
	inst.components.circuitnode:SetRange(TUNING.WINONA_BATTERY_RANGE)
	inst.components.circuitnode:SetFootprint(TUNING.WINONA_ENGINEERING_FOOTPRINT)
	inst.components.circuitnode:SetOnConnectFn(OnCircuitChanged)
	inst.components.circuitnode:SetOnDisconnectFn(OnCircuitChanged)
	inst.components.circuitnode.connectsacrossplatforms = false
	inst.components.circuitnode.rangeincludesfootprint = true

	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(4)
	inst.components.workable:SetOnFinishCallback(OnHammered)
	inst.components.workable:SetOnWorkCallback(OnHit)
	inst:ListenForEvent("onbuilt", OnBuilt)
	inst:ListenForEvent("engineeringcircuitchanged", OnCircuitChanged)
	MakeHauntableWork(inst)

	inst.CheckElementalBattery = function() end
	inst.ConsumeBatteryAmount = ConsumeBatteryAmount
	inst.OnUsedIndirectly = function() end

	inst._running = false
	inst:DoTaskInTime(0, function()
		inst.components.circuitnode:ConnectTo("engineeringbatterypowered")
		inst:DoPeriodicTask(PERIOD, Tick, 0)
	end)
	return inst
end

local prefabs = {}
for _, look in ipairs(LOOKS) do
	table.insert(prefabs, Prefab(look.name, function() return MakeWheel(look) end, assets, { "collapse_small" }))
	table.insert(prefabs, MakePlacer(look.name .. "_placer", BANK, look.name, "idle", nil, nil, nil, nil, nil, nil, function(inst)
		inst.components.placer:LinkEntity(MakeRing(inst))
		inst.deployhelper_key = "winona_battery_engineering"
	end))
end
return unpack(prefabs)
