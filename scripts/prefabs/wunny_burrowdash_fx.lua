--[[
	Peças visuais da toca-relâmpago (scripts/wunny_burrowdash.lua):
	  wunny_burrowdash_hole   buraco por onde ela entra e sai
	  wunny_burrowdash_mound  monte de terra com as orelhas dela, preso à Wunny no trajeto
	  wunny_burrowdash_burst  torrões voando ("burst" na entrada e na saída, "dig" ao começar a cavar)

	O buraco não é o prefab "rabbithole" de verdade de propósito: aquele tem spawner, física e
	persiste no save. Aqui só reaproveitamos a arte dele. Monte e torrões: tools/gen_burrow_art.py.
]]

local function MakeFx(name, zip, common, master)
	local assets = { Asset("ANIM", "anim/" .. zip .. ".zip") }

	return Prefab(name, function()
		local inst = CreateEntity()

		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddNetwork()

		inst:AddTag("FX")
		inst:AddTag("NOCLICK")

		common(inst)

		inst.persists = false
		inst.entity:SetPristine()

		if TheWorld.ismastersim and master ~= nil then
			master(inst)
		end
		return inst
	end, assets)
end

local function UseBurrowArt(inst)
	inst.AnimState:SetBank("wunny_burrow_fx")
	inst.AnimState:SetBuild("wunny_burrow_fx")
end

return MakeFx("wunny_burrowdash_hole", "rabbit_hole", function(inst)
		inst.AnimState:SetBank("rabbithole")
		inst.AnimState:SetBuild("rabbit_hole")
		inst.AnimState:PlayAnimation("idle")
		inst.AnimState:SetLayer(LAYER_BACKGROUND)
		inst.AnimState:SetSortOrder(3)
	end),
	MakeFx("wunny_burrowdash_mound", "wunny_burrow_fx", function(inst)
		UseBurrowArt(inst)
		inst.AnimState:PlayAnimation("appear")
		inst.AnimState:PushAnimation("idle", true)
		inst.Transform:SetScale(1.25, 1.25, 1.25)
	end),
	MakeFx("wunny_burrowdash_burst", "wunny_burrow_fx", function(inst)
		UseBurrowArt(inst)
		inst.AnimState:PlayAnimation("burst")
		inst.AnimState:SetFinalOffset(2)
	end, function(inst)
		inst:DoTaskInTime(1, inst.Remove)
	end)
