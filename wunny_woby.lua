--[[
	Formas do Woby (regras em scripts/wunny_wobyforms.lua): janela de 12 espaços e ligação com o jogo.
	Para desligar, use a opção "woby_forms" do mod ou tire o modimport deste arquivo do modmain.
]]

local Vector3 = GLOBAL.Vector3
local containers = GLOBAL.require("containers")
local WobyForms = GLOBAL.require("wunny_wobyforms")

local when = GetModConfigData("woby_forms")
WobyForms.SETTINGS.enabled = when ~= "off"
WobyForms.SETTINGS.fullmoon = when ~= "anytime"

table.insert(Assets, Asset("ANIM", "anim/ui_woby_3x4.zip"))

-- A bolsa de 9 do jogo com uma fileira a mais embaixo
local params = containers.params
if params.wobysmall ~= nil then
	local big = GLOBAL.deepcopy(params.wobysmall)
	local slots = big.widget.slotpos
	local step = slots[1].y - slots[4].y
	for i = 1, 3 do
		table.insert(slots, Vector3(slots[6 + i].x, slots[6 + i].y - step, 0))
	end
	big.widget.animbank = "ui_woby_3x4"
	big.widget.animbuild = "ui_woby_3x4"
	params.wunny_woby12 = big

	-- O cliente monta a bolsa pelo nome do prefab, igual para todo Woby: aqui ele olha a tag
	local _widgetsetup = containers.widgetsetup
	containers.widgetsetup = function(container, prefab, data, ...)
		if prefab == nil and data == nil and container.inst ~= nil and container.inst:HasTag("wunny_woby_shadow") then
			prefab = "wunny_woby12"
		end
		return _widgetsetup(container, prefab, data, ...)
	end
end

for _, name in ipairs({ "wobysmall", "wobybig" }) do
	AddPrefabPostInit(name, function(inst)
		WobyForms.InstallName(inst)
		if GLOBAL.TheWorld.ismastersim then
			WobyForms.Install(inst)
		end
	end)
end
AddPrefabPostInit("wunny", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		WobyForms.InstallPlayer(inst)
	end
end)

--[[
	O Woby do jogo busca sozinho o que está no chão perto da dona (habilidade do Walter, que a Wunny tem pronta).
	Isso inclui o que ela acabou de largar: Shift + botão direito num item e ele ia parar na bolsa fechada.
	Aqui ele deixa em paz o que ela largou de propósito; o que cai de monstro, árvore ou bolso cheio continua indo.
]]
if not GetModConfigData("woby_fetch") then
	local DROP = GLOBAL.ACTIONS.DROP
	local dropping -- quem está largando agora

	local function Forget(item)
		item._wunny_leftbehind = nil
		item:RemoveEventCallback("onputininventory", Forget)
	end
	local _DropFn = DROP.fn
	DROP.fn = function(act, ...)
		dropping = act.doer ~= nil and act.doer.prefab == "wunny" and act.doer or nil
		local ok, a, b = GLOBAL.pcall(_DropFn, act, ...)
		dropping = nil
		if not ok then
			GLOBAL.error(a, 0)
		end
		return a, b
	end
	AddPrefabPostInit("wunny", function(inst)
		if GLOBAL.TheWorld.ismastersim then
			inst:ListenForEvent("dropitem", function(_, data)
				local item = data ~= nil and data.item or nil
				if dropping == inst and item ~= nil and item:IsValid() and not item._wunny_leftbehind then
					item._wunny_leftbehind = true
					item:ListenForEvent("onputininventory", Forget)
				end
			end)
		end
	end)

	local _FindPickupableItem = GLOBAL.FindPickupableItem
	GLOBAL.FindPickupableItem = function(owner, radius, furthest, pos, ignore, only, pickables, worker, filter, ...)
		if owner ~= nil and owner.prefab == "wunny" and worker ~= nil and worker == owner.woby then
			local _filter = filter
			filter = function(who, item, ...)
				if item._wunny_leftbehind then
					return false
				end
				return _filter == nil or _filter(who, item, ...)
			end
		end
		return _FindPickupableItem(owner, radius, furthest, pos, ignore, only, pickables, worker, filter, ...)
	end
end
