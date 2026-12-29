--[[
	Planos de construção: botão no menu de fabricação, posicionamento, ações e etiquetas (regras em
	scripts/wunny_plans.lua). Para desligar, use a opção "plans" do mod ou tire o modimport do modmain.

	O posicionamento é o do jogo (e o de mods como o Geometric Placement): o controle do jogador acredita
	que a construção está pronta para colocar, só enquanto o plano está na mão, e o clique vira plano.
]]

local require = GLOBAL.require
local Plans = require("wunny_plans")

table.insert(PrefabFiles, "wunny_plan")
GLOBAL.STRINGS.NAMES.WUNNY_PLAN = "Plano"

if GetModConfigData("plans") == false then
	return -- planos que já existem no mundo continuam salvos
end

AddModRPCHandler(modname, "wunny_plan_place", Plans.Place)

-- Ações no plano: esquerdo entrega, direito desmancha
local deliver = AddAction("WUNNY_PLANDELIVER", "Entregar materiais", function(act)
	return act.target ~= nil and act.target.components.wunny_plan ~= nil and act.target.components.wunny_plan:Deliver(act.doer)
end)
local cancel = AddAction("WUNNY_PLANCANCEL", "Desmanchar plano", function(act)
	return act.target ~= nil and act.target.components.wunny_plan ~= nil and act.target.components.wunny_plan:Cancel()
end)
for _, action in ipairs({ deliver, cancel }) do
	action.distance = 2
	for _, sg in ipairs({ "wilson", "wilson_client" }) do
		AddStategraphActionHandler(sg, GLOBAL.ActionHandler(action, "doshortaction"))
	end
end
AddComponentAction("SCENE", "wunny_plan", function(inst, doer, actions, right)
	table.insert(actions, right and cancel or deliver)
end)

--------------------------------------------------------------------------------
-- Cliente

local current -- { recipe, skin, placer } do plano na mão
local in_update = false

local function IsPlanning(player, recipename)
	return current ~= nil and player.components.playercontroller ~= nil
		and player.components.playercontroller.placer == current.placer and current.placer ~= nil
		and current.recipe.name == recipename
end

local function StartPlanning(player, recipe, skin)
	local controller = player.components.playercontroller
	controller:StartBuildPlacementMode(recipe, skin)
	local placer = controller.placer
	if placer == nil then
		return
	end
	current = { recipe = recipe, skin = skin, placer = placer }
	placer.components.placer.testfn = function(pt, rot)
		return Plans.CanPlaceAt(pt, recipe, rot, player)
	end
end

local function Hook(player)
	local controller, builder = player.components.playercontroller, player.replica.builder
	if controller == nil or builder == nil or controller._wunny_plans then
		return
	end
	controller._wunny_plans = true

	-- O controle larga o que não está pago; só para ele, e só para o plano na mão, está pago.
	local _OnUpdate = controller.OnUpdate
	controller.OnUpdate = function(self, ...)
		in_update = true
		_OnUpdate(self, ...)
		in_update = false
	end
	local _IsBuildBuffered = builder.IsBuildBuffered
	builder.IsBuildBuffered = function(self, name, ...)
		return in_update and IsPlanning(player, name) or _IsBuildBuffered(self, name, ...)
	end
	local _MakeRecipeAtPoint = builder.MakeRecipeAtPoint
	builder.MakeRecipeAtPoint = function(self, recipe, pt, rot, skin, ...)
		if recipe == nil or not IsPlanning(player, recipe.name) then
			return _MakeRecipeAtPoint(self, recipe, pt, rot, skin, ...)
		end
		current = nil
		SendModRPCToServer(GetModRPC(modname, "wunny_plan_place"), recipe.name, pt.x, pt.z, rot or 0, skin)
		if GLOBAL.TheInput:IsKeyDown(GLOBAL.KEY_SHIFT) then
			player:DoTaskInTime(0, function() StartPlanning(player, recipe, skin) end)
		end
	end
end

local function CanStart(owner, recipe)
	local builder = owner.replica.builder
	return builder ~= nil and Plans.CanPlan(recipe)
		and (builder:KnowsRecipe(recipe) or (builder:CanLearn(recipe.name) and GLOBAL.CanPrototypeRecipe(recipe.level, builder:GetTechTrees())))
end

local ImageButton = require("widgets/imagebutton")
AddClassPostConstruct("widgets/redux/craftingmenu_details", function(self)
	local _UpdateBuildButton = self.UpdateBuildButton
	if _UpdateBuildButton == nil then
		return -- o menu do jogo mudou: fica sem o botão, sem quebrar nada
	end
	self.UpdateBuildButton = function(details, ...)
		_UpdateBuildButton(details, ...)
		local root, recipe = details.build_button_root, details.data ~= nil and details.data.recipe or nil
		if root == nil or root.button == nil or recipe == nil then
			return
		end
		if root.wunny_plan ~= nil then
			root.wunny_plan:Kill()
			root.wunny_plan = nil
		end
		if GLOBAL.TheInput:ControllerAttached() or not CanStart(details.owner, recipe) then
			return
		end
		local button = root:AddChild(ImageButton(GLOBAL.GetInventoryItemAtlas("blueprint.tex"), "blueprint.tex"))
		button:ForceImageSize(38, 38)
		button.image:SetTint(.55, .8, 1, 1)
		button.scale_on_focus = false
		local w = root.button.text:GetRegionSize()
		button:SetPosition(math.min(100, GLOBAL.Clamp(w + 50, 145, 300) * .35 + 24), 0)
		button:SetHoverText("Planejar: marca o lugar em azul.\nTodos podem entregar os materiais aos poucos.\nSegure Shift ao clicar para marcar vários.", { offset_y = 60 })
		button:SetOnClick(function()
			local owner = details.owner
			local skin = details.skins_spinner ~= nil and details.skins_spinner:GetItem() or nil
			if skin == recipe.name then
				skin = nil
			end
			Hook(owner)
			owner.HUD:CloseCrafting()
			GLOBAL.SetCraftingAutopaused(false)
			StartPlanning(owner, recipe, skin)
		end)
		root.wunny_plan = button
	end
end)

local PlanInfo = require("widgets/wunny_planinfo")
AddClassPostConstruct("widgets/controls", function(self)
	self.inst:DoTaskInTime(0, function()
		local owner = self.owner
		if owner ~= nil and owner.HUD ~= nil and owner.HUD.wunny_planinfo == nil then
			owner.HUD.wunny_planinfo = owner.HUD:AddChild(PlanInfo(owner))
			owner.HUD.wunny_planinfo:MoveToBack()
		end
	end)
end)
