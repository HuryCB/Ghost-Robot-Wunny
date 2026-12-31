--[[
	PAINEL DE EQUIPAMENTO DO COELHO — botão direito num bunnyman abre e fecha.

	Fica logo acima do inventário, de onde os itens saem. Clicar num espaço com um item no
	cursor veste; de mão vazia, tira. Só desenha o estado enviado por wunny_outfit.lua e
	devolve os cliques por `onslot`, `oncommand` e `onclose`, que o modmain liga aos RPCs.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"

local SLOT_LABELS = { "Chapéu", "Armadura", "Mão" }
local SLOT_ICONS = { "equip_slot_head.tex", "equip_slot_body.tex", "equip_slot.tex" }

-- Mesma ordem de COMMANDS em wunny_outfit.lua.
local COMMANDS = {
	{ icon = "footballhat", text = "Vestir", tip = "Preenche os espaços vazios com o melhor do seu inventário" },
	{ icon = "backpack", text = "Tirar tudo", tip = "Traz de volta tudo que ele usa" },
	{ icon = "menu:filter_armour", text = "Vestir todos", tip = "O mesmo, para todos os seus coelhos por perto" },
	{ icon = "menu:filter_containers", text = "Recolher de todos", tip = "Traz de volta o equipamento de todos por perto" },
	{ icon = "kit:bunny_face", text = "Pegar no colo", tip = "Põe este coelho no seu inventário" },
	{ icon = "kit:bunny_face", text = "Pegar todos", tip = "Põe no inventário os coelhos que seguem você, até encher" },
}

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, 1 }
local DIM = { .6, .58, .54, 1 }

local PANEL_W, PANEL_H = 416, 290
local SLOT, SLOT_GAP = 64, 108
local BUTTON_W, BUTTON_H = 192, 36
local ABOVE_INVENTORY = 318 -- centro do painel, livre do inventário e da mochila integrada

local function MakeButton(parent, w, h, label, size)
	local button = parent:AddChild(ImageButton("images/global.xml", "square.tex"))
	button.scale_on_focus = false
	button.move_on_click = false
	button:ForceImageSize(w, h)
	button:SetImageNormalColour(1, .86, .38, .16)
	button:SetImageFocusColour(1, .86, .38, .5)
	local text = button:AddChild(Text(CHATFONT, size, label, WHITE))
	text:SetClickable(false)
	button.label = text
	return button
end

local WunnyOutfitPanel = Class(Widget, function(self, owner, onslot, oncommand, onclose)
	Widget._ctor(self, "WunnyOutfitPanel")

	self.owner = owner
	self:SetPosition(0, ABOVE_INVENTORY)

	local bg = self:AddChild(Image("images/global.xml", "square.tex"))
	bg:SetSize(PANEL_W, PANEL_H)
	bg:SetTint(0, 0, 0, .8)

	self.title = self:AddChild(Text(HEADERFONT, 24, "", GOLD))
	self.title:SetPosition(0, PANEL_H * .5 - 20)

	local close = MakeButton(self, 26, 26, "X", 20)
	close:SetPosition(PANEL_W * .5 - 18, PANEL_H * .5 - 18)
	close:SetOnClick(onclose)

	self.slots = {}
	for i, label in ipairs(SLOT_LABELS) do
		local slot = self:AddChild(ImageButton("images/hud.xml", SLOT_ICONS[i]))
		slot.scale_on_focus = false
		slot.move_on_click = false
		slot:ForceImageSize(SLOT, SLOT)
		slot:SetPosition((i - 2) * SLOT_GAP, PANEL_H * .5 - 83)
		slot:SetOnClick(function() onslot(i) end)

		slot.item = slot:AddChild(Image("images/hud.xml", SLOT_ICONS[i]))
		slot.item:SetClickable(false)
		slot.item:Hide()

		slot.label = slot:AddChild(Text(CHATFONT, 19, label, DIM))
		slot.label:SetPosition(0, -SLOT * .5 - 12)
		slot.label:SetClickable(false)

		self.slots[i] = slot
	end

	for i, command in ipairs(COMMANDS) do
		local button = MakeButton(self, BUTTON_W, BUTTON_H, command.text, 21)
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		button:SetPosition((col - .5) * (BUTTON_W + 10), -PANEL_H * .5 + 118 - row * (BUTTON_H + 8))
		button:SetTooltip(command.tip)
		if Icon(button, command.icon, 30, -BUTTON_W * .5 + 21, 0) ~= nil then
			button.label:SetPosition(16, 0)
		end
		button:SetOnClick(function() oncommand(i) end)
	end

	self:Hide()
end)

-- state: tabela de Describe() em wunny_outfit.lua, ou nil para fechar.
function WunnyOutfitPanel:SetState(state)
	self.state = state
	if state == nil then
		self:Hide()
		return
	end

	self.title:SetTruncatedString(state.name, PANEL_W - 80, 40, true)
	for i, slot in ipairs(self.slots) do
		local data = state.slots[i]
		if data.image ~= nil then
			slot.item:SetTexture(data.atlas, data.image)
			slot.item:SetSize(SLOT - 6, SLOT - 6)
			slot.item:Show()
			local label = data.percent ~= nil and (data.percent .. "%") or SLOT_LABELS[i]
			slot.label:SetString(data.count > 1 and (label .. " x" .. data.count) or label)
			slot.label:SetColour(unpack(WHITE))
			slot:SetTooltip(data.name .. ": clique para tirar ou trocar")
		else
			slot.item:Hide()
			slot.label:SetString(SLOT_LABELS[i])
			slot.label:SetColour(unpack(DIM))
			slot:SetTooltip(data.locked and "Este coelho não usa" or "Clique aqui com um item no cursor, ou Shift + clique no item")
		end
	end
	self:Show()
end

-- O coelho do painel usa alguma coisa neste espaço?
function WunnyOutfitPanel:Accepts(index)
	local slot = self.state ~= nil and index ~= nil and self.state.slots[index] or nil
	return slot ~= nil and not slot.locked
end

return WunnyOutfitPanel
