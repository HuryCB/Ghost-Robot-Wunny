--[[
	ORDENS PARA OS COELHOS: a Wunny manda, todos os seguidores do exército obedecem.

	O painel (widgets/wunny_orderspanel.lua) só envia qual botão foi apertado; tudo é decidido
	aqui, no servidor. Uma ordem é uma tabela dividida por todos os coelhos que a receberam, e
	cada um procura o próprio serviço (FindJob) até ninguém achar mais nada.

	Serviços se somam: order.jobs é a lista dos que estão acesos (order.type é o primeiro), e o mesmo
	botão de novo apaga só aquele. Cada coelho começa a lista num ponto diferente, então a tropa se
	divide; quem fica sem o seu ajuda no dos outros. "Atacar" não é ordem, é um estado que fica
	ligado por cima de qualquer uma (prefs.attack, wunny_attackmode.lua).

	A obediência é um nó no TOPO da árvore de comportamento de cada coelho (Install), então
	passa na frente de ajudar, comer e seguir. O nó sai do caminho quando há perigo ou briga
	(Yields) e volta depois. "Seguir" é a exceção: interrompe até a briga.

	O que eles recolhem vai no inventário do coelho e é entregue à Wunny ou num baú perto dela.
	"Continuar andando" (Keeps) deixa a ordem de trabalho acesa: longe do lugar, todos largam e
	acompanham a Wunny; quando ela para, começam de novo ali. Acabou o serviço, esperam ao lado
	dela. "Parar e seguir" encerra tudo. O relógio é Tick, um por Wunny.

	Coelho sem ordem que ainda carrega algo (ordem interrompida, jogo recarregado) entrega.
]]

local ARMY = table.invert({
	"newbunnyman", "daybunnyman", "dwarfbunnyman", "everythingbunnyman", "shadowbunnyman",
	"ultrabunnyman", "containerbunnyman",
	"wunny_bookbunnyman", -- do livro de guerra: só luta, segue e espera (_wunny_fightonly)
	"bunnyman", -- das casas de coelho comuns
})

local Pack = require("wunny_packbunny") -- o carregador só obedece a Pack.ORDERS
local Refuse = require("wunny_refuse") -- o que ela não quer receber
local Attack = require("wunny_attackmode") -- "Atacar" ligado

local RANGE = 25 -- em volta da Wunny: andar com ela leva o serviço junto
local STRAY = 35 -- até onde ela pode se afastar do que estava ao alcance
local GIVE_DIST = 3
local FULL_SLOTS = 6 -- com isto de pilhas, entrega antes de continuar
local STUCK_TIME = 12
local TICK = .5
local LEAVE_DIST = 14 -- "Continuar andando": a esta distância do lugar, eles largam e a acompanham
local SETTLE_TIME = 1.5 -- parada por este tempo, é ali o novo lugar
local PLANT_RADIUS, PLANT_SPACING = 14, 3

-- Além de atacar, o que os coelhos do livro obedecem.
local FIGHT_ORDERS = { follow = true, stay = true }

-- Mesma ordem dos botões do painel.
local COMMANDS = {
	"chop", "mine", "stump", "pick", "plant", "collect",
	"follow", "stay", "attack",
	"toggle_tree", "toggle_dest", "toggle_bring", "toggle_fight", "toggle_dig",
	"toggle_keep", "toggle_defend", -- só acrescentar no fim: o número vai pela rede
}

-- Quais tamanhos valem em cada opção de árvore: 1 só grandes, 2 médias e grandes, 3 qualquer.
local TREE_SIZES = { { tall = true }, { tall = true, normal = true } }

local PICK_PRODUCTS = table.invert({
	"cutgrass", "twigs", "berries", "berries_juicy", "cutreeds", "carrot", "lightbulb", "cutlichen",
	"red_cap", "green_cap", "blue_cap", "foliage", "rock_avocado_fruit",
})

local SEEDS = table.invert({ "pinecone", "acorn", "twiggy_nut", "marblebean", "palmcone_seed" })

local WORK_CANT_TAGS = {
	"INLIMBO", "NOCLICK", "fire", "smolder", "event_trigger", "waxedplant", "carnivalgame_part",
	"structure", "statue",
}

local SAY = {
	chop = { "Cortem só as grandes!", "Cortem as médias e as grandes!", "Podem cortar tudo!" },
	mine = "Quebrem as pedras!",
	stump = "Arranquem os tocos!",
	pick = "Vamos colher!",
	plant = "Plantem estas sementes!",
	collect = "Tragam tudo para cá!",
	follow = "Parem tudo e venham comigo!",
	stay = "Esperem aqui.",
}

local NOTHING = {
	chop = { "Não vejo árvore grande por aqui.", "Não vejo árvore média nem grande por aqui.", "Não vejo árvore por aqui." },
	mine = "Não vejo pedra por aqui.",
	stump = "Não vejo toco por aqui.",
	pick = "Não vejo nada para colher por aqui.",
	plant = "Preciso de sementes de árvore e de espaço livre.",
	collect = "Não vejo nada no chão para trazer.",
}

local DEFAULTS = { tree = 1, chest = false, bring = true, peaceful = false, dig = true, keep = false, defend = true, attack = false }

local send -- function(jogadora, texto), ligada ao RPC pelo modmain
local Drop

local function Say(player, text)
	player.components.talker:Say(text)
end

local function GetPrefs(player)
	if player._wunny_orderprefs == nil then
		player._wunny_orderprefs = shallowcopy(DEFAULTS)
	end
	return player._wunny_orderprefs
