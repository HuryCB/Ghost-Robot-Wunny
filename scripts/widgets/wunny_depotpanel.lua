-- A janela da Toca-Depósito: tudo o que há nos baús ligados, com busca, rolagem e os botões de guardar, ligar e melhorar.
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local Widget = require "widgets/widget"
local TEMPLATES = require "widgets/redux/templates"
local Icon = require "widgets/wunny_icon"
local View = require "wunny_depotview"
local Glow = require "wunny_nearglow"

local COLUMNS, ROWS, CELL = 10, 5, 56
local W, H = COLUMNS * CELL, ROWS * CELL
local GRID_Y = 30
local SQUARE = "images/global.xml"
local GOLD, WHITE, DIM, RED, GREEN = { 1, .86, .38, 1 }, { 1, 1, 1, 1 }, { .74, .72, .66, 1 }, { 1, .45, .4, 1 }, { .55, .95, .45, 1 }

local function Square(parent, w, h, x, y, r, g, b, a)
	local image = parent:AddChild(Image(SQUARE, "square.tex"))
	image:SetSize(w, h)
	image:SetPosition(x, y)
	image:SetTint(r, g, b, a)
	image:SetClickable(false)
	return image
end

local function Button(parent, w, h, x, y, fn)
	local button = parent:AddChild(ImageButton(SQUARE, "square.tex"))
	button.scale_on_focus, button.move_on_click = false, false
	button:ForceImageSize(w, h)
	button:SetImageNormalColour(1, .86, .38, .16)
	button:SetImageFocusColour(1, .86, .38, .45)
	button:SetImageDisabledColour(.5, .5, .5, .1)
	button:SetPosition(x, y)
	button:SetOnClick(fn)
	return button
end

local function Label(parent, size, x, y, colour)
	local text = parent:AddChild(Text(CHATFONT, size, "", colour or WHITE))
	text:SetPosition(x, y)
	text:SetClickable(false)
	return text
end

local Panel = Class(Widget, function(self, depot, ask)
	Widget._ctor(self, "WunnyDepotPanel")
	self.depot, self.ask = depot, ask
	self.row, self.search, self.sort, self.version, self.lit = 0, "", "name", -1, {}

	Square(self, W + 34, H + 164, 0, 6, .11, .075, .05, .96)
	self.bg = self:AddChild(TEMPLATES.RectangleWindow(W + 20, H + 150))
	self.bg:SetPosition(0, 6)

	local top = GRID_Y + H / 2 + 28
	self.title = Label(self, 28, -W / 2 + 4, top, GOLD)
	self.box = self:AddChild(TEMPLATES.StandardSingleLineTextEntry(nil, 176, 36))
	self.box:SetPosition(W / 2 - 144, top)
	self.box.textbox:SetTextLengthLimit(40)
	self.box.textbox:SetTextPrompt("Procurar", UICOLOURS.GREY)
	self.box.textbox.OnTextInputted = function()
		self.search, self.row = self.box.textbox:GetString(), 0
		self:Refresh()
	end
	self.sorter = Button(self, 48, 32, W / 2 - 27, top, function()
		self.sort, self.row = self.sort == "name" and "count" or "name", 0
		self:Refresh()
	end)
	self.sortlabel = Label(self.sorter, 22, 0, 0)

	self.cells = {}
	for i = 1, COLUMNS * ROWS do
		self.cells[i] = self:MakeCell((i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS))
	end
	self.empty = Label(self, 26, 0, GRID_Y, DIM)
	self.track = Square(self, 6, H, W / 2 + 8, GRID_Y, 0, 0, 0, .4)
	self.thumb = Square(self, 6, H, W / 2 + 8, GRID_Y, 1, .86, .38, .7)

	local y = GRID_Y - H / 2 - 36 -- a casa de guardar é do jogo e fica na ponta esquerda desta linha
	self.store = Button(self, 148, 52, -W / 2 + 138, y, function() self.ask("store", View.GetStorable()) end)
	Icon(self.store, "menu:filter_containers", 32, -54, 0)
	Label(self.store, 20, 17, 0):SetString("Guardar iguais")
	self.store:SetTooltip("Guarda o que você carrega e já existe aqui.\nItem travado, equipamento e o que é único ficam com você.")
	self.link = self:MakePaid(-W / 2 + 301, y, 170, function() self.ask("link") end)
	self.upgrade = self:MakePaid(-W / 2 + 475, y, 170, function() self.ask("upgrade") end)

	self:Refresh()
	self:StartUpdating()
end)

