--[[
	Esteira: números, sentido, curvas e transporte. A peça fica em scripts/prefabs/wunny_belt.lua; nome, receita e opção em
	wunny_belt.lua, na raiz; arte em tools/gen_belt_art.py (a velocidade do desenho é a mesma de SPEED).

	Cada peça ocupa uma célula de 1 x 1 e tem um sentido (0 a 3, quartos de volta). O item nunca sai do mundo: ele só é
	empurrado pelo chão. Salvar, queimar ou tirar o mod no meio do caminho não perde nada.
	No fim da linha: entrega no baú que estiver na frente (cheio, a fila espera) ou larga no chão.
]]
local Rules = require("wunny_dronerules")

local Belts = {
	SPEED = 3, -- unidades por segundo
	GAP = .55, -- distância entre dois itens na fila
	WALK = true, -- a esteira ajuda ou atrapalha quem anda em cima
	WALK_WITH = 1.25,
	WALK_AGAINST = .8,
	SCAN = .3, -- de quanto em quanto tempo procura itens novos
	TURN_REST = .6, -- segundos até a mesma peça poder ser girada, para um clique duplo não girar sem querer
	LINE_MEMORY = 60, -- por quantos segundos a última peça posta se dobra sozinha para a próxima
	PER_CRAFT = 8,
}

local DX, DZ = { [0] = 1, 0, -1, 0 }, { [0] = 0, -1, 0, 1 }
Belts.DX, Belts.DZ = DX, DZ

local AREA = 6 -- lado, em células, de cada região procurada de uma vez
local ITEM_MUST = { "_inventoryitem" }
local ITEM_CANT = { "INLIMBO", "NOCLICK", "heavy", "mineactive", "minesprung", "catchable", "outofreach", "structure", "_health",
	"spider", "projectile", "trap", "event_trigger", "knockbackdelayinteraction", "FX" }
Belts.ITEM_MUST, Belts.ITEM_CANT = ITEM_MUST, ITEM_CANT
local BLOCK_CANT = { "INLIMBO", "NOBLOCK", "FX", "DECOR", "player", "_inventoryitem", "wunny_belt", "NOCLICK", "locomotor" }
local BELT_MUST = { "wunny_belt" }
local ARM_MUST = { "wunny_arm" }
local WALK_KEY = "wunny_belt"

local cells, active, areas = {}, {}, {}
local task, scan_in, walkers = nil, 0, {}

local function Key(x, z)
	return math.floor(x) .. "," .. math.floor(z)
end

function Belts.Center(x, z)
	return math.floor(x) + .5, math.floor(z) + .5
end

function Belts.GetDir(inst)
	return math.floor(inst.Transform:GetRotation() / 90 + .5) % 4
end

local function DirTo(dx, dz)
	if math.abs(dx) >= math.abs(dz) then
		return dx >= 0 and 0 or 2
	end
	return dz < 0 and 1 or 3
end

-- Vale no servidor e no cliente: procura no mundo, não no registro
function Belts.At(x, z)
	x, z = Belts.Center(x, z)
	return TheSim:FindEntities(x, 0, z, .3, BELT_MUST, { "INLIMBO", "placer" })[1]
end

--[[ Sentido de uma peça nova em (x, z). Devolve também a última peça posta por essa pessoa, se ela deve se dobrar para cá.
	Já há peça ali: gira um quarto de volta. Senão, na ordem: continua a última que a pessoa pôs; continua a linha que
	termina aqui; entra na linha que começa aqui; segue "fallback" (para onde a pessoa aponta). ]]
