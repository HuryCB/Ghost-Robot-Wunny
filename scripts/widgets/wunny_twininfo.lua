-- O que falta oferecer, dentro da janela do Santuário dos Gêmeos: três ícones com "dado/preço" e uma linha de aviso.
local Image = require "widgets/image"
local Text = require "widgets/text"
local Widget = require "widgets/widget"
local Dupe = require "wunny_dupe"

local PARTS = {
	{ "sanity", "images/global_redux.xml", "status_sanity.tex", "Sanidade" },
	{ "health", "images/global_redux.xml", "status_health.tex", "Vida" },
	{ "gold", nil, "goldnugget.tex", "Ouro" },
}
local STEP, SIZE = 78, 50

local TwinInfo = Class(Widget, function(self, shrine)
	Widget._ctor(self, "WunnyTwinInfo")
	self.shrine, self.texts = shrine, {}
	for i, part in ipairs(PARTS) do
		local x = (i - 2) * STEP
		local icon = self:AddChild(Image(part[2] or GetInventoryItemAtlas(part[3]), part[3]))
		icon:SetSize(SIZE, SIZE)
		icon:SetPosition(x, 0)
		icon:SetTooltip(part[4])
		local text = self:AddChild(Text(NUMBERFONT, 30, ""))
		text:SetPosition(x, -38)
		self.texts[part[1]] = text
	end
	self.note = self:AddChild(Text(CHATFONT, 25, ""))
	self.note:SetPosition(0, -78)
	self.inst:ListenForEvent("wunny_twindirty", function() self:Refresh() end, shrine)
	self:Refresh()
end)

function TwinInfo:Refresh()
	local net = self.shrine._wunny_twin
	local reason, rest, priced = net.reason:value(), net.rest:value(), false
	for _, part in ipairs(PARTS) do
		local price, given = net.price[part[1]]:value(), net.given[part[1]]:value()
		priced = priced or price > 0
		local text = self.texts[part[1]]
		text:SetString(price > 0 and math.min(given, price) .. "/" .. price or given > 0 and tostring(given) or "-")
		if price > 0 and given >= price then
			text:SetColour(.45, .9, .4, 1)
		else
			text:SetColour(1, 1, 1, 1)
		end
	end
	local note = "Ponha um item. Mochila: vazia, no chão ao lado"
	if reason > 0 then
		note = Dupe.REASONS[reason]
	elseif rest > 0 then
		local days = rest / TUNING.TOTAL_DAY_TIME
		note = days >= 1 and string.format("Descansando: %.1f dias", days) or string.format("Descansando: %d min", math.ceil(rest / 60))
	elseif priced then
		note = net.ground:value() and "Copiando a mochila do chão" or "O original não é gasto"
	end
	self.note:SetMultilineTruncatedString(note, 2, 235, 60, "", true)
end

return TwinInfo
