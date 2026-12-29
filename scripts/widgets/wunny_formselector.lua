--[[
	SELETOR DE FORMAS DE COELHO — Shift+B abre e fecha.

	Lista as cinco formas. As aprendidas são clicáveis e definem qual delas o B ativa; as
	outras ficam apagadas e dizem em que casa se aprende. Escolher não transforma: o B
	continua sendo o único gatilho.

	Lê os netvars preenchidos por SyncFormList (wunny_bunnyform.lua) e pede a troca ao
	servidor pela função `onselect`, que o modmain liga ao RPC.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"
local BunnyForm = require "wunny_bunnyform"

-- Mesma ordem de FORM_ORDER em wunny_bunnyform.lua.
local FORM_NAMES = { "Comum", "Do dia", "Completa", "Sombria", "Ultra" }
local FORM_NOTES = {
	"a mais simples",
	"um pouco melhor em tudo",
	"boa luta e bom trabalho",
	"foge, atravessa paredes; gasta sanidade",
	"a mais forte; gasta o dobro de fome",
}

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, 1 }
local DIM = { .6, .58, .54, 1 }

local PANEL_W = 470
local ROW_H = 42
local TITLE_H = 34
local PAD = 8
local BELOW_BAR = 42 -- logo abaixo da barra de atalhos

local HOUSE_OF = {}
for house, form in pairs(BunnyForm.HOUSE_TO_FORM) do
	HOUSE_OF[form] = house
end

local WunnyFormSelector = Class(Widget, function(self, owner, on_left, onselect)
	Widget._ctor(self, "WunnyFormSelector")

	self.owner = owner
	self.rows = {}

	local panel_h = PAD * 2 + TITLE_H + ROW_H * #BunnyForm.FORM_ORDER
	self:SetPosition(on_left and PANEL_W * .5 + 12 or 0, -BELOW_BAR - panel_h * .5)

	local bg = self:AddChild(Image("images/global.xml", "square.tex"))
	bg:SetSize(PANEL_W, panel_h)
	bg:SetTint(0, 0, 0, .8)

	local y = panel_h * .5 - PAD - TITLE_H * .5
	local title = self:AddChild(Text(HEADERFONT, 24, "QUAL FORMA O B ATIVA?", GOLD))
	title:SetPosition(0, y)
	y = y - (TITLE_H + ROW_H) * .5

	for i, form in ipairs(BunnyForm.FORM_ORDER) do
		local button = self:AddChild(ImageButton("images/global.xml", "square.tex"))
		button.scale_on_focus = false
		button.move_on_click = false
		button:ForceImageSize(PANEL_W - PAD * 2, ROW_H - 4)
		button:SetImageDisabledColour(0, 0, 0, 0)
		button:SetPosition(0, y)
		button:SetOnClick(function()
			onselect(i)
			self:Hide()
		end)

		local text = button:AddChild(Text(CHATFONT, 21, ""))
		text:SetRegionSize(PANEL_W - PAD * 4 - ROW_H, ROW_H)
		text:SetPosition(ROW_H * .5, 0)
		text:SetHAlign(ANCHOR_LEFT)
		text:SetClickable(false)

		self.rows[i] = { button = button, text = text, form = form, house = button:AddChild(Widget("house")) }
		self.rows[i].house:SetPosition(-PANEL_W * .5 + PAD + ROW_H * .5 + 2, 0)
		self.rows[i].house:SetClickable(false)
		y = y - ROW_H
	end

	self:Refresh()
	self.inst:ListenForEvent("wunny_formlist", function() self:Refresh() end, owner)
	self:Hide()
end)

function WunnyFormSelector:Refresh()
	local chosen = BunnyForm.GetChosenIndex(self.owner)
	for i, row in ipairs(self.rows) do
		local known = BunnyForm.KnowsFormIndex(self.owner, i)
		row.house:KillAllChildren()
		Icon(row.house, known and "kit:" .. HOUSE_OF[row.form] or { "kit:" .. HOUSE_OF[row.form], off = true }, ROW_H - 6)
		if known then
			local is_chosen = i == chosen
			row.button:SetImageNormalColour(1, .86, .38, is_chosen and .35 or .08)
			row.button:SetImageFocusColour(1, .86, .38, .55)
			row.button:Enable()
			row.text:SetString(FORM_NAMES[i] .. " - " .. FORM_NOTES[i])
			row.text:SetColour(unpack(is_chosen and GOLD or WHITE))
		else
			row.button:Disable()
			local house = STRINGS.NAMES[string.upper(HOUSE_OF[row.form])] or HOUSE_OF[row.form]
			row.text:SetString(FORM_NAMES[i] .. " - aprenda na " .. house)
			row.text:SetColour(unpack(DIM))
		end
	end
end

function WunnyFormSelector:Toggle()
	if self.shown then
		self:Hide()
	else
		self:Refresh()
		self:Show()
	end
end

WunnyFormSelector.FORM_NAMES = FORM_NAMES
WunnyFormSelector.HOUSE_OF = HOUSE_OF

return WunnyFormSelector
