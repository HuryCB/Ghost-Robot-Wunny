--[[
	ROSTOS NO MENU DE FABRICAR: na categoria do personagem, uma fileira com quem tem itens ali, para ver só os de um.
	Só no cliente. Quem é dono de cada receita está em scripts/wunny_craftowner.lua; os botões, em
	scripts/widgets/wunny_craftfaces.lua. Só aparece para quem fabrica coisas de 3 personagens ou mais.
	Para desligar, use a opção "craft_faces" ou tire o modimport do modmain.
]]
if GLOBAL.TheNet:IsDedicated() or GetModConfigData("craft_faces") == false then
	return
end

local ROW, MIN = 66, 3 -- altura de uma linha da lista do jogo; com quantos personagens a fileira aparece
local Owner = GLOBAL.require("wunny_craftowner")
local CATEGORY = "CHARACTER"

-- Um erro aqui desliga só a fileira; o menu do jogo continua.
local broken = false
local function Try(fn, ...)
	if not broken then
		local ok, err = GLOBAL.pcall(fn, ...)
		if not ok then
			broken = true
			print("[Wunny] rostos no menu de fabricar desligados: " .. GLOBAL.tostring(err))
		end
	end
end

local function GetOwners(self)
	local list, total = {}, 0
	for name in GLOBAL.pairs(GLOBAL.CRAFTING_FILTERS[CATEGORY].default_sort_values) do
		local data = self.crafting_hud.valid_recipes[name]
		if data ~= nil and not data.meta.hide_due_to_missing_skin and data.meta.build_state ~= "hide" then
			local owner = Owner.GetOwner(data.recipe)
			if list[owner] == nil then
				list[owner], total = { n = 0, can = false }, total + 1
			end
			list[owner].n = list[owner].n + 1
			list[owner].can = list[owner].can or data.meta.can_build or false
		end
	end
	return list, total
end

local function Update(self)
	local owners, total, on = nil, 0, self.current_filter_name == CATEGORY and not GLOBAL.TheInput:ControllerAttached()
	if on then
		owners, total = GetOwners(self)
		on = total >= MIN
	end
	local height = 0
	if on then
		if self._wunny_faces == nil then
			self._wunny_faces = self.recipe_grid.parent:AddChild(GLOBAL.require("widgets/wunny_craftfaces")(function(name)
				self._wunny_face = self._wunny_face ~= name and name or nil
				self:ApplyFilters()
			end))
			self.itemlist_split:MoveToFront()
		end
		if self._wunny_face ~= nil and owners[self._wunny_face] == nil then
			self._wunny_face = nil
		end
		height = self._wunny_faces:Fill(owners, self._wunny_face)
		local x, y = self.recipe_grid:GetPosition():Get()
		local _, tall = self.recipe_grid:GetScrollRegionSize()
		self._wunny_faces:SetPosition(x, y + tall / 2 - height / 2)
		self._wunny_faces:Show()
	elseif self._wunny_faces ~= nil then
		self._wunny_faces:Hide()
	end
	if height ~= (self._wunny_pad or 0) then
		self._wunny_pad = height
		self.recipe_grid:SetScrollPadding(height / ROW, self.recipe_grid.end_scroll_offset) -- a lista começa abaixo dos rostos
	end
	self._wunny_on = on
end

AddClassPostConstruct("widgets/redux/craftingmenu_widget", function(self)
	local _ApplyFilters = self.ApplyFilters
	self.ApplyFilters = function(menu, ...)
		Try(Update, menu)
		local face, category = menu._wunny_face, GLOBAL.CRAFTING_FILTERS[CATEGORY]
		if broken or not menu._wunny_on or face == nil then
			return _ApplyFilters(menu, ...)
		end
		-- O jogo monta a lista dele, com ordem e tudo; só emprestamos uma categoria menor durante a chamada.
		local all, some = category.default_sort_values, {}
		for name, i in GLOBAL.pairs(all) do
			local recipe = GLOBAL.AllRecipes[name]
			if recipe ~= nil and Owner.GetOwner(recipe) == face then
				some[name] = i
			end
		end
		category.default_sort_values = some
		local ok, err = GLOBAL.pcall(_ApplyFilters, menu, ...)
		category.default_sort_values = all
		if not ok then
			GLOBAL.error(err, 0)
		end
	end
	local _UpdateFilterButtons = self.UpdateFilterButtons
	self.UpdateFilterButtons = function(menu, ...)
		local result = _UpdateFilterButtons(menu, ...)
		if menu._wunny_on then
			Try(Update, menu) -- o que já dá para fabricar mudou
		end
		return result
	end
end)
