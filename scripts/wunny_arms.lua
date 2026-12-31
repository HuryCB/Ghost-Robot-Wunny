--[[
	Braço: pega atrás e põe na frente, girando meia volta. Peça em scripts/prefabs/wunny_arm.lua; nome, receita e opção em
	wunny_arm.lua, na raiz; arte em tools/gen_arm_art.py.

	Pega de: esteira, baú ou chão. Põe em: esteira, baú, máquina que use aquilo (fogueira, gerador, roda de coelhos).
	Só pega o que o destino aceita, então nunca larga nada no chão nem esvazia um baú sem ter para onde levar.
	O que está na pata fica no inventário do próprio braço: salvar e marretar não perdem nada.
]]
local Belts = require("wunny_belts")
local Rules = require("wunny_dronerules")

local Arms = {
	LOAD = 10, -- quantos de uma pilha leva por vez
	SWING = 13 / 30, -- segundos de cada meia volta; a mesma duração do desenho
	BACK = 12 / 30,
	WATCH = .1, -- de quanto em quanto tempo olha a esteira ou o chão
	WATCH_CHEST = .5, -- e um baú, que não foge
	REACH = .5, -- raio em volta do ponto onde pega
	FEED_BELOW = .5, -- só abastece máquina com menos disto de combustível
	FED = { wunny_wheel = true, wunny_robowheel = true }, -- máquinas com espaço próprio para comida
}

local DX, DZ = Belts.DX, Belts.DZ
local ARM_MUST, MACHINE_MUST, MACHINE_CANT = { "wunny_arm" }, { "structure" }, { "INLIMBO", "burnt", "NOCLICK", "FX" }

-- Vale no servidor e no cliente
function Arms.At(x, z)
	x, z = Belts.Center(x, z)
	return TheSim:FindEntities(x, 0, z, .3, ARM_MUST, { "INLIMBO", "placer" })[1]
end

function Arms.CanPlace(x, z)
	return Arms.At(x, z) ~= nil or (Belts.At(x, z) == nil and Belts.CanPlace(x, z))
end

-- Sentido de um braço novo: o da esteira que termina aqui; senão, para onde a pessoa aponta. Já há um: gira.
function Arms.Suggest(x, z, fallback)
	local here = Arms.At(x, z)
	if here ~= nil then
		return (Belts.GetDir(here) + 1) % 4, here
	end
	x, z = Belts.Center(x, z)
	for d = 0, 3 do
		local back = Belts.At(x - DX[d], z - DZ[d])
		if back ~= nil and Belts.GetDir(back) == d then
			return d
		end
	end
	return fallback or 0
end

---------------------------------------------------------------- daqui para baixo, só no servidor

local function Size(item)
	return item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
end

-- O que o braço alcança naquele lado: a esteira vem primeiro, senão ele passaria por cima dela até um baú mais longe
local function Look(inst, d, accepts, must, cant)
	local x, _, z = inst.Transform:GetWorldPosition()
	local px, pz = x + DX[d], z + DZ[d]
	local belt = Belts.Get(px, pz)
	if belt ~= nil then
		return belt, px, pz
	end
	for _, ent in ipairs(TheSim:FindEntities(px, 0, pz, 1.1, must, cant)) do
		local ex, _, ez = ent.Transform:GetWorldPosition()
		if ent ~= inst and (ex - x) * DX[d] + (ez - z) * DZ[d] > .5 and accepts(ent) then
			return ent, px, pz
		end
	end
	return nil, px, pz
end

local function CanFill(ent)
	return ent.components.container ~= nil and (Rules.IsChest(ent) or Arms.FED[ent.prefab] ~= nil)
		or (ent.components.fueled ~= nil and ent.components.fueled.accepting)
end

-- Quantos daquele item o destino aceita agora
local function Room(target, px, pz, item, count)
	if target:HasTag("wunny_belt") then
		return Belts.HasRoom(px, pz) and count or 0
	elseif target.components.container ~= nil then
		return not target:HasTag("fire") and target.components.container:CanAcceptCount(item, count) or 0
	end
	local fueled, fuel = target.components.fueled, item.components.fuel
	return fuel ~= nil and fueled:CanAcceptFuelItem(item) and fueled:GetPercent() < Arms.FEED_BELOW
		and fueled.currentfuel + fuel.fuelvalue <= fueled.maxfuel
		and (fueled.cantakefuelitemfn == nil or fueled.cantakefuelitemfn(target, item) == true) and 1 or 0
end

-- Tira "count" de onde o item estiver
local function Detach(item, count, container)
	if Size(item) <= count then
		return container ~= nil and container:RemoveItem(item, true) or container == nil and item or nil
	end
	local part = item.components.stackable:Get(count)
	part.components.inventoryitem:OnRemoved()
	return part
end

local function Take(inst, item, count, container)
	local part = Detach(item, count, container)
	if part == nil then
		return false
	end
	Belts.Release(part)
	inst.components.inventory:GiveItem(part)
	return inst.components.inventory:GetItemInSlot(1) ~= nil
end