function Belts.Suggest(x, z, player, fallback)
	x, z = Belts.Center(x, z)
	local here = Belts.At(x, z)
	if here ~= nil then
		return (Belts.GetDir(here) + 1) % 4, nil, here
	end
	local mine = player ~= nil and player.userid ~= nil and "wunny_beltlast_" .. player.userid or nil
	local into, onto
	for d = 0, 3 do
		local back = Belts.At(x - DX[d], z - DZ[d])
		if back ~= nil then
			local dir = Belts.GetDir(back)
			if dir == d then
				into = into or d
			end
			if mine ~= nil and back:HasTag(mine) and (dir == d or Belts.At(x - DX[d] + DX[dir], z - DZ[d] + DZ[dir]) == nil) then
				return d, back
			end
		end
		local front = Belts.At(x + DX[d], z + DZ[d])
		if front ~= nil and Belts.GetDir(front) == d then
			onto = onto or d
		end
	end
	return into or onto or fallback or 0
end

-- Do jogador para o ponto
function Belts.Pointing(player, x, z)
	local px, _, pz = player.Transform:GetWorldPosition()
	return DirTo(x - px, z - pz)
end

function Belts.CanPlace(x, z)
	x, z = Belts.Center(x, z)
	if Belts.At(x, z) ~= nil then
		return true
	elseif not TheWorld.Map:IsAboveGroundAtPoint(x, 0, z, false) or TheWorld.Map:GetPlatformAtPoint(x, z) ~= nil then
		return false
	end
	for _, ent in ipairs(TheSim:FindEntities(x, 0, z, 5, nil, BLOCK_CANT)) do
		if ent.entity:IsVisible() and ent.entity:GetParent() == nil and ent.components.placer == nil then
			local ex, _, ez = ent.Transform:GetWorldPosition()
			local near = ent:HasTag("wall") and .7 or (ent.deploy_smart_radius or ent:GetPhysicsRadius(0)) + .35
			if (ex - x) * (ex - x) + (ez - z) * (ez - z) < near * near then
				return false
			end
		end
	end
	return true
end

---------------------------------------------------------------- daqui para baixo, só no servidor

local function Neighbor(inst, d)
	return cells[(inst.belt_x + DX[d]) .. "," .. (inst.belt_z + DZ[d])]
end

-- Curva só quando a única entrada vem de um lado
local function Reshape(inst)
	local d = inst.belt_dir
	local function feeds(side)
		local other = Neighbor(inst, side)
		return other ~= nil and other.belt_dir == (side + 2) % 4
	end
	local anim = "straight"
	if not feeds((d + 2) % 4) then
		local a, b = feeds((d + 1) % 4), feeds((d + 3) % 4)
		if a ~= b then
			anim = a and "curve" or "other"
		end
	end
	if inst.belt_anim ~= anim then
		inst.belt_anim = anim
		inst.AnimState:PlayAnimation(anim, true)
		inst.AnimState:SetSortOrder(anim == "straight" and 1 or 2) -- o toco da curva fica por cima das vizinhas
	end
end

local function ReshapeAround(inst)
	for d = 0, 3 do
		local other = Neighbor(inst, d)
		if other ~= nil then
			Reshape(other)
		end
	end
end

local function Free(item)
	active[item] = nil
	if item:IsValid() then
		item.wunny_onbelt = nil
		if item.Physics ~= nil and not item:IsInLimbo() then
			item.Physics:SetVel(0, 0, 0)
		end
	end
end

function Belts.Get(x, z)
	return cells[Key(x, z)]
end

-- Cabe mais um item neste ponto sem encostar nos que já estão andando
function Belts.HasRoom(x, z)
	for item in pairs(active) do
		if item:IsValid() and item:GetDistanceSqToPoint(x, 0, z) < Belts.GAP * Belts.GAP then
			return false
		end
	end
	return true
end

function Belts.Release(item)
	if active[item] ~= nil then
		Free(item)
	end
end

local function CanCarry(item)
	local own = item.components.inventoryitem
	if own == nil or own:IsHeld() or not own.canbepickedup or item.components.complexprojectile ~= nil and item:HasTag("activeprojectile") then
		return false
	end
	local bait, x, y, z = item.components.bait, item.Transform:GetWorldPosition()
	return y < .15 and (bait == nil or bait.trap == nil) and item:GetCurrentPlatform() == nil
end

Belts.CanCarry = CanCarry

