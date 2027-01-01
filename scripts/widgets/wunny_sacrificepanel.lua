--[[
	JANELA DO ALTAR DE SACRIFÍCIO. Uma linha por atributo: nível, ganho de agora, ganho do próximo, preço e o botão.
	Só desenha os níveis e as contagens enviados por scripts/wunny_sacrifice.lua, que também faz as contas.
]]
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"
local Sacrifice = require("wunny_sacrifice")

local GOLD, WHITE, DIM = { 1, .86, .38, 1 }, { 1, 1, 1, 1 }, { .62, .6, .56, 1 }
local W, ROW, TOP, FOOT = 740, 36, 42, 30
local H = TOP + ROW * #Sacrifice.KINDS + FOOT
local BOTTOM = 173 -- livre do inventário, como os outros painéis

local function MakeButton(parent, w, h, label)
	local button = parent:AddChild(ImageButton("images/global.xml", "square.tex"))
	button.scale_on_focus = false
	button.move_on_click = false
	button:ForceImageSize(w, h)
	button:SetImageNormalColour(1, .86, .38, .2)
	button:SetImageFocusColour(1, .86, .38, .5)
	button:SetImageDisabledColour(1, 1, 1, .05)
	button.label = button:AddChild(Text(CHATFONT, 21, label, WHITE))
	button.label:SetClickable(false)
	return button
end

-- Texto alinhado à esquerda, começando em x.
local function AddText(parent, x, width, size, colour)
	local text = parent:AddChild(Text(CHATFONT, size, "", colour))
	text.Put = function(self, str)
		self:SetTruncatedString(str, width, 60, true)
		self:SetPosition(x + self:GetRegionSize() * .5, 0)
	end
	return text
end

local WunnySacrificePanel = Class(Widget, function(self, onoffer, onclose)
	Widget._ctor(self, "WunnySacrificePanel")
	self:SetPosition(0, BOTTOM + H * .5)

	local bg = self:AddChild(Image("images/global.xml", "square.tex"))
	bg:SetSize(W, H)
	bg:SetTint(0, 0, 0, .84)

	self:AddChild(Text(HEADERFONT, 25, "Altar de Sacrifício", GOLD)):SetPosition(0, H * .5 - 21)
	local close = MakeButton(self, 26, 26, "X")
	close:SetPosition(W * .5 - 18, H * .5 - 18)
	close:SetOnClick(onclose)

	self.rows = {}
	for i, kind in ipairs(Sacrifice.KINDS) do
		local row = self:AddChild(Widget("row"))
		row:SetPosition(0, H * .5 - TOP - (i - .5) * ROW)
		if i % 2 == 1 then
			local stripe = row:AddChild(Image("images/global.xml", "square.tex"))
			stripe:SetSize(W - 12, ROW)
			stripe:SetTint(1, 1, 1, .05)
		end
		Icon(row, kind.icon or kind.item, 31, -W * .5 + 30, 0)
		row.name = AddText(row, -W * .5 + 52, 200, 21, WHITE)
		row.gain = AddText(row, -W * .5 + 258, 172, 20, GOLD)
		row.price = AddText(row, -W * .5 + 436, 194, 19, WHITE)
		row.button = MakeButton(row, 92, ROW - 7, "Sacrificar")
		row.button:SetPosition(W * .5 - 56, 0)
		row.button:SetOnClick(function() onoffer(i) end)
		self.rows[i] = row
	end

	local note = self:AddChild(Text(CHATFONT, 18, "O ganho é permanente. Vão primeiro os itens mais gastos; o que você está vestindo não entra.", DIM))
	note:SetPosition(0, -H * .5 + 15)
	self:Hide()
end)

-- state: { levels, have }, na ordem de KINDS, ou nil para fechar.
function WunnySacrificePanel:SetState(state)
	if state == nil then
		self:Hide()
		return
	end
	for i, kind in ipairs(Sacrifice.KINDS) do
		local row, level, have = self.rows[i], state.levels[i], state.have[i]
		local price = Sacrifice.GetPrice(level)
		local item, ready = Sacrifice.GetItemName(kind), have >= price
		row.name:Put(kind.label .. " (" .. level .. ")")
		row.gain:Put(Sacrifice.GetText(kind, level) .. " > " .. Sacrifice.GetText(kind, level + 1))
		row.price:Put(have .. "/" .. price .. " " .. item)
		row.price:SetColour(unpack(ready and WHITE or DIM))
		row.button.label:SetColour(unpack(ready and WHITE or DIM))
		row.button:SetTooltip(kind.tip or ("Entrega " .. price .. "x " .. item))
		if ready then
			row.button:Enable()
		else
			row.button:Disable()
		end
	end
	if not self.shown then
		if self.onopen ~= nil then
			self.onopen()
		end
		self:Show()
	end
end

return WunnySacrificePanel
