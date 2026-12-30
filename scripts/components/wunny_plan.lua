--[[
	PLANO DE CONSTRUÇÃO, lado do servidor: o que falta, o que já foi entregue, terminar e desmanchar.

	O material entregue é guardado como registro de salvamento do próprio item. Assim, ao desmanchar,
	volta exatamente o que entrou (comida meio podre continua meio podre, ferramenta gasta também).
	O preço é o de quem planejou, sem amuleto verde: ele gastaria uma carga por construção e aqui não.
]]

local Plan = Class(function(self, inst)
	self.inst = inst
	self.recipe = nil  -- nome da receita
	self.skin = nil
	self.userid = nil  -- quem planejou
	self.needs = {}    -- { { type, need, have } }
	self.records = {}  -- itens entregues
end)

local function Say(doer, text)
	if doer ~= nil and doer.components.talker ~= nil then
		doer.components.talker:Say(text)
	end
end

local function GetNaturalMod(player)
	local mod = player.components.builder.ingredientmod
	for _, item in pairs(player.components.inventory.equipslots) do
		if item.prefab == "greenamulet" then
			return player.prefab == "wunny" and mod or 1
		end
	end
	return mod
end

function Plan:Setup(recipe, skin, player)
	self.recipe = recipe.name
	self.skin = skin
	self.userid = player.userid
	local mod = GetNaturalMod(player)
	self.mod = mod
	for _, v in ipairs(recipe.ingredients) do
		if v.amount > 0 then
			table.insert(self.needs, { type = v.type, need = math.max(1, RoundBiasedUp(v.amount * mod)), have = 0 })
		end
	end
	self:Sync()
end

function Plan:Sync()
	self.inst:SetLook(self.recipe, self.skin, self.userid)
	self.inst:SetNeeds(self.needs)
end

function Plan:IsComplete()
	for _, v in ipairs(self.needs) do
		if v.have < v.need then
			return false
		end
	end
	return true
end

local function TakeFrom(inventory, item, count)
	local stack = item.components.stackable
	if stack ~= nil and count < stack:StackSize() then
		return stack:Get(count)
	end
	return inventory:RemoveItem(item, true, true)
end

-- Entrega tudo o que `doer` tem e ainda falta. Constrói quando completa.
function Plan:Deliver(doer)
	local builder, inventory = doer.components.builder, doer.components.inventory
	if builder == nil or inventory == nil then
		return false
	end
	local gave = false
	for _, v in ipairs(self.needs) do
		local missing = v.need - v.have
		if missing > 0 and builder.freebuildmode then
			v.have = v.need
			gave = true
		elseif missing > 0 then
			local found = inventory:GetCraftingIngredient(v.type, missing)
			if builder:CheckIngredientsForMimic({ found }) then
				self:Sync()
				return true
			end
			for item, count in pairs(found) do
				local taken = TakeFrom(inventory, item, count)
				if taken ~= nil then
					if taken.components.container ~= nil then
						taken.components.container:DropEverything(doer:GetPosition())
					end
					v.have = v.have + (taken.components.stackable ~= nil and taken.components.stackable:StackSize() or 1)
					table.insert(self.records, (taken:GetSaveRecord()))
					taken:Remove()
					gave = true
				end
			end
		end
	end
	self:Sync()
	if self:IsComplete() then
		return self:Build(doer)
	elseif not gave then
		Say(doer, "Não tenho nada do que falta aqui.")
	end
	return true
end

local function CanMake(player, recipe)
	local skills = player.components.skilltreeupdater
	return (recipe.builder_tag == nil or player:HasTag(recipe.builder_tag))
		and (recipe.no_builder_tag == nil or not player:HasTag(recipe.no_builder_tag))
		and (recipe.builder_skill == nil or (skills ~= nil and skills:IsActivated(recipe.builder_skill)))
end

-- Quem conta como construtor: quem planejou, se estiver neste mundo; senão, quem terminou.
function Plan:GetBuilder(doer, recipe)
	for _, player in ipairs(AllPlayers) do
		if player.userid == self.userid and player.userid ~= "" and CanMake(player, recipe) then
			return player
		end
	end
	return CanMake(doer, recipe) and doer or nil
end

function Plan:Build(doer)
	local recipe = AllRecipes[self.recipe]
	if recipe == nil then
		return false
	end
	local pt, rot = self.inst:GetPosition(), self.inst.Transform:GetRotation()
	local builder = self:GetBuilder(doer, recipe)
	if builder == nil then
		Say(doer, "O material está todo aí, mas só quem planejou sabe terminar.")
		return true
	elseif not TheWorld.Map:CanDeployRecipeAtPoint(pt, recipe, rot, builder) then
		Say(doer, "O material está todo aí, mas tem algo no caminho.")
		return true
	end
	local prod = SpawnPrefab(recipe.product, recipe.chooseskin or self.skin, nil, self.userid)
	if prod == nil then
		return false
	end
	self.inst:Remove()
	-- Daqui em diante, o mesmo que Builder:DoBuild faz com uma construção
	prod.Transform:SetPosition(pt:Get())
	prod.Transform:SetRotation(rot)
	-- O preço é o de quem planejou, seja quem for que termine
	require("wunny_fairlootmark").Mark(prod, self.mod)
	builder:PushEvent("buildstructure", { item = prod, recipe = recipe, skin = self.skin, wunny_plan = true })
	prod:PushEvent("onbuilt", { builder = builder, pos = pt })
	NotifyPlayerProgress("TotalItemsCrafted", 1, builder)
	local component = builder.components.builder
	if component.onBuild ~= nil then
		component.onBuild(builder, prod)
	end
	prod:OnBuilt(builder)
	if builder.userid == self.userid and not recipe.nounlock and not component:KnowsRecipe(recipe) and component:CanLearn(recipe.name) then
		component:UnlockRecipe(recipe.name)
	end
	return true
end

-- Devolve tudo no chão.
function Plan:Cancel()
	local x, y, z = self.inst.Transform:GetWorldPosition()
	for _, record in ipairs(self.records) do
		local item = SpawnSaveRecord(record)
		if item ~= nil then
			item.Transform:SetPosition(x, 0, z)
			if item.components.inventoryitem ~= nil then
				item.components.inventoryitem:OnDropped(true)
			end
		end
	end
	self.records = {}
	SpawnPrefab("small_puff").Transform:SetPosition(x, 0, z)
	self.inst:Remove()
	return true
end

function Plan:OnSave()
	return { recipe = self.recipe, skin = self.skin, userid = self.userid, mod = self.mod, needs = self.needs, records = self.records }
end

function Plan:OnLoad(data)
	self.recipe, self.skin, self.userid = data.recipe, data.skin, data.userid
	self.needs, self.records, self.mod = data.needs or {}, data.records or {}, data.mod
	local recipe = AllRecipes[self.recipe]
	if recipe == nil or recipe.placer == nil then
		-- O mod da construção saiu do mundo: devolve o material
		self.inst:DoTaskInTime(0, function() self:Cancel() end)
	else
		self:Sync()
	end
end

return Plan