local function TryTake(inst)
	local target, tx, tz = Look(inst, inst.arm_dir, CanFill, MACHINE_MUST, MACHINE_CANT)
	if target == nil then
		return false, Arms.WATCH_CHEST
	end
	local source, px, pz = Look(inst, (inst.arm_dir + 2) % 4, Rules.IsChest, Rules.CHEST_MUST, Rules.CHEST_CANT)
	if source ~= nil and source.components.container ~= nil then
		local c = source.components.container
		for slot = 1, c:GetNumSlots() do
			local item = c:GetItemInSlot(slot)
			if item ~= nil then
				local room = Room(target, tx, tz, item, math.min(Arms.LOAD, Size(item)))
				if room > 0 then
					return Take(inst, item, room, c), Arms.WATCH_CHEST
				end
			end
		end
		return false, Arms.WATCH_CHEST
	end
	for _, item in ipairs(TheSim:FindEntities(px, 0, pz, Arms.REACH, Belts.ITEM_MUST, Belts.ITEM_CANT)) do
		if Belts.CanCarry(item) and item.components.inventoryitem.cangoincontainer then
			local room = Room(target, tx, tz, item, math.min(Arms.LOAD, Size(item)))
			if room > 0 then
				return Take(inst, item, room), Arms.WATCH
			end
		end
	end
	return false, Arms.WATCH
end

-- Devolve true se a pata ficou vazia
local function TryGive(inst)
	local own = inst.components.inventory
	local item = own:GetItemInSlot(1)
	if item == nil then
		return true
	end
	local target, tx, tz = Look(inst, inst.arm_dir, CanFill, MACHINE_MUST, MACHINE_CANT)
	if target == nil or Room(target, tx, tz, item, Size(item)) <= 0 then
		return false
	end
	if target:HasTag("wunny_belt") then
		item = own:RemoveItem(item, true)
		if item.Physics ~= nil then
			item.Physics:Teleport(tx, 0, tz)
		else
			item.Transform:SetPosition(tx, 0, tz)
		end
		item.components.inventoryitem:SetLanded(true, false)
	elseif target.components.container ~= nil then
		item = own:RemoveItem(item, true)
		Rules.Store(item, target)
		if item:IsValid() and not item.components.inventoryitem:IsHeld() then
			own:GiveItem(item) -- coube só uma parte
			return false
		end
	else
		local one = own:RemoveItem(item, false)
		if not target.components.fueled:TakeFuelItem(one) then
			own:GiveItem(one)
			return false
		end
	end
	return own:GetItemInSlot(1) == nil
end

local function ShowHeld(inst)
	local item = inst.components.inventory:GetItemInSlot(1)
	if item == nil then
		inst.AnimState:ClearOverrideSymbol("held")
		return
	end
	local own = item.components.inventoryitem
	local image = (own.imagename ~= nil and own.imagename ~= "" and own.imagename or item.prefab) .. ".tex"
	local atlas = own.atlasname ~= nil and own.atlasname ~= "" and own.atlasname or GetInventoryItemAtlas(image, true)
	if atlas ~= nil then
		inst.AnimState:OverrideSymbol("held", atlas, image)
	end
end

local Wait, Hold

local function Next(inst, delay, fn)
	if inst.arm_task ~= nil then
		inst.arm_task:Cancel()
	end
	inst.arm_task = inst:DoTaskInTime(delay, fn)
end

function Wait(inst)
	local took, again = TryTake(inst)
	if took then
		ShowHeld(inst)
		inst.AnimState:PlayAnimation("swing")
		inst.AnimState:PushAnimation("hold", true)
		inst.SoundEmitter:PlaySound("dontstarve/HUD/collect_resource", nil, .3)
		Next(inst, Arms.SWING, Hold)
	else
		Next(inst, again, Wait)
	end
end

function Hold(inst)
	if TryGive(inst) then
		ShowHeld(inst)
		inst.AnimState:PlayAnimation("back")
		inst.AnimState:PushAnimation("wait", true)
		Next(inst, Arms.BACK, Wait)
	else
		Next(inst, Arms.WATCH * 2, Hold)
	end
end

function Arms.Start(inst)
	local x, _, z = inst.Transform:GetWorldPosition()
	inst.arm_dir = Belts.GetDir(inst)
	inst.Transform:SetRotation(inst.arm_dir * 90)
	local cx, cz = Belts.Center(x, z)
	inst.Transform:SetPosition(cx, 0, cz)
	if inst.components.inventory:GetItemInSlot(1) ~= nil then -- salvou no meio do caminho
		ShowHeld(inst)
		inst.AnimState:PlayAnimation("hold", true)
		Next(inst, Arms.WATCH, Hold)
	else
		Next(inst, math.random() * Arms.WATCH_CHEST, Wait)
	end
end

function Arms.Drop(inst)
	inst.components.inventory:DropEverything()
end

-- Põe um braço, ou gira o que já está lá. Devolve true se gastou o item.
function Arms.Place(prefab, x, z, rot)
	x, z = Belts.Center(x, z)
	local dir, here = Arms.Suggest(x, z, math.floor((rot or 0) / 90 + .5) % 4)
	if here ~= nil then
		if GetTime() - (here.arm_time or -1) >= Belts.TURN_REST then
			here.arm_time = GetTime()
			here.arm_dir = dir
			here.Transform:SetRotation(dir * 90)
			here.SoundEmitter:PlaySound("dontstarve/common/place_structure_wood", nil, .5)
		end
		return false
	end
	local inst = SpawnPrefab(prefab)
	inst.Transform:SetPosition(x, 0, z)
	inst.Transform:SetRotation(dir * 90)
	inst.arm_time = GetTime()
	Arms.Start(inst)
	inst.SoundEmitter:PlaySound("dontstarve/common/place_structure_wood", nil, .6)
	return true
end

return Arms