end

local function GetWunny(bunny)
	local leader = bunny.components.follower ~= nil and bunny.components.follower:GetLeader() or nil
	return leader ~= nil and leader:IsValid() and leader.prefab == "wunny" and leader or nil
end

local function GetArmy(player)
	local army = {}
	for bunny in pairs(player.components.leader.followers) do
		if ARMY[bunny.prefab] and bunny:IsValid() and not bunny:IsInLimbo() and not bunny.components.health:IsDead() then
			table.insert(army, bunny)
		end
	end
	return army
end

--------------------------------------------------------------------------------
-- Carga
--------------------------------------------------------------------------------
local function GetCargo(bunny)
	local cargo = {}
	for _, item in pairs(bunny.components.inventory.itemslots) do
		-- Comida que ninguém mandou buscar foi presente: é dele.
		if bunny._wunny_hauling or not bunny.components.eater:CanEat(item) then
			table.insert(cargo, item)
		end
	end
	return cargo
end

local function Reachable(ent)
	local x, _, z = ent.Transform:GetWorldPosition()
	return TheWorld.Map:IsPassableAtPoint(x, 0, z)
end

local function FindChest(leader, item)
	local x, y, z = leader.Transform:GetWorldPosition()
	local fallback
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, RANGE, { "chest", "structure" }, { "burnt", "fire", "INLIMBO" })) do
		local container = ent.components.container
		if container ~= nil and container.canbeopened and container:CanAcceptCount(item, 1) > 0 and Reachable(ent) then
			if container:Has(item.prefab, 1) then
				return ent
			end
			fallback = fallback or ent
		end
	end
	return fallback
end

local function HandOver(bunny, order, item, chest)
	local inventory = bunny.components.inventory
	local pos = bunny:GetPosition()
	inventory:RemoveItem(item, true)
	if chest ~= nil then
		-- O que não couber volta para o coelho, que tenta outro baú ou a Wunny.
		if not chest.components.container:GiveItem(item, nil, pos, false) and item:IsValid() and not item.components.inventoryitem:IsHeld() then
			inventory:GiveItem(item)
		end
	else
		local hers = order.leader.components.inventory
		Refuse.Automatic(order.leader, hers.GiveItem, hers, item, nil, pos)
		if item:IsValid() and not item.components.inventoryitem:IsHeld() then
			order.ignore[item] = true -- mochila cheia, ficou no chão: não buscar de novo
		end
	end
end

local function DeliverJob(bunny, order)
	local cargo = GetCargo(bunny)
	if #cargo == 0 then
		bunny._wunny_hauling = nil
		return nil
	end
	local chest = GetPrefs(order.leader).chest and FindChest(order.leader, cargo[1]) or nil
	return {
		target = chest or order.leader,
		dist = chest == nil and GIVE_DIST or nil,
		anim = "pig_pickup",
		fn = function()
			for _, item in ipairs(GetCargo(bunny)) do
				if chest == nil or chest.components.container:CanAcceptCount(item, 1) > 0 then
					HandOver(bunny, order, item, chest)
				end
			end
		end,
	}
end

local function CollectJob(bunny, order, recent)
	local leader = order.leader
	local function filter(_, item)
		return not order.ignore[item]
			and not Refuse.IsRefused(leader, item.prefab)
			and item.components.health == nil
			and (not recent or item:GetTimeAlive() <= GetTime() - order.started)
			and leader:IsNear(item, STRAY)
			and Reachable(item)
	end
	local inventory = bunny.components.inventory
	local item = FindPickupableItem(leader, 12, false, bunny:GetPosition(), order.claims, nil, false, bunny, filter, inventory)
		or FindPickupableItem(leader, RANGE, false, nil, order.claims, nil, false, bunny, filter, inventory)
	if item == nil then
		return nil
	end
	order.claims[item] = { worker = bunny }
	return {
		target = item,
		anim = "pig_pickup",
		valid = function() return not item.components.inventoryitem:IsHeld() end,
		fn = function()
			if bunny.prefab == Pack.PREFAB and Pack.Stow(bunny, item) then
				return -- o carregador guarda no próprio baú
			end
			bunny._wunny_hauling = true
			inventory:GiveItem(item, nil, item:GetPosition())
		end,
	}
end

--------------------------------------------------------------------------------
-- Serviços. Cada um devolve o próximo trabalho deste coelho, ou nil.
--   { target ou pos, dist, anim, fn, valid }
--------------------------------------------------------------------------------

-- O mais perto do coelho, espalhando a tropa: cada colega já no alvo conta como distância.
local function PickTarget(bunny, order, musttags, accept)
	local x, y, z = order.leader.Transform:GetWorldPosition()
	local best, bestscore
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, RANGE, musttags, WORK_CANT_TAGS)) do
		if not order.ignore[ent] and ent.entity:IsVisible() and accept(ent) and Reachable(ent) then
			local score = math.sqrt(bunny:GetDistanceSqToInst(ent)) + 4 * (order.workers[ent] or 0)
			if bestscore == nil or score < bestscore then
				best, bestscore = ent, score
			end
		end
	end
	return best
end

