--[[
	PAZ DO EXÉRCITO DE COELHOS: com as aranhas aliadas (Webber + Wunny no mesmo mundo) e com os jogadores.

	Os coelhos caçam tudo que tem a tag "monster": isso inclui as aranhas do Webber e o
	próprio Webber. E as aranhas caçam "character", que inclui os coelhos. As regras aqui
	valem para os dois lados, senão um continuaria provocando o outro:

	1. Aranha que segue um jogador, ou de ninho enfeitado (bedazzled): paz total.
	2. Com um Webber no mundo, aranha sem dono também não briga com coelho, a não ser que
	   ela esteja atacando um jogador ou um coelho. Cobre os ninhos que o Webber planta.
	3. Sem PvP, coelho da Wunny nunca ataca jogador, nem para revidar. O bunnyman comum do
	   jogo só entra nessa regra enquanto segue uma Wunny. Com a opção do mod desligada
	   (spare_players = false), ele só não procura briga: se um jogador bater nele, revida.

	Fora disso nada muda: aranha selvagem, sem Webber no mundo, segue inimiga, e a rainha
	aranha é sempre inimiga. Com PvP ligado, só vale a regra 1 entre seguidores do mesmo dono.

	O filtro fica no componente combat de cada entidade (CanTarget + ShouldAggro), por onde
	passam a busca de alvo, a manutenção do alvo, o ShareTarget e o alvo sugerido pelo líder.
]]

local BUNNIES = {
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman",
	"ultrabunnyman", "containerbunnyman", "bunnyking", "wunnywalrus", "wunny_guardbunnyman", "wunny_gardenerbunnyman",
	"bunnyman", -- vanilla, das casas de coelho comuns
}

local SPIDERS = {
	"spider", "spider_warrior", "spider_hider", "spider_spitter", "spider_dropper",
	"spider_moon", "spider_healer", "spider_water", "spiderbunny",
}

local IS_BUNNY = table.invert(BUNNIES)

local function GetPlayerLeader(ent)
	local leader = ent.components.follower ~= nil and ent.components.follower:GetLeader() or nil
	if leader ~= nil and leader.components.inventoryitem ~= nil then
		leader = leader.components.inventoryitem:GetGrandOwner()
	end
	return leader ~= nil and leader.isplayer and leader or nil
end

local function IsWebberHere()
	for _, player in ipairs(AllPlayers) do
		if player.prefab == "webber" then
			return true
		end
	end
	return false
end

local function GetTarget(ent)
	return ent.components.combat ~= nil and ent.components.combat.target or nil
end

local function IsSpider(ent)
	return ent:HasTag("spider") and not ent:HasTag("spiderqueen")
end

-- A paz é avaliada na hora, sem guardar estado: aranha recrutada no meio da briga vira
-- aliada no próximo tick de keeptarget.
local function AreAtPeace(bunny, spider)
	local leader = GetPlayerLeader(spider)
	if TheNet:GetPVPEnabled() then
		return leader ~= nil and leader == GetPlayerLeader(bunny)
	elseif leader ~= nil or spider.bedazzled then
		return true
	elseif not IsWebberHere() then
		return false
	end
	local spidertarget, bunnytarget = GetTarget(spider), GetTarget(bunny)
	return not (spidertarget ~= nil and (spidertarget.isplayer or IS_BUNNY[spidertarget.prefab]))
		and bunnytarget ~= spider
end

local SETTINGS = { spare_players = true }

local function IsSparedPlayer(bunny, target)
	if not (target.isplayer and SETTINGS.spare_players) or TheNet:GetPVPEnabled() then
		return false
	elseif bunny.prefab ~= "bunnyman" then
		return true
	end
	local leader = GetPlayerLeader(bunny)
	return leader ~= nil and leader:HasTag("wunny")
end

local function IsFriend(inst, target)
	if IS_BUNNY[inst.prefab] then
		if target.isplayer then
			return IsSparedPlayer(inst, target)
		end
		return IsSpider(target) and AreAtPeace(inst, target)
	end
	return IS_BUNNY[target.prefab] ~= nil and AreAtPeace(target, inst)
end

-- Para brains: a aranha aliada também não pode contar como ameaça da qual fugir.
local function IsFriendlySpider(inst, ent)
	return IsSpider(ent) and AreAtPeace(inst, ent)
end

local function Install(inst)
	local combat = inst.components.combat
	if combat == nil then
		return
	end

	local _CanTarget = combat.CanTarget
	local _targetfn = combat.targetfn
	local _shouldaggrofn = combat.shouldaggrofn
	local searching = false
	-- O bunnyman vanilla fica com a regra dele para jogadores (ataca quem carrega carne).
	local spares_players = IS_BUNNY[inst.prefab] ~= nil and inst.prefab ~= "bunnyman"

	combat.CanTarget = function(self, target)
		if target ~= nil and target:IsValid() and
			(IsFriend(inst, target) or
			(searching and spares_players and target.isplayer and not TheNet:GetPVPEnabled())) then
			return false
		end
		return _CanTarget(self, target)
	end

	if _targetfn ~= nil then
		combat.targetfn = function(...)
			searching = true
			local target, forcechange = _targetfn(...)
			searching = false
			return target, forcechange
		end
	end

	-- O keeptarget das aranhas não consulta CanTarget, e o rei coelho nem tem um: sem isto,
	-- quem já estava brigando com a aranha recém-recrutada seguiria até um dos dois morrer.
	local _keeptargetfn = combat.keeptargetfn
	combat:SetKeepTargetFunction(function(self_inst, target, ...)
		return not IsFriend(self_inst, target)
			and (_keeptargetfn == nil or _keeptargetfn(self_inst, target, ...))
	end)

	combat:SetShouldAggroFn(function(self_inst, target)
		return not IsFriend(self_inst, target)
			and (_shouldaggrofn == nil or _shouldaggrofn(self_inst, target))
	end)
end

return {
	BUNNIES = BUNNIES,
	SPIDERS = SPIDERS,
	SETTINGS = SETTINGS,
	Install = Install,
	IsFriendlySpider = IsFriendlySpider,
}
