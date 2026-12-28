--[[
	COELHOS CALMOS: parados, eles ficam parados.

	Seguindo alguém, o cérebro do jogo passeia sem centro, com passos de 12 unidades e
	pausas de 1 a 4 s. Passou de 9 do líder, ele corre de volta até 5, e tudo recomeça: é o
	vai e vem. O mesmo acontece com quem tem posto, porque o passo é maior que a área dele.

	Aqui os nós Wander e Follow de cada cérebro recebem outros números, sem mexer nos
	cérebros. Trabalho, briga, ordens e seguir de longe continuam iguais. Para desligar:
	opção "calm_bunnies" do mod.
]]

local BunnyAlly = require("wunny_bunnyally")

local CALM = {
	wait = { minwaittime = 10, randwaittime = 15 }, -- segundos parado entre dois passeios
	step = 5, -- tamanho máximo do passeio em volta de casa
	follow_step = 2.5, -- idem, seguindo alguém
	backoff = 1.2, -- só abre espaço se o líder estiver colado nele (no jogo, 2)
}

local BRAINS = {
	"bunnymanbrain", "newbunnymanbrain", "daybunnymanbrain", "everythingbunnymanbrain", "shadowbunnymanbrain",
	"ultrabunnymanbrain", "wunny_guardbunnymanbrain", "wunny_gardenerbrain", "wunnybunnyfollowerbrain",
}

local function IsCalm(inst)
	-- O coelhinho só usa o cérebro de seguidor depois de recrutado pela Wunny.
	return inst.prefab == "rabbit" or BunnyAlly.BelongsToWunny(inst)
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
	local min_dist = node.min_dist
	if min_dist ~= nil then -- número fixo; se for função, o cérebro já decide sozinho
		node.min_dist_fn = function(inst)
			return IsCalm(inst) and math.min(CALM.backoff, min_dist) or min_dist
		end
	end
end

-- Só os nós de primeiro nível: os de dentro (carregar item, fugir de perigo) têm motivo próprio.
local function Install(brain)
	for _, node in ipairs(brain.bt ~= nil and brain.bt.root.children or {}) do
		if node.name == "Wander" then
			CalmWander(node)
		elseif node.name == "Follow" then
			CalmFollow(node)
		end
	end
end

return {
	CALM = CALM,
	BRAINS = BRAINS,
	Install = Install,
}
