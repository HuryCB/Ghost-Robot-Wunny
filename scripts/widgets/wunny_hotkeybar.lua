--[[
	BARRA DE ATALHOS DA WUNNY — sempre visível, lembra as teclas durante o jogo.

	O painel completo (wunny_helppanel.lua) nasce fechado e só abre com o H; sem nada na
	tela dizendo isso, ele não era encontrado. Esta barra é o lembrete, e termina no H.

	POSIÇÃO: no centro do topo, que é a única borda livre na HUD da Wunny — a esquerda é do
	menu de fabricação, a direita tem os medidores e os circuitos do WX-78, e embaixo ficam
	inventário e chat. Dá para mudar ou desligar na configuração do mod ("hotkey_bar"),
	porque mods de barra de vida de chefe costumam usar o topo.

	ENXUTA (padrão, "hotkey_bar_style"): só tecla e figura, sem a faixa atrás. Os nomes ficam no painel do H.

	Só desenha: não consome clique. O único estado que lê é a forma de coelho escolhida, para
	mostrar ao lado do B.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"

local BunnyForm = require "wunny_bunnyform"
local FormSelector = require "widgets/wunny_formselector"
local FORM_NAMES, HOUSE_OF = FormSelector.FORM_NAMES, FormSelector.HOUSE_OF

local KEYS = {
	{ key = "V", icon = "rabbit", desc = "Salto" },
	{ key = "R", icon = "kit:wunny_burrow", desc = "Toca" },
	{ key = "B", desc = "Forma", shows_form = true },
	{ key = "Shift+B", icon = "wardrobe", desc = "Trocar" },
	{ orders = "", icon = "houndwhistle", desc = "Ordens" },
	{ orders = "Shift+", icon = "onemanband", desc = "Chamar" },
	{ extra = "refuse", icon = { "backpack", off = true }, desc = "Recusar" },
	{ extra = "hug", icon = "menu:filter_health", desc = "Abraço" },
	{ key = "H", icon = "blueprint", desc = "Ajuda" },
}

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, .9 }

local BAR_H = 28
local KEY_SIZE = 20
local PAD, GAP, KEY_GAP = 10, 12, 4
local ICON = 24
local SCALE = .88 -- cabe entre o menu de fabricação e o relógio, mesmo com as figuras

local WunnyHotkeyBar = Class(Widget, function(self, owner, align, orders_key, full)
	Widget._ctor(self, "WunnyHotkeyBar")
	self:SetClickable(false)

	self.owner = owner
	self.align = align
	self.full = full

	self.bg = self:AddChild(Image("images/global.xml", "square.tex"))
	self.bg:SetTint(0, 0, 0, .45)
	if not full then
		self.bg:Hide()
	end

	self.root = self:AddChild(Widget("keys"))
	self.keys = {}
	self.rows = {}

	for _, row in ipairs(KEYS) do
		local keyname = row.key or (row.extra ~= nil and TUNING.WUNNY_KEYS[row.extra]) or (row.orders .. orders_key) -- configuráveis
		local cap = self.root:AddChild(Image("images/global.xml", "square.tex"))
		cap:SetTint(GOLD[1], GOLD[2], GOLD[3], .9)
		local key = self.root:AddChild(Text(HEADERFONT, 19, keyname, { 0, 0, 0, 1 }))
		local desc = self.root:AddChild(Text(CHATFONT, 19, row.desc, WHITE))

		table.insert(self.rows, { data = row, cap = cap, key = key, desc = desc, icon = self.root:AddChild(Widget("icon")) })
		if row.icon ~= nil then
			Icon(self.rows[#self.rows].icon, row.icon, ICON)
		end
		self.keys[keyname] = cap
	end

	self:Refresh()
	self.inst:ListenForEvent("wunny_formlist", function() self:Refresh() end, owner)
end)

-- Refaz textos e posições: a largura muda com o nome da forma escolhida.
function WunnyHotkeyBar:Refresh()
	local chosen = BunnyForm.GetChosenIndex(self.owner)
	local form = FORM_NAMES[chosen]

	local x = PAD
	for _, row in ipairs(self.rows) do
		if row.data.shows_form then
			row.desc:SetString(form ~= nil and form or row.data.desc)
			row.icon:KillAllChildren()
			Icon(row.icon, form ~= nil and "kit:" .. HOUSE_OF[BunnyForm.FORM_ORDER[chosen]] or "rabbithouse", ICON)
		end

		local cap_w = math.max(KEY_SIZE, row.key:GetRegionSize() + 8)
		row.cap:SetSize(cap_w, KEY_SIZE)
		row.cap:SetPosition(x + cap_w * .5, 0)
		row.key:SetPosition(x + cap_w * .5, 0)
		x = x + cap_w + KEY_GAP
		row.icon:SetPosition(x + ICON * .5, 0)
		x = x + ICON + KEY_GAP

		if self.full then
			local w = row.desc:GetRegionSize()
			row.desc:SetPosition(x + w * .5, 0)
			x = x + w + GAP
		else
			row.desc:Hide()
			x = x - KEY_GAP + GAP
		end
	end

	local width = (x - GAP + PAD) * SCALE
	self.bg:SetSize(width, BAR_H)
	self.root:SetScale(SCALE)
	self.root:SetPosition(-width * .5, 0)
	self:SetPosition(self.align == "left" and width * .5 + 12 or 0, -BAR_H * .5 - 6)
end

-- Pisca a tecla apertada: confirma que o jogo recebeu o atalho mesmo quando a habilidade
-- é recusada pelo servidor (em combate, montada, sem forma sintonizada...).
function WunnyHotkeyBar:Flash(key)
	local cap = self.keys[key]
	if cap ~= nil then
		cap:TintTo({ r = 1, g = 1, b = 1, a = 1 }, { r = GOLD[1], g = GOLD[2], b = GOLD[3], a = .9 }, .35)
	end
end

return WunnyHotkeyBar
