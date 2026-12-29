--[[
	Etiquetas dos planos de construção perto do jogador: nome e cada material com "tem/precisa".
	Verde: completo. Dourado: você está carregando algum. Branco: falta.
]]

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local Icon = require "widgets/wunny_icon"

local RANGE = 10
local MAX_CARDS = 4
local CELL, ICON, HEIGHT = 62, 34, 78
local GREEN, GOLD, WHITE = { .55, .95, .5, 1 }, { 1, .86, .38, 1 }, { 1, 1, 1, 1 }
local TAGS = { "wunny_plan" }

local Card = Class(Widget, function(self)
	Widget._ctor(self, "WunnyPlanCard")
	self:SetScaleMode(SCALEMODE_PROPORTIONAL)
	self:SetMaxPropUpscale(MAX_HUD_SCALE)
	self:SetClickable(false)
end)

function Card:SetPlan(plan, owner)
	local inventory = owner.replica.inventory
	local parts, states = { plan:GetPlanName() }, {}
	for i, v in ipairs(plan.plan_needs) do
		states[i] = v[2] >= v[3] and GREEN or (inventory ~= nil and inventory:Has(v[1], 1, true) and GOLD or WHITE)
		table.insert(parts, v[1] .. v[2] .. "/" .. v[3] .. states[i][1])
	end
	local key = table.concat(parts, ";")
	self.plan = plan
	if key == self.key then
		return
	end
	self.key = key
	self:KillAllChildren()

	local root = self:AddChild(Widget("root"))
	root:SetScale(TheFrontEnd:GetHUDScale())
	local back = root:AddChild(Image("images/global.xml", "square.tex"))
	back:SetTint(.02, .07, .16, .72)
	local title = root:AddChild(Text(CHATFONT, 21, parts[1]))
	title:SetPosition(0, HEIGHT * .5 - 14)
	title:SetColour(.6, .82, 1, 1)
	local width = math.max(#plan.plan_needs * CELL, title:GetRegionSize()) + 20
	back:SetSize(width, HEIGHT)
	for i, v in ipairs(plan.plan_needs) do
		local x = (i - (#plan.plan_needs + 1) * .5) * CELL
		if Icon(root, v[1], ICON, x, -2) == nil then
			root:AddChild(Text(CHATFONT, 14, STRINGS.NAMES[string.upper(v[1])] or v[1])):SetPosition(x, -2)
		end
		local count = root:AddChild(Text(NUMBERFONT, 22, v[2] .. "/" .. v[3]))
		count:SetPosition(x, -HEIGHT * .5 + 12)
		count:SetColour(unpack(states[i]))
	end
end

function Card:Follow()
	local x, y = TheSim:GetScreenPos(self.plan.Transform:GetWorldPosition())
	self:SetPosition(x, y - 55, 0)
end

local PlanInfo = Class(Widget, function(self, owner)
	Widget._ctor(self, "WunnyPlanInfo")
	self.owner = owner
	self.cards = {}
	self.time = 0
	self:SetClickable(false)
	self:StartUpdating()
end)

function PlanInfo:Refresh()
	local x, y, z = self.owner.Transform:GetWorldPosition()
	local shown = 0
	for _, plan in ipairs(TheSim:FindEntities(x, 0, z, RANGE, TAGS)) do -- já vem do mais perto
		if shown < MAX_CARDS and plan.plan_recipe ~= nil then
			shown = shown + 1
			self.cards[shown] = self.cards[shown] or self:AddChild(Card())
			self.cards[shown]:SetPlan(plan, self.owner)
			self.cards[shown]:Show()
		end
	end
	for i = shown + 1, #self.cards do
		self.cards[i]:Hide()
	end
end

function PlanInfo:OnUpdate(dt)
	if not self.owner:IsValid() then
		return
	end
	self.time = self.time - dt
	if self.time <= 0 then
		self.time = .25
		self:Refresh()
	end
	for _, card in ipairs(self.cards) do
		if card.shown then
			if card.plan:IsValid() then
				card:Follow()
			else
				card:Hide()
			end
		end
	end
end

return PlanInfo
