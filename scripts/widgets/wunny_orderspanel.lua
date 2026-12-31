--[[
	PAINEL DE ORDENS PARA OS COELHOS — G abre e fecha.

	Os da tropa fecham o painel (a Wunny volta a andar e clicar livre). Os de trabalho se somam e as
	opções de baixo só trocam o valor: esses o deixam aberto. Verde é o que está ligado. Desenha o estado enviado por wunny_orders.lua e devolve
	os cliques por `oncommand`, que o modmain liga ao RPC.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"

local INDEX = table.invert(require("wunny_orders").COMMANDS)

local ORDERS = {
	{
		title = "TRABALHO (pode ligar vários; de novo desliga)", stay = true,
		{ id = "chop", icon = "axe", text = "Cortar árvores", tip = "Só do tamanho escolhido embaixo" },
		{ id = "mine", icon = "pickaxe", text = "Quebrar pedras", tip = "Pedras por perto; estátuas e construções ficam" },
		{ id = "pick", icon = "berries", text = "Colher", tip = "Grama, gravetos, frutas, cogumelos e plantações prontas" },
		{ id = "stump", icon = "shovel", text = "Arrancar tocos", tip = "Tocos que sobraram do corte" },
		{ id = "plant", icon = "pinecone", text = "Plantar árvores", tip = "Usa as sementes de árvore do seu inventário, em volta de você" },
		{ id = "collect", icon = "menu:filter_containers", text = "Recolher tudo", tip = "Trazem o que está no chão e o que já carregam" },
	},
	{
		title = "TROPA",
		{ id = "follow", icon = "onemanband", text = "Parar e seguir", tip = "Largam tudo, até a briga, e voltam para você" },
		{ id = "stay", icon = "homesign", text = "Esperar aqui", tip = "Ficam neste lugar e o defendem até nova ordem" },
		{ id = "attack", icon = "menu:filter_weapon", text = "Atacar", tip = "Fica ligado: atacam o que você atacar e os inimigos por perto, sem medo de chefe. De novo desliga" },
	},
}

local TREES = { "só grandes", "médias e grandes", "todas" }

-- icons: as figuras do estado atual, na ordem; { nome, tamanho } quando não é o normal.
local TREE = "book:evergreen_tall"
local TREE_ICONS = {
	{ { TREE, 32 } },
	{ { TREE, 32 }, { TREE, 25 } },
	{ { TREE, 32 }, { TREE, 25 }, { TREE, 18 } },
}
local function Yes(name, on)
	return { { on and name or { name, off = true } } }
end

local OPTIONS = {
	{ id = "toggle_tree", text = function(s) return "Árvores: " .. TREES[s.tree] end, icons = function(s) return TREE_ICONS[s.tree] end, tip = "As grandes dão mais madeira e sementes" },
	{ id = "toggle_dest", text = function(s) return "Entregar: " .. (s.chest and "nos baús" or "para mim") end, icons = function(s) return { { s.chest and "treasurechest" or "backpack" } } end, tip = "Baús perto de você, de preferência o que já tem o item" },
	{ id = "toggle_bring", text = function(s) return "Trazer o que cair: " .. (s.bring and "sim" or "não") end, icons = function(s) return Yes("log", s.bring) end, tip = "Depois de cortar, minerar ou arrancar, recolhem sozinhos" },
	{ id = "toggle_fight", text = function(s) return "Lutar: " .. (s.peaceful and "não" or "sim") end, icons = function(s) return Yes("menu:filter_weapon", not s.peaceful) end, tip = "Em 'não', não atacam nem revidam" },
	{ id = "toggle_defend", text = function(s) return "Me defender: " .. (s.defend and "sim" or "não") end, icons = function(s) return Yes("armorwood", s.defend) end, tip = "Atacam quem me escolher como alvo, antes do primeiro golpe" },
	{ id = "toggle_keep", text = function(s) return "Continuar andando: " .. (s.keep and "sim" or "não") end, icons = function(s) return Yes("cane", s.keep) end, tip = "Eles me acompanham e repetem o trabalho onde eu parar" },
	{ id = "toggle_dig", text = function(s) return "Cavar comigo (R): " .. (s.dig and "sim" or "não") end, icons = function(s) return Yes("kit:wunny_burrow", s.dig) end, tip = "Quem está ocupado ou lutando termina antes de descer" },
}

local GOLD = { 1, .86, .38, 1 }
local WHITE = { 1, 1, 1, 1 }
local DIM = { .74, .72, .66, 1 }

local PANEL_W = 640
local PAD, GAP = 14, 8
local TITLE_H, SECTION_H, BUTTON_H = 40, 26, 40
local ICON = 32
local BOTTOM = 178 -- livre do inventário e da mochila integrada

local function MakeButton(parent, w, label, size)
	local button = parent:AddChild(ImageButton("images/global.xml", "square.tex"))
	button.scale_on_focus = false
	button.move_on_click = false
	button:ForceImageSize(w, BUTTON_H)
	button:SetImageNormalColour(1, .86, .38, .16)
	button:SetImageFocusColour(1, .86, .38, .5)
	button.label = button:AddChild(Text(CHATFONT, size, label, WHITE))
	button.label:SetClickable(false)
	return button
end

-- Figuras à esquerda e o texto logo depois delas.
local function SetIcons(button, w, icons)
	if button.icons ~= nil then
		button.icons:Kill()
	end
	button.icons = button:AddChild(Widget("icons"))
	button.icons:SetClickable(false)
	local x = -w * .5 + 6
	for _, data in ipairs(icons) do
		local size = data[2] or ICON
		Icon(button.icons, data[1], size, x + size * .5, (size - ICON) * .5)
		x = x + size + 2
	end
	button.label:SetPosition(x + 8 + button.label:GetRegionSize() * .5, 0)
end

local WunnyOrdersPanel = Class(Widget, function(self, owner, oncommand)
	Widget._ctor(self, "WunnyOrdersPanel")

	self.owner = owner

	local panel_h = PAD * 2 + TITLE_H
	for _, section in ipairs(ORDERS) do
		panel_h = panel_h + SECTION_H + math.ceil(#section / 3) * (BUTTON_H + GAP)
	end
	panel_h = panel_h + SECTION_H + math.ceil(#OPTIONS / 2) * (BUTTON_H + GAP)
	self:SetPosition(0, BOTTOM + panel_h * .5)

	local bg = self:AddChild(Image("images/global.xml", "square.tex"))
	bg:SetSize(PANEL_W, panel_h)
	bg:SetTint(0, 0, 0, .82)

	local y = panel_h * .5 - PAD
	self.title = self:AddChild(Text(HEADERFONT, 26, "", GOLD))
	self.title:SetPosition(0, y - TITLE_H * .5 + 4)

	local close = MakeButton(self, 28, "X", 20)
	close:ForceImageSize(28, 28)
	close:SetPosition(PANEL_W * .5 - 22, y - 12)
	close:SetOnClick(function() self:Hide() end)
	y = y - TITLE_H

	local function AddHeader(text)
		local header = self:AddChild(Text(HEADERFONT, 19, text, DIM))
		header:SetRegionSize(PANEL_W - PAD * 2, SECTION_H)
		header:SetHAlign(ANCHOR_LEFT)
		header:SetPosition(0, y - SECTION_H * .5)
		y = y - SECTION_H
	end

	local function AddGrid(list, columns, fn)
		local w = (PANEL_W - PAD * 2 - GAP * (columns - 1)) / columns
		for i, data in ipairs(list) do
			local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
			local button = MakeButton(self, w, type(data.text) == "string" and data.text or "", 21)
			button:SetPosition(-PANEL_W * .5 + PAD + w * .5 + col * (w + GAP), y - BUTTON_H * .5 - row * (BUTTON_H + GAP))
			button:SetTooltip(data.tip)
			button:SetOnClick(function()
				oncommand(INDEX[data.id])
				fn()
			end)
			button.width = w
			if data.icon ~= nil then
				SetIcons(button, w, { { data.icon } })
			end
			self.buttons[data.id] = button
		end
		y = y - math.ceil(#list / columns) * (BUTTON_H + GAP)
	end

	self.buttons = {}
	for _, section in ipairs(ORDERS) do
		AddHeader(section.title)
		AddGrid(section, 3, section.stay and function() end or function() self:Hide() end)
	end
	AddHeader("COMO FAZER")
	AddGrid(OPTIONS, 2, function() end)

	self:SetState({ count = 0, tree = 1, bring = true, dig = true, defend = true })
	self:Hide()
end)

-- state: tabela de SendState() em wunny_orders.lua.
function WunnyOrdersPanel:SetState(state)
	local title = state.count == 0 and "NENHUM COELHO SEGUINDO VOCÊ"
		or state.count == 1 and "ORDENS PARA 1 COELHO"
		or "ORDENS PARA " .. state.count .. " COELHOS"
	self.title:SetString(state.status ~= nil and (title .. " - " .. state.status) or title)
	local on = table.invert(state.orders or {})
	for _, section in ipairs(ORDERS) do
		for _, data in ipairs(section) do
			if on[data.id] or (data.id == "attack" and state.attack) then
				self.buttons[data.id]:SetImageNormalColour(.45, .85, .35, .4)
			else
				self.buttons[data.id]:SetImageNormalColour(1, .86, .38, .16)
			end
		end
	end
	for _, option in ipairs(OPTIONS) do
		local button = self.buttons[option.id]
		button.label:SetString(option.text(state))
		SetIcons(button, button.width, option.icons(state))
	end
end

return WunnyOrdersPanel
