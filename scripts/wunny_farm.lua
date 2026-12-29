--[[
	CASA DE CRIAÇÃO: com o laço (wunny_farmbow) numa casa de coelho, o morador dela não vira amigo
	da Wunny sozinho. Ele volta a ser um bunnyman selvagem: todos podem bater nele e ele revida.
	É o que permite uma farm de coelhos, como o enfeite que a Webber põe nos ninhos.

	- Amarrar: usar o laço na casa. Se o morador já seguia alguém, ele é solto.
	- Tirar: uma martelada só solta o laço, que cai no chão; a casa não perde nada.
	- Coelho com a tag "wunny_farmbunny" fica fora do exército (armaria, enfermaria, ringue, painel,
	  recrutamento). O comedouro continua acelerando a volta dos moradores.
	- Dar cenoura a ele ainda o torna amigo, porque isso é de propósito.

	A tag existe nos dois lados: é o cliente que decide mostrar "Atacar".
	Para desligar tudo, tire o modimport de wunny_farm.lua do modmain.
]]

local TAG = "wunny_farmbunny"

local HOUSES = table.invert({
	"rabbithouse", "wunnyrabbithouse", "newbunnyhouse", "daybunnyhouse", "dwarfbunnyhouse",
	"everythingbunnyhouse", "shadowbunnyhouse", "ultrabunnyhouse",
})

local function IsFarmBunny(ent)
	return ent:HasTag(TAG)
end

-- Nos dois lados.
local function CanTie(house)
	return HOUSES[house.prefab] ~= nil and not house:HasAnyTag("wunny_farmhouse", "burnt", "fire")
end

local function UpdateBunny(bunny)
	if not bunny:IsValid() then
		return
	end
	local house = bunny._wunny_farmhouse
	local wild = house ~= nil and house:IsValid() and house:HasTag("wunny_farmhouse")
		and house.components.spawner ~= nil and house.components.spawner.child == bunny
		and (bunny.components.follower == nil or bunny.components.follower:GetLeader() == nil)
	if wild then
		bunny:AddTag(TAG)
	else
		bunny:RemoveTag(TAG)
	end
end

local function WatchChild(house)
	local bunny = house.components.spawner ~= nil and house.components.spawner.child or nil
	if bunny == nil then
		return
	end
	if bunny._wunny_farmhouse == nil then
		bunny:ListenForEvent("leaderchanged", UpdateBunny)
	end
	bunny._wunny_farmhouse = house
	UpdateBunny(bunny)
end

local function SetBow(house, tied)
	if tied == house:HasTag("wunny_farmhouse") then
		return
	end
	if tied then
		house:AddTag("wunny_farmhouse")
		house._wunny_farmbow = SpawnPrefab("wunny_farmbow_fx")
		house._wunny_farmbow:Attach(house)
	else
		house:RemoveTag("wunny_farmhouse")
		if house._wunny_farmbow ~= nil then
			house._wunny_farmbow:Remove()
			house._wunny_farmbow = nil
		end
	end
	WatchChild(house)
end

local function Tie(house, item)
	if not CanTie(house) then
		return false
	end
	local bunny = house.components.spawner.child
	if bunny ~= nil and bunny.components.follower ~= nil and bunny.components.follower:GetLeader() ~= nil then
		bunny.components.follower:SetLeader(nil)
	end
	SetBow(house, true)
	house.SoundEmitter:PlaySound("dontstarve/common/together/teleport_sand/out")
	if item.components.stackable ~= nil then
		item.components.stackable:Get():Remove()
	else
		item:Remove()
	end
	return true
end

-- Servidor, por casa.
local function Install(house)
	local spawner, workable = house.components.spawner, house.components.workable
	if spawner == nil or workable == nil then
		return
	end

	local _TakeOwnership = spawner.TakeOwnership
	spawner.TakeOwnership = function(self, ...)
		_TakeOwnership(self, ...)
		if house:HasTag("wunny_farmhouse") then
			WatchChild(house)
		end
	end

	local _WorkedBy = workable.WorkedBy
	workable.WorkedBy = function(self, worker, ...)
		if not house:HasTag("wunny_farmhouse") then
			return _WorkedBy(self, worker, ...)
		end
		SetBow(house, false)
		house.components.lootdropper:SpawnLootPrefab("wunny_farmbow")
		house.AnimState:PlayAnimation("hit")
		house.AnimState:PushAnimation("idle", true)
	end

	house:ListenForEvent("burntup", function() SetBow(house, false) end)

	local _OnSave, _OnLoad = house.OnSave, house.OnLoad
	house.OnSave = function(inst, data, ...)
		data.wunny_farmbow = inst:HasTag("wunny_farmhouse") or nil
		if _OnSave ~= nil then
			return _OnSave(inst, data, ...)
		end
	end
	house.OnLoad = function(inst, data, ...)
		if _OnLoad ~= nil then
			_OnLoad(inst, data, ...)
		end
		if data ~= nil and data.wunny_farmbow and not inst:HasTag("burnt") then
			SetBow(inst, true)
		end
	end
end

return {
	TAG = TAG,
	HOUSES = HOUSES,
	IsFarmBunny = IsFarmBunny,
	CanTie = CanTie,
	Tie = Tie,
	Install = Install,
}
