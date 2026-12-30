PrefabFiles = {
    -- "bunnykingmanager",
    "wunny",
    "wunny_none",
    "rabbithole_placer",
    -- "everythingbunnyhouse_placer",
    "rabbithouse",
    "wunnyrabbithouse",
    "carrot",
    "birchnuthat",
    -- "bunnyback",
    "coolerpack",
    "beardlordpack",
    "beardlordhat",
    -- "batbunny",
    "newbunnyhouse",
    "daybunnyhouse",
    "dwarfbunnyhouse",
    "everythingbunnyhouse",
    "everythingbunnyman",
    "ultrabunnyhouse",
    "ultrabunnyman",
    "shadowbunnyman",
    "shadowbunnyhouse",
    "newbunnyman",
    "daybunnyman",
    "dwarfbunnyman",
    "rabbitamulet",
    "wunny_catapult",
    "bunnykinghouse",
    "bunnyking",
    "wunny_spotlight",
    "wunny_battery_low",
    "wunny_battery_high",
    "snakeking",
    "sewing_tape",
    "spiderbunny",
    "bunnybat",
    "containerbunnyman",
    "wunnypickcane",
    "wunnyaxecane",
    "wunnypickaxecane",
    "wunnypickaxecanelantern",
    "wunnywalrus",
    "hutch_fishbowl",
    "cinnabunnfarm",


    -- "wurt_turf_marsh",
    -- "modhats",

    "wunnyslingshot",
    "wunnyicebox",
    "wunny_burrow",
    "wunny_burrow_mapicon",
    "wunny_burrowdash_fx",
    -- "beardlordback"
}

Assets = {
    -- aparência com rei coelho (scripts/wunny_royal.lua, tools/gen_royal_art.py e gen_wunny_art.py)
    Asset("ANIM", "anim/royal_manrabbit_build.zip"),
    Asset("ANIM", "anim/royal_daymanrabbit_build.zip"),
    Asset("ANIM", "anim/royal_everythingmanrabbit_build.zip"),
    Asset("ANIM", "anim/royal_shadowmanrabbit_build.zip"),
    Asset("ANIM", "anim/royal_ultramanrabbit_build.zip"),
    Asset("ANIM", "anim/wunny_royal.zip"),
    Asset("ANIM", "anim/wunny_royal_beardlord.zip"),
    Asset("ANIM", "anim/smoke_puff_small.zip"),

    Asset( "IMAGE", "images/map_icons/cinnabunnfarm.tex" ),
	Asset( "ATLAS", "images/map_icons/cinnabunnfarm.xml" ),

    Asset("IMAGE", "images/saveslot_portraits/wunny.tex"),
    Asset("ATLAS", "images/saveslot_portraits/wunny.xml"),

    Asset("IMAGE", "images/selectscreen_portraits/wunny.tex"),
    Asset("ATLAS", "images/selectscreen_portraits/wunny.xml"),
    Asset("IMAGE", "images/selectscreen_portraits/wunny_silho.tex"),
    Asset("ATLAS", "images/selectscreen_portraits/wunny_silho.xml"),

    Asset("IMAGE", "bigportraits/wunny.tex"),
    Asset("ATLAS", "bigportraits/wunny.xml"),

    Asset("IMAGE", "images/map_icons/wunny.tex"),
    Asset("ATLAS", "images/map_icons/wunny.xml"),

    Asset("IMAGE", "images/avatars/avatar_wunny.tex"),
    Asset("ATLAS", "images/avatars/avatar_wunny.xml"),

    Asset("IMAGE", "images/avatars/avatar_ghost_wunny.tex"),
    Asset("ATLAS", "images/avatars/avatar_ghost_wunny.xml"),

    Asset("IMAGE", "images/avatars/self_inspect_wunny.tex"),
    Asset("ATLAS", "images/avatars/self_inspect_wunny.xml"),

    Asset("IMAGE", "images/names_wunny.tex"),
    Asset("ATLAS", "images/names_wunny.xml"),

    Asset("IMAGE", "images/names_gold_wunny.tex"),
    Asset("ATLAS", "images/names_gold_wunny.xml"),

    Asset("ATLAS", "images/inventoryimages/rabbithole.xml"),
    Asset("IMAGE", "images/inventoryimages/rabbithole.tex"),

    Asset("IMAGE", "images/inventoryimages/rabbithole.tex"),

    -- Ícone de minimapa das tocas (rabbithole vanilla e wunny_burrow). NÃO existe
    -- ícone de toca no atlas de minimapa do jogo: data/minimap/minimap_data.xml só
    -- tem "rabbit_house.png" e "rabbittrap.png" — o rabbithole vanilla nem tem
    -- MiniMapEntity. Por isso o ícone é arte do mod, e um ícone de mod precisa das
    -- TRÊS coisas: IMAGE + ATLAS aqui, AddMinimapAtlas do .xml (logo abaixo), e o
    -- SetIcon usando o NOME DO ELEMENTO do xml, que é "rabbit_hole.tex".
    Asset("IMAGE", "images/rabbit_hole.tex"),
    Asset("ATLAS", "images/rabbit_hole.xml"),

    Asset("ATLAS", "images/inventoryimages/birchnuthat.xml"),

    -- Asset("ATLAS", "images/inventoryimages/cane.xml"),

    -- Asset("ATLAS", "images/inventoryimages/ham_bat.xml"),

    -- Asset("ATLAS", "images/inventoryimages/bat_bunny.xml"),

    Asset("ATLAS", "images/inventoryimages/beardlordhat.xml"),

    Asset("ATLAS", "images/inventoryimages/bunny.xml"),

    Asset("ATLAS", "images/inventoryimages/bunnyhouse.xml"),
    Asset("ATLAS", "images/inventoryimages/winona_catapult.xml"),
    Asset("ATLAS", "images/inventoryimages/wunny_spotlight.xml"),
    Asset("ATLAS", "images/inventoryimages/wunny_battery_low.xml"),
    Asset("ATLAS", "images/inventoryimages/wunny_battery_high.xml"),
    Asset("ATLAS", "images/inventoryimages/coolerpack.xml"),
    Asset("ATLAS", "images/inventoryimages/beardlordpack.xml"),
    -- Asset("IMAGE", "images/inventoryimages/coolerpack.tex"),


    Asset("ANIM", "anim/swap_coolerpack.zip"),

    Asset("ANIM", "anim/everythingmanrabbit_build.zip"),

    -- Asset("ANIM", "anim/bat_bunny.zip"),
    -- Asset("ANIM", "anim/swap_bat_bunny.zip"),

    Asset("ANIM", "anim/slingshot.zip"),
    Asset("ANIM", "anim/swap_slingshot.zip"),
    Asset("IMAGE", "images/inventoryimages/slingshot.tex"),


}
-- Sem esta linha o SetIcon("rabbit_hole.tex") não resolve para nada e a toca
-- simplesmente não desenha no mapa, sem erro no log.
AddMinimapAtlas("images/rabbit_hole.xml")
AddMinimapAtlas("images/map_icons/cinnabunnfarm.xml")
AddMinimapAtlas("images/map_icons/wunny.xml")
AddMinimapAtlas("images/map_icons/coolerpack.xml")
AddMinimapAtlas("images/map_icons/beardlordpack.xml")

local require = GLOBAL.require
local STRINGS = GLOBAL.STRINGS
local RECIPETABS = GLOBAL.RECIPETABS
local Ingredient = GLOBAL.Ingredient
local TECH = GLOBAL.TECH
local _G = GLOBAL
local ACTIONS = GLOBAL.ACTIONS
local ActionHandler = GLOBAL.ActionHandler

-- Blindagem contra o crash de "Mod component actions are out of sync" (o motivo
-- completo está no cabeçalho de wunny_modactionguard.lua). Fica AQUI EM CIMA, nas duas
-- pontas: quem crasha é o cliente (componentactions.lua:3243, via a string de DROP do
-- hoverer), mas UnregisterComponentActions (3160) tem o mesmo defeito e roda no
-- servidor a cada RemoveComponent. É só um guard de nil — não muda comportamento
-- nenhum quando a lista de mods do cliente e a do servidor batem.
require("wunny_modactionguard").Install()
-- local BunnyKingManager = require("components/bunnykingmanager")
-- _G.speedMultiplier = 1

modimport("strings.lua")
modimport("wunny_bunnykit.lua") -- torre, armaria, comedouro, lampião, armaduras e bastão

local containers = require "containers"

local params = {}

local OVERRIDE_WIDGETSETUP = false
local containers_widgetsetup_base = containers.widgetsetup

