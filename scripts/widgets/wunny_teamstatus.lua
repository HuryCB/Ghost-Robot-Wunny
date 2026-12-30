--[[
	Uma peça por jogador, no alto à esquerda: retrato, nome e três traços (vida, fome, sanidade). Sem fundo.
	Os números só aparecem com o mouse em cima. Quem está mal pisca. Arrasta-se por qualquer peça, e o lugar fica salvo.
	mode "low": só mostra quem está com algo abaixo de LOW.
]]
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local PlayerBadge = require "widgets/playerbadge"
local Team = require "wunny_teamstatus"

local FILE = "wunny_teamstatus"
local W, H, PER_ROW = 134, 48, 2
local BAR_W, BAR_H, BAR_STEP, LEFT = 82, 5, 8, 44
local LOW, REFRESH = .25, .25
local HOME = { x = 128, y = -26 }
local STATS = {
	{ "health", "maxhealth", { .86, .2, .16 }, "Vida" },
	{ "hunger", "maxhunger", { .93, .7, .16 }, "Fome" },
	{ "sanity", "maxsanity", { .94, .45, .1 }, "Sanidade" },
}

local function Box(parent, w, h, x, y, r, g, b, a)
	local box = parent:AddChild(Image("images/global.xml", "square.tex"))
	box:SetSize(w, h)
	box:SetPosition(x, y)
	box:SetTint(r, g, b, a)
	return box
end

local function GetPart(person, stat)
	return math.clamp(person[stat[1]] / math.max(1, person[stat[2]]), 0, 1)
end

local function IsLow(person)
	for _, stat in ipairs(STATS) do
		if GetPart(person, stat) < LOW then
			return true
		end
	end
	return person.ghost
end

local Piece = Class(Widget, function(self, root)
	Widget._ctor(self, "WunnyTeamPiece")
	self.root = root
	self.grab = Box(self, W, H, W / 2, 0, 0, 0, 0, .01) -- recebe o mouse; quase invisível
	self.grab.OnControl = function(_, control, down)
		if control == CONTROL_ACCEPT then
			if down then root:StartDrag() else root:StopDrag() end
			return true
		end
	end
	self.badge = self:AddChild(PlayerBadge("", { 1, 1, 1, 1 }, false, 0))
	self.badge:SetScale(.52)
	self.badge:SetPosition(20, 0)
	self.name = self:AddChild(Text(CHATFONT_OUTLINE, 19, ""))
	self.name:SetClickable(false)
	self.fills = {}
	for i in ipairs(STATS) do
		local y = 3 - (i - 1) * BAR_STEP
		Box(self, BAR_W + 2, BAR_H + 2, LEFT + BAR_W / 2, y, 0, 0, 0, .7):SetClickable(false)
		self.fills[i] = Box(self, BAR_W, BAR_H, LEFT, y, 1, 1, 1, 1)
		self.fills[i]:SetClickable(false)
	end
end)

function Piece:SetPerson(person)
	self.person = person
	local colour = person.colour
	self.badge:Set(person.prefab, { colour[1], colour[2], colour[3], 1 }, false, person.flags, person.skin)
	self.name:SetTruncatedString(person.name, BAR_W, nil, true)
	local w = self.name:GetRegionSize()
	self.name:SetPosition(LEFT + w / 2, 15)
	self.name:SetColour(person.ghost and .6 or 1, person.ghost and .6 or 1, person.ghost and .6 or 1, 1)
	local lines = { person.name .. (person.ghost and " (fantasma)" or "") .. (person.away and " (em outro mundo)" or "") }
	for i, stat in ipairs(STATS) do
		local part = person.ghost and stat[1] == "health" and 0 or GetPart(person, stat)
		local fill = math.max(1, BAR_W * part)
		self.fills[i]:SetSize(fill, BAR_H)
		self.fills[i]:SetPosition(LEFT + fill / 2, 3 - (i - 1) * BAR_STEP)
		self.fills[i].low = part < LOW
		self.fills[i]:SetTint(stat[3][1], stat[3][2], stat[3][3], part > 0 and 1 or 0)
		table.insert(lines, string.format("%s: %d / %d", stat[4], person[stat[1]], person[stat[2]]))
	end
	self.grab:SetTooltip(table.concat(lines, "\n"))
