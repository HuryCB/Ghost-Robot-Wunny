-- Os rostos dos personagens no topo da lista de fabricar. Clicar mostra só os itens daquele; clicar de novo, todos.
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Widget = require "widgets/widget"
local Owner = require "wunny_craftowner"

local PER_ROW, WIDE, TALL, SIZE = 10, 46, 40, 37
local WIDTH = 462

local Faces = Class(Widget, function(self, onpick)
	Widget._ctor(self, "WunnyCraftFaces")
	self.onpick, self.buttons, self.height = onpick, {}, 0
	self.back = self:AddChild(Image("images/global.xml", "square.tex")) -- a lista rola por baixo
	self.back:SetTint(.13, .09, .06, 1)
end)

local function GetFace(name)
	if name == "wunny" then
		local def = CRAFTING_FILTERS.CHARACTER
		local owner = { prefab = "wunny" }
		return FunctionOrValue(def.atlas, owner, def), FunctionOrValue(def.image, owner, def)
	end
	return resolvefilepath("images/crafting_menu_avatars.xml"), "avatar_" .. name .. ".tex"
end

function Faces:MakeButton(name)
	local atlas = resolvefilepath(CRAFTING_ATLAS)
	local root = self:AddChild(Widget("face_" .. name))
	root:SetScale(SIZE / 64)
	local button = root:AddChild(ImageButton(atlas, "filterslot_frame.tex", "filterslot_frame_highlight.tex", nil, nil, "filterslot_frame_select.tex"))
	button:SetOnClick(function() self.onpick(name) end)
	root.button = button
	local face = button:AddChild(Image(GetFace(name)))
	face:ScaleToSize(80, 80)
	face:MoveToBack()
	root.bg = button:AddChild(Image(atlas, "filterslot_bg.tex"))
	root.bg:MoveToBack()
	root.focus_forward = button
	return root
end

-- owners: { nome -> { n quantos itens, can dá para fabricar algum agora } }; picked: nome ou nil. Devolve a altura usada.
function Faces:Fill(owners, picked)
	local shown = {}
	for _, name in ipairs(Owner.ORDER) do
		local info, button = owners[name], self.buttons[name]
		if info ~= nil then
			if button == nil then
				button = self:MakeButton(name)
				self.buttons[name] = button
			end
			table.insert(shown, button)
			local title = name == "mod" and "Outros mods" or name == "wunny" and "Wunny" or STRINGS.CHARACTER_NAMES[name] or name
			button:SetHoverText(string.format("%s: %d %s%s", title, info.n, info.n == 1 and "item" or "itens", name == picked and "\nClique: mostrar todos" or ""), { offset_y = 34 })
			button.bg:SetTexture(resolvefilepath(CRAFTING_ATLAS), info.can and "filterslot_bg_highlight.tex" or "filterslot_bg.tex")
			if name == picked then
				button.button:Select()
			else
				button.button:Unselect()
			end
			button:Show()
		elseif button ~= nil then
			button:Hide()
		end
	end
	local rows = math.ceil(#shown / PER_ROW)
	local per = math.ceil(#shown / math.max(1, rows))
	self.height = rows * TALL + 4
	for i, button in ipairs(shown) do
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		button:SetPosition((col - (per - 1) / 2) * WIDE, self.height / 2 - 2 - TALL * (row + .5))
	end
	self.back:SetSize(WIDTH, self.height)
	return self.height
end

return Faces
