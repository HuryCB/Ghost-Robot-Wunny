--[[
	BARRA DE ATALHOS DA WUNNY — sempre visível, lembra as teclas durante o jogo.

	O painel completo (wunny_helppanel.lua) nasce fechado e só abre com o H; sem nada na
	tela dizendo isso, ele não era encontrado. Esta barra é o lembrete, e termina no H.

	POSIÇÃO: no centro do topo, que é a única borda livre na HUD da Wunny — a esquerda é do
	menu de fabricação, a direita tem os medidores e os circuitos do WX-78, e embaixo ficam
	inventário e chat. Dá para mudar ou desligar na configuração do mod ("hotkey_bar"),
	porque mods de barra de vida de chefe costumam usar o topo.

	Só desenha: não consome clique, não lê estado do personagem e não usa rede.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"

local KEYS = {
	{ key = "V", desc = "Salto" },
	{ key = "R", desc = "Toca" },
	{ key = "B", desc = "Forma" },
	{ key = "H", desc = "Ajuda" },
}

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, .9 }

local BAR_H = 28
local KEY_SIZE = 20
local PAD, GAP, KEY_GAP = 10, 16, 5

local WunnyHotkeyBar = Class(Widget, function(self, align)
	Widget._ctor(self, "WunnyHotkeyBar")
	self:SetClickable(false)

	local bg = self:AddChild(Image("images/global.xml", "square.tex"))
	bg:SetTint(0, 0, 0, .45)

	local root = self:AddChild(Widget("keys"))
	self.keys = {}

	local x = PAD
	for _, row in ipairs(KEYS) do
		local cap = root:AddChild(Image("images/global.xml", "square.tex"))
		cap:SetSize(KEY_SIZE, KEY_SIZE)
		cap:SetTint(GOLD[1], GOLD[2], GOLD[3], .9)
		cap:SetPosition(x + KEY_SIZE * .5, 0)

		local key = root:AddChild(Text(HEADERFONT, 19, row.key, { 0, 0, 0, 1 }))
		key:SetPosition(x + KEY_SIZE * .5, 0)
		x = x + KEY_SIZE + KEY_GAP

		local desc = root:AddChild(Text(CHATFONT, 19, row.desc, WHITE))
		local w = desc:GetRegionSize()
		desc:SetPosition(x + w * .5, 0)
		x = x + w + GAP

		self.keys[row.key] = cap
	end

	local width = x - GAP + PAD
	bg:SetSize(width, BAR_H)
	root:SetPosition(-width * .5, 0)

	if align == "left" then
		self:SetPosition(width * .5 + 12, -BAR_H * .5 - 6)
	else
		self:SetPosition(0, -BAR_H * .5 - 6)
	end
end)

-- Pisca a tecla apertada: confirma que o jogo recebeu o atalho mesmo quando a habilidade
-- é recusada pelo servidor (em combate, montada, sem forma sintonizada...).
function WunnyHotkeyBar:Flash(key)
	local cap = self.keys[key]
	if cap ~= nil then
		cap:TintTo({ r = 1, g = 1, b = 1, a = 1 }, { r = GOLD[1], g = GOLD[2], b = GOLD[3], a = .9 }, .35)
	end
end

return WunnyHotkeyBar