function Panel:MakeCell(col, row)
	local cell = Button(self, CELL - 4, CELL - 4, -W / 2 + (col + .5) * CELL, GRID_Y + H / 2 - (row + .5) * CELL)
	cell:SetOnClick(function() self:Take(cell, TheInput:IsControlPressed(CONTROL_FORCE_STACK) and "half" or "stack") end)
	local _OnControl = cell.OnControl
	cell.OnControl = function(button, control, down)
		if control == CONTROL_SECONDARY then
			if down then
				self:Take(cell, "one")
			end
			return true
		end
		return _OnControl(button, control, down)
	end
	cell:SetImageNormalColour(.36, .27, .18, .75)
	cell.fresh = Square(cell, CELL - 4, CELL - 4, 0, 0, 0, 0, 0, 0)
	cell.picture = cell:AddChild(Widget("picture"))
	cell.picture:SetClickable(false)
	cell.count = cell:AddChild(Text(NUMBERFONT, 26, ""))
	cell.count:SetPosition(0, 15)
	cell.count:SetClickable(false)
	cell.percent = cell:AddChild(Text(NUMBERFONT, 22, ""))
	cell.percent:SetPosition(0, -16)
	cell.percent:SetClickable(false)
	cell.goal = cell:AddChild(Image("images/button_icons.xml", "votecheck.tex"))
	cell.goal:SetSize(20, 20)
	cell.goal:SetPosition(CELL / 2 - 13, -CELL / 2 + 13)
	cell.goal:SetClickable(false)
	return cell
end

-- Botão com o preço embaixo, em ícones.
function Panel:MakePaid(x, y, w, fn)
	local button = Button(self, w, 52, x, y, fn)
	button.label = Label(button, 21, 0, 13)
	button.price = button:AddChild(Widget("price"))
	button.price:SetPosition(0, -12)
	button.price:SetClickable(false)
	return button
end

