-- Canhão de Coelhos: números, estados de quem é disparado e o voo dos coelhos. Só depende do jogo.
local Rules = {
	RANGE = TUNING.FIRE_DETECTOR_RANGE, -- o mesmo da máquina de neve
	MIN_RANGE = 2,
	RELOAD = 3,
	AIM_TIME = 30, -- segundos mirando antes de sair sozinho
	HEIGHT = 5,
	DAMAGE = 40, -- a quem é hostil, onde cair
	HIT_RADIUS = 3,
	BUNNIES = 6, -- quantos coelhos de quem disparou vão junto
	BUNNY_RADIUS = 8,
}

local HIT_MUST, HIT_ONE = { "_combat", "_health" }, { "hostile", "monster" }
local HIT_CANT = { "INLIMBO", "player", "companion", "manrabbit", "wall", "structure", "invisible", "playerghost", "notarget", "noattack" }

function Rules.CanLand(cannon, player, x, z)
	local cx, _, cz = cannon.Transform:GetWorldPosition()
	local dist = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
	return dist >= Rules.MIN_RANGE and dist <= Rules.RANGE + .5
		and TheWorld.Map:IsPassableAtPoint(x, 0, z)
		and not TheWorld.Map:IsGroundTargetBlocked(Vector3(x, 0, z))
		and (IsTeleportingPermittedFromPointToPoint == nil or IsTeleportingPermittedFromPointToPoint(cx, 0, cz, x, 0, z))
end

-- O destino acompanha o barco em que está
local function MakeFlight(from, x, z)
	local platform = TheWorld.Map:GetPlatformAtPoint(x, z)
	local px, pz = 0, 0
	if platform ~= nil then
		local _
		px, _, pz = platform.Transform:GetWorldPosition()
	end
	local dist = math.sqrt((x - from.x) ^ 2 + (z - from.z) ^ 2)
	return { x = from.x, z = from.z, dx = x - px, dz = z - pz, platform = platform, start = GetTime(), time = .45 + dist * .03 }
end

-- Move um passo; true quando chegou
local function Step(ent, flight)
	local x, z = flight.dx, flight.dz
	if flight.platform ~= nil and flight.platform:IsValid() then
		local px, _, pz = flight.platform.Transform:GetWorldPosition()
		x, z = x + px, z + pz
	end
	local k = math.clamp((GetTime() - flight.start) / flight.time, 0, 1)
	ent.Physics:Teleport(Lerp(flight.x, x, k), 4 * Rules.HEIGHT * k * (1 - k), Lerp(flight.z, z, k))
	return k >= 1
end

local function Hit(player)
	local x, _, z = player.Transform:GetWorldPosition()
	for _, ent in ipairs(TheSim:FindEntities(x, 0, z, Rules.HIT_RADIUS, HIT_MUST, HIT_CANT, HIT_ONE)) do
		local leader = ent.components.follower ~= nil and ent.components.follower:GetLeader() or nil
		if not ent.components.health:IsDead() and (leader == nil or not leader:HasTag("player")) and player.components.combat:CanTarget(ent) then
			ent.components.combat:GetAttacked(player, Rules.DAMAGE)
		end
	end
	SpawnPrefab("dirt_puff").Transform:SetPosition(x, 0, z)
	player.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
end

--------------------------------------------------------------------------------
-- Coelhos: um atrás do outro, em volta de quem disparou
--------------------------------------------------------------------------------
local function EndBunny(ent)
	if ent._wunny_flight ~= nil then
		ent._wunny_flight:Cancel()
		ent._wunny_flight = nil
		ent.Physics:SetActive(true)
		ent.components.health:SetInvincible(false)
		ent:RestartBrain("wunny_cannon")
	end
end

local function FlyBunny(ent, cannon, x, z)
	if not (ent:IsValid() and cannon:IsValid()) or ent:IsInLimbo() or ent.components.health:IsDead() or ent._wunny_flight ~= nil or ent.components.health:IsInvincible() then
		return
	end
	local flight = MakeFlight(cannon:GetPosition(), x, z)
	ent:StopBrain("wunny_cannon")
	ent:ClearBufferedAction()
	ent.components.locomotor:Stop()
	ent.components.health:SetInvincible(true)
	ent.Physics:SetActive(false)
	cannon.SoundEmitter:PlaySound("monkeyisland/cannon/shoot", nil, .4)
	ent._wunny_flight = ent:DoPeriodicTask(0, function()
		if Step(ent, flight) then
			EndBunny(ent)
			SpawnPrefab("dirt_puff").Transform:SetPosition(ent.Transform:GetWorldPosition())
		end
	end)
end