-- O baú que a ponta da esteira toca
local function FindChest(belt)
	local x, z, d = belt.belt_x + .5, belt.belt_z + .5, belt.belt_dir
	for _, chest in ipairs(TheSim:FindEntities(x + DX[d], 0, z + DZ[d], 1.1, Rules.CHEST_MUST, Rules.CHEST_CANT)) do
		local cx, _, cz = chest.Transform:GetWorldPosition()
		if (cx - x) * DX[d] + (cz - z) * DZ[d] > .5 and Rules.IsChest(chest) then
			return chest
		end
	end
end

local function Drop(item, x, z)
	Free(item)
	local stack = item.components.stackable
	if stack ~= nil then
		for _, other in ipairs(TheSim:FindEntities(x, 0, z, .7, ITEM_MUST, ITEM_CANT)) do
			if other ~= item and other.prefab == item.prefab and active[other] == nil and other.components.stackable ~= nil
				and not other.components.stackable:IsFull() and other.components.stackable:CanStackWith(item) and not other.components.inventoryitem:IsHeld() then
				item = other.components.stackable:Put(item)
				if item == nil then
					return
				end
			end
		end
	end
	if item.Physics ~= nil then
		item.Physics:Teleport(x, 0, z)
	else
		item.Transform:SetPosition(x, 0, z)
	end
end

-- Chegou na ponta. Devolve true se o item saiu da esteira.
local function Finish(item, belt)
	local x, z, d = belt.belt_x + .5, belt.belt_z + .5, belt.belt_dir
	if #TheSim:FindEntities(x + DX[d], 0, z + DZ[d], .3, ARM_MUST) > 0 then
		return false -- o braço da frente é quem pega
	end
	local chest = FindChest(belt)
	if chest ~= nil then
		if chest.components.container:CanTakeItemInSlot(item) then
			if chest:HasTag("fire") or not Rules.Store(item, chest) then
				return false -- cheio: a fila espera
			end
			if active[item] ~= nil and (not item:IsValid() or item.components.inventoryitem:IsHeld()) then
				active[item] = nil
				item.wunny_onbelt = nil
				return true
			end
			return false -- entrou só uma parte
		end
		-- esse baú nunca vai aceitar: sai de lado, para não travar a linha
		for _, side in ipairs({ (d + 1) % 4, (d + 3) % 4 }) do
			local sx, sz = x + DX[side] * .95, z + DZ[side] * .95
			if cells[Key(sx, sz)] == nil and TheWorld.Map:IsAboveGroundAtPoint(sx, 0, sz, false) then
				Drop(item, sx, sz)
				return true
			end
		end
		return false
	end
	local ox, oz = x + DX[d] * .85, z + DZ[d] * .85
	if not TheWorld.Map:IsAboveGroundAtPoint(ox, 0, oz, false) then
		return false
	end
	Drop(item, ox, oz)
	return true
end

local function Scan()
	for _, area in pairs(areas) do
		for _, item in ipairs(TheSim:FindEntities(area.x, 0, area.z, AREA * .75, ITEM_MUST, ITEM_CANT)) do
			if active[item] == nil then
				local x, _, z = item.Transform:GetWorldPosition()
				if cells[Key(x, z)] ~= nil and CanCarry(item) then
					active[item] = { x = x, z = z, stuck = 0 }
					item.wunny_onbelt = true -- a estação de robôs não mexe
				end
			end
		end
	end
end

local function Walk()
	for _, player in ipairs(AllPlayers) do
		local x, y, z = player.Transform:GetWorldPosition()
		local belt = Belts.WALK and y < .2 and not player:HasTag("playerghost") and cells[Key(x, z)] or nil
		local mult
		if belt ~= nil then
			local r = player.Transform:GetRotation() * DEGREES
			local along = math.cos(r) * DX[belt.belt_dir] - math.sin(r) * DZ[belt.belt_dir]
			mult = along > .5 and Belts.WALK_WITH or along < -.5 and Belts.WALK_AGAINST or nil
		end
		if walkers[player] ~= mult and player.components.locomotor ~= nil then
			walkers[player] = mult
			if mult ~= nil then
				player.components.locomotor:SetExternalSpeedMultiplier(TheWorld, WALK_KEY, mult)
			else
				player.components.locomotor:RemoveExternalSpeedMultiplier(TheWorld, WALK_KEY)
			end
		end
	end
	for player in pairs(walkers) do
		if not player:IsValid() then
			walkers[player] = nil
		end
	end
