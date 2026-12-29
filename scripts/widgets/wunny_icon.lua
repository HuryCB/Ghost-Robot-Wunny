--[[
	ÍCONES DAS TELAS DA WUNNY — um lugar só para desenhar a figura de uma ação.

	Icon(parent, spec, size, x, y) devolve o widget, ou nil quando a imagem não existe (a tela
	continua só com o texto, em vez de mostrar um quadro vazio). `spec` é:
	  "axe"               item do jogo ou de mod, pelo nome do prefab
	  "menu:filter_tool"  menu de fabricação do jogo
	  "kit:wunny_burrow"  images/wunny_bunnykit.xml
	  "book:bunnyman"     figura do Scrapbook
	  { "axe", off = true }  o mesmo, apagado e com um X
]]

local Image = require "widgets/image"
local Widget = require "widgets/widget"

local ATLASES = { menu = "images/crafting_menu_icons.xml", kit = "images/wunny_bunnykit.xml" }
local CROSS = { "images/global_redux.xml", "close.tex" }

local function Resolve(name)
	local where, tex = string.match(name, "^(%l+):(.+)$")
	if where ~= nil then
		tex = tex .. ".tex"
		if where == "book" then
			return GetScrapbookIconAtlas(tex), tex
		end
		local atlas = resolvefilepath(ATLASES[where])
		return TheSim:AtlasContains(atlas, tex) and atlas or nil, tex
	end
	tex = name .. ".tex"
	return GetInventoryItemAtlas(tex, true), tex
end

local function Fit(parent, atlas, tex, size)
	local image = parent:AddChild(Image(atlas, tex))
	local w, h = image:GetSize()
	local scale = size / math.max(w, h, 1)
	image:SetSize(w * scale, h * scale)
	return image
end

local function Icon(parent, spec, size, x, y)
	local off = type(spec) == "table" and spec.off
	local atlas, tex = Resolve(type(spec) == "table" and spec[1] or spec)
	if atlas == nil then
		return nil
	end
	local icon = parent:AddChild(Widget("icon"))
	icon:SetPosition(x or 0, y or 0)
	icon:SetClickable(false)
	local image = Fit(icon, atlas, tex, size)
	if off then
		image:SetTint(.5, .5, .5, .8)
		Fit(icon, CROSS[1], CROSS[2], size * .6):SetPosition(size * .22, -size * .2)
	end
	return icon
end

return Icon