local function SendBunnies(player, cannon, x, z)
	local leader, count = player.components.leader, 0
	for ent in pairs(leader ~= nil and leader.followers or {}) do
		if count < Rules.BUNNIES and require("wunny_outfit").IsArmyPrefab(ent.prefab) and ent.Physics ~= nil and ent.components.health ~= nil and ent.components.locomotor ~= nil
			and not (ent.components.sleeper ~= nil and ent.components.sleeper:IsAsleep())
			and not require("wunny_orders").IsPaused(ent) and ent:IsNear(cannon, Rules.BUNNY_RADIUS) then
			count = count + 1
			local angle = count / Rules.BUNNIES * TWOPI
			local bx, bz = x + math.cos(angle) * 1.8, z + math.sin(angle) * 1.8
			if not TheWorld.Map:IsPassableAtPoint(bx, 0, bz) then
				bx, bz = x, z
			end
			cannon:DoTaskInTime(.2 + count * .12, function() FlyBunny(ent, cannon, bx, bz) end)
		end
	end
end

--------------------------------------------------------------------------------
-- Quem entra: estados só do servidor
--------------------------------------------------------------------------------
local TAGS = { "busy", "doing", "pausepredict", "nopredict", "nomorph", "nosleep", "nointerrupt" }

local function SetInside(inst, inside)
	inst[inside and "Hide" or "Show"](inst)
	inst.DynamicShadow:Enable(not inside)
end

local function SetControl(inst, on)
	local controller = inst.components.playercontroller
	if controller ~= nil then
		if not on then
			controller:RemotePausePrediction()
		end
		controller:Enable(on)
	end
end

function Rules.PatchStategraph(sg)
	sg.states["wunny_incannon"] = State{
		name = "wunny_incannon",
		tags = { "busy", "doing", "pausepredict", "nopredict", "nomorph", "nosleep" },

		onenter = function(inst, cannon)
			inst.components.locomotor:Stop()
			inst:ClearBufferedAction()
			SetControl(inst, false)
			inst.sg.statemem.cannon, inst.sg.statemem.back = cannon, inst:GetPosition()
			SetInside(inst, true)
			inst.Physics:SetActive(false)
			inst.Physics:Teleport(cannon.Transform:GetWorldPosition())
			inst.sg:SetTimeout(Rules.AIM_TIME)
		end,

		ontimeout = function(inst)
			inst.sg:GoToState("idle")
		end,

		onupdate = function(inst) -- o canhão quebrou ou foi embora
			local cannon = inst.sg.statemem.cannon
			if not cannon:IsValid() or cannon.components.wunny_cannon.rider ~= inst then
				inst.sg:GoToState("idle")
			elseif cannon:GetCurrentPlatform() ~= nil then
				local x, _, z = cannon.Transform:GetWorldPosition()
				inst.Physics:Teleport(x, 0, z)
			end
		end,

		onexit = function(inst)
			local mem = inst.sg.statemem
			if mem.fired then
				return
			end
			SetInside(inst, false)
			inst.Physics:SetActive(true)
			local x, z = mem.back.x, mem.back.z
			if mem.cannon:IsValid() then
				local cx, _, cz = mem.cannon.Transform:GetWorldPosition()
				if inst:GetDistanceSqToPoint(x, 0, z) > 9 or not TheWorld.Map:IsPassableAtPoint(x, 0, z) then -- num barco que andou
					x, z = cx, cz
				end
				if mem.cannon.components.wunny_cannon.rider == inst then
					mem.cannon.components.wunny_cannon:SetRider(nil)
				end
			end
			inst.Physics:Teleport(x, 0, z)
			SetControl(inst, true)
		end,
	}

	sg.states["wunny_cannonflight"] = State{
		name = "wunny_cannonflight",
		tags = TAGS,

		onenter = function(inst, data)
			inst.sg.statemem.flight = MakeFlight(data.cannon:GetPosition(), data.x, data.z)
			inst:ForceFacePoint(data.x, 0, data.z)
			SetInside(inst, false)
			inst.Physics:SetActive(false)
			inst.sg.statemem.mortal = not inst.components.health:IsInvincible()
			inst.components.health:SetInvincible(true)
			inst.AnimState:PlayAnimation("boat_jump_loop", true)
			inst.SoundEmitter:PlaySound("wanda1/wanda/jump_whoosh")
		end,

		onupdate = function(inst)
			if Step(inst, inst.sg.statemem.flight) then
				inst.sg:GoToState("wunny_cannonland")
			end
		end,

		onexit = function(inst)
			local x, _, z = inst.Transform:GetWorldPosition()
			inst.Physics:SetActive(true)
			inst.Physics:Teleport(x, 0, z)
			if inst.sg.statemem.mortal then
				inst.components.health:SetInvincible(false)
			end
			SetControl(inst, true)
		end,
	}

	sg.states["wunny_cannonland"] = State{
		name = "wunny_cannonland",
		tags = { "busy", "doing", "pausepredict", "nopredict" },

		onenter = function(inst)
			inst.components.locomotor:Stop()
			inst.AnimState:PlayAnimation("boat_jump_pst")
			Hit(inst)
			inst.sg:SetTimeout(.6)
		end,

		events = { EventHandler("animover", function(inst) inst.sg:GoToState("idle") end) },
		ontimeout = function(inst)
			inst.sg:GoToState("idle")
		end,
	}
end

function Rules.Fire(cannon, player, x, z)
	player.sg.statemem.fired = true
	SendBunnies(player, cannon, x, z)
	player.sg:GoToState("wunny_cannonflight", { cannon = cannon, x = x, z = z })
end

return Rules
