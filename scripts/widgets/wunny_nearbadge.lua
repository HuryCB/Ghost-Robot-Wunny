-- Plaquinha em cima de um baú: os ingredientes da receita que ele tem, com a quantidade.
local Text = require "widgets/text"
local Widget = require "widgets/widget"
local Icon = require "widgets/wunny_icon"

local HEIGHT, SIZE, STEP, MAX = 2.4, 40, 46, 4

local NearBadge = Class(Widget, function(self, ent)
	Widget._ctor(self, "WunnyNearBadge")
	self.ent, self.key = ent, nil
	self:SetClickable(false)
	self:SetScaleMode(SCALEMODE_PROPORTIONAL)
	self:SetMaxPropUpscale(MAX_HUD_SCALE)
	self.root = self:AddChild(Widget("root"))
	self.root:SetScale(TheFrontEnd:GetHUDScale() * .85)
	self:OnUpdate()
	self:StartUpdating()
end)

function NearBadge:SetItems(has)
	local list = {}
	for prefab in pairs(has) do
		table.insert(list, prefab)
	end
	table.sort(list)
	local key = ""
	for _, prefab in ipairs(list) do
		key = key .. prefab .. has[prefab] .. ","
	end
	if key == self.key then
		return
	end
	self.key = key
	self.root:KillAllChildren()
	local n = math.min(#list, MAX)
	for i = 1, n do
		local x = (i - (n + 1) / 2) * STEP
		Icon(self.root, list[i], SIZE, x, 0)
		self.root:AddChild(Text(NUMBERFONT, 28, tostring(has[list[i]]))):SetPosition(x, -22)
	end
end

function NearBadge:OnUpdate()
	if not self.ent:IsValid() then
		return self:Hide()
	end
	local x, y, z = self.ent.Transform:GetWorldPosition()
	self:SetPosition(TheSim:GetScreenPos(x, y + HEIGHT, z))
end

return NearBadge
