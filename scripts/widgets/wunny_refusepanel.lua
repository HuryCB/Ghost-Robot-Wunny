--[[
	PAINEL DOS ITENS RECUSADOS — a tecla abre quando o mouse não está sobre um item.
	Mostra a lista de wunny_refuse.lua; clicar num item o tira dela (`onrelease`, ligado ao RPC).
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"

local Refuse = require "wunny_refuse"

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, 1 }
local DIM = { .74, .72, .66, 1 }

local COLUMNS, CELL = 12, 46
local PAD, TITLE_H, NOTE_H = 14, 36, 24
local PANEL_W = COLUMNS * CELL + PAD * 2
local BOTTOM = 178 -- livre do inventário e da mochila integrada

local WunnyRefusePanel = Class(Widget, function(self, keyname, onrelease)
	Widget._ctor(self, "WunnyRefusePanel")

	self.keyname = keyname
	self.onrelease = onrelease
	self.bg = self:AddChild(Image("images/global.xml", "square.tex"))
	self.bg:SetTint(0, 0, 0, .82)
	self.title = self:AddChild(Text(HEADERFONT, 26, "", GOLD))
	self.icon = self:AddChild(Widget("icon"))
	Icon(self.icon, { "backpack", off = true }, 34)
	self.note = self:AddChild(Text(CHATFONT, 20, "", DIM))
	self.close = self:AddChild(ImageButton("images/global.xml", "square.tex"))
	self.close.scale_on_focus = false
	self.close.move_on_click = false
	self.close:ForceImageSize(28, 28)
	self.close:SetImageNormalColour(1, .86, .38, .16)
	self.close:SetImageFocusColour(1, .86, .38, .5)
	self.close:AddChild(Text(CHATFONT, 20, "X", WHITE)):SetClickable(false)
	self.close:SetOnClick(function() self:Hide() end)
	self.cells = self:AddChild(Widget("cells"))

	self:SetList({})
	self:Hide()
end)

function WunnyRefusePanel:SetList(list)
	self.cells:KillAllChildren()

	local rows = math.max(1, math.ceil(#list / COLUMNS))
	local h = PAD * 2 + TITLE_H + NOTE_H + rows * CELL
	self.bg:SetSize(PANEL_W, h)
	self:SetPosition(0, BOTTOM + h * .5)

	local y = h * .5 - PAD
	self.title:SetString(#list == 0 and "NENHUM ITEM RECUSADO" or "ITENS RECUSADOS: " .. #list)
	self.title:SetPosition(0, y - TITLE_H * .5 + 4)
	self.icon:SetPosition(-PANEL_W * .5 + PAD + 18, y - TITLE_H * .5 + 2)
	self.close:SetPosition(PANEL_W * .5 - 22, y - 12)
	y = y - TITLE_H
	self.note:SetString(#list == 0 and ("Aponte o mouse para um item e aperte " .. self.keyname .. ".") or "Clique num item para voltar a aceitar.")
	self.note:SetPosition(0, y - NOTE_H * .5)
	y = y - NOTE_H

	for i, prefab in ipairs(list) do
		local col, row = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
		local button = self.cells:AddChild(ImageButton("images/global.xml", "square.tex"))
		button.scale_on_focus = false
		button.move_on_click = false
		button:ForceImageSize(CELL - 4, CELL - 4)
		button:SetImageNormalColour(1, .86, .38, .16)
		button:SetImageFocusColour(1, .86, .38, .5)
		button:SetPosition(-PANEL_W * .5 + PAD + (col + .5) * CELL, y - (row + .5) * CELL)
		button:SetTooltip(Refuse.GetName(prefab))
		button:SetOnClick(function() self.onrelease(prefab) end)

		local tex = prefab .. ".tex"
		local atlas = GetInventoryItemAtlas(tex, true)
		local recipe = atlas == nil and AllRecipes[prefab] or nil
		if recipe ~= nil and recipe.atlas ~= nil then -- item de mod: o ícone da receita
			tex, atlas = recipe.image, recipe:GetAtlas()
		end
		local icon
		if atlas ~= nil then
			icon = button:AddChild(Image(atlas, tex))
			icon:SetSize(CELL - 8, CELL - 8)
		else -- sem ícone com o nome do prefab: o começo do nome
			icon = button:AddChild(Text(CHATFONT, 15, "", WHITE))
			icon:SetTruncatedString(Refuse.GetName(prefab), CELL - 6, nil, true)
		end
		icon:SetClickable(false)
	end
end

return WunnyRefusePanel
