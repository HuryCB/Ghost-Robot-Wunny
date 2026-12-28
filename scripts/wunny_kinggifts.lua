--[[
	PRESENTES E PAGAMENTO DO REI COELHO (só servidor).

	Presentes, no espírito das missões do rei merm: cada um vale enquanto o rei que o recebeu
	viver, para todos os bunnymen do exército. O rei veste o presente; se morrer, deixa cair.

	Pagamento: peixe e bugiganga viram ouro (pelo mesmo valor que o Rei Porco dá) mais um agrado
	de coelho. Prato pronto, uma vez por dia, também rende um agrado.

	bunnyking.lua chama CanGive/Give/GetValue/Pay/Thank; wunny_globalfunctions.lua chama Refresh.
]]

local GIFTS = {
	crown = {
		items = { "ruinshat" },
		say = "Uma coroa de verdade! Meu povo vai aguentar mais pancada.",
		want = "uma coroa de tulecita (meus coelhos levam 20% menos dano)",
		damagetaken = .8,
	},
	mantle = {
		items = { "armormarble" },
		say = "Que ombreiras! Meu povo vai ser duro como pedra.",
		want = "uma armadura de mármore (meus coelhos ganham 100 de vida)",
		health = 100,
	},
	scepter = {
		items = { "ruins_bat", "rabbitkingspear" },
		say = "Um cetro digno de mim! Meu povo vai bater mais forte.",
		want = "uma clava de tulecita ou a lança do Rei Coelho selvagem (meus coelhos batem 20% mais)",
		damage = 1.2,
	},
}
local ORDER = { "crown", "mantle", "scepter" }

-- Item que o rei segura ou veste -> símbolo a trocar nele
local LOOK = {
	armormarble = { "swap_body", "armor_marble", "swap_body" },
	ruins_bat = { "swap_object", "swap_ruins_bat", "swap_ruins_bat" },
	rabbitkingspear = { "swap_object", "swap_rabbitkingspear", "swap_rabbitkingspear" },
}

-- Agrados: saem em rodízio, sem repetir até a lista acabar.
local TREATS = {
	{ { "carrot", 4, 6 } },
	{ { "manrabbit_tail", 1, 2 } },
	{ { "beardhair", 2, 3 } },
	{ { "rope", 2, 3 } },
	{ { "silk", 2, 4 } },
	{ { "guano", 2, 3 }, { "carrot_seeds", 1, 2 } },
	{ { "lightbulb", 3, 5 } },
	{ { "dug_grass", 1, 1 }, { "dug_sapling", 1, 1 } },
	{ { "durian_seeds", 1, 1 }, { "pepper_seeds", 1, 1 }, { "pumpkin_seeds", 1, 1 } },
}
-- Sorte grande: a chance sobe com o valor do que foi dado
local RARE = { "redgem", "bluegem", "purplegem", "livinglog", "gears" }
local RARE_CHANCE, RARE_MAX = .04, .25

local THANKS_TIMER = "wunny_king_thanks"

local GIFT_OF = {}
for id, gift in pairs(GIFTS) do
	for _, prefab in ipairs(gift.items) do
		GIFT_OF[prefab] = id
	end
end

--------------------------------------------------------------------------------
-- Efeito nos coelhos
--------------------------------------------------------------------------------

-- Existe rei vivo com este presente?
local function IsActive(id)
	for king in pairs(TheWorld._wunny_bunnykings or {}) do
		if king:IsValid() and not king.components.health:IsDead() and king._wunny_gifts ~= nil and king._wunny_gifts[id] ~= nil then
			return true
		end
	end
	return false
end

local function SetMultiplier(list, key, mult)
	if mult ~= nil then
		list:SetModifier(key, mult)
	else
		list:RemoveModifier(key)
	end
end

-- Pode ser chamado à vontade: acerta o coelho com os presentes que valem agora.
local function Refresh(bunny)
	local health, combat = bunny.components.health, bunny.components.combat
	if health == nil or combat == nil or health:IsDead() then
		return
	end
	SetMultiplier(combat.externaldamagetakenmultipliers, "wunny_crown", IsActive("crown") and GIFTS.crown.damagetaken or nil)
	SetMultiplier(combat.externaldamagemultipliers, "wunny_scepter", IsActive("scepter") and GIFTS.scepter.damage or nil)

	local bonus = IsActive("mantle") and GIFTS.mantle.health or 0
	local old = bunny._wunny_mantle or 0
	if bonus ~= old then
		bunny._wunny_mantle = bonus
		local percent = health:GetPercent()
		health:SetMaxHealth(health.maxhealth + bonus - old)
		health:SetPercent(percent)
	end
end

local function RefreshAll()
	TheWorld:PushEvent("wunny_kinggifts")
end

-- Chamado uma vez por coelho, por RoyalUpgrade.
local function Watch(bunny)
	if not bunny._wunny_giftwatch then
		bunny._wunny_giftwatch = true
		bunny:ListenForEvent("wunny_kinggifts", function() Refresh(bunny) end, TheWorld)
	end
	Refresh(bunny)