end

function Piece:Blink(light)
	for i, stat in ipairs(STATS) do
		if self.fills[i].low and not self.person.ghost then
			self.fills[i]:SetTint(stat[3][1], stat[3][2], stat[3][3], light)
		end
	end
end

local TeamStatus = Class(Widget, function(self, owner, mode, below)
	Widget._ctor(self, "WunnyTeamStatus")
	self.owner, self.mode = owner, mode
	self.x, self.y, self.wait, self.pieces = HOME.x, HOME.y - (below and 32 or 0), 0, {}
	TheSim:GetPersistentString(FILE, function(ok, str)
		local good, data = pcall(json.decode, ok and str or "{}")
		if good and type(data) == "table" then
			self.x, self.y = tonumber(data.x) or self.x, tonumber(data.y) or self.y
		end
	end)
	self:SetPosition(self.x, self.y)
	self:StartUpdating()
end)

function TeamStatus:StartDrag()
	local mouse = TheInput:GetScreenPosition()
	self.drag = { mx = mouse.x, my = mouse.y, x = self.x, y = self.y }
end

function TeamStatus:StopDrag()
	if self.drag ~= nil then
		self.drag = nil
		TheSim:SetPersistentString(FILE, json.encode({ x = self.x, y = self.y }), false)
	end
end

function TeamStatus:MoveDrag()
	if not TheInput:IsMouseDown(MOUSEBUTTON_LEFT) then
		return self:StopDrag()
	end
	local mouse, scale = TheInput:GetScreenPosition(), self.parent:GetScale()
	local screenw, screenh = TheSim:GetScreenSize()
	self.x = math.clamp(self.drag.x + (mouse.x - self.drag.mx) / scale.x, 0, screenw / scale.x - W)
	self.y = math.clamp(self.drag.y + (mouse.y - self.drag.my) / scale.y, H / 2 - screenh / scale.y, -H / 2)
	self:SetPosition(self.x, self.y)
end

function TeamStatus:Refresh()
	local shown = 0
	-- O menu de fabricação começa logo abaixo: com ele aberto, só a primeira fileira.
	local max = self.owner ~= nil and self.owner.HUD ~= nil and self.owner.HUD:IsCraftingOpen() and PER_ROW or math.huge
	for _, person in ipairs(Team.GetPeople()) do
		if shown < max and (self.mode ~= "low" or IsLow(person)) then
			shown = shown + 1
			local piece = self.pieces[shown]
			if piece == nil then
				piece = self:AddChild(Piece(self))
				piece:SetPosition(((shown - 1) % PER_ROW) * W, -math.floor((shown - 1) / PER_ROW) * H)
				self.pieces[shown] = piece
			end
			piece:SetPerson(person)
			piece:Show()
		end
	end
	for i = shown + 1, #self.pieces do
		self.pieces[i]:Hide()
	end
	self.count = shown
end

-- Espaço ocupado: esquerda, direita e o pé, para outro quadro (o Hury Mods) sair de baixo. nil sem ninguém.
function TeamStatus:GetArea()
	if self.shown and (self.count or 0) > 0 then
		return self.x, self.x + math.min(self.count, PER_ROW) * W, self.y - (math.ceil(self.count / PER_ROW) - .5) * H
	end
end

local function Update(self, dt)
	if self.drag ~= nil then
		self:MoveDrag()
	end
	self.wait = self.wait - dt
	if self.wait <= 0 then
		self.wait = REFRESH
		self:Refresh()
	end
	local light = .55 + .45 * math.cos(GetStaticTime() * 6)
	for i = 1, self.count or 0 do
		self.pieces[i]:Blink(light)
	end
end

-- Um erro aqui some só com este quadro.
function TeamStatus:OnUpdate(dt)
	local ok, err = pcall(Update, self, dt)
	if not ok then
		print("[Wunny] status dos jogadores desligado: " .. tostring(err))
		self:StopUpdating()
		self:Hide()
	end
end

return TeamStatus
