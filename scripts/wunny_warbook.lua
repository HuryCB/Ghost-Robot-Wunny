--[[
	LIVRO DE GUERRA: cada leitura chama coelhos de papel que lutam pela Wunny por um minuto.

	- Ler de novo em seguida (BOOK.chain segundos) chama mais a cada vez (BOOK.reads), até o limite
	  (BOOK.cap), e renova o tempo e a vida dos que já estão lá. O preço é sanidade e uso do livro.
	- Com o Rei Coelho vivo o limite sobe (BOOK.king_cap), e eles recebem os bônus e os presentes
	  do rei como o resto do exército.
	- Chegam com o nível de treino do coelho mais treinado que a segue, e recebem a bênção do altar.
	- Com a Wunny insana batem mais forte (BOOK.frenzy): ler várias vezes seguidas leva a isso.
	- Obedecem ao painel de ordens só em atacar, seguir e esperar. Cavam junto com ela.
	- Não vestem nada, não largam nada, não são salvos, e somem quando ela morre ou sai.

	Números em TUNING.WUNNY_KIT.BOOK (wunny_bunnykit.lua). Para desligar: enabled = false lá.
	Prefabs: prefabs/wunny_warbook.lua.
]]

local BOOK = TUNING.WUNNY_KIT.BOOK
local PREFAB = "wunny_bookbunnyman"

local LINES = {
	"Era uma vez... uns coelhos muito bravos!",
	"E então vieram mais deles!",
	"E chegou a toca inteira!",
}

local function Say(player, text)
	if player.components.talker ~= nil then
		player.components.talker:Say(text)
	end
end

local function GetSummons(player)
	local summons = {}
	for bunny in pairs(player.components.leader.followers) do
		if bunny.prefab == PREFAB and bunny:IsValid() and not bunny._wunny_leaving and not bunny.components.health:IsDead() then
			table.insert(summons, bunny)
		end
	end
	return summons
end

local function GetCap()
	return BOOK.cap + (TheWorld:HasTag("hasbunnyking") and BOOK.king_cap or 0)
end

-- Em que leitura da sequência ela está agora (1 = começo).
local function NextStep(player)
	local chain = player._wunny_bookchain
	return chain ~= nil and GetTime() <= chain.expires and math.min(chain.step + 1, #BOOK.reads) or 1
end

local function GetBestLevel(player)
	local Training = require("wunny_training")
	local best = 0
	for _, bunny in ipairs(require("wunny_orders").GetArmy(player)) do
		if bunny.prefab ~= PREFAB then
			best = math.max(best, Training.GetLevel(bunny))
		end
	end
	return best
end

local function SpawnOne(player, angle, level, target)
	local pos = player:GetPosition()
	local offset = FindWalkableOffset(pos, angle, BOOK.radius, 12, true, false)
	local bunny = SpawnPrefab(PREFAB)
	bunny.Transform:SetPosition((offset ~= nil and pos + offset or pos):Get())
	bunny.Transform:SetRotation(math.random() * 360)
	if level > 0 then
		require("wunny_training").SetLevel(bunny, level)
	end
	bunny:Arrive(player, target)
end

-- Leitura do livro: devolve true se valeu (só então gasta uso e sanidade).
local function Read(book, player)
	if player.prefab ~= "wunny" or player.components.leader == nil then
		Say(player, "É tudo em língua de coelho.")
		return false
	end

	local step = NextStep(player)
	player._wunny_bookchain = { step = step, expires = GetTime() + BOOK.chain }

	local summons = GetSummons(player)
	for _, bunny in ipairs(summons) do
		bunny:Renew()
	end

	local count = math.min(BOOK.reads[step], GetCap() - #summons)
	local target = require("wunny_orders").FindEnemy(player)
	local level, start = GetBestLevel(player), math.random() * TWOPI
	for i = 1, count do
		SpawnOne(player, start + i * TWOPI / count, level, target)
	end

	if player._wunny_bookend ~= nil then
		player._wunny_bookend:Cancel()
	end
	player._wunny_bookend = player:DoTaskInTime(BOOK.time - BOOK.warn, function()
		player._wunny_bookend = nil
		if #GetSummons(player) > 0 and not player:HasTag("playerghost") then
			Say(player, "A história está acabando...")
		end
	end)

	Say(player, count > 0 and LINES[math.min(step, #LINES)] or "Ninguém mais cabe nesta história, mas eles estão novos em folha!")
	return true
end

return {
	PREFAB = PREFAB,
	Read = Read,
	GetSummons = GetSummons,
	GetCap = GetCap,
}
