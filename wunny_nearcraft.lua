--[[
	Fabricar com os materiais guardados por perto (baú, bicho, bolsa), sem abrir. Vale para todos os jogadores do mundo.
	Para desligar: opção "near_craft" do mod, ou tire o modimport do modmain. As contas estão em scripts/wunny_nearcraft.lua.

	O jogo pergunta ao inventário "tem tanto disto?" (Has), "quais itens gastar?" (GetCraftingIngredient) e os retira
	(RemoveItem). Aqui as três respostas passam a incluir os baús. O terceiro argumento de Has só é usado para fabricar.
]]
local Near = GLOBAL.require("wunny_nearcraft")

-- Canal próprio, registrado mesmo desligado: não muda a numeração das outras mensagens do mod.
AddClientModRPCHandler("wunny_nearcraft", "counts", Near.Receive)

local range = GetModConfigData("near_craft")
Near.ALL = GetModConfigData("near_kinds") ~= "structures"
Near.RANGE = GLOBAL.type(range) == "number" and range or range == false and 0 or 16
if Near.RANGE <= 0 then
	return
end

AddComponentPostInit("inventory", function(self)
	local _Has, _Get, _Remove = self.Has, self.GetCraftingIngredient, self.RemoveItem
	self.Has = function(inventory, item, amount, crafting, ...)
		local enough, found = _Has(inventory, item, amount, crafting, ...)
		if crafting and inventory.inst:HasTag("player") then
			found = found + Near.Count(inventory.inst, item)
			enough = found >= amount
		end
		return enough, found
	end
	self.GetCraftingIngredient = function(inventory, item, amount, ...)
		local found = _Get(inventory, item, amount, ...)
		return inventory.inst:HasTag("player") and Near.AddIngredients(inventory.inst, found, item, amount) or found
	end
	self.RemoveItem = function(inventory, item, wholestack, crafting, ...)
		local chest = crafting and inventory.inst:HasTag("player") and Near.GetChestOf(inventory.inst, item) or nil
		if chest == nil then
			return _Remove(inventory, item, wholestack, crafting, ...)
		end
		Near.Forget(inventory.inst)
		return chest.components.container:RemoveItem(item, wholestack)
	end
end)

AddClassPostConstruct("components/inventory_replica", function(self)
	local _Has = self.Has
	self.Has = function(inventory, item, amount, crafting, ...)
		local enough, found = _Has(inventory, item, amount, crafting, ...)
		if crafting and inventory.inst.components.inventory == nil and inventory.inst == GLOBAL.ThePlayer then
			found = found + Near.Count(inventory.inst, item)
			enough = found >= amount
		end
		return enough, found
	end
	-- Para o Hury Mods: não contar duas vezes, e saber o que há em baú por perto ainda não aberto.
	if self.inst ~= nil then
		self.inst.wunny_nearby_count = function(prefab) return Near.Count(self.inst, prefab) end
		self.inst.wunny_nearby_counts = function() return Near.GetKnown(self.inst) end
	end
end)

AddPlayerPostInit(function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	inst:DoPeriodicTask(Near.PERIOD, function()
		if inst == GLOBAL.ThePlayer then
			Near.Sync(inst, function() inst:PushEvent("refreshcrafting") end) -- quem hospeda conta direto
		elseif inst.userid ~= nil and inst.userid ~= "" then
			Near.Sync(inst, function(text)
				SendModRPCToClient(GetClientModRPC("wunny_nearcraft", "counts"), inst.userid, text)
			end)
		end
	end, 1 + GLOBAL.math.random())
end)
