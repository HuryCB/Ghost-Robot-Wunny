--[[
	APARÊNCIA COM REI COELHO, no espírito da Wurt com o rei merm.

	Bunnymen: pelagem de guarda do rei (builds royal_*), um pouco maiores.
	Wunny: orelhas maiores com argolas de ouro e coroa; transformada, usa a pelagem royal.

	Só aparência: os bônus de vida e dano continuam em wunny_globalfunctions.lua (bunnymen) e
	em prefabs/wunny.lua (Wunny), que chamam este arquivo. Artes: tools/gen_royal_art.py.
]]

local ROYAL_BUILD = {
	manrabbit_build = "royal_manrabbit_build",
	daymanrabbit_build = "royal_daymanrabbit_build",
	everythingmanrabbit_build = "royal_everythingmanrabbit_build",
	shadowmanrabbit_build = "royal_shadowmanrabbit_build",
	ultramanrabbit_build = "royal_ultramanrabbit_build",
}

local COMMON_BUILD = table.invert(ROYAL_BUILD)

local BUNNY_SCALE = 1.1
local WUNNY_SCALE = 1.08

local function Puff(inst, scale)
	if inst:IsAsleep() or inst:IsInLimbo() then
		return
	end
	local fx = SpawnPrefab("small_puff")
	fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
	fx.Transform:SetScale(scale, scale, scale)
end

--------------------------------------------------------------------------------
-- Bunnymen
--------------------------------------------------------------------------------

-- Versão atual de um build de coelho. Os prefabs usam isto ao sair do estado de pesadelo.
local function GetBunnyBuild(inst, build)
	return inst._royal_look and ROYAL_BUILD[build] or build
end

local function ApplyBunny(inst, royal)
	inst._royal_looktask = nil
	if (inst._royal_look or false) == royal then
		return
	end
	inst._royal_look = royal

	inst._royal_basescale = inst._royal_basescale or inst.Transform:GetScale()
	local scale = inst._royal_basescale * (royal and BUNNY_SCALE or 1)
	inst.Transform:SetScale(scale, scale, scale)

	-- No pesadelo o build é o barbado; o fim do estado volta por GetBunnyBuild.
	if not inst.components.timer:TimerExists("forcenightmare") then
		local build = inst.AnimState:GetBuild()
		inst.AnimState:SetBuild(GetBunnyBuild(inst, COMMON_BUILD[build] or build))
	end
end

local function SetBunnyRoyal(inst, royal)
	if inst._royal_looktask ~= nil then
		inst._royal_looktask:Cancel()
		inst._royal_looktask = nil
	end
	if inst:GetTimeAlive() < 1 then -- nascendo ou carregando: já aparece pronto
		ApplyBunny(inst, royal)
		return
	end
	-- Atraso sorteado, como nos merms: o exército não troca todo no mesmo quadro.
	inst._royal_looktask = inst:DoTaskInTime(math.random() * .8, function()
		Puff(inst, 1.3)
		ApplyBunny(inst, royal)
	end)
end

--------------------------------------------------------------------------------
-- Wunny
--------------------------------------------------------------------------------

local function IsWunnyRoyal(inst)
	return inst._wunny_royal ~= nil and inst._wunny_royal:value()
end

local function RefreshWunnySymbols(inst)
	local mode = inst.components.skinner.skintype
	if IsWunnyRoyal(inst) and mode ~= "ghost_skin" then
		local build = mode == "beardlord_skin" and "wunny_royal_beardlord" or "wunny_royal"
		inst.AnimState:OverrideSymbol("hair", build, "hair")
		inst.AnimState:OverrideSymbol("HAIR_HAT", build, "HAIR_HAT")
	else
		inst.AnimState:ClearOverrideSymbol("hair")
		inst.AnimState:ClearOverrideSymbol("HAIR_HAT")
	end
end

-- Chamado no common_postinit: netvar tem de nascer nos dois lados.
local function SetupNetvars(inst, ondirty)
	inst._wunny_royal = net_bool(inst.GUID, "wunny._wunny_royal", "wunnyroyaldirty")
	if not TheWorld.ismastersim then
		inst:ListenForEvent("wunnyroyaldirty", ondirty)
	end
end

-- Servidor. Todo SetSkinMode (sanidade, forma, morte, guarda-roupa) remonta o rig, então a
-- coroa é reposta depois de cada um.
local function InstallWunny(inst)
	local skinner = inst.components.skinner
	local _SetSkinMode = skinner.SetSkinMode
	skinner.SetSkinMode = function(...)
		_SetSkinMode(...)
		RefreshWunnySymbols(inst)
	end
end

local function SetWunnyRoyal(inst, royal, silent)
	if IsWunnyRoyal(inst) == royal then
		return
	end
	inst._wunny_royal:set(royal)
	inst:ApplyAnimScale("wunny_royal", royal and WUNNY_SCALE or nil)
	RefreshWunnySymbols(inst)
	require("wunny_bunnyform").RefreshBuild(inst)

	if not silent then
		Puff(inst, 1.6)
		inst.components.talker:Say(royal and "Longa vida ao Rei Coelho!" or "O nosso rei... se foi.")
	end
end

return {
	ROYAL_BUILD = ROYAL_BUILD,
	GetBunnyBuild = GetBunnyBuild,
	SetBunnyRoyal = SetBunnyRoyal,
	IsWunnyRoyal = IsWunnyRoyal,
	SetupNetvars = SetupNetvars,
	InstallWunny = InstallWunny,
	SetWunnyRoyal = SetWunnyRoyal,
}
