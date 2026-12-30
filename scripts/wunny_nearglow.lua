--[[
	Com o menu de fabricar aberto, acende o que está no alcance do "fabricar com o que está guardado" (wunny_nearcraft):
	azul = está no alcance; verde, com os ingredientes em cima = tem algo da receita escolhida.
	Quem sabe o conteúdo é o servidor: o cliente pergunta uma vez por segundo, só com o menu aberto.
	Tudo aqui é enfeite: não muda conta nem gasto.
]]
local Near = require("wunny_nearcraft")

local Glow = { ASK = 1, PAINT = .15 }
local IN_RANGE, USEFUL = { .02, .22, .6 }, { .12, .42, .08 }
local MAX_SILENCE = 4 -- perguntas sem resposta: servidor sem isto; para de perguntar
local MARGIN = 6 -- a pessoa anda enquanto a resposta viaja

--------------------------------------------------------------------------------
-- Servidor
--------------------------------------------------------------------------------
-- { [número de rede] = { prefab -> quantos } }, só com o que a receita usa
function Glow.Describe(player, recipename)
	local recipe, wanted, list = AllRecipes[recipename], {}, {}
	for _, ingredient in ipairs(recipe ~= nil and recipe.ingredients or {}) do
		wanted[ingredient.type] = true
	end
	for _, ent in ipairs(Near.GetChests(player)) do
		if not ent:IsInLimbo() then -- bolsa carregada ou montaria: não há o que acender
			local has = {}
			for _, item in pairs(ent.components.container.slots) do
				if wanted[item.prefab] and not item:HasTag("nocrafting") then
					has[item.prefab] = (has[item.prefab] or 0) + (item.components.stackable ~= nil and item.components.stackable:StackSize() or 1)
				end
			end
			list[tostring(ent.Network:GetNetworkID())] = has
		end
	end
	return json.encode(list)
end

--------------------------------------------------------------------------------
-- Cliente
--------------------------------------------------------------------------------
local told, lit, badges = {}, {}, {} -- número de rede -> ingredientes; entidade -> cor; entidade -> plaquinha
local asked, askedfor, silence, painted = 0, nil, 0, 0

function Glow.Receive(text)
	local ok, data = pcall(json.decode, text)
	if ok and type(data) == "table" then
		told, silence, painted = data, 0, 0
	end
end

local function Paint(ent, colour)
	if not ent:IsValid() or ent.AnimState == nil then
		return
	elseif colour ~= nil then
		ent.AnimState:SetHighlightColour(colour[1], colour[2], colour[3], 0)
	elseif ent.components.highlight ~= nil then
		ent.components.highlight:ApplyColour() -- o mouse está nele: volta ao brilho do jogo
	else
		ent.AnimState:SetHighlightColour()
	end
end

-- O Hury Mods está acendendo este, para o item debaixo do mouse: a vez é dele.
local function IsTaken(ent)
	local finder = package.loaded["ajudantebau/finder"]
	local list = type(finder) == "table" and type(finder.GetPainted) == "function" and finder.GetPainted() or nil
	return list ~= nil and list[ent] ~= nil
end

local function Clear()
	for ent in pairs(lit) do
		if not IsTaken(ent) then
			Paint(ent, nil)
		end
	end
	for _, badge in pairs(badges) do
		badge:Kill()
	end
	told, lit, badges, askedfor = {}, {}, {}, nil
end

local function Refresh(hud)
	local now = {}
	local x, y, z = ThePlayer.Transform:GetWorldPosition()
	for _, ent in ipairs(next(told) ~= nil and TheSim:FindEntities(x, y, z, Near.RANGE + MARGIN, { "_container" }, { "INLIMBO" }) or {}) do
		local has = ent.Network ~= nil and told[tostring(ent.Network:GetNetworkID())] or nil
		if has ~= nil then
			now[ent] = has
		end
	end
	for ent in pairs(lit) do
		if now[ent] == nil and not IsTaken(ent) then
			Paint(ent, nil)
		end
	end
	for ent, badge in pairs(badges) do
		if now[ent] == nil or next(now[ent]) == nil then
			badge:Kill()
			badges[ent] = nil
		end
	end
	lit = now
	for ent, has in pairs(now) do
		local useful = next(has) ~= nil
		if not IsTaken(ent) then
			Paint(ent, useful and USEFUL or IN_RANGE) -- sempre de novo: o brilho do mouse apaga a cor
		end
		if useful then
			if badges[ent] == nil then
				badges[ent] = hud:AddChild(require("widgets/wunny_nearbadge")(ent))
				badges[ent]:MoveToBack()
			end
			badges[ent]:SetItems(has)
		end
	end
end

-- A cada quadro da tela, inclusive com o jogo parado pelo menu. ask(receita) pergunta ao servidor.
function Glow.Update(hud, ask)
	if ThePlayer == nil or ThePlayer.HUD ~= hud or not hud:IsCraftingOpen() or ThePlayer:HasTag("playerghost") then
		if askedfor ~= nil then
			Clear()
		end
		return
	end
	local now = GetStaticTime()
	local recipe = hud.controls.craftingmenu:GetCurrentRecipeName() or ""
	if recipe ~= askedfor or now - asked > Glow.ASK then
		if silence < MAX_SILENCE then
			asked, askedfor, silence, painted = now, recipe, silence + 1, 0
			ask(recipe)
		end
	end
	if now - painted > Glow.PAINT then
		painted = now
		Refresh(hud)
	end
end

Glow.Paint, Glow.IN_RANGE = Paint, IN_RANGE -- a Toca-Depósito também acende os dela

-- Para os testes.
function Glow.GetState()
	return told, lit, badges
end

return Glow
