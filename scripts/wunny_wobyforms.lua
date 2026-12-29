--[[
	FORMAS DO WOBY DA WUNNY, como as do Chester, mas que se somam.

	Bolsa fechada com o mesmo ingrediente em TODOS os espaços, na lua cheia: gasta um de cada espaço
	e o Woby ganha a forma. gelo: conserva comida como geladeira. sombra: 12 espaços (depois dela, a
	próxima forma pede os 12 cheios). Forma nova: mais uma linha em FORMS.

	Como fica seguro para o jogo mudar:
	- Nada do Woby do jogo é reescrito: só tags, janela da bolsa e cor por peça, por cima da pelagem
	  (inclusive pelagens compradas e as da árvore de habilidades).
	- O número de espaços não pode mudar com a bolsa já criada (o cliente guarda o antigo). Então o Woby
	  é recriado a partir do próprio registro de salvamento, o mesmo caminho de sair e entrar no jogo.
	- Pequeno <-> grande é do jogo, que cria outro bicho: `pending` faz o novo já nascer com as formas,
	  antes de receber os itens.
	- As formas ficam salvas no Woby e na Wunny. Faltando a bolsa de 12, o jogo larga no chão o que não
	  couber: nada some.
]]

local SETTINGS = { enabled = true, fullmoon = true }

local FORMS = {
	{
		name = "ice", item = "bluegem", tag = "wunny_woby_ice", title = "gelado",
		say = "Que frio! Agora a comida não estraga tão rápido aí dentro.",
		symbols = { "foot", "tail", "beefalo_hoof", "beefalo_tail" },
		mult = { .62, .9, 1 }, add = { .05, .16, .3 },
		apply = function(woby) woby:AddTag("fridge") end,
	},
	{
		name = "shadow", item = "nightmarefuel", tag = "wunny_woby_shadow", title = "sombrio",
		say = "Cabe mais coisa aí dentro do que parece...",
		symbols = { "body", "body_overlay", "beefalo_body", "woby_fur_slider" },
		mult = { .42, .34, .56 }, add = { .03, 0, .08 },
		apply = function(woby) woby.components.container:WidgetSetup("wunny_woby12") end,
	},
}

local pending -- formas do Woby que está sendo criado agora

local function Has(forms, name)
	return forms ~= nil and forms[name] == true
end

local function Paint(animstate, forms)
	for _, form in ipairs(FORMS) do
		if Has(forms, form.name) then
			for _, symbol in ipairs(form.symbols) do
				animstate:SetSymbolMultColour(symbol, form.mult[1], form.mult[2], form.mult[3], 1)
				animstate:SetSymbolAddColour(symbol, form.add[1], form.add[2], form.add[3], 0)
			end
		end
	end
end

local function Unpaint(animstate, forms)
	for _, form in ipairs(FORMS) do
		if Has(forms, form.name) then
			for _, symbol in ipairs(form.symbols) do
				animstate:SetSymbolMultColour(symbol, 1, 1, 1, 1)
				animstate:SetSymbolAddColour(symbol, 0, 0, 0, 0)
			end
		end
	end
end

-- Só no quadro em que o Woby é criado, antes de o cliente saber dele.
local function Apply(woby, forms)
	woby._wunny_forms = woby._wunny_forms or {}
	for _, form in ipairs(FORMS) do
		if Has(forms, form.name) and not Has(woby._wunny_forms, form.name) then
			woby._wunny_forms[form.name] = true
			woby:AddTag(form.tag)
			form.apply(woby)
		end
	end
	Paint(woby.AnimState, woby._wunny_forms)
end

-- Tudo o que for criado durante fn() já nasce com estas formas.
local function CreateWith(forms, fn, ...)
	local before = pending
	pending = forms
	local args = { ... } -- o xpcall do Lua 5.1 não repassa argumentos
	local ok, result = xpcall(function() return fn(unpack(args)) end, debug.traceback)
	pending = before
	if not ok then
		error(result, 0)
	end
	return result
end

local function IsBusy(woby)
	return not woby:IsValid() or woby.transforming or not woby.persists and woby:HasTag("NOCLICK")
		or woby.sg == nil or woby.sg:HasStateTag("transforming") or woby.sg.currentstate.name == "transform"
		or woby.components.container == nil or woby.components.container:IsOpen()
		or (woby.components.rideable ~= nil and woby.components.rideable:IsBeingRidden())
end

-- Troca o Woby por ele mesmo com as formas dadas.
local function Rebuild(woby, forms)
	local player = woby._playerlink
	if player == nil or player.woby ~= woby or IsBusy(woby) then
		return nil
	end
	local restricted = woby.components.container.restrictedtag ~= nil
	local rotation = woby.Transform:GetRotation()
	local record = woby:GetSaveRecord()
	local new = CreateWith(forms, SpawnSaveRecord, record)
	if new == nil then
		return nil -- o antigo continua como estava
	end
	new.Transform:SetPosition(woby.Transform:GetWorldPosition())
	new.Transform:SetRotation(rotation)
	player:OnWobyTransformed(new)
	-- O conteúdo já está no novo: o antigo sai sem largar nada.
	woby:Remove()
	new:LinkToPlayer(player, restricted)
	return new
end

-- A forma que o conteúdo da bolsa pede, ou nil.
local function GetNextForm(woby)
	if IsBusy(woby) or (SETTINGS.fullmoon and not TheWorld.state.isfullmoon) then
		return nil
	end
	local container = woby.components.container
	local first = container:GetItemInSlot(1)
	if first == nil then
		return nil
	end
	for i = 2, container:GetNumSlots() do
		local item = container:GetItemInSlot(i)
		if item == nil or item.prefab ~= first.prefab then
			return nil
		end
	end
	for _, form in ipairs(FORMS) do
		if form.item == first.prefab and not Has(woby._wunny_forms, form.name) then
			return form
		end
	end
