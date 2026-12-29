-- Livro de guerra e os coelhos de papel que saem dele. Regras em scripts/wunny_warbook.lua.
local BOOK = TUNING.WUNNY_KIT.BOOK
local ATLAS = "images/wunny_bunnykit.xml"
local BUILD = "wunny_bookbunnyman_build"

local Dash = require("wunny_burrowdash")
local WarBook = require("wunny_warbook")
local brain = require("brains/wunny_bookbunnymanbrain")

--------------------------------------------------------------------------------
-- Livro (o mesmo que MakeBook de prefabs/books.lua, com a arte própria)
--------------------------------------------------------------------------------
local function bookfn()
	local inst = CreateEntity()
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("books")
	inst.AnimState:SetBuild("wunny_warbook")
	inst.AnimState:PlayAnimation("book_tentacles")

	MakeInventoryFloatable(inst, "med", nil, .75, nil, nil, { bank = "books", anim = "book_tentacles" })

	inst:AddTag("book")
	inst:AddTag("bookcabinet_item") -- cabe na estante, que devolve os usos como nos outros livros

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst.swap_build = "swap_wunny_warbook"
	inst.swap_prefix = "book_tentacles"

	inst:AddComponent("inspectable")
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.atlasname = ATLAS
	inst.components.inventoryitem.imagename = "wunny_warbook"

	inst:AddComponent("book")
	inst.components.book:SetOnRead(WarBook.Read)
	inst.components.book:SetReadSanity(BOOK.sanity)

	inst:AddComponent("finiteuses")
	inst.components.finiteuses:SetMaxUses(BOOK.uses)
	inst.components.finiteuses:SetUses(BOOK.uses)
	inst.components.finiteuses:SetOnFinished(inst.Remove)

	inst:AddComponent("fuel")
	inst.components.fuel.fuelvalue = TUNING.MED_FUEL
	MakeSmallBurnable(inst, TUNING.MED_BURNTIME)
	MakeSmallPropagator(inst)
	MakeHauntableLaunch(inst)
	return inst
end

--------------------------------------------------------------------------------
-- Coelho de papel: o daybunnyman do mod, sem o que é de quem mora numa casa
--------------------------------------------------------------------------------
local function Leave(inst)
	if inst._wunny_leaving or inst.components.health:IsDead() then
		return
	end
	inst._wunny_leaving = true
	inst.components.inventory:DropEverything() -- não era para ter nada, mas nada se perde
	if inst:IsAsleep() or inst:IsInLimbo() or inst._wunny_burrowed or inst.components.freezable:IsFrozen() then
		inst:Remove()
		return
	end
	inst.components.combat:DropTarget()
	inst.sg:GoToState("wunny_burrow_in")
	-- Um quadro antes de virar o montinho de terra que anda.
	inst:DoTaskInTime((Dash.SETTINGS.bunnyform.hide_at - 1) * FRAMES, inst.Remove)
end

local function Renew(inst)
	if inst._wunny_booktask ~= nil then
		inst._wunny_booktask:Cancel()
	end
	inst._wunny_booktask = inst:DoTaskInTime(BOOK.time + math.random(), Leave)
	inst.components.health:SetPercent(1)
end

local function CheckLeader(inst)
	local leader = inst.components.follower:GetLeader()
	if leader == nil or not leader:IsValid() or leader:HasTag("playerghost") then
		Leave(inst)
		return
	end
	local sanity = leader.components.sanity
	local frenzy = sanity ~= nil and sanity:IsInsane()
	inst.components.combat.externaldamagemultipliers:SetModifier("wunny_frenzy", frenzy and BOOK.frenzy or 1)
end

-- Brota do chão ao lado da Wunny, já com alvo se houver briga.
local function Arrive(inst, player, target)
	player.components.leader:AddFollower(inst)
	Renew(inst)
	CheckLeader(inst)
	inst:DoPeriodicTask(1, CheckLeader)
	inst._wunny_burrowed = true
	inst._wunny_burrowtarget = target
	Dash.StartTravel(inst)
	inst.sg:GoToState("wunny_burrow_out")
end

local function bunnyfn()
	local inst = Prefabs.daybunnyman.fn()

	inst.AnimState:SetBuild(BUILD)
	inst.AnimState:SetClientsideBuildOverride("insane", BUILD, "manrabbit_beard_build")

	if not TheWorld.ismastersim then
		return inst
	end

	inst.persists = false
	inst.has_nightmare_state = nil -- a armadilha sombria trocaria a pelagem e os números
	inst._wunny_fightonly = true

	-- O bônus do rei já entrou na vida máxima: só troca a parte que é do coelho de base.
	local health = inst.components.health
	health:SetMaxHealth(health.maxhealth - TUNING.BUNNYMAN_HEALTH * 1.1 + BOOK.health)
	health:StopRegen()
	inst.components.combat.externaldamagemultipliers:SetModifier("wunny_book", BOOK.damage)

	inst:RemoveComponent("sanityaura") -- a companhia deles não devolve a sanidade que o livro cobrou
	inst.components.trader:SetAcceptTest(function() return false end)
	inst.components.lootdropper:SetLootSetupFn(nil)
	inst.components.sleeper:SetSleepTest(function() return false end)
	inst.components.sleeper:SetWakeTest(function() return true end)

	inst.Arrive = Arrive
	inst.Renew = Renew
	inst.Leave = Leave

	inst:SetBrain(brain)
	return inst
end

return Prefab("wunny_warbook", bookfn, {
		Asset("ANIM", "anim/books.zip"),
		Asset("ANIM", "anim/wunny_warbook.zip"),
		Asset("ANIM", "anim/swap_wunny_warbook.zip"),
	}, { "wunny_bookbunnyman" }),
	Prefab(WarBook.PREFAB, bunnyfn, { Asset("ANIM", "anim/wunny_bookbunnyman_build.zip") }, { "daybunnyman" })
