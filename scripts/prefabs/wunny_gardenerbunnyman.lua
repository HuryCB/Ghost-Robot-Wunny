--[[
	JARDINEIRO DA HORTA (wunny_bunnygarden): um dwarfbunnyman que não luta nem segue ninguém e
	trabalha de dia. O trabalho está em brains/wunny_gardenerbrain.lua.
]]

local GARDEN = TUNING.WUNNY_KIT.GARDEN

local brain = require("brains/wunny_gardenerbrain")

local function IsBedtime()
	if TheWorld:HasTag("cave") then
		return TheWorld.state.iscavenight
	end
	return TheWorld.state.isnight
end

local function fn()
	local inst = Prefabs.dwarfbunnyman.fn()

	inst:AddTag("NOBLOCK") -- parado sobre a terra, impediria de arar

	if not TheWorld.ismastersim then
		return inst
	end

	local combat = inst.components.combat
	combat:SetRetargetFunction(nil, nil)
	combat:SetKeepTargetFunction(function() return false end)
	combat.SetTarget = function() end -- apanhou, foge

	inst.components.sleeper:SetSleepTest(function() return IsBedtime() end)
	inst.components.sleeper:SetWakeTest(function() return not IsBedtime() end)

	-- Nada de presente: nem segue por cenoura, nem veste armadura.
	inst.components.trader:SetAcceptTest(function() return false end)

	inst:SetBrain(brain)
	return inst
end

return Prefab("wunny_gardenerbunnyman", fn, {}, { "dwarfbunnyman", "farm_soil" })