end

--------------------------------------------------------------------------------
-- O rei
--------------------------------------------------------------------------------
local function ApplyLook(king)
	local gifts = king._wunny_gifts
	-- a coroa dele já é desenhada: a de verdade brilha
	if gifts.mantle == nil then
		king.AnimState:ClearOverrideSymbol("swap_body") -- o peitoral de madeira com que ele nasce nunca apareceu
	end
	king.AnimState:SetSymbolLightOverride("swap_hat", gifts.crown ~= nil and .6 or 0)
	for _, record in pairs(gifts) do
		local look = LOOK[record.prefab]
		if look ~= nil then
			king.AnimState:OverrideSymbol(unpack(look))
		end
	end
end

local function CanGive(king, item)
	local id = GIFT_OF[item.prefab]
	return id ~= nil and king._wunny_gifts[id] == nil
end

local function Give(king, item)
	local id = GIFT_OF[item.prefab]
	king._wunny_gifts[id] = item:GetSaveRecord()
	item:Remove()
	ApplyLook(king)
	king.components.talker:Say(GIFTS[id].say)
	king.sg:GoToState("funnyidle")
	RefreshAll()
end

local function Describe(king)
	local wants = {}
	for _, id in ipairs(ORDER) do
		if king._wunny_gifts[id] == nil then
			table.insert(wants, GIFTS[id].want)
		end
	end
	if #wants == 0 then
		return "O rei já tem todos os presentes que queria."
	end
	return "O rei gostaria de " .. table.concat(wants, "; ") .. "."
end

local function InstallKing(king)
	king._wunny_gifts = {}
	king.components.inspectable.descriptionfn = Describe

	king.OnSave = function(_, data)
		data.wunny_gifts = next(king._wunny_gifts) ~= nil and king._wunny_gifts or nil
	end
	local _OnLoad = king.OnLoad
	king.OnLoad = function(inst, data, ...)
		if _OnLoad ~= nil then
			_OnLoad(inst, data, ...)
		end
		if data ~= nil and data.wunny_gifts ~= nil then
			king._wunny_gifts = data.wunny_gifts
			ApplyLook(king)
		end
	end
	king:ListenForEvent("equip", ApplyLook)
	king:ListenForEvent("death", function()
		local gifts = king._wunny_gifts
		king._wunny_gifts = {}
		for _, record in pairs(gifts) do
			local item = SpawnSaveRecord(record)
			if item ~= nil then
				king.components.lootdropper:FlingItem(item)
			end
		end
		RefreshAll()
	end)
end

--------------------------------------------------------------------------------
-- Pagamento
--------------------------------------------------------------------------------

-- Quanto o rei paga em ouro; nil = não quer. Carne (que não seja peixe) ofende um coelho.
local function GetValue(item)
	local fish = item:HasTag("fish") or item:HasTag("oceanfish")
	local value = item.components.tradable ~= nil and item.components.tradable.goldvalue or 0
	if fish then
		value = math.max(1, value)
		if item.components.weighable ~= nil and item.components.weighable:GetWeightPercent() >= TUNING.WEIGHABLE_HEAVY_WEIGHT_PERCENT then
			value = value + 2
		end
		return value
	end
	return value > 0 and item.components.edible == nil and value or nil
end

local function PickTreat(king)
	if king._wunny_treats == nil or #king._wunny_treats == 0 then
		king._wunny_treats = shallowcopy(TREATS)
	end
	return table.remove(king._wunny_treats, math.random(#king._wunny_treats))
end

local function ThrowTreat(king, throw)
	for _, entry in ipairs(PickTreat(king)) do
		for _ = 1, math.random(entry[2], entry[3]) do
			throw(entry[1])
		end
	end
end

local function Pay(king, item, throw)
	local value = GetValue(item) or 1
	-- peixes dos eventos de Ano-Novo do jogo sempre pagaram em ouro da sorte
	local lucky = item.prefab == "oceanfish_medium_6_inv" or item.prefab == "oceanfish_medium_7_inv"
	for _ = 1, value do
		throw(lucky and "lucky_goldnugget" or "goldnugget")
	end
	ThrowTreat(king, throw)
	if math.random() < math.min(RARE_MAX, RARE_CHANCE * value) then
		throw(RARE[math.random(#RARE)])
	end
end

-- Prato pronto: um agrado por dia.
local function Thank(king, throw)
	if not king.components.timer:TimerExists(THANKS_TIMER) then
		king.components.timer:StartTimer(THANKS_TIMER, TUNING.TOTAL_DAY_TIME)
		ThrowTreat(king, throw)
	end
end

return {
	GIFTS = GIFTS,
	Watch = Watch,
	Refresh = Refresh,
	InstallKing = InstallKing,
	CanGive = CanGive,
	Give = Give,
	GetValue = GetValue,
	Pay = Pay,
	Thank = Thank,
}