local function SetPaid(button, text, tip, price)
	button.label:SetString(text)
	button:SetTooltip(tip)
	button.price:KillAllChildren()
	for i, part in ipairs(price or {}) do
		local x = (i - (#price + 1) / 2) * 70
		Icon(button.price, part[1], 26, x - 14, 0)
		local has = ThePlayer.replica.inventory:Has(part[1], part[2], true)
		local count = button.price:AddChild(Text(NUMBERFONT, 26, tostring(part[2]), has and GREEN or RED))
		count:SetPosition(x + 14, 0)
	end
	button.label:SetPosition(0, price ~= nil and 13 or 0)
end

function Panel:Take(cell, how)
	if cell.key ~= nil then
		TheFocalPoint.SoundEmitter:PlaySound("dontstarve/HUD/click_object")
		self.ask("take", cell.key, how)
	end
end

local function FillCell(cell, line)
	if line == nil then
		cell.key, cell.drawn = nil, nil
		cell:Hide()
		return
	end
	local entry = line.entry
	cell:Show()
	cell.key = line.key
	cell.ajudante_prefab = entry.p -- cartão do Hury Mods
	if cell.drawn ~= entry then
		cell.drawn = entry
		cell.picture:KillAllChildren()
		local tex = (entry.i or entry.p) .. ".tex"
		local atlas = entry.a ~= nil and resolvefilepath_soft(entry.a) or GetInventoryItemAtlas(tex, true)
		if atlas ~= nil then
			cell.picture:AddChild(Image(atlas, tex)):SetSize(CELL - 8, CELL - 8)
		else
			local text = cell.picture:AddChild(Text(CHATFONT, 16, ""))
			text:SetTruncatedString(line.name, CELL - 6, nil, true)
		end
		cell.count:SetString(entry.n > 1 and tostring(entry.n) or "")
		cell.percent:SetString(entry.k == "u" and entry.q .. "%" or "")
		if entry.k == "f" then
			local q = entry.q / 100
			cell.fresh:SetTint(q < .5 and .55 or .55 * (1 - q) * 2, q > .2 and .42 * math.min(1, q * 1.6) or .05, .05, .6)
		else
			cell.fresh:SetTint(0, 0, 0, 0)
		end
		cell:SetTooltip(line.name .. (entry.k == "f" and string.format("\nO mais velho está em %d%%", entry.q) or "")
			.. (entry.n > 1 and "\nClique: uma pilha   Ctrl: metade\nBotão direito: só 1" or "\nClique: pegar"))
	end
	local marks = package.loaded["ajudantebau/goalmarks"]
	if type(marks) == "table" and type(marks.IsWanted) == "function" and marks.IsWanted(entry.p) then
		local side = entry.k == "u" and -1 or 1 -- longe da porcentagem
		cell.goal:SetPosition(side * (CELL / 2 - 13), -side * (CELL / 2 - 13))
		cell.goal:Show()
	else
		cell.goal:Hide()
	end
end

function Panel:Refresh()
	self.version, self.refreshed = View.version, GetStaticTime()
	local head = View.head
	self.list = View.GetList(self.search, self.sort)
	local rows = math.ceil(#self.list / COLUMNS)
	self.maxrow = math.max(0, rows - ROWS)
	self.row = math.clamp(self.row, 0, self.maxrow)
	for i, cell in ipairs(self.cells) do
		FillCell(cell, self.list[self.row * COLUMNS + i])
	end
	if self.maxrow > 0 then
		local h = H * ROWS / rows
		self.thumb:SetSize(6, h)
		self.thumb:SetPosition(W / 2 + 8, GRID_Y + (H - h) * (.5 - self.row / self.maxrow))
		self.thumb:Show()
		self.track:Show()
	else
		self.thumb:Hide()
		self.track:Hide()
	end
	self.sortlabel:SetString(self.sort == "name" and "A-Z" or "123")
	self.sorter:SetTooltip(self.sort == "name" and "Em ordem de nome. Clique: por quantidade" or "Por quantidade. Clique: em ordem de nome")
	if head == nil then
		return
	end
	self.title:SetString(string.format("Baús %d/%d    Espaços %d/%d", head.links, head.limit, head.used, head.total))
	self.title:SetPosition(-W / 2 + 4 + self.title:GetRegionSize() / 2, GRID_Y + H / 2 + 28)
	self.empty:SetString(#self.list > 0 and "" or head.links == 0 and "Ligue os baús por perto com o botão abaixo." or self.search ~= "" and "Nada com esse nome." or "Os baús ligados estão vazios.")
	local full = head.links >= head.limit
	SetPaid(self.link, full and "Limite de baús" or head.more == 0 and "Nenhum baú por perto" or string.format("Ligar baú (%d perto)", head.more),
		"Liga o baú mais perto da toca. Paga uma vez só: se ele for destruído, a vaga continua sua.", not full and head.more > 0 and not head.free and View.LINK or nil)
	local nextlevel = View.LEVELS[head.level + 1]
	SetPaid(self.upgrade, nextlevel ~= nil and "Melhorar: " .. nextlevel.limit .. " baús" or "Toca no máximo",
		"Aumenta quantos baús ela pode ligar.", nextlevel ~= nil and nextlevel.price or nil)
	if full or head.more == 0 then self.link:Disable() else self.link:Enable() end
	if nextlevel == nil then self.upgrade:Disable() else self.upgrade:Enable() end
end

function Panel:Scroll(n)
	local row = math.clamp(self.row + n, 0, self.maxrow or 0)
	if row ~= self.row then
		self.row = row
		self:Refresh()
	end
end

function Panel:OnControl(control, down)
	if self._base.OnControl(self, control, down) then
		return true
	elseif down and (control == CONTROL_SCROLLBACK or control == CONTROL_SCROLLFWD) then
		self:Scroll(control == CONTROL_SCROLLBACK and -1 or 1)
		return true
	end
end

-- Acende os baús ligados enquanto a janela está aberta.
function Panel:Light(on)
	local now = {}
	if on and View.head ~= nil and self.depot:IsValid() then
		local ids = {}
		for _, id in ipairs(View.head.ids) do
			ids[id] = true
		end
		local x, y, z = self.depot.Transform:GetWorldPosition()
		for _, ent in ipairs(TheSim:FindEntities(x, y, z, 24, { "_container" }, { "INLIMBO" })) do
			if ent.Network ~= nil and ids[ent.Network:GetNetworkID()] then
				now[ent] = true
				Glow.Paint(ent, Glow.IN_RANGE)
			end
		end
	end
	for ent in pairs(self.lit) do
		if now[ent] == nil then
			Glow.Paint(ent, nil)
		end
	end
	self.lit = now
end

function Panel:OnUpdate()
	local time = GetStaticTime()
	if self.focus and ThePlayer ~= nil and ThePlayer.components.playercontroller ~= nil then
		ThePlayer.components.playercontroller.lastzoomtime = time -- a roda do mouse aqui rola a lista, não a câmera
	end
	if self.version ~= View.version or time - self.refreshed > 1 then
		self:Refresh()
	end
	if time - (self.painted or 0) > .15 then
		self.painted = time
		self:Light(true)
	end
end

function Panel:Close()
	self:Light(false)
	self:Kill()
end

return Panel