function containers.widgetsetup(container, prefab)
    local t = params[prefab or container.inst.prefab]
    if t ~= nil then
        for k, v in pairs(t) do
            container[k] = v
        end
        container:SetNumSlots(container.widget.slotpos ~= nil and #container.widget.slotpos or 0)
        if OVERRIDE_WIDGETSETUP then
            container.type = "coolerpack"
        end
    else
        containers_widgetsetup_base(container, prefab)
    end
end

params.coolerpack = {
    widget =
    {
        slotpos = {},
        animbank = "ui_piggyback_2x6",
        animbuild = "ui_piggyback_2x6",
        pos = GLOBAL.Vector3(-5, -50, 0),
    },
    issidewidget = true,
    type = "pack",
}

for y = 0, 5 do
    table.insert(params.coolerpack.widget.slotpos, GLOBAL.Vector3(-162, -75 * y + 170, 0))
    table.insert(params.coolerpack.widget.slotpos, GLOBAL.Vector3(-162 + 75, -75 * y + 170, 0))
end

function params.coolerpack.itemtestfn(container, item, slot)
    -- if item.prefab == "spoiled_food" then
    --     return true
    -- end

    -- --Perishable
    -- if not (item:HasTag("fresh") or item:HasTag("stale") or item:HasTag("spoiled")) then
    --     return false
    -- end

    -- --Edible
    -- for k, v in pairs(GLOBAL.FOODTYPE) do
    --     if item:HasTag("edible_" .. v) then
    --         return true
    --     end
    -- end

    return true
end

AddRecipe("coolerpack", {
        Ingredient("manrabbit_tail", 4) --4
        , Ingredient("silk", 6),
        Ingredient("rope", 2)
    },
    RECIPETABS.SURVIVAL
    , TECH.NONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "menu_coolerpack.tex")
--beardlordpack
AddRecipe("beardlordpack", {
        Ingredient("manrabbit_tail", 4) --4
        , Ingredient("silk", 6),
        Ingredient("rope", 2)
        , Ingredient("beardhair", 2)
    },
    RECIPETABS.SURVIVAL
    , TECH.NONE, nil,
    nil,
    nil,
    nil,
    "wunny", "images/wunny_bunnykit.xml",
    "menu_beardlordpack.tex")
--end of beardlordpack

--hutch_fishbowl
AddRecipe("hutch_fishbowl", {
        Ingredient("pondeel", 1) --4
        , Ingredient("nightmarefuel", 1),
        -- Ingredient("rope", 2)
        -- , Ingredient("beardhair", 2)
    },
    RECIPETABS.MAGIC -- MAGIC_ONE é TECH, não aba: com tab nil o jogo trata como receita só de desmontagem
    , TECH.NONE, nil,
    nil,
    nil,
    nil,
    "wunny")
--fim

AddRecipe("wunny_armor_bramble", { Ingredient("log", 6), Ingredient("stinger", 3) }, RECIPETABS.WAR
    , TECH.NONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "armor_bramble")

AddRecipe("wunny_trap_bramble", { Ingredient("log", 1), Ingredient("stinger", 1) },
    RECIPETABS.WAR
    , TECH.NONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "trap_bramble")

local containers_widgetsetup_custom = containers.widgetsetup
local MAXITEMSLOTS = containers.MAXITEMSLOTS

AddPrefabPostInit("world_network", function(inst)
    if containers.widgetsetup ~= containers_widgetsetup_custom then
        OVERRIDE_WIDGETSETUP = true
        local containers_widgetsetup_base2 = containers.widgetsetup
        function containers.widgetsetup(container, prefab)
            containers_widgetsetup_base2(container, prefab)
            if container.type == "coolerpack" then
                container.type = "pack"
            end
        end
    end
    if containers.MAXITEMSLOTS < MAXITEMSLOTS then
        containers.MAXITEMSLOTS = MAXITEMSLOTS
    end
end)

-- AddPrefabPostInit("cave", function(inst)
--     inst:AddComponent("bunnykingmanager")
-- end)

-- AddPrefabPostInit("forest", function(inst)
--     inst:AddComponent("bunnykingmanager")
-- end)

--------------------------------------------------------------------------
--[[ slingshot ]]
--------------------------------------------------------------------------

-- local params = {}
-- local containers = { MAXITEMSLOTS = 0 }

-- containers.params = params

-- function containers.widgetsetup(container, prefab, data)
--     local t = data or params[prefab or container.inst.prefab]
--     if t ~= nil then
--         for k, v in pairs(t) do
--             container[k] = v
--         end
--         container:SetNumSlots(container.widget.slotpos ~= nil and #container.widget.slotpos or 0)
--     end
-- end

-- params.slingshot =
-- {
--     widget =
--     {
--         slotpos =
--         {
--             Vector3(0,   32 + 4,  0),
--         },
--         slotbg =
--         {
--             { image = "slingshot_ammo_slot.tex" },
--         },
--         animbank = "ui_cookpot_1x2",
--         animbuild = "ui_cookpot_1x2",
--         pos = Vector3(0, 15, 0),
--     },
--     usespecificslotsforitems = true,
--     type = "hand_inv",
--     excludefromcrafting = true,
-- }

-- function params.slingshot.itemtestfn(container, item, slot)
-- 	return item:HasTag("slingshotammo")
-- end


-- for k, v in pairs(params) do
--     containers.MAXITEMSLOTS = math.max(containers.MAXITEMSLOTS, v.widget.slotpos ~= nil and #v.widget.slotpos or 0)
-- end
--------------------------------------------------------------------------

-- The character select screen lines
STRINGS.CHARACTER_TITLES.wunny = "The Bunnylord, 2026"
STRINGS.CHARACTER_NAMES.wunny = "Wunny MODED"
STRINGS.CHARACTER_DESCRIPTIONS.wunny =
-- A última linha é o único ponto do jogo que anuncia a tecla H, e é ela que torna o resto
-- dos atalhos descobrível: R/V/B não entram na tela de Controles por serem handlers de
-- tecla do mod, não CONTROL_* do vanilla.
"*Transforms into a beardlord\n*Befriends bunnyman\n*Is a Vegetarian\n*Has some perks of others survivors... you will have to find out\n*Press H in-game for her shortcuts"
-- STRINGS.CHARACTER_QUOTES.wunny = "\"Quote\""
STRINGS.CHARACTER_SURVIVABILITY.wunny = "Grim"

--variables
TUNING.WUNNY_HUNGER_RATE = TUNING.WILSON_HUNGER_RATE * 0.8
TUNING.WUNNY_SPEED = 6
-- Fragilidade: absorção NEGATIVA = dano a mais (-0.25 = +25% de dano recebido). 0 desliga.
TUNING.WUNNY_ABSORB_NORMAL = -0.25
TUNING.WUNNY_ABSORB_BEARDLORD = -0.1
TUNING.WUNNY_RUNNING_HUNGER_RATE = 1
TUNING.BUNNYPACK_HUNGER = 1.15      --mudar para 1.1
TUNING.BEARDLORDPACK_HUNGER = 1.175 --mudar para 1.1
TUNING.WUNNY_QUICK_ACTION_HUNGER = -0.5
TUNING.WUNNY_BURROW_HUNGER_PER_DIST = 0.03 -- fome perdida por unidade de distância cavada
TUNING.WUNNY_BURROW_MIN_TRAVEL_DIST = 3    -- distância mínima pra valer a viagem (evita "viajar" pra toca ao lado)
TUNING.WUNNY_BURROW_MAP_SELECT_RADIUS = 4  -- raio de tolerância do clique no mapa em torno do ícone da toca
TUNING.WUNNY_BURROWDASH_SPEED_MULT = 1.6   -- multiplicador de velocidade da toca-relâmpago (fome sobe na mesma proporção)
TUNING.WUNNY_JUMPWALL_LANDING_DIST = 1.3   -- distância do centro da parede até o ponto de aterrissagem do outro lado
TUNING.WUNNY_JUMPWALL_SPEED = 7            -- velocidade-base do voo, em unidades/s (tempo no ar = distância / isto); ainda multiplicada pelo WUNNY_JUMP_RATE
TUNING.WUNNY_JUMP_RATE = 2                 -- aceleração global do salto: encurta agachamento, voo e pouso E acelera as animações na mesma proporção
TUNING.WUNNY_JUMPFREE_DIST = 4.5           -- alcance do salto livre (tecla V), em unidades; encurta sozinho se o ponto cheio não for pisável
TUNING.WUNNY_BUNNYFOLLOWER_DAMAGE = 1      -- dano do coelho selvagem domesticado (cenoura) no combate "bate e foge"

-- Escada das formas de bunnyman (wunny_bunnyform.lua). Índice = tier:
-- 1 base, 2 day, 3 everything, 4 shadow, 5 ultra.
--
-- O tier de cada forma é o 2º argumento do MakeForm, não a posição dela em FORM_ORDER.
-- Hoje as duas listas coincidem, mas é coincidência e não deve ser assumida: FORM_ORDER
-- é índice de REDE (só cresce no fim, pra não invalidar save), enquanto o tier é
-- balanceamento e pode ser reordenado à vontade.
--
-- damage/speed são MULTIPLICADORES sobre TUNING.BUNNYMAN_*. absorption é redução de dano
-- recebido (0.35 = -35%).
--
-- attackrate é ACELERAÇÃO do ataque: 1.3 = 30% mais rápido. NÃO confundir com o antigo
-- campo "attackperiod", que estava invertido na prática e foi removido — ele escrevia em
-- combat.min_attack_period usando TUNING.BUNNYMAN_ATTACK_PERIOD (2s) como base, quando o
-- jogador usa WILSON_ATTACK_PERIOD (0.4s). O resultado era um PISO de 1.5 a 2.0 segundos
-- entre ataques: todas as quatro formas atacavam 4 a 5 vezes mais devagar que a Wunny
-- normal. E aquele campo nunca poderia deixar mais rápido, porque o limitador real do
-- jogador é o comprimento do estado de ataque, não o min_attack_period.
--
-- Agora a aceleração é feita no lugar certo, do mesmo jeito que WUNNY_JUMP_RATE faz com o
-- salto: o estado "bunnyform_attack" encurta o próprio timeout e chama
-- AnimState:SetDeltaTimeMultiplier na mesma proporção, para som e imagem acompanharem.
--
-- work são as eficiências do component "worker" (padrão do werebeaver, woodie.lua:846):
-- é isto que deixa a forma cortar/minerar SEM ferramenta, como os bunnymen NPC fazem
-- (daybunnymanbrain.lua:80,123 emitem CHOP/MINE sem machado nenhum equipado). 1.0 é o
-- equivalente a uma ferramenta comum; nil = aquela ação não fica disponível na forma.
--
-- Estes números divergem de propósito dos prefabs de NPC das variantes, onde todas têm
-- praticamente o mesmo combate (elas se distinguem pelo brain, que o jogador não usa).
-- Sem a escada, os tiers dariam todos a mesma sensação de jogo.
TUNING.WUNNY_BUNNYFORM_LADDER = {
    { damage = 1.00, attackrate = 1.00, speed = 1.00, absorption = 0.20,
      work = { CHOP = 1,   MINE = nil, DIG = nil, HAMMER = 0.25 } },
    { damage = 1.10, attackrate = 1.10, speed = 1.10, absorption = 0.25,
      work = { CHOP = 2,   MINE = 0.5, DIG = 0.5, HAMMER = 0.5 } },
    { damage = 1.25, attackrate = 1.25, speed = 1.20, absorption = 0.30,
      work = { CHOP = 3,   MINE = 1,   DIG = 1,   HAMMER = 1 } },
    -- A shadow é a única com custo de manutenção: o preço das outras é o bloqueio de
    -- build/pesca. sanitydrain é por SEGUNDO.
    { damage = 1.50, attackrate = 1.40, speed = 1.30, absorption = 0.35, sanitydrain = 1.5,
      work = { CHOP = 4,   MINE = 2,   DIG = 1.5, HAMMER = 1.5 } },
    -- Tier 5, a ultra. NÃO é "shadow + um pouco": é o topo do braço SUSTENTÁVEL da
    -- escada. Ela ganha da shadow em todo número bruto e cobra fome em vez de sanidade, mas não
    -- tem nenhuma das utilidades da shadow (blink, atravessar estrutura, imunidade a
    -- gelo/fogo). Assim a escolha entre as duas é situacional em vez de "a última é a
    -- melhor": ultra pra farmar e lutar de frente, shadow pra sobreviver e escapar.
    --
    -- attackrange é exclusivo dela e vem do NPC (ultrabunnyman.lua:738, SetRange(3+2));
    -- é a única variante do mod que estende alcance. O padrão do jogador é
    -- TUNING.DEFAULT_ATTACK_RANGE = 3 (player_common.lua:2705), então aqui é +2.
    --
    -- hungermult é o custo dela: gasta fome 2x mais rápido enquanto está ativa. Sem isso a
    -- ultra era melhor que as outras em tudo, por quase o mesmo preço de casa.
    { damage = 1.60, attackrate = 1.50, speed = 1.35, absorption = 0.35, attackrange = 5, hungermult = 2,
      work = { CHOP = 5,   MINE = 2.5, DIG = 2,   HAMMER = 2 } },
}

-- Teleporte de fuga da forma shadow (tier 4), ao levar dano. Ver ApplyFormEffects.
TUNING.WUNNY_BUNNYFORM_BLINK = {
    chance = 0.25,     -- probabilidade por golpe recebido
    cooldown = 8,      -- segundos mínimos entre dois teleportes
    mindist = 6,       -- distância mínima do salto, em unidades
    maxdist = 11,      -- distância máxima
    tries = 12,        -- tentativas de achar destino seguro antes de desistir
    safe_radius = 8,   -- raio varrido em volta do destino à procura de hostis
}
-- TUNING.WUNNY_KING_
-- TUNING.SHADOWBUNNYMAN_ATTACK_PERIOD =
-- WUNNY_RUNNING_HUNGER_RATETUNNIN.WUNNY_IDLE_HUNGER_RATE = 1

-- Imagem do item inicial na TELA DE SELEÇÃO de personagem.
--
-- Em jogo o ícone do dwarfbunnyman vem de inventoryitem.imagename/.atlasname, definidos
-- em PickUpRabbit (wunny_globalfunctions.lua:58) — ou seja, de uma INSTÂNCIA já spawnada.
-- A tela de seleção não spawna nada: ela só tem o nome do prefab e chama
-- GetInventoryItemAtlas("dwarfbunnyman.tex", true) (templates.lua:2126), que procura
-- apenas nos inventoryimages1..4 do jogo. Não achando, o no_fallback=true devolve nil e
-- o slot fica VAZIO (por isso não dá textura quebrada, simplesmente não aparece).
--
-- Este override é o gancho que o próprio jogo criou para o caso (ver o comentário em
-- tuning.lua:3530, "added for mod characters and items"). Precisa dos dois campos porque
-- o nome da imagem NÃO é o nome do prefab: o atlas é bunny.xml e o elemento é bunny.tex.
-- Só um RegisterInventoryItemAtlas não resolveria — ele indexa por "dwarfbunnyman.tex",
-- que não existe em atlas nenhum.
-- O Asset("ATLAS", "images/inventoryimages/bunny.xml") já está declarado na linha 117.
TUNING.STARTING_ITEM_IMAGE_OVERRIDE.dwarfbunnyman =
    { atlas = "images/inventoryimages/bunny.xml", image = "bunny.tex" }

---CUSTOM TUNINGS

TUNING.SNAKE_SPEED = 3
TUNING.SNAKE_TARGET_DIST = 8
TUNING.SNAKE_KEEP_TARGET_DIST = 15
TUNING.SNAKE_HEALTH = 100
TUNING.SNAKE_DAMAGE = 10
TUNING.SNAKE_ATTACK_PERIOD = 3
TUNING.SNAKE_POISON_CHANCE = 0.25
TUNING.SNAKE_POISON_START_DAY = 3            -- the day that poison snakes have a chance to show up
TUNING.SNAKEDEN_RELEASE_TIME = 5
TUNING.SNAKE_JUNGLETREE_CHANCE = 0.5         -- chance of a normal snake
TUNING.SNAKE_JUNGLETREE_POISON_CHANCE = 0.25 -- chance of a poison snake
TUNING.SNAKE_JUNGLETREE_AMOUNT_TALL = 2      -- num of times to try and spawn a snake from a tall tree
TUNING.SNAKE_JUNGLETREE_AMOUNT_MED = 1       -- num of times to try and spawn a snake from a normal tree
TUNING.SNAKE_JUNGLETREE_AMOUNT_SMALL = 1     -- num of times to try and spawn a snake from a small tree
TUNING.SNAKEDEN_MAX_SNAKES = 3
-- Custom speech strings
STRINGS.CHARACTERS.WUNNY = require "speech_wunny"
require("wunny_speechfallback")("WUNNY")

-- The character's name as appears in-game
STRINGS.NAMES.WUNNY = "Wunny"
STRINGS.SKIN_NAMES.wunny_none = "Wunny"

-- The skins shown in the cycle view window on the character select screen.
-- A good place to see what you can put in here is in skinutils.lua, in the function GetSkinModes
local skin_modes = {
    {
        type = "ghost_skin",
        anim_bank = "ghost",
        idle_anim = "idle",
        scale = 0.75,
        offset = { 0, -25 }
    },
}

--idk
local spacing = 2

GLOBAL.teste = function()
    print("teste")
end
--function of rabbithole recipe
local function rabbithole_recipe(ingredients, level)
    local recipe = AddRecipe("rabbithole", ingredients, RECIPETABS.SURVIVAL, level,
        "rabbit_placer", spacing, nil, nil, "wunny", "images/wunny_bunnykit.xml", "wunny_rabbithole.tex")
    -- Só no menu: a toca construída é a do jogo, e as do mundo não podem mudar de nome
    recipe.nameoverride = "wunny_rabbithole"
end

rabbithole_recipe({ Ingredient("carrot", 2), Ingredient("rabbit", 2), Ingredient("shovel", 1) }, TECH.NONE)
STRINGS.RECIPE_DESC.RABBITHOLE = "A new home for the rabbits."

--------------------------------------------------------------------------
--[[ wunny_burrow: rede de tocas para fast-travel ]]
--------------------------------------------------------------------------
AddRecipe("wunny_burrow", { Ingredient("carrot", 3), Ingredient("boards", 2), Ingredient("shovel", 1) },
    RECIPETABS.SURVIVAL, TECH.NONE,
    "rabbit_placer", spacing, nil, nil, "wunny", "images/wunny_bunnykit.xml", "wunny_burrow.tex")
STRINGS.NAMES.WUNNY_BURROW = "Bunny Burrow"
STRINGS.RECIPE_DESC.WUNNY_BURROW = "Digs a hole home."

-- Ação de mapa: clicar com botão direito num "wunny_burrow" já descoberto faz
-- a Wunny cavar até lá instantaneamente. Mesmo padrão de plumbing usado pelas
-- ações de mapa do WX-78 (SWAPBODIES_MAP / MAPSCOUTSELECT_MAP): a ação só
-- fica disponível quando checkingmapactions está true (ver Wortox_GetPointSpecialActions
-- em wunny.lua) e a validade real é resolvida em maponly_checkvalidpos_fn.
local burrowtravel_map = GLOBAL.Action({
    instant = true,
    mount_valid = true,
    rmb = true,
    map_only = true,
    map_works_on_unexplored = true,
    closes_map = true,
    -- ArriveAnywhere é local a actions.lua (não é global de verdade); como só
    -- retorna true, inlinamos o mesmo comportamento aqui.
    customarrivecheck = function() return true end,
})
burrowtravel_map.id = "WUNNY_BURROWTRAVEL_MAP"
burrowtravel_map.str = "Cavar até aqui"
AddAction(burrowtravel_map)

GLOBAL.ACTIONS.WUNNY_BURROWTRAVEL_MAP.maponly_checkvalidpos_fn = function(act)
    if act.doer == nil or not act.doer:HasTag("wunny") then
        return false
    end

    local act_pos = act:GetActionPoint()
    if act_pos == nil then
        return false
    end

    local x, y, z = act_pos:Get()
    local mapent = GLOBAL.FindClosestMapIconInRange("wunny_burrow_network", x, y, z, TUNING.WUNNY_BURROW_MAP_SELECT_RADIUS, nil)
    if mapent == nil then
        return false, "NOTARGET"
    end

    x, y, z = mapent.Transform:GetWorldPosition()
    local px, py, pz = act.doer.Transform:GetWorldPosition()
    if not GLOBAL.IsTeleportingPermittedFromPointToPoint(px, py, pz, x, y, z) then
        return false
    end

    return true, nil, x, z, mapent
end

-- Salto de coelho: clicar com o botão direito numa parede de tier 1 ou
-- inferior (madeira, palha, pedra básica, ruínas básicas) faz a Wunny saltar
-- pro outro lado, sem precisar quebrar/rodear. Paredes reforçadas
-- (stone_2, ruins_2, moonrock, dreadstone, scrap) ficam de fora de propósito.
local WUNNY_JUMPABLE_WALLS = {
    wall_wood = true,
    wall_hay = true,
    wall_stone = true,
    wall_ruins = true,
}

local jumpwall_action = GLOBAL.Action({ rmb = true })
jumpwall_action.id = "WUNNY_JUMPWALL"
jumpwall_action.str = "Saltar"
AddAction(jumpwall_action)

-- Carregar as mãos ou estar montado tira o salto da mesa: as animações desses casos são
-- boat_jumpheavy_* / player_mount_boat_jump, que existem no bank wilson mas NÃO no
-- manrabbit. Em vez de o salto ficar quebrado só dentro da forma bunnyman, ele fica
-- indisponível nas duas — o que também é o que a mão espera de quem está com um baú nos
-- braços.
local function WunnyCanJumpWall(doer)
    local inv = doer.replica.inventory
    local rider = doer.replica.rider
    return doer:HasTag("wunny")
        and not doer:HasTag("playerghost")
        and not (inv ~= nil and inv:IsHeavyLifting())
        and not (rider ~= nil and rider:IsRiding())
end

-- COLETOR ÚNICO de "workable". NÃO acrescente um segundo AddComponentAction para
-- ("SCENE", "workable") neste mod: componentactions.lua:3116 faz
--     MOD_COMPONENT_ACTIONS[modname][actiontype][component] = fn
-- ou seja, ATRIBUIÇÃO num slot único, não uma lista. Um segundo registro apaga este sem
-- erro nenhum — foi assim que a ação de sintonizar chegou a apagar o salto de parede.
-- Ação nova em cima de workable entra como mais um `if` AQUI DENTRO.
-- HAMMER fica de fora desta lista de propósito: componentactions.lua:3063 recusa
-- ACTIONS.HAMMER em clique esquerdo, então ela é oferecida no bloco do botão direito.
local WUNNY_BUNNYWORK_ACTIONS = { "CHOP", "MINE", "DIG" }

AddComponentAction("SCENE", "workable", function(inst, doer, actions, right)
    if not right then
        -- Cortar/minerar/cavar SEM ferramenta na forma de bunnyman. O coletor vanilla de
        -- trabalho vive no contexto EQUIPPED (componentactions.lua:2449, "tool"), ou seja,
        -- só existe quando há uma ferramenta na mão — por isso a forma precisa de um
        -- coletor próprio aqui no SCENE. As tags *_bunnywork são postas pelo servidor em
        -- ApplyFormEffects e replicam pro cliente, que é quem roda esta função.
        if doer:HasTag("bunnyform") then
            for _, actname in ipairs(WUNNY_BUNNYWORK_ACTIONS) do
                if doer:HasTag(actname .. "_bunnywork")
                    and inst:HasTag(actname .. "_workable")
                    and not inst:HasTag("smolder")
                then
                    table.insert(actions, GLOBAL.ACTIONS[actname])
                    return
                end
            end
        end
        return
    end

    -- martelar sem ferramenta na forma (ver a lista acima para o porquê de HAMMER só aqui)
    if doer:HasTag("bunnyform") and doer:HasTag("HAMMER_bunnywork")
        and inst:HasTag("HAMMER_workable") and not inst:HasTag("smolder") then
        table.insert(actions, GLOBAL.ACTIONS.HAMMER)
    end

    -- salto de parede
    if inst:HasTag("wall") and WUNNY_JUMPABLE_WALLS[inst.prefab] and WunnyCanJumpWall(doer) then
        table.insert(actions, GLOBAL.ACTIONS.WUNNY_JUMPWALL)
    end

    -- sintonizar com casa de coelho (ver o bloco logo abaixo)
    if doer:HasTag("wunny") and not doer:HasTag("playerghost")
        and not inst:HasTag("burnt")
        and GLOBAL.require("wunny_bunnyform").HOUSE_TO_FORM[inst.prefab] ~= nil then
        table.insert(actions, GLOBAL.ACTIONS.WUNNY_BUNNYFORM_ATTUNE)
    end
end)

-- O deslocamento NÃO acontece aqui. Antes esta função dava um Physics:Teleport, e era
-- isso que fazia o salto parecer teleporte — não havia animação nenhuma. Agora o estado
-- "wunny_jumpwall" (scripts/wunny_jumpwall.lua) voa com boat_jump_* e chama esta fn ao
-- pousar; aqui só resta a validação, feita com a MESMA função de geometria que o estado
-- usa, para as duas pontas não poderem discordar.
GLOBAL.ACTIONS.WUNNY_JUMPWALL.fn = function(act)
    local doer = act.doer
    if doer == nil or not doer:HasTag("wunny") then
        return false
    end
    if GLOBAL.require("wunny_jumpwall").GetLanding(doer, act.target) == nil then
        return false, "NOTARGET"
    end
    return true
end

-- Sintonizar com uma casa de coelho: destrava aquela forma de bunnyman na primeira vez e,
-- depois, define qual forma a tecla B ativa. Ver o bloco de comentário sobre desbloqueio
-- em wunny_bunnyform.lua para o porquê de casa-destrava/tecla-transforma.
--
-- Só as casas das QUATRO variantes com build próprio aparecem em HOUSE_TO_FORM; clicar
-- na dwarf/ultra/new não oferece a ação, em vez de oferecer e falhar.
local bunnyform_attune = GLOBAL.Action({ rmb = true, distance = 2 })
bunnyform_attune.id = "WUNNY_BUNNYFORM_ATTUNE"
bunnyform_attune.str = "Sintonizar"
AddAction(bunnyform_attune)

-- UM único verbo para destravar e para selecionar. Isso é o que permite o sistema não ter
-- netvar nenhum: a coleta de ações roda no CLIENTE, que não sabe o que já está
-- desbloqueado — se houvesse dois verbos ele teria de saber, e daria dois netvars a mais
-- pra manter em sincronia. Com um verbo só, o servidor decide o significado.
--
-- A coleta em si fica no coletor único de "workable" lá em cima, junto com o salto.

-- Equipar um coelho: abre o painel de chapéu, armadura e mão (scripts/wunny_outfit.lua).
-- "instant" para não ter de andar até ele, que está sempre em movimento; a distância é
-- conferida em CanOutfit, nos dois lados.
local outfit_action = GLOBAL.Action({ rmb = true, instant = true, priority = 3 })
outfit_action.id = "WUNNY_OUTFIT"
outfit_action.str = "Equipar"
outfit_action.fn = function(act)
    return act.doer ~= nil and act.target ~= nil and act.doer.prefab == "wunny"
        and GLOBAL.require("wunny_outfit").Toggle(act.doer, act.target)
end
AddAction(outfit_action)

AddComponentAction("SCENE", "trader", function(inst, doer, actions, right)
    if right and GLOBAL.require("wunny_outfit").CanOutfit(doer, inst) then
        table.insert(actions, GLOBAL.ACTIONS.WUNNY_OUTFIT)
    end
end)

GLOBAL.ACTIONS.WUNNY_BUNNYFORM_ATTUNE.fn = function(act)
    local doer, target = act.doer, act.target
    -- Primeira linha de propósito: se este print não sai no log quando a ação é usada, o
    -- problema está ANTES daqui (coleta/validação da ação no servidor) e não no módulo.
    print("[wunny/bunnyform] ACTIONS.WUNNY_BUNNYFORM_ATTUNE.fn doer=" .. tostring(doer)
        .. " target=" .. tostring(target ~= nil and target.prefab or nil))
    if doer == nil or target == nil or not doer:HasTag("wunny") then
        return false
    end
    return GLOBAL.require("wunny_bunnyform").AttuneAtHouse(doer, target)
end

GLOBAL.STRINGS.WUNNY_BUNNYFORM_UNLOCKED = "Agora eu sei virar isso!"
GLOBAL.STRINGS.WUNNY_BUNNYFORM_SELECTED = "É essa forma que eu vou vestir."
GLOBAL.STRINGS.WUNNY_BUNNYFORM_ALREADY = "Já é essa forma que eu visto."
GLOBAL.STRINGS.WUNNY_BUNNYFORM_NONE = "Preciso visitar uma casa de coelho antes."

GLOBAL.ACTIONS.WUNNY_BURROWTRAVEL_MAP.fn = function(act)
    local valid, reason, act_posx, act_posz, mapent = GLOBAL.ACTIONS.WUNNY_BURROWTRAVEL_MAP.maponly_checkvalidpos_fn(act)
    if not valid then
        return valid, reason
    end

    local doer = act.doer
    if doer.components.hunger == nil then
        return false
    end

    local px, py, pz = doer.Transform:GetWorldPosition()
    local tx, ty, tz = mapent.Transform:GetWorldPosition()
    local dist = math.sqrt((tx - px) * (tx - px) + (tz - pz) * (tz - pz))

    if dist < TUNING.WUNNY_BURROW_MIN_TRAVEL_DIST then
        return false, "NOTARGET"
    end

    local hungercost = dist * TUNING.WUNNY_BURROW_HUNGER_PER_DIST
    if doer.components.hunger.current <= hungercost then
        if doer.components.talker ~= nil then
            doer.components.talker:Say("Estou com muita fome pra cavar até tão longe.")
        end
        return false
    end

    doer.components.hunger:DoDelta(-hungercost)

    if doer.Physics ~= nil then
        doer.Physics:Teleport(tx, ty, tz)
    else
        doer.Transform:SetPosition(tx, ty, tz)
    end

    if doer.SoundEmitter ~= nil then
        doer.SoundEmitter:PlaySound("dontstarve/common/together/teleport_sand/out")
    end

    return true
end

local cinnabunnfarm_recipe = AddRecipe("cinnabunnfarm", { Ingredient("boards", 3), Ingredient("guano", 3)}, RECIPETABS.FARM, TECH.NONE, "cinnabunnfarm_placer", 2.5, nil, nil, "wunny", "images/wunny_bunnykit.xml", "menu_cinnabunnfarm.tex" )
cinnabunnfarm_recipe.sortkey = -8112 -- Put at top

STRINGS.NAMES.CINNABUNNFARM = "Carrot Planter"
STRINGS.CHARACTERS.GENERIC.DESCRIBE.CINNABUNNFARM = {
	STUFFED = "That's a lot of carrots!",
	SOME = "It should keep growing now.",
	EMPTY = "A carrot to grow carrots in.",
	ROTTEN = "It needs some guano.",
	BURNT = "The carrot planter's roasted.",
	SNOWCOVERED = "I don't think it can grow in this cold.",
}
STRINGS.RECIPE_DESC.CINNABUNNFARM = "Grow your own carrots!"

--newbunnymanhouse
local function bunnyhouse_recipe(ingredientes, level)
    AddRecipe("newbunnyhouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "rabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "newbunnyhouse.tex")
end

bunnyhouse_recipe(
    {
        Ingredient("carrot", 5),
        Ingredient("manrabbit_tail", 2)
        , Ingredient("boards", 2)
    , Ingredient("axe", 1)
    }, TECH.NONE)

--end newbunnyhouse

--bunnykinghouse
local function bunnykinghouse_recipe(ingredientes, level)
    AddRecipe("bunnykinghouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "kingrabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "bunnykinghouse.tex")
end

bunnykinghouse_recipe(
    {
        Ingredient("carrot", 10),
        Ingredient("manrabbit_tail", 4)
        , Ingredient("boards", 4)
    }, TECH.NONE)

--end bunnykinghouse

--dwarfunnymanhouse
local function dwarfbunnyhouse_recipe(ingredientes, level)
    AddRecipe("dwarfbunnyhouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "dwarfrabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "dwarfbunnyhouse.tex")
end

dwarfbunnyhouse_recipe(
    {
        Ingredient("carrot", 3),
        Ingredient("manrabbit_tail", 2)
        , Ingredient("boards", 1)
    , Ingredient("axe", 1)
    , Ingredient("pickaxe", 1)
    }, TECH.NONE)

--end dwarfunnymanhouse

--everythingbunnyman house
local function everythingbunnyhouse_recipe(ingredientes, level)
    AddRecipe("everythingbunnyhouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "rabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "everythingbunnyhouse.tex")
end

everythingbunnyhouse_recipe(
    {
        Ingredient("carrot", 5),
        Ingredient("manrabbit_tail", 2)
        , Ingredient("boards", 2)
    , Ingredient("axe", 1)
    , Ingredient("pickaxe", 1)
    , Ingredient("spear", 1)
    }, TECH.NONE)
--end everything

--start daybunny
local function day_recipe(ingredientes, level)
    AddRecipe("daybunnyhouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "rabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "daybunnyhouse.tex")
end

day_recipe(
    {
        Ingredient("carrot", 5),
        Ingredient("manrabbit_tail", 2)
        , Ingredient("boards", 2)
    , Ingredient("axe", 1)
    , Ingredient("pickaxe", 1)
    , Ingredient("spear", 1)
    }, TECH.NONE)
--end daybunny

--start ultrabunnyman house
local function ultrabunnyhouse_recipe(ingredientes, level)
    AddRecipe("ultrabunnyhouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "rabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "ultrabunnyhouse.tex")
end

ultrabunnyhouse_recipe(
    {
        Ingredient("carrot", 5),
        Ingredient("manrabbit_tail", 2)
        , Ingredient("boards", 2)
    , Ingredient("axe", 1)
    , Ingredient("pickaxe", 1)
    , Ingredient("spear", 1)
    , Ingredient("livinglog", 1)
    }, TECH.NONE)
--end ultragbunnyman house

--start shadowbunnyman house
local function shadowbunnyhouse_recipe(ingredientes, level)
    AddRecipe("shadowbunnyhouse", ingredientes, RECIPETABS.SURVIVAL, level,
        "rabbithouse_placer", nil, nil, nil, "wunny", "images/wunny_bunnykit.xml",
        "shadowbunnyhouse.tex")
end

shadowbunnyhouse_recipe(
    {
        Ingredient("carrot", 5),
        Ingredient("manrabbit_tail", 1)
        -- , Ingredient("boards", 2)
        -- , Ingredient("axe", 1)
        , Ingredient("spear", 1)
    , Ingredient("beardhair", 1)
    , Ingredient("livinglog", 1)
    , Ingredient("nightmarefuel", 1)
    }, TECH.NONE)
--end ultragbunnyman house


--DEFAULT RABBIT HOUSE for crafting options
-- local function rabbithouse_recipe(ingredientes, level)
--     AddRecipe("rabbithouse", ingredientes, RECIPETABS.SURVIVAL, level,
--         "rabbithouse_placer", nil, nil, nil, "wunny")
-- end

-- rabbithouse_recipe(
--     {
--         Ingredient("carrot", 5),
--         Ingredient("manrabbit_tail", 2)
--         , Ingredient("boards", 2)
--     }, TECH.NONE)



AddRecipe("wunnyslingshot",
    {
        -- Ingredient("twigs", 2)
        -- ,
        Ingredient("mosquitosack", 1)
        , Ingredient("slingshot", 1)
    , Ingredient("livinglog", 1)
    , Ingredient("silk", 1)

    }, RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    -- "images/inventoryimages/slingshot.xml",
    "images/wunny_bunnykit.xml",
    "wunny_slingshot.tex"
)


AddRecipe("lucy",
    {
        Ingredient("axe", 1),
        Ingredient("goldenaxe", 1),
        Ingredient("moonglassaxe", 1),
        Ingredient("livinglog", 1),
        Ingredient("nightmarefuel", 1),
    },
    RECIPETABS.SURVIVAL,
    TECH.MAGIC_ONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    nil,
    "lucy.tex")

AddRecipe("wunny_spear_wathgrithr",
    { Ingredient("twigs", 2), Ingredient("flint", 2), Ingredient("goldnugget", 2) },
    RECIPETABS.SURVIVAL, TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "spear_wathgrithr")
AddRecipe("wunny_wathgrithrhat", { Ingredient("goldnugget", 2), Ingredient("rocks", 2) }, RECIPETABS.SURVIVAL, TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "wathgrithrhat")
-- AddRecipe("batbunny",
--     {
--         Ingredient("manrabbit_tail", 1)
--         -- , Ingredient("twigs", 2)
--         -- , Ingredient("meat", 2)
--     },
--     RECIPETABS.WAR,
--     TECH.NONE,
--     nil,
--     nil,
--     nil,
--     nil,
--     "wunny"
--     ,
--     "images/inventoryimages/bat_bunny.xml",
--     "bat_bunny.tex"
-- )

-- AddRecipe("hambat",
--     {
--         Ingredient("manrabbit_tail", 1)
--         , Ingredient("twigs", 2)
--         , Ingredient("meat", 2)
--     },
--     RECIPETABS.WAR,
--     TECH.NONE,
--     nil,
--     nil,
--     nil,
--     nil,
--     "wunny"
--     ,
--     "images/inventoryimages/bat_bunny.xml",
--     "bat_bunny.tex"
-- )
--sweing-tape
AddRecipe("wunny_sewing_tape",
    { Ingredient("silk", 1), Ingredient("cutgrass", 3) },
    RECIPETABS.SURVIVAL,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "sewing_tape")
--end of sweing tape
--catapult
AddRecipe("wunny_catapult",
    { Ingredient("sewing_tape", 1)
    , Ingredient("twigs", 3)
    , Ingredient("rocks", 15)
    },
    RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "wunny_catapult.tex")
--end catapult
--wunny_battery_low
AddRecipe("wunny_battery_low",
    { Ingredient("sewing_tape", 1)
    , Ingredient("log", 2)
    , Ingredient("nitre", 2)
    },
    RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "wunny_battery_low.tex")
--end wunny_battery_low
--wunny_battery_high
AddRecipe("wunny_battery_high",
    { Ingredient("sewing_tape", 1)
    , Ingredient("boards", 2)
    , Ingredient("transistor", 2)
    },
    RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "wunny_battery_high.tex")
--end wunny_battery_high
--wunny_spotlight
AddRecipe("wunny_spotlight",
    { Ingredient("sewing_tape", 1)
    , Ingredient("goldnugget", 2)
    , Ingredient("fireflies", 2)
    },
    RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "wunny_spotlight.tex")
--end wunny_spotlight

AddRecipe("birchnuthat",
    { Ingredient("manrabbit_tail", 1)
    , Ingredient("rope", 1)
    },
    RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "menu_birchnuthat.tex")

AddRecipe("beardlordhat",
    { Ingredient("manrabbit_tail", 1)
    , Ingredient("rope", 1)
    , Ingredient("beardhair", 1)
    },
    RECIPETABS.WAR,
    TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    "images/wunny_bunnykit.xml",
    "menu_beardlordhat.tex")


-- Willow
AddRecipe("wunny_lighter", { Ingredient("rope", 1), Ingredient("goldnugget", 1), Ingredient("petals", 3) },
    RECIPETABS.SURVIVAL, TECH.NONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "lighter")
AddRecipe("wunny_bernie_inactive", { Ingredient("beardhair", 2), Ingredient("beefalowool", 2), Ingredient("silk", 2) },
    RECIPETABS.SURVIVAL, TECH
    .NONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "bernie_inactive")

-- Wurt
AddRecipe("wunny_mermhouse_crafted", { Ingredient("boards", 4), Ingredient("cutreeds", 3), Ingredient("pondfish", 2) },
    RECIPETABS.SURVIVAL,
    TECH.SCIENCE_ONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "mermhouse_crafted")
AddRecipe("wunny_mermthrone_construction", { Ingredient("boards", 5), Ingredient("rope", 5) },
    RECIPETABS.SURVIVAL, TECH.SCIENCE_ONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "mermthrone_construction")
AddRecipe("wunny_mermwatchtower", { Ingredient("boards", 5), Ingredient("tentaclespots", 1), Ingredient("spear", 2) },
    RECIPETABS.SURVIVAL,
    TECH.SCIENCE_ONE, nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "mermwatchtower")
-- AddRecipe2("wurt_turf_marsh", { Ingredient("cutreeds", 1), Ingredient("spoiled_food", 2) }, TECH.NONE,
--     { builder_tag = "merm_builder", product = "turf_marsh", numtogive = 4 })

AddRecipe("wunny_mermhat", { Ingredient("pondfish", 1), Ingredient("cutreeds", 1), Ingredient("twigs", 2) },
    RECIPETABS.SURVIVAL, TECH.NONE,
    nil,
    nil,
    nil,
    nil,
    "wunny",
    nil, nil, nil,
    "mermhat")


-- As receitas "wunny_*" acima têm nome próprio (e product = item vanilla) de propósito:
-- AddRecipe com o nome vanilla SUBSTITUI a receita original e a tira do personagem dono.
-- Aqui só escondemos a original da Wunny, que senão veria as duas (ela tem "plantkin"),
-- e apontamos o craft automático de ingredientes para a versão dela.
for _, name in ipairs({
    "armor_bramble", "trap_bramble", "spear_wathgrithr", "wathgrithrhat", "sewing_tape", "lighter",
    "bernie_inactive", "mermhouse_crafted", "mermthrone_construction", "mermwatchtower", "mermhat",
}) do
    local rec = GLOBAL.AllRecipes[name]
    if rec ~= nil then
        rec.no_builder_tag = "wunny"
        rec.forward_ingredients = { "wunny_" .. name }
    end
end

--rabbitamulet
-- AddRecipe("rabbitamulet",
--     { Ingredient("manrabbit_tail", 1)
--         -- , Ingredient("rope", 1)
--         -- , Ingredient("beardhair", 1)
--     },
--     RECIPETABS.WAR,
--     TECH.NONE,
--     nil,
--     nil,
--     nil,
--     nil,
--     "wunny",
--     "images/inventoryimages/beardlordhat.xml",
--     "beardlordhat.tex")
--end of rabbitamulet
-- AddRecipe("bunnyback", { Ingredient("pigskin", 4), Ingredient("silk", 6), Ingredient("rope", 2) }, TECH.NONE)

--"bunnybat"
-- AddRecipe("bunnybat",
--     { Ingredient("manrabbit_tail", 1), Ingredient("twigs", 2), Ingredient("meat", 2) },
--     RECIPETABS.WAR,
--     TECH.SCIENCE_TWO,
--     nil,
--     nil,
--     nil,
--     nil,
--     "wunny",
--     "images/inventoryimages/ham_bat.xml",
--     "ham_bat.tex"
-- )
--end "bunnybat"
-- AddRecipe("bunnyback", { Ingredient("manrabbit_tail", 4), Ingredient("silk", 6), Ingredient("rope", 2) },
--     RECIPETABS.SURVIVAL, TECH.NONE)

-- AddRecipe("bunnyback", { Ingredient("rabbit", 1) },
--     RECIPETABS.SURVIVAL, TECH.NONE, nil,
--     nil,
--     nil,
--     nil,
--     "wunny","images/inventoryimages/coolerpack.xml")
-- local containers_widgetsetup_custom = containers.widgetsetup

-- AddRecipe("bunnyback", { Ingredient("manrabbit_tail", 4), Ingredient("silk", 6), Ingredient("rope", 2) },
-- RECIPETABS.SURVIVAL, TECH.NONE, nil,
-- nil,
-- nil,
-- nil,
-- "wunny", "images/inventoryimages/birchnuthat.xml",
-- "birchnuthat.tex")
AddRecipe2("madscience_lab_perkWunny",                          -- name
    { Ingredient("transistor", 2), Ingredient("cutstone", 2) }, -- ingredients
    TECH.NONE,                                                  -- tech
    {
        product = "madscience_lab",
        builder_tag = "wunny",
        placer = "madscience_lab_placer",
        nounlock = false,
        image = "madscience_lab.tex"
    },            -- config
    { "REWARD", } -- filters
)

AddRecipe2("wunnyicebox",
    { Ingredient("goldnugget", 4), Ingredient("gears", 2), Ingredient("cutstone", 2), Ingredient("bluegem", 2) },
    TECH.SCIENCE_TWO,
    { placer = "wunnyicebox_placer", min_spacing = 1.5, atlas = "images/wunny_bunnykit.xml", image = "wunny_icebox.tex" })


AddRecipe2("madscience_lab_perkWunny",                          -- name
    { Ingredient("transistor", 2), Ingredient("cutstone", 2) }, -- ingredients
    TECH.NONE,                                                  -- tech
    {
        product = "madscience_lab",
        builder_tag = "wunny",
        placer = "madscience_lab_placer",
        nounlock = false,
        image = "madscience_lab.tex"
    },            -- config
    { "REWARD", } -- filters
)

AddRecipe2("wunnyhambatwunny", { Ingredient("manrabbit_tail", 1), Ingredient("twigs", 2), Ingredient("meat", 2) },
    TECH.SCIENCE_TWO, {
        product = "hambat",
        builder_tag = "wunny",
        nounlock = false,
        image = "hambat.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)

AddRecipe2("wunnyumbrellawunny", { Ingredient("manrabbit_tail", 1), Ingredient("twigs", 6), Ingredient("silk", 2) },
    TECH.SCIENCE_TWO, {
        product = "umbrella",
        builder_tag = "wunny",
        nounlock = false,
        image = "umbrella.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)

AddRecipe2("wunnypickcane", {
        Ingredient("cane", 1),
        Ingredient("pickaxe", 1),
        Ingredient("goldenpickaxe", 1),
    },
    TECH.SCIENCE_TWO, {
        product = "wunnypickcane",
        builder_tag = "wunny",
        nounlock = false,
        atlas = "images/wunny_bunnykit.xml",
        image = "wunnypickcane.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)

AddRecipe2("wunnyaxecane", {
        Ingredient("cane", 1),
        Ingredient("axe", 1),
        Ingredient("goldenaxe", 1),
    },
    TECH.SCIENCE_TWO, {
        product = "wunnyaxecane",
        builder_tag = "wunny",
        nounlock = false,
        atlas = "images/wunny_bunnykit.xml",
        image = "wunnyaxecane.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)

AddRecipe2("wunnypickaxecane", {
        Ingredient("cane", 1),
        Ingredient("wunnyaxecane", 1),
        Ingredient("wunnypickcane", 1),
    },
    TECH.SCIENCE_TWO, {
        product = "wunnypickaxecane",
        builder_tag = "wunny",
        nounlock = false,
        atlas = "images/wunny_bunnykit.xml",
        image = "wunnypickaxecane.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)

AddRecipe2("wunnypicklucycane", {
        Ingredient("cane", 1),
        Ingredient("lucy", 1),
        Ingredient("wunnypickcane", 1),
    },
    TECH.SCIENCE_TWO, {
        product = "wunnypickaxecane",
        builder_tag = "wunny",
        nounlock = false,
        atlas = "images/wunny_bunnykit.xml",
        image = "wunnypicklucycane.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)

-- AddRecipe2("wunnylivinglog", { Ingredient(CHARACTER_INGREDIENT.HEALTH, 20) },
--     TECH.MAGIC_ONE, {
--         product = "rabbit",
--         builder_tag = "wunny",
--         nounlock = false,
--         image = "rabbit.tex"
--     },
--     { "CHARACTER" }
-- -- { "REWARD", } -- filters )
-- )

AddRecipe2("wunnyrabbit", { Ingredient("log", 1), Ingredient("nightmarefuel", 1) },
    TECH.MAGIC_ONE, {
        product = "livinglog",
        builder_tag = "wunny",
        nounlock = false,
        image = "livinglog.tex"
    },
    { "CHARACTER" }
-- { "REWARD", } -- filters )
)


--WILSON TRANSMUTATION
AddRecipe2("wunnytransmute_log",
    { Ingredient("twigs", 3) },
    TECH.NONE,
    {
        product = "log",
        builder_tag = "wunny",
        -- description = "transmute_log",
        image = "log.tex",
    },
    { "CHARACTER", } -- filters
)
AddRecipe2("wunnytransmute_twigs", { Ingredient("log", 1) }, TECH.NONE,
    { product = "twigs", image = "twigs.tex", builder_tag = "wunny", description = "transmute_twigs", numtogive = 2 },
    { "CHARACTER", })
--
AddRecipe2("wunnytransmute_bluegem", { Ingredient("redgem", 2) }, TECH.NONE,
    { product = "bluegem", image = "bluegem.tex", builder_tag = "wunny", description = "transmute_bluegem" }
    ,
    { "CHARACTER", })
AddRecipe2("wunnytransmute_redgem", { Ingredient("bluegem", 2) }, TECH.NONE,
    { product = "redgem", image = "redgem.tex", builder_tag = "wunny", description = "transmute_redgem" },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_purplegem", { Ingredient("bluegem", 1), Ingredient("redgem", 1) }, TECH.NONE,
    { product = "purplegem", image = "purplegem.tex", builder_tag = "wunny", description = "transmute_purplegem" },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_orangegem", { Ingredient("purplegem", 3) }, TECH.NONE,
    {
        product = "orangegem",
        image = "orangegem.tex",
        builder_tag = "wunny",
        description = "transmute_orangegem"
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_yellowgem", { Ingredient("orangegem", 3) }, TECH.NONE,
    {
        product = "yellowgem",
        image = "yellowgem.tex",
        builder_tag = "wunny",
        description = "transmute_yellowgem"
    },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_greengem", { Ingredient("yellowgem", 3) }, TECH.NONE,
    { product = "greengem", image = "greengem.tex", builder_tag = "wunny", description = "transmute_greengem" },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_opalpreciousgem",
    { Ingredient("yellowgem", 1), Ingredient("orangegem", 1), Ingredient("greengem", 1), Ingredient("purplegem", 1),
        Ingredient("redgem", 1), Ingredient("bluegem", 1) }, TECH.NONE,
    {
        product = "opalpreciousgem",
        image = "opalpreciousgem.tex",
        builder_tag = "wunny",
        description = "transmute_opalpreciousgem"
    },
    { "CHARACTER", })
--
AddRecipe2("wunnytransmute_flint", { Ingredient("rocks", 3) }, TECH.NONE,
    { product = "flint", image = "flint.tex", builder_tag = "wunny", description = "transmute_flint" },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_rocks", { Ingredient("flint", 2) }, TECH.NONE,
    { product = "rocks", image = "rocks.tex", builder_tag = "wunny", description = "transmute_rocks" },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_goldnugget", { Ingredient("nitre", 3) }, TECH.NONE,
    {
        product = "goldnugget",
        image = "goldnugget.tex",
        builder_tag = "wunny",
        description = "transmute_goldnugget"
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_nitre", { Ingredient("goldnugget", 2) }, TECH.NONE,
    { product = "nitre", image = "nitre.tex", builder_tag = "wunny", description = "transmute_nitre" },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_marble", { Ingredient("cutstone", 2) }, TECH.NONE,
    { product = "marble", image = "marble.tex", builder_tag = "wunny", description = "transmute_marble" },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_cutstone", { Ingredient("marble", 1) }, TECH.NONE,
    { product = "cutstone", image = "cutstone.tex", builder_tag = "wunny", description = "transmute_cutstone" },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_moonrocknugget", { Ingredient("marble", 2) }, TECH.NONE,
    {
        product = "moonrocknugget",
        image = "moonrocknugget.tex",
        builder_tag = "wunny",
        description = "transmute_moonrocknugget"
    },
    { "CHARACTER", })
--
AddRecipe2("wunnytransmute_meat", { Ingredient("smallmeat", 3) }, TECH.NONE,
    { product = "meat", image = "meat.tex", builder_tag = "wunny", description = "transmute_meat" },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_smallmeat", { Ingredient("meat", 1) }, TECH.NONE,
    {
        product = "smallmeat",
        image = "smallmeat.tex",
        builder_tag = "wunny",
        description = "transmute_smallmeat",
        numtogive = 2
    },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_beardhair", { Ingredient("beefalowool", 2) }, TECH.NONE,
    {
        product = "beardhair",
        image = "beardhair.tex",
        builder_tag = "wunny",
        description = "transmute_beardhair"
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_beefalowool", { Ingredient("beardhair", 2) }, TECH.NONE,
    {
        product = "beefalowool",
        image = "beefalowool.tex",
        builder_tag = "wunny",
        description = "transmute_beefalowool"
    },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_boneshard", { Ingredient("houndstooth", 2) }, TECH.NONE,
    {
        product = "boneshard",
        image = "boneshard.tex",
        builder_tag = "wunny",
        description = "transmute_boneshard"
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_houndstooth", { Ingredient("boneshard", 2) }, TECH.NONE,
    {
        product = "houndstooth",
        image = "houndstooth.tex",
        builder_tag = "wunny",
        description = "transmute_houndstooth"
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_poop", { Ingredient("spoiled_food", 6) }, TECH.NONE,
    { product = "poop", image = "poop.tex", builder_tag = "wunny", description = "transmute_poop" },
    { "CHARACTER", })

AddRecipe2("wunnytransmute_horrorfuel", { Ingredient("dreadstone", 1) }, TECH.NONE,
    {
        product = "horrorfuel",
        image = "horrorfuel.tex",
        builder_tag = "wunny",
        description = "transmute_horrorfuel",
        numtogive = 2
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_dreadstone", { Ingredient("horrorfuel", 3) }, TECH.NONE,
    {
        product = "dreadstone",
        image = "dreadstone.tex",
        builder_tag = "wunny",
        description = "transmute_dreadstone"
    },
    { "CHARACTER", })
AddRecipe2("wunnytransmute_nightmarefuel", { Ingredient("horrorfuel", 1) }, TECH.NONE,
    {
        product = "nightmarefuel",
        image = "nightmarefuel.tex",
        builder_tag = "wunny",
        description = "transmute_nightmarefuel",
        numtogive = 2
    },
    { "CHARACTER", })

AddRecipe2("wunnyreeds", { Ingredient("cutgrass", 3) }, TECH.NONE,
    {
        product = "cutreeds",
        image = "cutreeds.tex",
        builder_tag = "wunny",
        description = "cutreeds",
        numtogive = 1
    },
    { "CHARACTER", })

AddRecipe2("wunnygrass", { Ingredient("cutreeds", 1) }, TECH.NONE,
    {
        product = "cutgrass",
        image = "cutgrass.tex",
        builder_tag = "wunny",
        description = "cutgrass",
        numtogive = 3
    },
    { "CHARACTER", })

AddRecipe2("wunnypigskin", { Ingredient("manrabbit_tail", 1) }, TECH.NONE,
    {
        product = "pigskin",
        image = "pigskin.tex",
        builder_tag = "wunny",
        description = "pigskin",
        numtogive = 1
    },
    { "CHARACTER", })

AddRecipe2("wunnymanrabbit_tail", { Ingredient("pigskin", 1) }, TECH.NONE,
    {
        product = "manrabbit_tail",
        image = "manrabbit_tail.tex",
        builder_tag = "wunny",
        description = "manrabbit_tail",
        numtogive = 1
    },
    { "CHARACTER", })
--add carrot to rabbithole drop
AddPrefabPostInit("rabbithole", function(inst)
    GLOBAL.MakeInventoryPhysics(inst)

    if not GLOBAL.TheWorld.ismastersim then
        return
    end

    local dig_up_old = inst.components.workable.onfinish
    local function dig_up(inst, chopper)
        local dropChance = math.random(0, 1)
        if dropChance == 1 then
            inst.components.lootdropper:SpawnLootPrefab("carrot")
        end
        if dig_up_old ~= nil then
            dig_up_old(inst, chopper)
        end
    end

    inst.components.workable:SetOnFinishCallback(dig_up)

    -- Rede de tocas (fast-travel): todo rabbithole do mundo (selvagem ou
    -- construído) entra na mesma rede que wunny_burrow.lua usa, sob o mesmo nome
    -- lógico "wunny_burrow_network" (ver FindClosestMapIconInRange em
    -- ACTIONS.WUNNY_BURROWTRAVEL_MAP). Quem se registra nesse nome é a entidade de
    -- rastreamento ("wunny_burrow_mapicon"), não o rabbithole: o registro é uma
    -- tabela Lua por VM, e este bloco todo está depois do gate de ismastersim, então
    -- registrar o rabbithole aqui deixaria a tabela do CLIENTE vazia — e é o cliente
    -- quem valida a ação de mapa antes de mandar o clique (ver o cabeçalho de
    -- scripts/prefabs/wunny_burrow_mapicon.lua).
    inst:DoTaskInTime(0, function(inst)
        inst.hiddenglobalicon = GLOBAL.SpawnPrefab("wunny_burrow_mapicon")
        -- O ícone TEM que ir como 3º argumento do TrackEntity, não num SetIcon
        -- antes: TrackEntity (globalmapicon.lua:11) sempre define o ícone dele
        -- mesmo, e sem esse argumento cai no ramo final
        --     inst.MiniMapEntity:SetIcon(target.prefab..".png")
        -- porque o rabbithole vanilla não tem MiniMapEntity para o CopyIcon
        -- copiar. Isso pedia "rabbithole.png", que não existe em atlas nenhum,
        -- e o motor desenhava o xadrez magenta/ciano de textura faltando — era
        -- esse o bug, não o registro do atlas.
        --
        -- ".tex" e não ".png" porque é o nome do elemento em
        -- images/rabbit_hole.xml (arte do mod). O wormhole vanilla não passa
        -- ícone justamente porque ele TEM MiniMapEntity próprio.
        inst.hiddenglobalicon:TrackEntity(inst, nil, "rabbit_hole.tex")
    end)

    inst.OnRemoveEntity = function(inst)
        if inst.hiddenglobalicon ~= nil then
            inst.hiddenglobalicon:Remove()
        end
    end
end)

--------------------------------------------------------------------------
-- Coelho selvagem domesticado: se a Wunny der uma cenoura pra um "rabbit"
-- selvagem, ele passa a segui-la. Como follower, ele coleta twigs/cutgrass
-- de sapling/grass tuft perto e leva pra Wunny (entrega no inventário dela
-- se tiver menos de um stack do item, senão só solta perto). Se a Wunny
-- entrar em combate e não houver nada pra coletar por perto, ele ajuda a
-- lutar no estilo "bate e foge" (ver wunnybunnyfollowerbrain.lua).
--------------------------------------------------------------------------
local wunnybunnyfollowerbrain = require("brains/wunnybunnyfollowerbrain")

-- Tem que ser >= CARRY_FOLLOW_MAX da brain, senão o coelho "chega" na Wunny
-- (Follow retorna SUCCESS) sem nunca entrar no alcance de entrega.
-- Folga generosa sobre o CARRY_FOLLOW_MAX (2) da brain: a colisão com a Wunny
-- e com bichos em volta empurra o coelho um pouco, e se o alcance fosse justo
-- ele podia ficar oscilando na borda sem a entrega nunca disparar.
local WUNNY_BUNNY_DELIVER_DIST = 4
local WUNNY_BUNNY_LEADER_SEARCH_DIST = 30
local WUNNY_BUNNY_DEFAULT_STACK = 40

-- Entrega o que o coelho coletou. Fica num DoPeriodicTask, e não num nó da
-- brain, de propósito: a brain do rabbit é substituída inteira e qualquer nó
-- que falhe/seja resetado deixaria o item preso no inventário do coelho pra
-- sempre. Aqui a entrega só depende da distância até a Wunny.
local function TryDeliverToLeader(inst)
    local inventory = inst.components.inventory
    local leader = inst.components.follower ~= nil and inst.components.follower.leader or nil

    if inventory == nil or leader == nil or not leader:IsValid()
        or leader.components.inventory == nil
        or not inst:IsNear(leader, WUNNY_BUNNY_DELIVER_DIST) then
        return
    end

    local item = inventory:FindItem(function() return true end)
    if item == nil then
        return
    end

    local stacksize = item.components.stackable ~= nil and item.components.stackable.maxsize
        or WUNNY_BUNNY_DEFAULT_STACK
    local _, num_held = leader.components.inventory:Has(item.prefab, 1)

    if (num_held or 0) < stacksize then
        inventory:RemoveItem(item, true)
        leader.components.inventory:GiveItem(item)
    else
        -- Wunny já tem um stack cheio: só solta no chão (o coelho já está
        -- colado nela nesse ponto, então cai perto dela).
        inventory:DropItem(item, true)
    end
end

-- Rede de segurança pro vínculo com a Wunny: o componente follower vanilla
-- perde o leader em vários casos (reload, leader saindo do mundo, dano
-- acidental) e sem leader a brain inteira não tem pra quem entregar nem quem
-- seguir, e o coelho fica vagando com o item preso. Se ele foi recrutado,
-- reencontra a Wunny mais próxima e refaz o vínculo.
local function TryReacquireLeader(inst)
    if inst.components.follower == nil or inst.components.follower.leader ~= nil then
        return
    end

    local x, y, z = inst.Transform:GetWorldPosition()
    local ents = GLOBAL.TheSim:FindEntities(x, y, z, WUNNY_BUNNY_LEADER_SEARCH_DIST,
        { "wunny" }, { "playerghost", "INLIMBO" })

    for _, wunny in ipairs(ents) do
        if wunny.components.leader ~= nil then
            wunny.components.leader:AddFollower(inst)
            print("[wunny] coelho follower reencontrou a Wunny:", tostring(wunny))
            return
        end
    end
end

local function SetUpWunnyBunnyFollower(inst)
    if inst.components.follower == nil then
        inst:AddComponent("follower")
    end
    -- Sem lealdade por tempo: o vínculo é permanente até a morte de um dos
    -- dois. neverexpire bloqueia StopFollowing, e KeepLeaderOnAttacked evita
    -- que um golpe acidental da Wunny (AoE, tentando acertar outra coisa)
    -- desfaça o recrutamento.
    inst.components.follower.neverexpire = true
    inst.components.follower:KeepLeaderOnAttacked()

    if inst.components.inventory == nil then
        inst:AddComponent("inventory")
    end
    inst.components.inventory.maxslots = 2

    inst:AddTag("wunnybunnyfollower")
    inst:SetBrain(wunnybunnyfollowerbrain)
    inst._wunny_recruited = true

    if inst._wunny_follower_task == nil then
        inst._wunny_follower_task = inst:DoPeriodicTask(0.5, function(inst)
            TryReacquireLeader(inst)
            TryDeliverToLeader(inst)
        end)
    end
end

local function RecruitWunnyBunnyFollower(inst, giver)
    if inst._wunny_recruited or giver == nil or giver.components.leader == nil then
        return
    end

    SetUpWunnyBunnyFollower(inst)
    giver.components.leader:AddFollower(inst)
    print("[wunny] coelho recrutado com cenoura; leader:",
        tostring(inst.components.follower.leader))
end

-- O stategraph vanilla do rabbit só tem actionhandler pra EAT e GOHOME; sem
-- isso o BufferedAction(ACTIONS.PICK) nunca chega a chamar PerformBufferedAction
-- e o coelho follower fica em loop indo até o sapling/grass tuft e voltando
-- pra Wunny sem nunca coletar. Reaproveita o estado genérico "action" (o
-- mesmo que GOHOME usa) pra rodar o PICK.
AddStategraphPostInit("rabbit", function(sg)
    sg.actionhandlers[GLOBAL.ACTIONS.PICK] = GLOBAL.ActionHandler(GLOBAL.ACTIONS.PICK, "action")
end)

AddPrefabPostInit("rabbit", function(inst)
    if not GLOBAL.TheWorld.ismastersim then
        return
    end

    inst:ListenForEvent("oneat", function(inst, data)
        if data ~= nil and data.food ~= nil and data.food.prefab == "carrot"
            and data.feeder ~= nil and data.feeder:HasTag("wunny") then
            RecruitWunnyBunnyFollower(inst, data.feeder)
        end
    end)

    -- Diagnóstico: confirma se o loot do PICK realmente entra no inventário do
    -- coelho (é o que a brain usa pra decidir entre coletar e entregar).
    inst:ListenForEvent("picksomething", function(inst, data)
        if inst._wunny_recruited then
            print("[wunny] coelho coletou:", data ~= nil and tostring(data.loot) or "nil",
                "| no inventario:",
                tostring(inst.components.inventory ~= nil
                    and inst.components.inventory:FindItem(function() return true end)))
        end
    end)

    -- OnPreLoad roda antes dos dados dos componentes serem aplicados, então o
    -- componente follower já existe quando Follower:OnLoad restaura o vínculo
    -- em cache com a Wunny.
    local old_onpreload = inst.OnPreLoad
    inst.OnPreLoad = function(inst, data)
        if old_onpreload ~= nil then
            old_onpreload(inst, data)
        end
        if data ~= nil and data.wunny_recruited then
            SetUpWunnyBunnyFollower(inst)
            print("[wunny] coelho follower restaurado do save")
        end
    end

    local old_onsave = inst.OnSave
    inst.OnSave = function(inst, data)
        if old_onsave ~= nil then
            old_onsave(inst, data)
        end
        if inst._wunny_recruited then
            data.wunny_recruited = true
        end
    end
end)

-- Paz do exército de coelhos com jogadores (PVE) e aranhas aliadas (regras em wunny_bunnyally.lua).
do
    local BunnyAlly = GLOBAL.require("wunny_bunnyally")
    BunnyAlly.SETTINGS.spare_players = GetModConfigData("bunnies_spare_players") ~= false
    for _, list in ipairs({ BunnyAlly.BUNNIES, BunnyAlly.SPIDERS }) do
        for _, name in ipairs(list) do
            AddPrefabPostInit(name, function(inst)
                if GLOBAL.TheWorld.ismastersim then
                    BunnyAlly.Install(inst)
                end
            end)
        end
    end
    -- Nos dois lados: é o cliente que mostra a opção "Atacar".
    BunnyAlly.InstallTruce(GLOBAL.require("components/combat_replica"))
    AddPrefabPostInit("wunny", BunnyAlly.InstallForceAttackOnly)
end

-- Coelhos sem manias: não andam à toa nem comem do chão (wunny_calmbunnies.lua).
do
    local CalmBunnies = GLOBAL.require("wunny_calmbunnies")
    CalmBunnies.SETTINGS.calm = GetModConfigData("calm_bunnies") ~= false
    CalmBunnies.SETTINGS.ground_food = GetModConfigData("ground_food") == true
    for _, name in ipairs(CalmBunnies.BRAINS) do
        AddBrainPostInit(name, CalmBunnies.Install)
    end
    for _, sg in ipairs({ "bunnyman", "newbunnyman", "everythingbunnyman", "ultrabunnyman" }) do
        AddStategraphPostInit(sg, CalmBunnies.PatchStategraph)
    end
end

-- Relógio de cura da Wanda: o vanilla chama oldager:StopDamageOverTime() sem checar, e só a
-- Wanda tem esse componente. Sem isto, usar o relógio com a Wunny derruba o servidor.
AddPrefabPostInit("pocketwatch_heal", function(inst)
    if inst.components.pocketwatch == nil then
        return
    end
    local _DoCastSpell = inst.components.pocketwatch.DoCastSpell
    inst.components.pocketwatch.DoCastSpell = function(watch, doer, ...)
        if doer == nil or doer.components.oldager ~= nil then
            return _DoCastSpell(watch, doer, ...)
        end
        local health = doer.components.health
        if health == nil or health:IsDead() then
            return
        end
        health:DoDelta(TUNING.POCKETWATCH_HEAL_HEALING, true, watch.prefab)
        local riding = doer.components.rider ~= nil and doer.components.rider:IsRiding()
        GLOBAL.SpawnPrefab(riding and "pocketwatch_heal_fx_mount" or "pocketwatch_heal_fx").entity:SetParent(doer.entity)
        watch.components.rechargeable:Discharge(TUNING.POCKETWATCH_HEAL_COOLDOWN)
        return true
    end
end)

-- Pisca a tecla na barra de atalhos (scripts/widgets/wunny_hotkeybar.lua).
local function FlashHotkey(player, key)
    local bar = player.HUD ~= nil and player.HUD.controls ~= nil and player.HUD.controls.wunny_hotkeybar or nil
    if bar ~= nil then
        bar:Flash(key)
    end
end

-- Tecla R: liga/desliga a "toca-relâmpago" da Wunny (ver scripts/wunny_burrowdash.lua).
-- HasInputFocus() evita disparar enquanto o jogador está
-- digitando no chat/console.
--
-- VIA RPC, pelo mesmo motivo do V e do B logo abaixo: inst.ToggleBurrowDash é definida
-- no master_postinit de wunny.lua, ou seja, só existe na entidade do SERVIDOR. Em
-- servidor local isso passa despercebido porque ThePlayer É a entidade do servidor;
-- num dedicado o ThePlayer do cliente é o replica, onde o campo é nil — a tecla
-- simplesmente não fazia nada e, por causa do "~= nil", também não deixava erro no log.
AddModRPCHandler(modname, "wunny_burrowdash_toggle", function(player)
    -- Validação toda no servidor (Toggle em wunny_burrowdash.lua: nada de ativar em combate):
    -- o cliente pode mandar este RPC à vontade e o pior que consegue é um no-op.
    if player ~= nil and player:HasTag("wunny") and player.ToggleBurrowDash ~= nil then
        player:ToggleBurrowDash()
    end
end)

GLOBAL.TheInput:AddKeyDownHandler(GLOBAL.KEY_R, function()
    local player = GLOBAL.ThePlayer
    if player == nil or (player.HUD ~= nil and player.HUD:HasInputFocus()) then
        return
    end
    if player:HasTag("wunny") then
        FlashHotkey(player, "R")
        SendModRPCToServer(GetModRPC(modname, "wunny_burrowdash_toggle"))
    end
end)

-- Tecla V: SALTO LIVRE — o mesmo pulo do clique direito na parede, mas sem parede
-- nenhuma, na direção em que a Wunny está virada. Pensado para uso constante e em
-- combate, daí ser tecla e não ação de clique: não precisa de alvo, não abre menu e não
-- disputa com o clique de ataque.
--
-- POR QUE RPC E NÃO CHAMAR DIRETO no handler de tecla: em servidor local o ThePlayer É a
-- entidade do servidor e a chamada direta funcionaria. Num servidor dedicado (e este mod
-- é all_clients_require_mod) o cliente só tem o "replica", que não tem sg nem Physics —
-- chamar direto ali não faria nada, ou pior, mexeria numa cópia local e dessincronizaria.
-- O RPC é o único caminho em que o servidor decide.
AddModRPCHandler(modname, "wunny_jumpfree", function(player)
    -- Toda a validação vive no servidor, dentro de TryFreeJump: o cliente pode mandar
    -- este RPC quando quiser, inclusive adulterado, e o pior que consegue é um "false".
    GLOBAL.require("wunny_jumpwall").TryFreeJump(player)
end)

GLOBAL.TheInput:AddKeyDownHandler(GLOBAL.KEY_V, function()
    local player = GLOBAL.ThePlayer
    -- HasInputFocus: sem isto, escrever "voar" no chat sai saltando pela base.
    if player == nil or (player.HUD ~= nil and player.HUD:HasInputFocus()) then
        return
    end
    if player:HasTag("wunny") then
        -- SendModRPCToServer/GetModRPC, e sem GLOBAL: os dois são injetados no ambiente do
        -- modmain (modutil.lua:887 e :906). "SendModRPC" + "MOD_RPC[...]" é a forma do Don't
        -- Starve single-player; no DST a primeira não existe e a segunda é legacy — o
        -- próprio modutil.lua:902 manda usar GetModRPC.
        FlashHotkey(player, "V")
        SendModRPCToServer(GetModRPC(modname, "wunny_jumpfree"))
    end
end)

-- Tecla B: entra/sai da forma de bunnyman SELECIONADA. Quem escolhe a forma é a casa
-- (ação "Sintonizar") ou o seletor (Shift+B) — com cinco formas, uma tecla que ciclasse acabaria
-- ativando a errada no meio de uma luta, que é justamente quando ela é usada.
--
-- Mesmo motivo do salto livre pra ser RPC e não chamada direta: num servidor dedicado o
-- ThePlayer do cliente é só o replica, sem sg nem componentes de servidor.
AddModRPCHandler(modname, "wunny_bunnyform_toggle", function(player)
    -- Validação inteira no servidor (desbloqueio, forma selecionada, estado ocupado):
    -- o cliente pode mandar este RPC à vontade e o pior que consegue é um "false".
    GLOBAL.require("wunny_bunnyform").ToggleForm(player)
end)

-- Escolha feita no seletor. O servidor confere se a forma foi aprendida.
AddModRPCHandler(modname, "wunny_bunnyform_select", function(player, index)
    if player.prefab == "wunny" then
        GLOBAL.require("wunny_bunnyform").SelectForm(player, index)
    end
end)

-- Painel de equipamento dos coelhos: cliques para o servidor, estado para o cliente.
do
    local Outfit = GLOBAL.require("wunny_outfit")
    for name, fn in pairs({ slot = Outfit.ClickSlot, command = Outfit.Command, close = Outfit.Close }) do
        AddModRPCHandler(modname, "wunny_outfit_" .. name, function(player, index)
            if player.prefab == "wunny" then
                fn(player, index)
            end
        end)
    end
    AddClientModRPCHandler(modname, "wunny_outfit_state", function(state)
        local player = GLOBAL.ThePlayer
        local panel = player ~= nil and player.HUD ~= nil and player.HUD.controls ~= nil and player.HUD.controls.wunny_outfitpanel or nil
        if panel ~= nil then
            panel:SetState(state ~= "" and GLOBAL.json.decode(state) or nil)
            if state ~= "" and player.HUD.controls.wunny_orderspanel ~= nil then
                player.HUD.controls.wunny_orderspanel:Hide()
            end
        end
    end)
    Outfit.SetSender(function(player, state)
        SendModRPCToClient(GetClientModRPC(modname, "wunny_outfit_state"), player.userid, state)
    end)
end

-- Ordens para os coelhos (scripts/wunny_orders.lua): botões para o servidor, estado para o cliente.
local ORDERS_KEY = GetModConfigData("orders_key", true) or "G"
do
    local Orders = GLOBAL.require("wunny_orders")
    AddModRPCHandler(modname, "wunny_orders_command", Orders.Command)
    AddModRPCHandler(modname, "wunny_orders_open", function(player)
        if player.prefab == "wunny" then
            Orders.SendState(player)
        end
    end)
    AddClientModRPCHandler(modname, "wunny_orders_state", function(state)
        local player = GLOBAL.ThePlayer
        local panel = player ~= nil and player.HUD ~= nil and player.HUD.controls ~= nil and player.HUD.controls.wunny_orderspanel or nil
        if panel ~= nil then
            panel:SetState(GLOBAL.json.decode(state))
        end
    end)
    Orders.SetSender(function(player, state)
        SendModRPCToClient(GetClientModRPC(modname, "wunny_orders_state"), player.userid, state)
    end)

    for prefab in pairs(Orders.ARMY) do
        AddPrefabPostInit(prefab, function(inst)
            if GLOBAL.TheWorld.ismastersim then
                Orders.Install(inst)
            end
        end)
    end
    for _, sg in ipairs({ "bunnyman", "newbunnyman", "everythingbunnyman", "ultrabunnyman" }) do
        AddStategraphState(sg, Orders.MakeState())
    end

    -- A tropa cava junto com a Wunny (scripts/wunny_burrowarmy.lua). Depois das ordens: o nó da
    -- toca fica acima do delas na árvore.
    local BurrowArmy = GLOBAL.require("wunny_burrowarmy")
    for prefab in pairs(Orders.ARMY) do
        AddPrefabPostInit(prefab, function(inst)
            if GLOBAL.TheWorld.ismastersim then
                BurrowArmy.Install(inst)
            end
        end)
    end
    for _, sg in ipairs({ "bunnyman", "newbunnyman", "everythingbunnyman", "ultrabunnyman" }) do
        AddStategraphPostInit(sg, BurrowArmy.PatchStategraph)
    end
    AddPrefabPostInit("wunny", function(inst)
        if GLOBAL.TheWorld.ismastersim then
            BurrowArmy.InstallLeader(inst)
            Orders.InstallLeader(inst) -- "Continuar andando" e "Me defender"
        end
    end)

    -- Tecla G (ou a escolhida na configuração): painel de ordens. Com Shift, "parar e seguir" na hora.
    GLOBAL.TheInput:AddKeyDownHandler(GLOBAL["KEY_" .. ORDERS_KEY], function()
        local player = GLOBAL.ThePlayer
        if player == nil or player.prefab ~= "wunny" or player.HUD == nil or player.HUD:HasInputFocus() then
            return
        end
        if GLOBAL.TheInput:IsKeyDown(GLOBAL.KEY_SHIFT) then
            FlashHotkey(player, "Shift+" .. ORDERS_KEY)
            SendModRPCToServer(GetModRPC(modname, "wunny_orders_command"), GLOBAL.table.invert(Orders.COMMANDS).follow)
            return
        end
        local controls = player.HUD.controls
        local panel = controls ~= nil and controls.wunny_orderspanel or nil
        if panel ~= nil then
            FlashHotkey(player, ORDERS_KEY)
            if panel.shown then
                panel:Hide()
            else
                -- Os dois painéis ocupam o mesmo lugar.
                if controls.wunny_outfitpanel ~= nil and controls.wunny_outfitpanel.shown then
                    SendModRPCToServer(GetModRPC(modname, "wunny_outfit_close"))
                end
                SendModRPCToServer(GetModRPC(modname, "wunny_orders_open"))
                panel:Show()
            end
        end
    end)
end

GLOBAL.TheInput:AddKeyDownHandler(GLOBAL.KEY_B, function()
    local player = GLOBAL.ThePlayer
    -- HasInputFocus: sem isto, escrever no chat vira coelho no meio da frase.
    if player == nil or (player.HUD ~= nil and player.HUD:HasInputFocus()) then
        return
    end
    if player:HasTag("wunny") then
        if GLOBAL.TheInput:IsKeyDown(GLOBAL.KEY_SHIFT) then
            local selector = player.HUD ~= nil and player.HUD.controls ~= nil and player.HUD.controls.wunny_formselector or nil
            if selector ~= nil then
                FlashHotkey(player, "Shift+B")
                selector:Toggle()
            end
            return
        end
        FlashHotkey(player, "B")
        SendModRPCToServer(GetModRPC(modname, "wunny_bunnyform_toggle"))
    end
end)

-- Tecla H: painel com a lista dos atalhos acima (ver scripts/widgets/wunny_helppanel.lua).
-- R/V/B são AddKeyDownHandler do mod, não CONTROL_* do vanilla, então NÃO aparecem na tela
-- de Controles do jogo e não há de onde consultá-los depois que a tela de seleção de
-- personagem sai. Daí o painel.
--
-- Sem RPC, ao contrário do V e do B: aqui não há nada pra o servidor decidir nem validar,
-- é só um widget desenhado na tela de quem apertou. Mandar RPC pra isso só gastaria banda.
AddClassPostConstruct("widgets/controls", function(self)
    -- prefab em vez de HasTag("wunny"): "controls" é construído uma vez pro jogador local,
    -- e o prefab já está definido nesse ponto nos dois lados. Também evita depender do
    -- shim de tags virtuais ter sido instalado antes da HUD.
    if self.owner == nil or self.owner.prefab ~= "wunny" then
        return
    end
    -- require só aqui dentro: se este arquivo fosse carregado no topo do modmain, ele
    -- rodaria também no servidor dedicado, que não tem os widgets de HUD.
    local WunnyHelpPanel = GLOBAL.require("widgets/wunny_helppanel")
    self.wunny_helppanel = self:AddChild(WunnyHelpPanel(self.owner, ORDERS_KEY))

    -- Barra sempre visível com as teclas. Nos roots do vanilla (e não solta em controls)
    -- para acompanhar o tamanho de HUD escolhido nas opções do jogo.
    local position = GetModConfigData("hotkey_bar", true) -- true: cada jogador usa a escolha dele, não a do servidor
    if position ~= "off" then
        local WunnyHotkeyBar = GLOBAL.require("widgets/wunny_hotkeybar")
        local left = position == "left"
        self.wunny_hotkeybar = (left and self.topleft_root or self.top_root):AddChild(WunnyHotkeyBar(self.owner, left and "left" or "center", ORDERS_KEY, GetModConfigData("hotkey_bar_style", true) == "full"))
    end

    -- Seletor de formas (Shift+B). Existe mesmo com a barra desligada.
    local WunnyFormSelector = GLOBAL.require("widgets/wunny_formselector")
    local on_left = position == "left"
    self.wunny_formselector = (on_left and self.topleft_root or self.top_root):AddChild(WunnyFormSelector(self.owner, on_left, function(index)
        SendModRPCToServer(GetModRPC(modname, "wunny_bunnyform_select"), index)
    end))

    local WunnyOutfitPanel = GLOBAL.require("widgets/wunny_outfitpanel")
    self.wunny_outfitpanel = self.bottom_root:AddChild(WunnyOutfitPanel(self.owner,
        function(index) SendModRPCToServer(GetModRPC(modname, "wunny_outfit_slot"), index) end,
        function(index) SendModRPCToServer(GetModRPC(modname, "wunny_outfit_command"), index) end,
        function() SendModRPCToServer(GetModRPC(modname, "wunny_outfit_close")) end))

    local WunnyOrdersPanel = GLOBAL.require("widgets/wunny_orderspanel")
    self.wunny_orderspanel = self.bottom_root:AddChild(WunnyOrdersPanel(self.owner,
        function(index) SendModRPCToServer(GetModRPC(modname, "wunny_orders_command"), index) end))
end)

GLOBAL.TheInput:AddKeyDownHandler(GLOBAL.KEY_H, function()
    local player = GLOBAL.ThePlayer
    -- HasInputFocus: sem isto, escrever "hoje" no chat abre e fecha o painel.
    if player == nil or player.HUD == nil or player.HUD:HasInputFocus() then
        return
    end
    local panel = player.HUD.controls ~= nil and player.HUD.controls.wunny_helppanel or nil
    if panel ~= nil then
        FlashHotkey(player, "H")
        panel:Toggle()
    end
end)

-- AddPrefabPostInit("butterflywings", function(inst)
--     inst:AddComponent("edible")
--     inst.components.edible.foodtype = FOODTYPE.GOODIES
--n funciona
-- end)

local DidSkinnerPostInit = false
AddComponentPostInit("skinner", function(self, inst)
    -- Only do this if we haven't done this
    if DidSkinnerPostInit then return end
    DidSkinnerPostInit = true

    -- Make sure skinner is loaded first before attempting this
    local SetSkinsOnAnim_prev = GLOBAL.SetSkinsOnAnim
    GLOBAL.SetSkinsOnAnim = function(anim_state, prefab, base_skin, clothing_names, skintype, ...)
        if prefab == "wunny" and skintype ~= "ghost_skin" then
            skintype = "normal_skin"
        end
        return SetSkinsOnAnim_prev(anim_state, prefab, base_skin, clothing_names, skintype, ...)
    end
end)

-- A Wunny herda tanto o "dogrider" (Walter/Woby, badge de fome do Woby) quanto
-- o "strongman" (Wolfgang, badge de mightiness). O jogo vanilla nunca espera os
-- dois badges no mesmo personagem, então ambos caem na mesma posição
-- (column5, 20, 0) e ficam sobrepostos. Reposiciona o badge do Woby pra baixo
-- do badge de mightiness só pra Wunny.
AddClassPostConstruct("widgets/statusdisplays", function(self)
    if self.owner ~= nil and self.owner.prefab == "wunny" and self.pethungerbadge ~= nil then
        self.pethungerbadge:SetPosition(self.column5, -20, 0)
    end
end)


-- local containers_widgetsetup_custom = containers.widgetsetup

-- AddPrefabPostInit("world_network", function(inst)
--     if containers.widgetsetup ~= containers_widgetsetup_custom then
--         OVERRIDE_WIDGETSETUP = true
--         local containers_widgetsetup_base2 = containers.widgetsetup
--         function containers.widgetsetup(container, prefab)
--             containers_widgetsetup_base2(container, prefab)
--             if container.type == "bunnypack" then
--                 container.type = "pack"
--             end
--         end
--     end

-- end)
-- Add mod character to mod character list. Also specify a gender. Possible genders are MALE, FEMALE, ROBOT, NEUTRAL, and PLURAL.
local function NewQuickAction(inst, action)
    -- if action.target ~= nil and action.target.prefab == "berrybush_juicy" then return "dojostleaction" end
    -- local quick = false
    -- if inst and inst:HasTag("wunny") then
    --     quick = true
    -- end
    -- if quick then
    --     return "doshortaction"
    -- else
    --     return "dolongaction"
    -- end

    if inst and inst:HasTag("wunny") then
        return "doshortaction"
    end

    return (inst.replica.rider ~= nil and inst.replica.rider:IsRiding() and "dolongaction")
        or (action.target:HasTag("jostlepick") and "dojostleaction")
        or (action.target:HasTag("quickpick") and "doshortaction")
        or (inst:HasTag("fastpicker") and "doshortaction")
        or (inst:HasTag("quagmire_fasthands") and "domediumaction")
        or "dolongaction"
end

-- AddStategraphActionHandler("wilson", ActionHandler(ACTIONS.PICK, NewQuickAction))
-- AddStategraphActionHandler("wilson", ActionHandler(ACTIONS.TAKEITEM, NewQuickAction))
-- AddStategraphActionHandler("wilson", ActionHandler(ACTIONS.HARVEST, NewQuickAction))
-- AddStategraphActionHandler("wilson_client", ActionHandler(ACTIONS.PICK, NewQuickAction))
-- AddStategraphActionHandler("wilson_client", ActionHandler(ACTIONS.TAKEITEM, NewQuickAction))
-- AddStategraphActionHandler("wilson_client", ActionHandler(ACTIONS.HARVEST, NewQuickAction))

-- local function GetGameMode(game_mode)
--     return GAME_MODES[game_mode] or GameModeError(game_mode)
-- end

-- function IsRecipeValidInGameMode(game_mode, recipe_name)
--     local invalid_recipes = GetGameMode(game_mode).invalid_recipes
--     return not table.contains(invalid_recipes, recipe_name)
-- end

-- function GetValidRecipe(recname)
--     if not IsRecipeValidInGameMode(TheNet:GetServerGameMode(), recname) then
--         return
--     end
--     local rec = AllRecipes[recname]
--     return rec ~= nil and not rec.is_deconstruction_recipe and (rec.require_special_event == nil or IsSpecialEventActive(rec.require_special_event)) and rec or nil
-- end

--------------------------------------------------------------------------
--[[ Transformacao em bunnyman: estados e bloqueios no SGwilson ]]
--------------------------------------------------------------------------
-- O remendo e' ADITIVO de proposito: acrescenta estados novos e REDIRECIONA
-- handlers, em vez de reescrever corpo de estado vanilla (o "attack" do SGwilson
-- sozinho tem ~200 linhas e e' mexido a cada patch do jogo).
--
-- GLOBAL.require porque wunny_bunnyform.lua roda no ambiente global (e' required
-- por prefabs/wunny.lua), nao no ambiente do modmain.
AddStategraphPostInit("wilson", function(sg)
    -- Cada handler vanilla é EMBRULHADO: a Wunny ganha a ação rápida e todo o resto
    -- (outros personagens, casos que não valem pra ela) cai no handler original. Não
    -- copiar o corpo vanilla para cá: ele muda a cada patch do jogo.
    local function WrapForWunny(action, hungermult, condition)
        local original = sg.actionhandlers[action]
        if original == nil then
            return
        end
        sg.actionhandlers[action] = GLOBAL.ActionHandler(action, function(inst, act, ...)
            if inst:HasTag("wunny") and (condition == nil or condition(inst, act)) then
                inst.components.hunger:DoDelta(TUNING.WUNNY_QUICK_ACTION_HUNGER * hungermult)
                return "doshortaction"
            end
            return original.deststate(inst, act, ...)
        end, original.condition)
    end

    WrapForWunny(GLOBAL.ACTIONS.PICK, 1)
    WrapForWunny(GLOBAL.ACTIONS.TAKEITEM, 1, function(inst, act)
        return act.target ~= nil and act.target.takeitem ~= nil
    end)
    WrapForWunny(GLOBAL.ACTIONS.HARVEST, 1)
    WrapForWunny(GLOBAL.ACTIONS.COOK, 1)
    WrapForWunny(GLOBAL.ACTIONS.REPAIR, 1)
    WrapForWunny(GLOBAL.ACTIONS.MANUALEXTINGUISH, 1)
    WrapForWunny(GLOBAL.ACTIONS.SHAVE, 1)
    WrapForWunny(GLOBAL.ACTIONS.HEAL, 1)
    WrapForWunny(GLOBAL.ACTIONS.FEED, 1)
    WrapForWunny(GLOBAL.ACTIONS.BUILD, 2)
    WrapForWunny(GLOBAL.ACTIONS.MURDER, 1)

    -- EAT é diferente: o vanilla decide se dá pra comer (nil = não dá); só depois disso
    -- a Wunny troca "eat" por "quickeat". Os estados "float_*" (nadando) ficam como estão.
    local original_eat = sg.actionhandlers[GLOBAL.ACTIONS.EAT]
    if original_eat ~= nil then
        sg.actionhandlers[GLOBAL.ACTIONS.EAT] = GLOBAL.ActionHandler(GLOBAL.ACTIONS.EAT, function(inst, act, ...)
            local state = original_eat.deststate(inst, act, ...)
            if state ~= nil and inst:HasTag("wunny") then
                inst.components.hunger:DoDelta(TUNING.WUNNY_QUICK_ACTION_HUNGER)
                return state == "eat" and "quickeat" or state
            end
            return state
        end, original_eat.condition)
    end
    -- sg.actionhandlers[GLOBAL.ACTIONS.FERTILIZE] = GLOBAL.ActionHandler(GLOBAL.ACTIONS.FERTILIZE, function(inst, action)
    --     return (action.target ~= nil and action.target ~= inst and "doshortaction")
    --         or (action.invobject ~= nil and action.invobject:HasTag("slowfertilize") and "fertilize")
    --         or "fertilize_short"
    -- end)
end)

-- Estados do salto de parede. Tem que vir DEPOIS do bloco acima (que reescreve
-- sg.actionhandlers sem encadear) e ANTES do bunnyform (que embrulha todos os handlers
-- para desviá-los na forma, e precisa achar este já registrado).
AddStategraphPostInit("wilson", function(sg)
    GLOBAL.require("wunny_jumpwall").PatchStategraph(sg)
    GLOBAL.require("wunny_burrowdash").PatchStategraph(sg)
end)

-- IMPORTANTE: o patch da forma bunnyman tem que vir DEPOIS do bloco acima. Aquele
-- bloco reescreve sg.actionhandlers[...] direto, sem encadear o handler anterior, então
-- se o bunnyform for aplicado antes ele é simplesmente apagado para PICK/HARVEST/
-- BUILD/COOK/etc. O bunnyform encadeia o handler antigo, então nesta ordem os dois
-- convivem: fora da forma vale o handler da Wunny normal, dentro vale o da forma.
AddStategraphPostInit("wilson", function(sg)
    GLOBAL.require("wunny_bunnyform").PatchStategraph(sg)
end)

AddStategraphPostInit("wilson_client", function(sg)
    GLOBAL.require("wunny_bunnyform").PatchClientStategraph(sg)
end)

-- AddStategraphPostInit("wilson", ActionHandler(ACTIONS.TAKEITEM, NewQuickAction))
-- AddStategraphPostInit("wilson", ActionHandler(ACTIONS.HARVEST, NewQuickAction))
-- AddStategraphPostInit("wilson_client", ActionHandler(ACTIONS.PICK, NewQuickAction))
-- AddStategraphPostInit("wilson_client", ActionHandler(ACTIONS.TAKEITEM, NewQuickAction))
-- AddStategraphPostInit("wilson_client", ActionHandler(ACTIONS.HARVEST, NewQuickAction))
GLOBAL.package.loaded["stategraphs/SGwilson"] = nil

-- Depois de todos os nomes: põe "Wunny's" no nome dos itens próprios dela (pesquisa do menu)
modimport("wunny_comforts.lua") -- itens recusados e abraço; depois dos painéis acima
modimport("wunny_twinshrine.lua") -- duplicar itens por sanidade, vida e ouro
modimport("wunny_chests.lua") -- baús de 12 e 15 espaços
modimport("wunny_homecoming.lua") -- ninguém fica perdido; a amizade dura entre as sessões
GLOBAL.require("wunny_travel").enabled = GetModConfigData("troop_travel") ~= false -- a tropa atravessa a escada com ela
modimport("wunny_nearcraft.lua") -- fabricar com os baús por perto
modimport("wunny_craftfaces.lua") -- rostos dos personagens no menu de fabricar
modimport("wunny_fairloot.lua") -- destruir devolve conforme o que foi pago
modimport("wunny_depot.lua") -- toca que junta os baús numa janela
modimport("wunny_movesack.lua") -- mudar construções de lugar
modimport("wunny_nearglow.lua") -- mostrar quais estão no alcance (depois do nearcraft)
modimport("wunny_teamstatus.lua") -- vida, fome e sanidade dos outros jogadores
modimport("wunny_plans.lua") -- planos de construção em azul
modimport("wunny_woby.lua") -- formas do Woby
modimport("wunny_farm.lua") -- casa de criação de coelhos
GLOBAL.require("wunny_carry").CARRY.hat = GetModConfigData("carry_bunnies") == "hat"
modimport("wunny_itemnames.lua")
modimport("wunny_itemicons.lua")

AddModCharacter("wunny", "MALE", skin_modes)