end

local function Step(dt)
	local now, by_cell = GetTime(), {}
	for item, state in pairs(active) do
		local belt
		if item:IsValid() and not item:IsInLimbo() and CanCarry(item) then
			local x, _, z = item.Transform:GetWorldPosition()
			belt = cells[Key(x, z)]
			state.moved = (x - state.x) * (x - state.x) + (z - state.z) * (z - state.z)
			state.x, state.z, state.belt = x, z, belt
		end
		if belt == nil then
			Free(item)
		else
			-- rumo: para o meio da esteira primeiro, depois para a frente. É o que faz a curva.
			local dx, dz = DX[belt.belt_dir], DZ[belt.belt_dir]
			local ox, oz = state.x - belt.belt_x - .5, state.z - belt.belt_z - .5
			state.along = ox * dx + oz * dz
			local side = math.clamp((ox * dz - oz * dx) * 3, -1, 1) -- quanto está para o lado (dz, -dx)
			local ahead = math.sqrt(1 - side * side)
			state.hx, state.hz = dx * ahead - dz * side, dz * ahead + dx * side
			local list = by_cell[belt]
			if list == nil then
				by_cell[belt] = { item }
			else
				table.insert(list, item)
			end
		end
	end

	local function Blocks(item, state, other, ostate)
		local ox, oz = ostate.x - state.x, ostate.z - state.z
		local ahead = ox * state.hx + oz * state.hz
		if ahead < -.02 or ahead > Belts.GAP or math.abs(ox * state.hz - oz * state.hx) > .3 then
			return false
		end
		local back = -(ox * ostate.hx + oz * ostate.hz)
		local mutual = back >= -.02 and back <= Belts.GAP and math.abs(ox * ostate.hz - oz * ostate.hx) <= .3
		return not mutual or item.GUID > other.GUID -- os dois se esperando: passa o mais antigo
	end

	for belt, list in pairs(by_cell) do
		local front = Neighbor(belt, belt.belt_dir)
		local open = front ~= nil and front.belt_dir ~= (belt.belt_dir + 2) % 4
		for _, item in ipairs(list) do
			local state = active[item]
			if state ~= nil then
				local wait = false
				for d = -1, 3 do
					local around = d < 0 and belt or Neighbor(belt, d)
					for _, other in ipairs(around ~= nil and by_cell[around] or {}) do
						local ostate = active[other]
						if other ~= item and ostate ~= nil and not wait and Blocks(item, state, other, ostate) then
							wait = true
						end
					end
				end
				local gone = false
				if not wait and not open and state.along >= .3 then
					wait = true
					if front == nil and now >= (state.retry or 0) then
						state.retry = now + .25
						gone = Finish(item, belt)
					end
				end
				if not gone and item:IsValid() and active[item] ~= nil then
					local step = Belts.SPEED * dt
					if wait then
						state.stuck = 0
						if state.going then
							state.going = false
							if item.Physics ~= nil then
								item.Physics:SetVel(0, 0, 0)
							end
						end
					else
						-- dormindo (ninguém por perto) ou preso num muro, a física não leva: anda na mão
						state.stuck = state.going and state.moved < step * step * .09 and state.stuck + 1 or 0
						state.going = true
						if item.Physics == nil or item:IsAsleep() or state.stuck > 3 then
							item.Transform:SetPosition(state.x + state.hx * step, 0, state.z + state.hz * step)
						else
							item.Physics:SetVel(state.hx * Belts.SPEED, 0, state.hz * Belts.SPEED)
						end
					end
				end
			end
		end
	end
end

