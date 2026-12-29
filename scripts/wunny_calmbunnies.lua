--[[
	COELHOS CALMOS: parados, eles ficam parados.

	Seguindo alguém, o cérebro do jogo passeia sem centro, com passos de 12 unidades e
	pausas de 1 a 4 s. Passou de 9 do líder, ele corre de volta até 5, e tudo recomeça: é o
	vai e vem. O mesmo acontece com quem tem posto, porque o passo é maior que a área dele.

	Aqui os nós de cada cérebro são ajustados depois de montados, sem mexer nos cérebros:
	- Wander e Follow: passeios curtos e raros, e recuo pequeno quando o líder chega perto;
	- fuga do ferido: no jogo ele foge de tudo que assusta presa, e isso inclui jogadores e
	  os outros coelhos. Corria da própria Wunny. Agora só foge de quem é ameaça;
	- gestos de quem está parado, que fazem barulho: no máximo um a cada CALM.gesture s;
	- comida do chão (opção à parte, "ground_food"): só comem o que ganham.

	Trabalho, briga, ordens e seguir de longe continuam iguais. Para desligar: opções
	"calm_bunnies" e "ground_food" do mod.
]]

local BunnyAlly = require("wunny_bunnyally")

local CALM = {
	wait = { minwaittime = 10, randwaittime = 15 }, -- segundos parado entre dois passeios
	step = 5, -- tamanho máximo do passeio em volta de casa
	follow_step = 2.5, -- idem, seguindo alguém
	retreat = 3, -- com o líder colado (menos de 2), recua só até aqui (no jogo, até 5)
	gesture = 40, -- segundos entre dois gestos do mesmo coelho
}

local SETTINGS = { calm = true, ground_food = false }

local BRAINS = {
	"bunnymanbrain", "newbunnymanbrain", "daybunnymanbrain", "everythingbunnymanbrain", "shadowbunnymanbrain",
	"ultrabunnymanbrain", "wunny_guardbunnymanbrain", "wunny_gardenerbrain", "wunnybunnyfollowerbrain", "wunny_bookbunnymanbrain",
}

local function IsCalm(inst)
	-- O coelhinho só usa o cérebro de seguidor depois de recrutado pela Wunny.
	return inst.prefab == "rabbit" or inst:HasTag("wunny_farmbunny") or BunnyAlly.BelongsToWunny(inst)
end

local function HasLeader(inst)
	return inst.components.follower ~= nil and inst.components.follower:GetLeader() ~= nil
end

local function CalmWander(node)
	local times, maxdist, step = node.times, node.maxdist, node.wander_dist
	-- Avaliado na hora: o bunnyman comum entra e sai da regra conforme segue ou não a Wunny.
	node.times = setmetatable({}, { __index = function(_, key)
		return IsCalm(node.inst) and CALM.wait[key] or times[key]
	end })
	node.maxdist = function(inst)
		if IsCalm(inst) and HasLeader(inst) then
			return math.huge -- quem traz de volta para o líder é o Follow
		end
		return FunctionOrValue(maxdist, inst)
	end
	node.wander_dist = function(inst)
		if not IsCalm(inst) then
			return FunctionOrValue(step, inst)
		elseif HasLeader(inst) then
			return CALM.follow_step
		end
		return math.min(CALM.step, (FunctionOrValue(maxdist, inst) or math.huge) / 3)
	end
end

local function CalmFollow(node)
	local min_dist, target_dist = node.min_dist, node.target_dist
	if min_dist == nil or target_dist == nil then
		return -- são funções: o cérebro já decide sozinho
	end
	node.target_dist_fn = function(inst)
		local leader = IsCalm(inst) and node:GetTarget() or nil
		return leader ~= nil and inst:IsNear(leader, min_dist) and math.min(CALM.retreat, target_dist) or target_dist
	end
end

local function IsThreat(guy, inst)
	local combat = guy.components.combat
	if combat ~= nil and combat.target == inst then
		return true
	end
	return not (guy.isplayer or guy:HasTag("companion") or BunnyAlly.IS_BUNNY[guy.prefab] ~= nil
		or BunnyAlly.IsFriendlySpider(inst, guy))
end

local function CalmFlee(node)
	if node.name == "RunAway" then
		local hunterfn = node.hunterfn
		node.hunterfn = function(guy, inst)
			return (hunterfn == nil or hunterfn(guy, inst)) and (not IsCalm(inst) or inst:HasTag("wunny_farmbunny") or IsThreat(guy, inst))
		end
	end
	for _, child in ipairs(node.children or {}) do
		CalmFlee(child)
	end
end

-- O que está no inventário foi dado por alguém (ou veio de uma ordem): isso ele ainda come.
local function LeaveGroundFood(node)
	local getactionfn = node.getactionfn
	node.getactionfn = function(inst, ...)
		local act = getactionfn(inst, ...)
		if act ~= nil and act.action == ACTIONS.EAT and IsCalm(inst) then
			local item = act.target.components.inventoryitem
			if item == nil or item:GetGrandOwner() ~= inst then
				return nil
			end
		end
		return act
	end
end

-- Só os nós de primeiro nível: os de dentro (carregar item, fugir de perigo) têm motivo próprio.
local function Install(brain)
	if brain.bt == nil then
		return
	end
	for _, node in ipairs(brain.bt.root.children) do
		if node.name == "DoAction" and not SETTINGS.ground_food then
			LeaveGroundFood(node)
		elseif not SETTINGS.calm then
			-- fica como no jogo
		elseif node.name == "Wander" then
			CalmWander(node)
		elseif node.name == "Follow" then
			CalmFollow(node)
		elseif node.children ~= nil and node.children[1] ~= nil and node.children[1].name == "LowHealth" then
			CalmFlee(node)
		end
	end
end

-- Coelho parado sorteia um gesto com som a cada volta da animação.
local function PatchStategraph(sg)
	local state = sg.states.funnyidle
	if state == nil or not SETTINGS.calm then
		return
	end
	local _onenter = state.onenter
	state.onenter = function(inst, ...)
		if IsCalm(inst) then
			local t = GetTime()
			if inst._wunny_nextgesture ~= nil and t < inst._wunny_nextgesture then
				inst.sg:GoToState("idle")
				return
			end
			inst._wunny_nextgesture = t + CALM.gesture * (.75 + math.random() * .5)
		end
		return _onenter(inst, ...)
	end
end

return {
	CALM = CALM,
	BRAINS = BRAINS,
	SETTINGS = SETTINGS,
	Install = Install,
	PatchStategraph = PatchStategraph,
}
