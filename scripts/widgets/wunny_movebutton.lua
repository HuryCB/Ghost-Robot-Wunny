-- Botão "Montar" acima do inventário, só enquanto o Saco de Mudança cheio está nas costas.
local ImageButton = require("widgets/imagebutton")
local Image = require("widgets/image")
local Widget = require("widgets/widget")
local Rules = require("wunny_moverules")

return Class(Widget, function(self, owner, onclick)
	Widget._ctor(self, "WunnyMoveButton")
	self:SetScaleMode(SCALEMODE_PROPORTIONAL)
	self:SetMaxPropUpscale(MAX_HUD_SCALE)
	self:SetHAnchor(ANCHOR_MIDDLE)
	self:SetVAnchor(ANCHOR_BOTTOM)
	local button = self:AddChild(ImageButton("images/global_redux.xml", "button_carny_long_normal.tex", "button_carny_long_hover.tex", "button_carny_long_disabled.tex", "button_carny_long_down.tex"))
	button:SetPosition(0, 175)
	button:SetScale(.62)
	button:SetText("Montar")
	button.text:SetPosition(34, 3)
	button:SetHoverText("Escolha o lugar e clique para montar.\nPara desistir, clique com o direito.", { offset_y = 60 })
	button:SetOnClick(function() onclick(self.sack) end)
	local icon = button:AddChild(Image("images/wunny_bunnykit.xml", "wunny_movesack_full.tex"))
	icon:SetPosition(-70, 3)
	icon:SetClickable(false)

	local shown
	local function Refresh()
		local inventory = owner.replica.inventory
		local sack = inventory ~= nil and not TheInput:ControllerAttached() and inventory:GetEquippedItem(EQUIPSLOTS.BODY) or nil
		local recipe = sack ~= nil and sack.prefab == "wunny_movesack_full" and Rules.GetRecipe(sack.movesack_what:value()) or nil
		self.sack = recipe ~= nil and sack or nil
		local controller = owner.components.playercontroller
		if recipe == nil or (controller ~= nil and controller.placer ~= nil) then -- escolhendo o lugar: sai da frente
			self:Hide()
		else
			if shown ~= recipe then
				shown = recipe
				icon:SetTexture(recipe:GetAtlas(), recipe.imagefn ~= nil and recipe.imagefn() or recipe.image, "default.tex")
				icon:SetSize(58, 58)
			end
			self:Show()
		end
	end
	Refresh()
	self.inst:DoPeriodicTask(.25, Refresh)
end)
