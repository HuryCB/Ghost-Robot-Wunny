--[[
	BARRA DE ATALHOS DA WUNNY — sempre visível, lembra as teclas durante o jogo.

	O painel completo (wunny_helppanel.lua) nasce fechado e só abre com o H; sem nada na
	tela dizendo isso, ele não era encontrado. Esta barra é o lembrete, e termina no H.

	POSIÇÃO: no centro do topo, que é a única borda livre na HUD da Wunny — a esquerda é do
	menu de fabricação, a direita tem os medidores e os circuitos do WX-78, e embaixo ficam
	inventário e chat. Dá para mudar ou desligar na configuração do mod ("hotkey_bar"),
	porque mods de barra de vida de chefe costumam usar o topo.

	Só desenha: não consome clique. O único estado que lê é a forma de coelho escolhida, para
	mostrar ao lado do B.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"

local BunnyForm = require "wunny_bunnyform"
local FORM_NAMES = require("widgets/wunny_formselector").FORM_NAMES

local KEYS = {
	{ key = "V", desc = "Salto" },
	{ key = "R", desc = "Toca" },
	{ key = "B", desc = "Forma", shows_form = true },
	{ key = "Shift+B", desc = "Trocar" },
	{ orders = "", desc = "Ordens" },
	{ orders = "Shift+", desc = "Chamar" },
	{ extra = "refuse", desc = "Recusar" },
	{ extra = "hug", desc = "Abraço" },
	{ key = "H", desc = "Ajuda" },
}

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, .9 }

local BAR_H = 28
local KEY_SIZE = 20
local PAD, GAP, KEY_GAP = 10, 16, 5

local WunnyHotkeyBar = Class(Widget, function(self, owner, align, orders_key)
	Widget._ctor(self, "WunnyHotkeyBar")
	self:SetClickable(false)

	self.owner = owner
	self.align = align

	self.bg = self:AddChild(Image("images/global.xml", "square.tex"))
	self.bg:SetTint(0, 0, 0, .45)

	self.root = self:AddChild(Widget("keys"))
	self.keys = {}
	self.rows = {}

	for _, row in ipairs(KEYS) do
		local keyname = row.key or (row.extra ~= nil and TUNING.WUNNY_KEYS[row.extra]) or (row.orders .. orders_key) -- configuráveis
		local cap = self.root:AddChild(Image("images/global.xml", "square.tex"))
		cap:SetTint(GOLD[1], GOLD[2], GOLD[3], .9)
		local key = self.root:AddChild(Text(HEADERFONT, 19, keyname, { 0, 0, 0, 1 }))
		local desc = self.root:AddChild(Text(CHATFONT, 19, row.desc, WHITE))

		table.insert(self.rows, { data = row, cap = cap, key = key, desc = desc })
		self.keys[keyname] = cap
	end

	self:Refresh()
	self.inst:ListenForEvent("wunny_formlist", function() self:Refresh() end, owner)
end)

-- Refaz textos e posições: a largura muda com o nome da forma escolhida.
function WunnyHotkeyBar:Refresh()
	local form = FORM_NAMES[BunnyForm.GetChosenIndex(self.owner)]

	local x = PAD
	for _, row in ipairs(self.rows) do
		if row.data.shows_form then
			row.desc:SetString(form ~= nil and (row.data.desc .. ": " .. form) or row.data.desc)
		end

		local cap_w = math.max(KEY_SIZE, row.key:GetRegionSize() + 8)
		row.cap:SetSize(cap_w, KEY_SIZE)
		row.cap:SetPosition(x + cap_w * .5, 0)
		row.key:SetPosition(x + cap_w * .5, 0)
		x = x + cap_w + KEY_GAP

		local w = row.desc:GetRegionSize()
		row.desc:SetPosition(x + w * .5, 0)
		x = x + w + GAP
	end

	local width = x - GAP + PAD
	self.bg:SetSize(width, BAR_H)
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