end

local function TryMorph(woby)
	local player = woby._playerlink
	if not SETTINGS.enabled or player == nil or player.prefab ~= "wunny" or player.woby ~= woby then
		return nil
	end
	local form = GetNextForm(woby)
	if form == nil then
		return nil
	end
	local forms = shallowcopy(woby._wunny_forms or {})
	forms[form.name] = true

	local new = Rebuild(woby, forms)
	if new == nil then
		return nil
	end
	player._wunny_wobyforms = forms
	-- Só cobra depois de dar certo.
	local container = new.components.container
	for i = 1, container:GetNumSlots() do
		local item = container:GetItemInSlot(i)
		if item ~= nil and item.prefab == form.item then
			container:RemoveItem(item):Remove()
		end
	end
	local fx = SpawnPrefab(form.name == "ice" and "crabking_ring_fx" or "statue_transition_2")
	if fx ~= nil then
		fx.Transform:SetPosition(new.Transform:GetWorldPosition())
	end
	new.SoundEmitter:PlaySound(form.name == "ice" and "dontstarve/common/freezecreature" or "dontstarve/maxwell/shadowmax_appear")
	player.components.talker:Say(form.say)
	return new
end

local function CheckSoon(woby)
	if woby._wunny_morphtask == nil then
		woby._wunny_morphtask = woby:DoTaskInTime(.3, function()
			woby._wunny_morphtask = nil
			TryMorph(woby)
		end)
	end
end

-- Woby que nasceu sem o que a Wunny já conquistou (o antigo se perdeu): recupera.
local function Restore(woby)
	local player = woby._playerlink
	if player == nil or player._wunny_wobyforms == nil or not woby:IsValid() then
		return
	end
	for name in pairs(player._wunny_wobyforms) do
		if not Has(woby._wunny_forms, name) then
			if Rebuild(woby, player._wunny_wobyforms) == nil then
				woby:DoTaskInTime(2, Restore) -- ocupado agora
			end
			return
		end
	end
end

local function GetTitle(woby)
	local titles = {}
	for _, form in ipairs(FORMS) do
		if woby:HasTag(form.tag) then
			table.insert(titles, form.title)
		end
	end
	return #titles > 0 and table.concat(titles, " e ") or nil
end

-- Nos dois lados: o nome do Woby mostra as formas dele.
local function InstallName(woby)
	local _displaynamefn = woby.displaynamefn
	woby.displaynamefn = function(inst)
		local name = _displaynamefn ~= nil and _displaynamefn(inst) or nil
		local title = GetTitle(inst)
		if title == nil then
			return name -- nil: o jogo usa o nome de sempre
		end
		return (name or inst.name or "Woby") .. " (" .. title .. ")"
	end
end

-- Servidor, por Woby (pequeno ou grande).
local function Install(woby)
	Apply(woby, pending)

	local _OnSave, _OnPreLoad = woby.OnSave, woby.OnPreLoad
	woby.OnSave = function(inst, data, ...)
		if inst._wunny_forms ~= nil and next(inst._wunny_forms) ~= nil then
			data.wunny_forms = shallowcopy(inst._wunny_forms)
		end
		if _OnSave ~= nil then
			return _OnSave(inst, data, ...)
		end
	end
	-- Roda antes de a bolsa receber os itens salvos
	woby.OnPreLoad = function(inst, data, ...)
		if data ~= nil and data.wunny_forms ~= nil then
			Apply(inst, data.wunny_forms)
		end
		if _OnPreLoad ~= nil then
			return _OnPreLoad(inst, data, ...)
		end
	end

	local _FinishTransformation = woby.FinishTransformation
	if _FinishTransformation ~= nil then
		woby.FinishTransformation = function(inst, ...)
			return CreateWith(inst._wunny_forms, _FinishTransformation, inst, ...)
		end
	end

	local _LinkToPlayer = woby.LinkToPlayer
	woby.LinkToPlayer = function(inst, player, ...)
		_LinkToPlayer(inst, player, ...)
		if player.prefab == "wunny" then
			if next(inst._wunny_forms) ~= nil then
				player._wunny_wobyforms = player._wunny_wobyforms or shallowcopy(inst._wunny_forms)
			end
			inst:DoTaskInTime(1, Restore)
			inst:ListenForEvent("onclose", CheckSoon)
			inst:WatchWorldState("isfullmoon", CheckSoon)
		end
	end

	-- Montado, quem aparece desenhado é a própria jogadora com as peças do Woby
	woby:ListenForEvent("riderchanged", function(inst, data)
		if data ~= nil and data.oldrider ~= nil and data.oldrider:IsValid() then
			Unpaint(data.oldrider.AnimState, inst._wunny_forms)
		end
		if data ~= nil and data.newrider ~= nil then
			Paint(data.newrider.AnimState, inst._wunny_forms)
		end
	end)
end

-- Servidor, na Wunny: guarda as formas mesmo que o Woby se perca.
local function InstallPlayer(player)
	local _OnSave, _OnLoad = player.OnSave, player.OnLoad
	player.OnSave = function(inst, data, ...)
		data.wobyforms = inst._wunny_wobyforms
		return _OnSave(inst, data, ...)
	end
	player.OnLoad = function(inst, data, ...)
		inst._wunny_wobyforms = data ~= nil and data.wobyforms or nil
		return _OnLoad(inst, data, ...)
	end
end

return {
	SETTINGS = SETTINGS,
	FORMS = FORMS,
	GetTitle = GetTitle,
	TryMorph = TryMorph,
	Rebuild = Rebuild,
	Install = Install,
	InstallName = InstallName,
	InstallPlayer = InstallPlayer,
}