local function WorkJob(bunny, order, action, musttags, accept)
	local target = PickTarget(bunny, order, musttags, function(ent)
		return ent.components.workable ~= nil and ent.components.workable:CanBeWorked()
			and ent.components.workable:GetWorkAction() == action and accept(ent)
	end)
	if target == nil then
		return nil
	end
	local misses = 0
	return {
		target = target,
		anim = "atk",
		again = true,
		valid = function()
			local workable = target.components.workable
			return workable ~= nil and workable:CanBeWorked() and workable:GetWorkAction() == action
		end,
		fn = function()
			local before = target.components.workable.workleft
			target.components.workable:WorkedBy(bunny, 1)
			-- Duro demais para eles: desistir em vez de bater para sempre.
			if target:IsValid() and target.components.workable ~= nil and target.components.workable.workleft >= before then
				misses = misses + 1
				if misses >= 3 then
					order.ignore[target] = true
				end
			end
		end,
	}
end

local function IsWantedTree(ent, option)
	if ent.monster then
		return false -- bétula zangada
	end
	local sizes = TREE_SIZES[option]
	if sizes == nil then
		return true
	end
	local growable = ent.components.growable
	local stage = growable ~= nil and growable.stages ~= nil and growable.stages[growable.stage] or nil
	return stage ~= nil and sizes[stage.name] == true and not ent:HasTag("burnt")
end

local function TakeSeedsJob(bunny, order)
	local leader = order.leader
	local function isseed(item) return SEEDS[item.prefab] ~= nil end
	if leader.components.inventory:FindItem(isseed) == nil then
		return nil
	end
	return {
		target = leader,
		dist = GIVE_DIST,
		anim = "pig_pickup",
		fn = function()
			for _ = 1, 4 do
				local stack = leader.components.inventory:FindItem(isseed)
				local seed = stack ~= nil and leader.components.inventory:RemoveItem(stack) or nil
				if seed == nil then
					return
				end
				bunny._wunny_hauling = true
				bunny.components.inventory:GiveItem(seed)
			end
		end,
	}
end

-- Para o jogo, criatura em cima do lugar impede o plantio (só jogador não conta), e aqui quem
-- planta é a criatura. A tropa deixa de contar só enquanto a pergunta é feita.
local function IgnoringArmy(order, fn, ...)
	local tagged = {}
	for bunny in pairs(order.members) do
		if bunny:IsValid() and not bunny:HasTag("NOBLOCK") then
			bunny:AddTag("NOBLOCK")
			table.insert(tagged, bunny)
		end
	end
	local result = fn(...)
	for _, bunny in ipairs(tagged) do
		bunny:RemoveTag("NOBLOCK")
	end
	return result
end

local function FindPlantSpot(bunny, order, seed)
	local best, bestdist
	local cells = math.floor(PLANT_RADIUS / PLANT_SPACING)
	for i = -cells, cells do
		for j = -cells, cells do
			local pt = order.anchor + Vector3(i * PLANT_SPACING, 0, j * PLANT_SPACING)
			local key = i .. "," .. j
			local owner = order.spots[key]
			if (owner == nil or owner == bunny or not owner:IsValid()) and distsq(pt, order.anchor) <= PLANT_RADIUS * PLANT_RADIUS then
				local d = bunny:GetDistanceSqToPoint(pt)
				if (bestdist == nil or d < bestdist) and seed.components.deployable:CanDeploy(pt, nil, bunny)
					and #TheSim:FindEntities(pt.x, 0, pt.z, 2.5, nil, { "INLIMBO", "FX", "NOCLICK" }, { "tree", "structure", "wall", "plant" }) == 0 then
					best, bestdist = { pt = pt, key = key }, d
				end
			end
		end
	end
	return best
end

local FIND = {
	chop = function(bunny, order)
		local option = GetPrefs(order.leader).tree
		return WorkJob(bunny, order, ACTIONS.CHOP, { "CHOP_workable" }, function(ent) return IsWantedTree(ent, option) end)
	end,

	mine = function(bunny, order)
		return WorkJob(bunny, order, ACTIONS.MINE, { "MINE_workable" }, function() return true end)
	end,

	stump = function(bunny, order)
		return WorkJob(bunny, order, ACTIONS.DIG, { "DIG_workable", "stump" }, function() return true end)
	end,

	pick = function(bunny, order)
		local target = PickTarget(bunny, order, { "pickable" }, function(ent)
			local pickable = ent.components.pickable
			return pickable ~= nil and pickable:CanBePicked() and pickable.caninteractwith
				and (PICK_PRODUCTS[pickable.product] ~= nil or ent:HasTag("farm_plant"))
				and (order.workers[ent] or 0) == 0
		end)
		return target ~= nil and {
			target = target,
			anim = "pig_pickup",
			valid = function() return target.components.pickable ~= nil and target.components.pickable:CanBePicked() end,
			fn = function()
				bunny._wunny_hauling = true
				local picked, loot = target.components.pickable:Pick(bunny)
				if picked then
					require("wunny_blessing").OnHarvest(bunny, loot)
				else
					order.ignore[target] = true
				end
			end,
		} or nil
	end,

	plant = function(bunny, order)
		local seed = bunny.components.inventory:FindItem(function(item) return SEEDS[item.prefab] ~= nil end)
		if seed == nil then
			return TakeSeedsJob(bunny, order)
		end
		local spot = IgnoringArmy(order, FindPlantSpot, bunny, order, seed)
		if spot == nil then
			order.full = true
			return nil
		end
		order.spots[spot.key] = bunny
		return {
			pos = spot.pt,
			anim = "pig_pickup",
			valid = function() return seed:IsValid() and seed.components.inventoryitem:GetGrandOwner() == bunny end,
			fn = function()
				local one = bunny.components.inventory:RemoveItem(seed)
				if one ~= nil and not IgnoringArmy(order, one.components.deployable.Deploy, one.components.deployable, spot.pt, bunny) then
					bunny.components.inventory:GiveItem(one)
				end
				order.spots[spot.key] = nil
			end,
		}
	end,

	collect = function(bunny, order) return CollectJob(bunny, order, false) end,
	deliver = function() return nil end,
}