local function Tick()
	scan_in = scan_in - FRAMES
	if scan_in <= 0 then
		scan_in = Belts.SCAN
		Scan()
	end
	if next(active) ~= nil then
		Step(FRAMES)
	end
	Walk()
end

local function Area(inst, change)
	local ax, az = math.floor(inst.belt_x / AREA), math.floor(inst.belt_z / AREA)
	local key = ax .. "," .. az
	local area = areas[key] or { x = (ax + .5) * AREA, z = (az + .5) * AREA, n = 0 }
	area.n = area.n + change
	areas[key] = area.n > 0 and area or nil
end

function Belts.Unregister(inst)
	if inst.belt_x == nil then
		return
	end
	local key = inst.belt_x .. "," .. inst.belt_z
	if cells[key] == inst then
		cells[key] = nil
		Area(inst, -1)
		ReshapeAround(inst)
	end
	inst.belt_x = nil
	if next(cells) == nil and task ~= nil then
		task:Cancel()
		task = nil
		for item in pairs(active) do
			Free(item)
		end
		Walk() -- ninguém fica com a velocidade mudada
	end
end

function Belts.Register(inst)
	Belts.Unregister(inst)
	local x, _, z = inst.Transform:GetWorldPosition()
	local key = Key(x, z)
	if cells[key] ~= nil then -- duas no mesmo lugar (outro mod moveu): fica a primeira, a outra vira item
		SpawnPrefab(inst.prefab .. "_item").Transform:SetPosition(x, 0, z)
		inst:Remove()
		return
	end
	inst.belt_x, inst.belt_z, inst.belt_dir = math.floor(x), math.floor(z), Belts.GetDir(inst)
	inst.Transform:SetPosition(inst.belt_x + .5, 0, inst.belt_z + .5)
	cells[key] = inst
	Area(inst, 1)
	Reshape(inst)
	ReshapeAround(inst)
	task = task or TheWorld:DoPeriodicTask(0, Tick)
end

function Belts.SetDir(inst, dir)
	inst.Transform:SetRotation(dir * 90)
	inst.belt_dir = dir
	Reshape(inst)
	ReshapeAround(inst)
end

local last = {} -- userid -> { peça, etiqueta }
local function Remember(player, inst)
	local id = player ~= nil and player.userid or nil
	if id == nil then
		return
	end
	local tag = "wunny_beltlast_" .. id
	if last[id] ~= nil and last[id]:IsValid() then
		last[id]:RemoveTag(tag)
	end
	last[id] = inst
	inst:AddTag(tag)
	inst:DoTaskInTime(Belts.LINE_MEMORY, function()
		if last[id] == inst then
			last[id] = nil
			inst:RemoveTag(tag)
		end
	end)
end

-- Põe uma peça, ou gira a que já está lá. Devolve true se gastou a peça.
function Belts.Place(x, z, player, rot, prefab)
	x, z = Belts.Center(x, z)
	local dir, bend, here = Belts.Suggest(x, z, player, math.floor((rot or 0) / 90 + .5) % 4)
	if here ~= nil then
		if GetTime() - (here.belt_time or -1) >= Belts.TURN_REST then
			here.belt_time = GetTime()
			Belts.SetDir(here, dir)
			here.SoundEmitter:PlaySound("dontstarve/common/place_structure_wood", nil, .5)
		end
		return false
	end
	local inst = SpawnPrefab(prefab or "wunny_belt")
	inst.Transform:SetPosition(x, 0, z)
	inst.Transform:SetRotation(dir * 90)
	Belts.Register(inst)
	inst.belt_time = GetTime()
	if bend ~= nil and bend.belt_x ~= nil and bend.belt_dir ~= dir then
		Belts.SetDir(bend, dir)
	end
	Remember(player, inst)
	inst.SoundEmitter:PlaySound("dontstarve/common/place_structure_wood", nil, .6)
	return true
end

function Belts.Count()
	local n, m = 0, 0
	for _ in pairs(cells) do n = n + 1 end
	for _ in pairs(active) do m = m + 1 end
	return n, m
end

return Belts
