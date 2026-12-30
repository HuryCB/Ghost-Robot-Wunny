--[[
	MÁQUINAS DA WUNNY: o que muda nelas em relação às da Winona. O código delas (scripts/prefabs/wunny_catapult.lua,
	wunny_spotlight.lua, wunny_battery_low.lua e wunny_battery_high.lua) é gerado do código atual do jogo por
	tools/gen_machines.py, então ganha tudo o que a Winona tiver; não edite aqueles arquivos à mão.
	Depois de uma atualização do jogo que mexa na Winona: rode a ferramenta de novo.

	Cada máquina tem duas versões: a comum e a real (mais cara, feita a partir da comum).
	RATE: quanto do combustível gasta. CIRCUIT: até onde o fio alcança (inclui a base da máquina).
]]
local Machines = {}

local T = TUNING
local WIRE = T.WINONA_BATTERY_RANGE

Machines.LIST = {
	catapult = {
		{ name = "wunny_catapult", CIRCUIT = WIRE * 1.5, HEALTH = T.WINONA_CATAPULT_HEALTH, MAX_RANGE = T.WINONA_CATAPULT_MAX_RANGE * 1.2,
			ATTACK_PERIOD = T.WINONA_CATAPULT_ATTACK_PERIOD * .8, DAMAGE = 1.2 },
		{ name = "wunny_royalcatapult", CIRCUIT = WIRE * 2, HEALTH = T.WINONA_CATAPULT_HEALTH * 2, MAX_RANGE = T.WINONA_CATAPULT_MAX_RANGE * 1.5,
			ATTACK_PERIOD = T.WINONA_CATAPULT_ATTACK_PERIOD * .65, DAMAGE = 1.5 },
	},
	spotlight = {
		{ name = "wunny_spotlight", CIRCUIT = WIRE, RADIUS = 1.25, REACH = 1.4 },
		{ name = "wunny_royalspotlight", CIRCUIT = WIRE * 1.5, RADIUS = 1.6, REACH = 1.7 },
	},
	battery_low = {
		{ name = "wunny_battery_low", CIRCUIT = WIRE, RATE = 1, FUEL = T.WINONA_BATTERY_LOW_MAX_FUEL_TIME },
		{ name = "wunny_royalbattery_low", CIRCUIT = WIRE * 1.5, RATE = .5, FUEL = T.WINONA_BATTERY_LOW_MAX_FUEL_TIME * 2 },
	},
	battery_high = {
		{ name = "wunny_battery_high", CIRCUIT = WIRE, RATE = 1 },
		{ name = "wunny_royalbattery_high", CIRCUIT = WIRE * 1.5, RATE = .5 },
	},
}

local kinds = {} -- prefab, kit e desenho de posicionamento -> tipo
Machines.NAMES = {}
for kind, versions in pairs(Machines.LIST) do
	kinds["winona_" .. kind], kinds["winona_" .. kind .. "_item_placer"] = kind, kind
	for _, K in ipairs(versions) do
		table.insert(Machines.NAMES, K.name)
		for _, suffix in ipairs({ "", "_placer", "_item_placer" }) do
			kinds[K.name .. suffix] = kind
		end
	end
end
-- outras coisas que dão energia ou usam a rede (a roda entra por aqui)
function Machines.AddKind(name, kind)
	table.insert(Machines.NAMES, name)
	kinds[name], kinds[name .. "_placer"] = kind, kind
end

function Machines.Is(kind, recipename, placerinst)
	return kinds[recipename or ""] == kind or (placerinst ~= nil and kinds[placerinst.prefab] == kind)
end

function Machines.IsBattery(recipename, placerinst)
	return Machines.Is("battery_low", recipename, placerinst) or Machines.Is("battery_high", recipename, placerinst)
end

function Machines.IsEngineer(prefab)
	return prefab == "winona" or prefab == "wunny"
end

-- Construção de antes de guardar o dono: a primeira Wunny que aparecer a adota
function Machines.IsMine(inst, user)
	return user.userid == inst._engineerid or (inst._engineerid == nil and user.prefab == "wunny")
end

function Machines.AddFilters(inst)
	for _, name in ipairs(Machines.NAMES) do
		inst.components.deployhelper:AddRecipeFilter(name)
	end
end

--------------------------------------------------------------------------------
-- Pegar com um clique: a máquina vira o kit dela, com a carga junto
--------------------------------------------------------------------------------
local function SetIcon(inst, K)
	inst.components.inventoryitem.imagename = K.name
	inst.components.inventoryitem.atlasname = "images/wunny_bunnykit.xml"
end

local function MakeKit(inst)
	local item = inst._wunny_tokit(inst)
	item._wunny_paid = inst._wunny_paid -- ver wunny_fairloot.lua
	return item
end

local function IsGone(inst)
	local health = inst.components.health
	return inst:HasTag("burnt") or (health ~= nil and health:IsDead()) or inst._wunny_tokit == nil
end

local function OnPickup(inst, picker)
	if picker == nil or picker.components.inventory == nil or IsGone(inst) then
		return true -- não vai para o bolso
	end
	local pos, item = inst:GetPosition(), MakeKit(inst)
	inst:Remove()
	picker.components.inventory:GiveItem(item, nil, pos)
	return true
end

-- Versão antiga: a própria máquina ficava no inventário ou no baú. Troca pelo kit, no mesmo lugar.
local function FixOld(inst)
	local own = inst.components.inventoryitem
	if IsGone(inst) then
		own.canbepickedup = false
	elseif own ~= nil and own:IsHeld() then
		local holder, slot, item = own:GetContainer(), own:GetSlotNum(), MakeKit(inst)
		own:RemoveFromOwner(true)
		inst:Remove()
		if holder ~= nil then
			holder:GiveItem(item, slot)
		end
	end
end

function Machines.SetUp(inst, K, tokit)
	inst._wunny_tokit = tokit
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.nobounce = true
	inst.components.inventoryitem:SetSinks(false)
	inst.components.inventoryitem:SetOnPickupFn(OnPickup)
	SetIcon(inst, K)
	inst:ListenForEvent("onburnt", FixOld)
	inst:DoTaskInTime(0, FixOld)
	if inst.components.health ~= nil then
		inst.components.health.canmurder = false
	end
	if K.DAMAGE ~= nil then
		inst.components.combat.damagemultiplier = K.DAMAGE -- o projétil refaz o dano base a cada tiro
	end
end

function Machines.SetUpItem(inst, K)
	SetIcon(inst, K)
end

return Machines