-- Quem pode receber esta ordem; se não puder, a desculpa.
local function CanObey(bunny, name)
	if bunny.prefab == Pack.PREFAB and not Pack.ORDERS[name] then
		return false, "O carregador só carrega."
	elseif bunny._wunny_fightonly and not FIGHT_ORDERS[name] then
		return false, "Os coelhos do livro só lutam."
	end
	return true
end

local function CanObeyAny(bunny, order)
	for _, name in ipairs(order.jobs) do
		if CanObey(bunny, name) then
			return true
		end
	end
	return false
end

-- Deixam o que cair para recolher no fim? Quem planta não recolhe a própria semente.
local function Brings(order)
	for _, name in ipairs(order.jobs) do
		if name ~= "plant" and name ~= "deliver" and name ~= "collect" then
			return GetPrefs(order.leader).bring
		end
	end
	return false
end

local function FindJob(bunny, order)
	local onlyplant = order.type == "plant" and #order.jobs == 1
	if not onlyplant and bunny.components.inventory:NumItems() >= FULL_SLOTS then
		local job = DeliverJob(bunny, order)
		if job ~= nil then
			return job
		end
	end
	-- Ponto de partida fixo por coelho: é o que divide a tropa entre os serviços.
	if order.turns[bunny] == nil then
		order.turns[bunny] = order.nextturn
		order.nextturn = order.nextturn + 1
	end
	local able = false
	for i = 0, #order.jobs - 1 do
		local name = order.jobs[(order.turns[bunny] + i) % #order.jobs + 1]
		if CanObey(bunny, name) then
			able = true
			local job = not (name == "plant" and order.full) and FIND[name](bunny, order) or nil
			if job ~= nil then
				job.name = name
				return job
			end
		end
	end
	return able and Brings(order) and CollectJob(bunny, order, true) or DeliverJob(bunny, order)
end

--------------------------------------------------------------------------------
-- Começar e terminar
--------------------------------------------------------------------------------
local function ReleaseJob(bunny, order)
	local job = bunny._wunny_job
	if job ~= nil then
		bunny._wunny_job = nil
		if job.target ~= nil and order ~= nil then
			local n = order.workers[job.target]
			order.workers[job.target] = n ~= nil and n > 1 and n - 1 or nil
			order.claims[job.target] = nil
		end
	end
end

local FOLLOWING, WAITING = "acompanhando você", "esperando serviço"
local STATUS = {
	chop = "cortando", mine = "minerando", stump = "tirando tocos", pick = "colhendo",
	plant = "plantando", collect = "recolhendo", follow = "voltando", stay = "esperando",
}

-- "cortando e minerando"; com mais de dois, "cortando e mais 2".
local function DescribeJobs(order)
	local jobs = order.jobs
	local first = STATUS[jobs[1]]
	return #jobs == 2 and first .. " e " .. STATUS[jobs[2]] or #jobs > 2 and first .. " e mais " .. (#jobs - 1) or first
end

local function SendState(player)
	if send == nil then
		return
	end
	local prefs, status, current = GetPrefs(player), nil, nil
	local army = GetArmy(player)
	for _, bunny in ipairs(army) do
		local order = bunny._wunny_order
		if order ~= nil and status == nil then
			status = order.away and FOLLOWING or order.waiting and WAITING or DescribeJobs(order)
			current = order.jobs
		end
	end
	send(player, json.encode({
		count = #army, status = status or (prefs.attack and #army > 0 and "prontos para atacar") or nil, orders = current or {},
		attack = prefs.attack,
		tree = prefs.tree, chest = prefs.chest, bring = prefs.bring, peaceful = prefs.peaceful, dig = prefs.dig,
		keep = prefs.keep, defend = prefs.defend and not prefs.peaceful,
	}))
end

Drop = function(bunny)
	local order = bunny._wunny_order
	if order == nil then
		return
	end
	ReleaseJob(bunny, order)
	bunny._wunny_order = nil
	order.members[bunny] = nil
	if order.type == "stay" and bunny:IsValid() and bunny.components.follower ~= nil then
		bunny.components.follower:EnableLeashing()
	end
	if next(order.members) == nil and order.leader:IsValid() and not order.replaced then
		if order.type ~= "follow" and order.type ~= "stay" and not order.leader:HasTag("playerghost") then
			Say(order.leader, "Eles terminaram.")
		end
		SendState(order.leader)
	end
end

local function NewOrder(leader, type)
	return {
		type = type, jobs = { type }, leader = leader, started = GetTime(), anchor = leader:GetPosition(),
		members = {}, -- quem ainda não terminou
		workers = {}, -- alvo -> quantos estão nele
		claims = {}, -- item do chão -> { worker }, no formato de FindPickupableItem
		ignore = {}, -- alvos impossíveis e itens que não couberam
		spots = {}, -- lugar de plantio -> coelho
		idle = {},
		turns = {}, nextturn = 0, -- por qual serviço cada coelho começa
	}
end

local function WakeUp(bunny)
	if bunny.components.sleeper ~= nil and bunny.components.sleeper:IsAsleep() then
		bunny.components.sleeper:WakeUp()
	end
end

local function Give(player, army, type)
	local order = NewOrder(player, type)
	for i, bunny in ipairs(army) do
		if bunny._wunny_order ~= nil then
			bunny._wunny_order.replaced = true
			Drop(bunny)
		end
		bunny._wunny_order = order
		order.members[bunny] = true
		require("wunny_training").Interrupt(bunny, type == "follow")
		if type == "stay" then
			-- Em volta dela, sem se empilhar; e sem o teleporte que traz seguidor distante.
			local angle, radius = i * 2.4, 1.5 + .7 * math.sqrt(i)
			bunny._wunny_post = order.anchor + Vector3(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			bunny.components.follower:DisableLeashing()
		elseif type == "follow" then
			bunny.components.combat:DropTarget()
		end
		WakeUp(bunny)
		if bunny.brain ~= nil then
			bunny.brain:ForceUpdate()
		end
	end
	return order
end

-- Ordem de trabalho que continua acesa quando a Wunny anda ou o serviço acaba.
local function Keeps(order)
	return FIND[order.type] ~= nil and order.type ~= "deliver" and GetPrefs(order.leader).keep
end

-- Encerra sem o aviso de que terminaram.
local function Cancel(player, order)
	order.replaced = true
	for _, bunny in ipairs(GetArmy(player)) do
		if bunny._wunny_order == order then
			Drop(bunny)
		end
	end
end

-- Lugar novo: o que era impossível ou estava longe no outro não vale mais.
local function Settle(order)
	order.away, order.waiting, order.told, order.full = nil, nil, nil, nil
	order.anchor = order.leader:GetPosition()
	order.workers, order.claims, order.ignore, order.spots, order.idle = {}, {}, {}, {}, {}
end

local function UpdateKeep(player, army)
	local pos, now = player:GetPosition(), GetTime()
	if player._wunny_lastpos == nil or distsq(pos, player._wunny_lastpos) > .04 then
		player._wunny_lastpos, player._wunny_movedat = pos, now
	end

	local order
	for _, bunny in ipairs(army) do
		if bunny._wunny_order ~= nil then
			order = bunny._wunny_order
			break
		end
	end
	if order == nil or order.leader ~= player then
		return
	elseif not Keeps(order) then
		if order.away then -- desligaram a opção no meio do caminho: o que der para fazer aqui, e fim
			Settle(order)
		end
		return
	end

	if order.away then
		if now - player._wunny_movedat >= SETTLE_TIME and not require("wunny_burrowdash").IsUnder(player) then
			Settle(order)
			SendState(player)
		end
	elseif distsq(pos, order.anchor) > LEAVE_DIST * LEAVE_DIST then
		order.away = true
		SendState(player)
	end

	-- Quem ela recrutou no caminho entra no serviço.
	for _, bunny in ipairs(army) do
		if bunny._wunny_order == nil and CanObeyAny(bunny, order) then
			bunny._wunny_order = order
			order.members[bunny] = true
		end
	end
end

local function Tick(player)
	if player:HasTag("playerghost") or player.components.leader == nil or next(player.components.leader.followers) == nil then
		return
	end
	local army = GetArmy(player)
	UpdateKeep(player, army)
	local prefs = GetPrefs(player)
	if (prefs.defend or prefs.attack) and not prefs.peaceful then
		for i = #army, 1, -1 do
			if army[i].prefab == Pack.PREFAB then
				table.remove(army, i)
			end
		end
		(prefs.attack and Attack or require("wunny_defend")).Update(player, army, WakeUp)
	end
end

local function InstallLeader(player)
	Attack.InstallLeader(player)
	player:DoPeriodicTask(TICK, function()
		require("wunny_orders").Tick(player)
	end)
end

-- Ordem em vigor. Trocou de dono, a Wunny morreu ou saiu: acabou.
local function GetOrder(bunny)
	local leader = GetWunny(bunny)
	local order = bunny._wunny_order
	if order ~= nil and (order.leader ~= leader or leader:HasTag("playerghost")) then
		Drop(bunny)
		order = nil
	end
	return order, leader
end

--------------------------------------------------------------------------------
-- Nó da árvore de comportamento
--------------------------------------------------------------------------------
local function Yields(bunny, order)
	local health = bunny.components.health
	if health:IsDead() or health.takingfiredamage or bunny.vampire
		or (bunny.components.hauntable ~= nil and bunny.components.hauntable.panic) then
		return true
	end
	return order.type ~= "follow"
		and (require("wunny_clinic").GetClinic(bunny) ~= nil -- ferido: trata-se e depois volta ao serviço
			or bunny.components.combat:HasTarget() or health:GetPercent() < TUNING.BUNNYMAN_PANIC_THRESH)
end

local ObeyNode = Class(BehaviourNode, function(self, inst)
	BehaviourNode._ctor(self, "WunnyOrders")
	self.inst = inst
end)

function ObeyNode:Fail()
	if self.moving then
		self.moving = nil
		self.inst.components.locomotor:Stop()
	end
	self.status = FAILED
end

function ObeyNode:Go(target, pos)
	self.moving = true
	if target ~= nil then
		self.inst.components.locomotor:GoToEntity(target, nil, true)
	else
		self.inst.components.locomotor:GoToPoint(pos, nil, true)
	end
end

function ObeyNode:Halt()
	if self.moving then
		self.moving = nil
		self.inst.components.locomotor:Stop()
	end
end

function ObeyNode:Visit()
	local inst = self.inst
	local order, leader = GetOrder(inst)

	if order == nil then
		-- Sobrou carga de uma ordem interrompida: entregar.
		if leader == nil or leader:HasTag("playerghost") or #GetCargo(inst) == 0 then
			self.leftover = nil
			return self:Fail()
		end
		if self.leftover == nil or self.leftover.leader ~= leader then
			self.leftover = NewOrder(leader, "deliver")
		end
		order = self.leftover
	end

	if Yields(inst, order) then
		ReleaseJob(inst, order)
		return self:Fail()
	end

	self.status = RUNNING
	self:Sleep(.1)

	-- Acordado no mesmo instante em que adormecia: a animação de dormir não recebe o aviso e
	-- ele ficaria parado para sempre, segurando a ordem dos outros.
	if inst.sg.currentstate.name == "sleeping" and inst.components.sleeper ~= nil and not inst.components.sleeper:IsAsleep() then
		inst.sg:GoToState("wake")
	end
	local busy = inst.sg:HasStateTag("busy")

	if order.type == "follow" then
		if inst:IsNear(leader, 4) and GetTime() - order.started > 2 then
			Drop(inst)
			return self:Fail()
		elseif GetTime() - order.started > 30 then
			Drop(inst)
			return self:Fail()
		elseif not busy then
			if inst:IsNear(leader, 3) then self:Halt() else self:Go(leader) end
		end
		return
	elseif order.type == "stay" then
		if not busy then
			local d = inst:GetDistanceSqToPoint(inst._wunny_post)
			if d > (self.moving and .5 or 4) then self:Go(nil, inst._wunny_post) else self:Halt() end
		end
		return
	elseif busy then
		return
	elseif order.away and Keeps(order) then
		ReleaseJob(inst, order)
		if inst:IsNear(leader, self.moving and 4 or 7) then
			return self:Fail()
		end
		return self:Go(leader)
	end

	local job = inst._wunny_job
	if job ~= nil and (job.order ~= order or (job.target ~= nil and not job.target:IsValid())
		or (job.target ~= nil and job.target ~= leader and (job.target:IsInLimbo() or not leader:IsNear(job.target, STRAY)))
		or (job.target ~= nil and order.ignore[job.target])
		or (job.valid ~= nil and not job.valid())) then
		ReleaseJob(inst, order)
		job = nil
	end

	if job == nil then
		if order.idle[inst] ~= nil and GetTime() < order.idle[inst] then
			return self:Fail()
		end
		job = FindJob(inst, order)
		if job == nil then
			-- Nada para este agora. Enquanto outros trabalham, pode aparecer mais; senão, acabou.
			local keeps = Keeps(order)
			order.idle[inst] = GetTime() + (keeps and 2 or 1)
			local someone = false
			for bunny in pairs(order.members) do
				if not bunny:IsValid() or bunny._wunny_order ~= order or bunny.components.health:IsDead() then
					order.members[bunny] = nil
				elseif bunny:IsAsleep() then -- longe de todos os jogadores
					order.members[bunny] = keeps or nil
				elseif bunny ~= inst and order.idle[bunny] == nil
					and not (bunny.components.sleeper ~= nil and bunny.components.sleeper:IsAsleep()) then
					someone = true
				end
			end
			if not someone and keeps then
				if not order.waiting then
					order.waiting = true
					SendState(leader)
				end
				if not order.told then
					order.told = true
					Say(leader, "Por aqui acabou. Vamos andando!")
				end
			elseif not someone then
				for bunny in pairs(shallowcopy(order.members)) do
					Drop(bunny)
				end
			end
			return self:Fail()
		end
		order.idle[inst] = nil
		order.waiting = nil
		job.order = order
		job.deadline = GetTime() + STUCK_TIME
		inst._wunny_job = job
		if job.target ~= nil then
			order.workers[job.target] = (order.workers[job.target] or 0) + 1
		end
	end

	-- Com folga sobre a distância em que o locomotor se dá por chegado (os raios somados), senão
	-- os coelhos maiores parariam antes e ficariam tentando.
	local dist = inst:GetPhysicsRadius(0) + (job.target ~= nil and job.target:GetPhysicsRadius(0) or 0) + 1
	dist = math.max(dist, job.dist or 0)
	local pos = job.pos or job.target:GetPosition()
	if inst:GetDistanceSqToPoint(pos) <= dist * dist then
		self:Halt()
		inst:FacePoint(pos)
		job.deadline = GetTime() + STUCK_TIME
		inst.sg:GoToState("wunny_order", {
			anim = job.anim,
			fn = function()
				if inst._wunny_job == job and (job.target == nil or job.target:IsValid()) and (job.valid == nil or job.valid()) then
					job.fn()
				end
				if not job.again then
					ReleaseJob(inst, order)
				end
			end,
		})
	elseif GetTime() > job.deadline then
		-- Não consegue chegar (parede, água). À Wunny ele sempre tenta de novo.
		if job.target ~= nil and job.target ~= leader then
			order.ignore[job.target] = true
		end
		ReleaseJob(inst, order)
	else
		self:Go(job.target, job.pos)
	end
end

--------------------------------------------------------------------------------
-- Instalação
--------------------------------------------------------------------------------

-- Estado usado por todas as ordens; entra nos stategraphs do exército pelo modmain.
local function MakeState()
	return State{
		name = "wunny_order",
		tags = { "busy", "wunny_order" },

		onenter = function(inst, data)
			inst.Physics:Stop()
			inst.AnimState:PlayAnimation(data.anim)
			inst.sg.statemem.fn = data.fn
			inst.sg:SetTimeout((data.anim == "atk" and 13 or 10) * FRAMES)
		end,

		ontimeout = function(inst)
			inst.sg.statemem.fn()
		end,

		events =
		{
			EventHandler("animover", function(inst)
				if inst.AnimState:AnimDone() then
					inst.sg:GoToState("idle")
				end
			end),
		},
	}
end

local function IsPeaceful(bunny)
	local leader = GetWunny(bunny)
	return leader ~= nil
		and ((GetPrefs(leader).peaceful and not bunny._wunny_fightonly) or (bunny._wunny_order ~= nil and bunny._wunny_order.type == "follow"))
end

local function Install(inst)
	local brainfn = inst.brainfn
	if brainfn == nil or inst.components.follower == nil or inst.components.inventory == nil then
		return
	end
	inst:SetBrain(function()
		local brain = brainfn()
		local _OnStart = brain.OnStart
		brain.OnStart = function(self, ...)
			_OnStart(self, ...)
			Attack.InstallBrain(self.inst, self.bt.root)
			local node = ObeyNode(self.inst)
			node.parent = self.bt.root
			table.insert(self.bt.root.children, 1, node)
		end
		return brain
	end)

	local combat = inst.components.combat
	local _SetTarget = combat.SetTarget
	combat.SetTarget = function(self, target, ...)
		if target ~= nil and IsPeaceful(inst) then
			return
		end
		return _SetTarget(self, target, ...)
	end

	-- Bunnyman cochila de dia. Com ordem dada, fica acordado até terminar.
	local sleeper = inst.components.sleeper
	if sleeper ~= nil then
		local _sleeptestfn, _waketestfn = sleeper.sleeptestfn, sleeper.waketestfn
		sleeper:SetSleepTest(function(...)
			return inst._wunny_order == nil and _sleeptestfn ~= nil and _sleeptestfn(...)
		end)
		sleeper:SetWakeTest(function(...)
			return inst._wunny_order ~= nil or _waketestfn == nil or _waketestfn(...)
		end)
	end

	inst:ListenForEvent("leaderchanged", GetOrder)
	inst:ListenForEvent("death", Drop)
	inst:ListenForEvent("onremove", Drop)
end

--------------------------------------------------------------------------------
-- Botões
--------------------------------------------------------------------------------
local ATTACK_CANT_TAGS = { "INLIMBO", "player", "companion", "wall", "structure", "NOCLICK", "notarget", "invisible" }

local function FindEnemy(player)
	local combat = player.components.combat
	local function good(ent)
		return ent ~= nil and ent:IsValid() and ent.components.health ~= nil and not ent.components.health:IsDead()
			and ent.components.combat ~= nil and combat:CanTarget(ent) and not combat:IsAlly(ent)
	end
	local focus = Attack.GetFocus(player)
	if focus ~= nil then
		return focus
	elseif good(combat.target) and player:IsNear(combat.target, RANGE) then
		return combat.target
	end
	local x, y, z = player.Transform:GetWorldPosition()
	local fallback
	for _, ent in ipairs(TheSim:FindEntities(x, y, z, RANGE, { "_combat", "_health" }, ATTACK_CANT_TAGS)) do
		if good(ent) then
			if ent.components.combat.target == player then
				return ent
			elseif fallback == nil and (ent:HasTag("hostile") or ent:HasTag("monster")) then
				fallback = ent
			end
		end
	end
	return fallback
end

local function PickLine(line, player)
	return type(line) == "table" and line[GetPrefs(player).tree] or line
end

local TOGGLES = {
	toggle_tree = function(prefs) prefs.tree = prefs.tree % 3 + 1 end,
	toggle_dest = function(prefs) prefs.chest = not prefs.chest end,
	toggle_bring = function(prefs) prefs.bring = not prefs.bring end,
	toggle_dig = function(prefs) prefs.dig = not prefs.dig end,
	toggle_keep = function(prefs) prefs.keep = not prefs.keep end,
	toggle_defend = function(prefs)
		-- Com "Lutar: não" o painel mostra que ninguém defende: ligar aqui religa a luta.
		prefs.defend = prefs.peaceful or not prefs.defend
		prefs.peaceful = prefs.peaceful and not prefs.defend
	end,
	toggle_fight = function(prefs, player)
		prefs.peaceful = not prefs.peaceful
		if prefs.peaceful then
			prefs.attack = false
			for _, bunny in ipairs(GetArmy(player)) do
				bunny.components.combat:DropTarget()
			end
		end
	end,
}

-- "Atacar" aceso: vale até apertar de novo, "Parar e seguir" ou "Lutar: não".
local function StartAttack(player, army)
	local prefs, enemy = GetPrefs(player), FindEnemy(player)
	prefs.attack, prefs.peaceful = true, false
	if enemy ~= nil then
		Attack.SetFocus(player, enemy, true)
	end
	for _, bunny in ipairs(army) do
		if bunny.prefab ~= Pack.PREFAB then
			if bunny._wunny_order ~= nil and bunny._wunny_order.type == "follow" then
				Drop(bunny)
			end
			if enemy ~= nil then
				WakeUp(bunny)
				if bunny._wunny_burrowed then -- está na toca com ela: sobe e ataca
					require("wunny_burrowarmy").SurfaceToAttack(bunny, enemy)
				else
					bunny.components.combat:SetTarget(enemy)
				end
			end
		end
	end
	Say(player, enemy ~= nil and "Peguem!" or "Fiquem de olho e ataquem o que aparecer!")
end

-- A ordem de serviço em vigor, se houver.
local function GetWork(player, army)
	for _, bunny in ipairs(army) do
		local order = bunny._wunny_order
		if order ~= nil and order.leader == player and FIND[order.type] ~= nil then
			return order
		end
	end
end

local function RemoveWork(player, order, name)
	if #order.jobs == 1 then
		Cancel(player, order)
		Say(player, "Podem parar.")
		return
	end
	table.removearrayvalue(order.jobs, name)
	order.type = order.jobs[1]
	for bunny in pairs(shallowcopy(order.members)) do
		if bunny._wunny_job ~= nil and bunny._wunny_job.name == name then
			ReleaseJob(bunny, order)
		end
		if not CanObeyAny(bunny, order) then
			Drop(bunny)
		end
	end
	Say(player, "Chega disso, continuem o resto.")
end

-- Soma um serviço ao que a tropa já faz.
local function AddWork(order, army, name)
	table.insert(order.jobs, name)
	order.idle, order.turns, order.nextturn = {}, {}, 0 -- divide a tropa de novo
	order.waiting, order.told, order.full = nil, nil, nil
	for _, bunny in ipairs(army) do
		if bunny._wunny_order ~= order then
			Drop(bunny)
			bunny._wunny_order = order
			require("wunny_training").Interrupt(bunny, false)
		end
		order.members[bunny] = true
		if not order.away and bunny._wunny_job ~= nil then
			ReleaseJob(bunny, order)
		end
		WakeUp(bunny)
	end
end

local function Command(player, index)
	local name = COMMANDS[index]
	if name == nil or player.prefab ~= "wunny" or player:HasTag("playerghost") then
		return
	end

	if TOGGLES[name] ~= nil then
		TOGGLES[name](GetPrefs(player), player)
		SendState(player)
		return
	end

	local army = GetArmy(player)
	if name == "attack" and GetPrefs(player).attack then
		GetPrefs(player).attack = false
		Say(player, "Chega de procurar briga.")
		SendState(player)
		return
	end
	if (name == "follow" or #army == 0) and require("wunny_homecoming").Recall(player) > 0 then
		army = GetArmy(player) -- vieram os que tinham se perdido
	end
	if #army == 0 then
		Say(player, "Nenhum coelho está me seguindo.")
	elseif name == "attack" then
		StartAttack(player, army)
	else
		local work = FIND[name] ~= nil and GetWork(player, army) or nil
		if work ~= nil and table.contains(work.jobs, name) then
			RemoveWork(player, work, name)
			SendState(player)
			return
		elseif name == "follow" then
			GetPrefs(player).attack = false
		end
		local excuse
		for i = #army, 1, -1 do
			local able, why = CanObey(army[i], name)
			if not able then
				excuse = why
				table.remove(army, i)
			end
		end
		if #army == 0 then
			Say(player, excuse)
			return
		end
		if FIND[name] ~= nil then
			-- Ensaio com um coelho: sem serviço, a ordem nem começa e o que eles faziam continua.
			local trial = NewOrder(player, name)
			local job = FIND[name](army[1], trial)
			if job == nil and name == "collect" then
				for _, bunny in ipairs(army) do
					job = job or DeliverJob(bunny, trial)
				end
			end
			if job == nil and not GetPrefs(player).keep then
				Say(player, PickLine(NOTHING[name], player))
				SendState(player)
				return
			end
		end
		if work ~= nil then
			AddWork(work, army, name)
		else
			Give(player, army, name)
		end
		Say(player, PickLine(SAY[name], player))
	end
	SendState(player)
end

-- Refaz o "Esperem aqui" de quem ficou para trás, cada um no seu posto: posts[coelho] = lugar.
local function Hold(player, posts)
	local army = {}
	for bunny in pairs(posts) do
		table.insert(army, bunny)
	end
	Give(player, army, "stay")
	for bunny, post in pairs(posts) do
		bunny._wunny_post = post
	end
	SendState(player)
end

local function OnSave(player, data)
	data.wunny_orderprefs = player._wunny_orderprefs
end

local function OnLoad(player, data)
	if data ~= nil and data.wunny_orderprefs ~= nil then
		local prefs = GetPrefs(player)
		for key in pairs(DEFAULTS) do
			if data.wunny_orderprefs[key] ~= nil then
				prefs[key] = data.wunny_orderprefs[key]
			end
		end
	end
end

return {
	ARMY = ARMY,
	GetWunny = GetWunny,
	GetArmy = GetArmy,
	GetPrefs = GetPrefs,
	HasCargo = function(bunny) return #GetCargo(bunny) > 0 end,
	WakeUp = WakeUp,
	COMMANDS = COMMANDS,
	Install = Install,
	InstallLeader = InstallLeader,
	Tick = Tick,
	IsPaused = function(bunny) -- com ordem acesa, mas livre: a caminho ou sem serviço
		local order = bunny._wunny_order
		return order ~= nil and (order.away or order.waiting) and Keeps(order) or false
	end,
	MakeState = MakeState,
	Command = Command,
	Hold = Hold,
	FindEnemy = FindEnemy,
	SendState = SendState,
	OnSave = OnSave,
	OnLoad = OnLoad,
	SetSender = function(fn) send = fn end,
}
