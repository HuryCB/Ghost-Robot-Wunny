# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Don't Starve Together (DST) character mod adding **Wunny**, a rabbit-like character whose kit deliberately
reimplements abilities from most of the vanilla DST cast (Wilson's beard, WX-78's
battery/charge system, Wickerbottom's books, Wortox's soul mechanics, Wormwood, Walter's slingshot/Woby,
Wurt's merm stuff, Warly's cooking, Winona's structures, etc.) plus an original "bunny army" companion
system (bunnyman variants, bunny houses, a bunny king). This is a data/script mod for the game, not a
standalone application — there is no build system, package manager, or test suite. Lua files are loaded
directly by the DST engine at runtime.

## Running / testing changes

There is no compiler or test runner for this project. To verify a change:
1. The mod folder must live under DST's `mods/` directory (it already does — this *is* that folder).
2. Launch Don't Starve Together, enable the mod, and load a save/host a server with Wunny as the character.
3. Watch the in-game console / `mods_log.txt` (or the client/server log) for Lua errors — this is the
   primary feedback loop, there's no static analysis step.
4. `print()` statements are used throughout the existing code (e.g. `wunny.lua`) as ad-hoc debug logging;
   follow that convention when adding temporary diagnostics rather than introducing a new logging system.

### Reference: vanilla game scripts

The mod frequently reimplements or calls into vanilla DST component/API behavior. When touching game logic,
verify method signatures, event names, and component semantics against the actual shipped game scripts
rather than assuming — DST's modding API has no official docs site. The vanilla scripts can be extracted
from the game install's data bundle:
`<DST install>/data/databundles/scripts.zip` → unzip to get `scripts/scripts/**/*.lua`
(components, prefabs for every vanilla character, stategraphs, brains, etc.). Comparing the mod's
reimplementation of a vanilla character's ability against that character's own vanilla prefab file
(e.g. `prefabs/walter.lua`, `prefabs/wx78.lua`, `prefabs/willow.lua`) is the fastest way to catch copy-paste
mistakes.

## Architecture

### Entry points
- **`modinfo.lua`** — mod metadata (name, version, API version, DST-only compatibility, server tags).
- **`modmain.lua`** (~1500 lines) — the mod's single entry point. Contains, in rough order:
  - `PrefabFiles` — the list of prefab script files (from `scripts/prefabs/`) the engine should load.
    A file must be listed here to be registered as a prefab, even if the `.lua` file exists.
  - `Assets` — global asset preloads (textures/atlases/anims) needed outside individual prefab files.
  - Recipe definitions (`AddRecipe` / `AddRecipe2`) for Wunny's custom items/structures/transmute recipes.
  - `AddPrefabPostInit`, `AddComponentPostInit`, `AddStategraphPostInit` hooks that patch vanilla
    prefabs/components/stategraphs (e.g. patching `world_network`, `rabbithole`, the `skinner` component,
    build-action speed for Wunny specifically via `inst:HasTag("wunny")` checks in stategraph action
    handlers).
  - `STRINGS.CHARACTERS.WUNNY = require "speech_wunny"` — wires up the character's speech strings.
  - `AddModCharacter("wunny", "MALE", skin_modes)` at the very end — registers Wunny as a playable character.

### Character logic
- **`scripts/prefabs/wunny.lua`** (~2300 lines) — the character itself. This is the most important and most
  frequently touched file. It composes ability blocks lifted from many vanilla characters (WX-78 charge
  system, Walter sanity-from-damage, Willow-style fire sanity aura, book/research bonuses, etc.) into one
  prefab. Because of this, bugs are often "leftover from the source character" — a variable, tag, or
  multiplier copied from the original ability that doesn't match Wunny's context. When editing behavior
  here, check whether the surrounding code is a near-verbatim port of a vanilla character function before
  assuming it's original.
  - A `DoPeriodicTask` in the character's fn (runs every 0.2s) scans nearby entities via
    `TheSim:FindEntities` to detect nearby bunny-army units, research/craft stations, etc., and mutate them
    (befriend, apply/remove tags, adjust builder bonuses). This loop uses `if/elseif` chains keyed on
    `v.prefab` — when adding a new case, add it as another `elseif` branch; do not `break` out of the
    `for k, v in pairs(ents)` loop from inside a single-entity branch, since that aborts the scan for every
    other entity found that tick, not just the current one.
  - Some behavior is deliberately intensified beyond vanilla tuning (e.g. `wunnypickaxecane.lua`'s
    `TUNING.MULTITOOL_AXE_PICKAXE_EFFICIENCY * 20`) — don't "fix" these back to vanilla values without
    confirming with the user first, they can be intentional power budget choices for this character.

### The 63-tag limit (read before adding any tag to Wunny)
The engine serializes each entity's tag list with a 6-bit counter — **63 tags maximum**. Because Wunny
carries most of the cast's kit plus the `onactivate` effect of all 12 vanilla skill trees, she blew past
it (91 tags), which corrupted her netvar stream and crashed every client in `inventorybar.lua:435`
(`attempt to index local 'inventory' (a nil value)`) — the visible error is nowhere near the cause.

`scripts/wunny_virtualtags.lua` fixes this. Only 6 call sites in the whole game use `entity:HasTag`
(C++ direct); the other ~5000 go through the Lua `EntityScript:HasTag`, so the module shims
`HasTag`/`HasAllTags`/`HasAnyTag`/`AddTag`/`RemoveTag`/`AddOrRemoveTag` **on the Wunny instance** and
serves 41 tags from a plain Lua table instead of a network slot. `VirtualTags.Install(inst)` is the first
statement of `common_postinit`, so it intercepts tags from `common_postinit`, from components added in
`master_postinit`, and from `wunnyskilltree.lua`. It must stay in `common_postinit` (both sides): the
client never runs the skill tree, so the preset in `Install` is what replication used to provide — without
it `builder_replica.lua` would hide half the crafting menu.

**When adding a tag to Wunny, decide whether it can be virtual:**
```
grep -rn '"minhatag"' scripts/ | grep -vE 'HasTag|AddTag|RemoveTag'
```
If it shows up in a `TheSim:FindEntities`/`FindEntity` call or in a `*_TAGS = {...}` table feeding one,
the tag **must stay real** — C++ tag filtering can't see virtual tags. Same if the tag is toggled at
runtime across the client/server boundary. Otherwise add it to `VIRTUAL` in `wunny_virtualtags.lua`.
Tags deliberately kept real are listed with their reason in that file's header.

Virtual tags are stored under both the string and `hash(tag)`: on clients an item's required tag arrives as a
net_hash, so `HasTag` receives a number. Forgetting that lets the server accept an item the client refuses to equip.

`wunny_catapult/spotlight/battery_*` prefabs are **generated** from the game's current Winona code by
`tools/gen_machines.py "<game>/data/databundles/scripts.zip"`: never edit them by hand, rerun it after a game update
that touches Winona (it asserts when a piece moved). What differs (range, damage, fuel, royal versions, one-click
pickup) lives in `scripts/wunny_machines.lua`; names and recipes in the root `wunny_machines.lua`. Never
register a prefab name the game already uses (a shared `winona_spotlight_head` broke every Winona's spotlight).

### The bunny army / companion system
`scripts/prefabs/` contains a large family of bunny-themed companion prefabs beyond Wunny itself:
bunnyman variants (`bunnyman`, `newbunnyman`, `daybunnyman`, `dwarfbunnyman`, `everythingbunnyman`,
`ultrabunnyman`, `shadowbunnyman`), their matching houses (`*bunnyhouse.lua`), a `bunnyking` +
`bunnykingmanager` + `bunnykinghouse` (a leader/upgrade system, parallel to vanilla's Pig King), and
`wunnywalrus` (a walrus-form companion with its own brain in `scripts/brains/wunnywalrusbrain.lua`).
Matching stategraphs live in `scripts/stategraphs/SG*.lua` and brains in `scripts/brains/`.
`scripts/wunny_globalfunctions.lua` holds shared helper functions used across these prefabs. It is required
as `require("wunny_globalfunctions")` — module names are resolved against `scripts/` as a root, never as
relative file paths (`require("../...")` breaks once other mods change the shared `package.path`), and the
`wunny_` prefix keeps it out of the globally shared `package.loaded` namespace other mods also write to.

**Armor on the bunnies.** The army uses the anim bank `wunny_manrabbit` (`anim/wunny_manrabbit.zip`), a copy of
the vanilla `manrabbit` bank with a `swap_body` element added over the torso, so vanilla armors show up when
equipped and vanish when they break. Regenerate it with `tools/gen_bunny_armor_anim.py` after a game update that
changes the `manrabbit_*` anims. New army prefabs should use this bank and list the zip in their assets.

**Peace with allied spiders.** `scripts/wunny_bunnyally.lua` keeps bunnies and spiders that belong to a player
(or any small spider while a Webber is in the world) from fighting, in both directions. Add new army prefabs to
`BUNNIES` there.

### Custom gear
Wunny-specific tools/structures live alongside the character files in `scripts/prefabs/`:
`wunnyaxecane`, `wunnypickcane`, `wunnypickaxecane(lantern)` (multitools), `wunnyslingshot` (a Walter-style
slingshot; `wunnyslingshotcopy.lua` is an unfinished duplicate, not wired into `PrefabFiles` — leave it
alone unless asked to finish it), `wunnyicebox`, `wunnyrabbithouse`, and a set of Winona-styled structures
(`wunny_catapult`, `wunny_spotlight`, `wunny_battery_low`, `wunny_battery_high`). They have
their own builds and icons (see below). Logic comparing recipe/prefab names must go through `Machines.Is`/`IsBattery`,
which know the common and royal versions, the kits and the placers.

### Speech
**`scripts/speech_wunny.lua`** (~3000 lines) — the full `STRINGS.CHARACTERS.WUNNY` speech table (examine
lines, action failure strings, etc.), required by every vanilla and modded action/item Wunny can interact
with. Missing keys here surface as nil-string errors at the point the game tries to display that specific
line, not at load time, so they're easy to miss without in-game testing of the specific action.

## Aparência com rei coelho

`scripts/wunny_royal.lua` só cuida do visual (os bônus continuam em `wunny_globalfunctions.lua` e em `prefabs/wunny.lua`). Os builds `anim/royal_*` saem de `tools/gen_royal_art.py`; `anim/wunny.zip`, `wunny_beardlord.zip` e `wunny_royal*.zip` saem de `tools/gen_wunny_art.py`, que lê a arte original dela no commit ab34e1a. Não editar à mão. Build novo de bunnyman precisa de entrada em `VARIANTS` (script), em `ROYAL_BUILD` e em `Assets` no modmain. Durante o construtor do prefab `inst.prefab` ainda é nil: por isso o build royal é deduzido do build atual.

## Equipar bunnymen

`scripts/wunny_outfit.lua` (servidor) + `widgets/wunny_outfitpanel.lua` (cliente). A ação `WUNNY_OUTFIT` usa o único slot de coletor `("SCENE", "trader")` do mod: ação nova sobre `trader` entra nele. Todo item vestido passa por `Outfit.Wear`, que devolve o antigo a quem deu. Com o painel aberto, `wunny_outfitclick.lua` desvia o shift + clique para `WearItem`. O dano com arma (golpe dele + metade da arma) está em `wunny_bunnyweapon.lua`.

## Ordens para os coelhos

`scripts/wunny_orders.lua` (servidor) + `widgets/wunny_orderspanel.lua` (cliente); a ordem dos botões é a de `COMMANDS`. `Install` põe o nó de obediência no topo da árvore de cada prefab de `ARMY` e o estado `wunny_order` entra nos quatro stategraphs pelo modmain: coelho novo precisa estar em `ARMY` e, se tiver stategraph próprio, na lista do modmain. Serviços se somam em `order.jobs` (`AddWork`/`RemoveWork`). "Atacar" é um estado (`prefs.attack`): `scripts/wunny_attackmode.lua` escolhe os alvos e desliga o pânico de chefe e a esquiva. Serviço novo é uma função em `FIND` que devolve `{ target ou pos, anim, fn, valid }`.

"Continuar andando" (`Keeps`, `UpdateKeep`, `Settle`) mantém a ordem acesa: a `LEAVE_DIST` do lugar todos largam e a seguem, e recomeçam onde ela parar; ordem parada (`IsPaused`) deixa cavar junto. "Me defender" está em `scripts/wunny_defend.lua`: anão, sombrio e ultra não caçam monstros por conta própria, então é ele que os manda contra quem escolheu a Wunny. `COMMANDS` só cresce no fim: o índice vai pela rede.

Armadilhas: bunnyman cochila de dia (a ordem acorda); criatura bloqueia plantio (`IgnoringArmy`); a distância de chegada tem de ser maior que a soma dos raios físicos.

## Pacote do exército

`wunny_bunnykit.lua` (modimport no modmain) concentra números (`TUNING.WUNNY_KIT`), receitas, nomes e janelas de baú; os prefabs são `wunny_bunnygear.lua` (armaduras, bastão), `wunny_bunnystructures.lua` (torre, armaria, comedouro, lampião, enfermaria) e `wunny_guardbunnyman.lua` (reaproveita o fn do everythingbunnyman). Presentes e pagamento do rei: `scripts/wunny_kinggifts.lua`. Builds e ícones saem de `tools/gen_bunnykit_art.py`; não editar à mão.

O comedouro adianta o timer `Spawner_SpawnDelay` das casas cujo filho passa em `Outfit.IsArmyPrefab`. O guarda não está na lista de recrutamento de `wunny.lua` nem em `ARMY` de propósito: ele não segue ninguém.

A enfermaria tem dois lados: a tenda guarda o remédio e cura (`wunny_bunnystructures.lua`); o coelho decide ir (`scripts/wunny_clinic.lua`, nó na árvore dele, logo abaixo das ordens, que cedem a vez enquanto ele se trata).

O ringue segue a mesma divisão: vagas e cenouras no prefab, treino e nível do coelho em `scripts/wunny_training.lua` (nível salvo no coelho; aplicado no `OnPreLoad`, antes de a vida salva entrar). O altar guarda uma única bênção por mundo (`TheWorld._wunny_shrine`) e o efeito está em `scripts/wunny_blessing.lua`. A horta é a casa do `wunny_gardenerbunnyman`, cujo trabalho todo está em `scripts/brains/wunny_gardenerbrain.lua`; ele não aduba nem colhe gigantes de propósito. Bomba e coelhinhos-isca: `prefabs/wunny_carrotbomb.lua`.

Torre, armaria, comedouro e horta usam as animações dos merms com peças próprias, desenhadas em `tools/gen_bunny_structures_art.py` (peças de qualquer tamanho vão para uma folha extra do build). Mudou a silhueta, confira a neve: `Parts.snow` cria o símbolo `wunny_snow`, ligado por `snow = true` em `wunny_bunnystructures.lua`.

Ordem dos nós na árvore de cada coelho, de cima para baixo: toca, ordens, enfermaria, ringue, cérebro original. Depende da ordem dos `AddPrefabPostInit`: quem instala por último fica em cima.

## Toca-relâmpago

Tudo em `scripts/wunny_burrowdash.lua` (tempos em `SETTINGS`, dois estados do SGwilson só no servidor) e `prefabs/wunny_burrowdash_fx.lua`. O monte com orelhas e os torrões têm animação própria, gerada por `tools/gen_burrow_art.py`. Para ver em câmera lenta, desacelere servidor e cliente juntos, senão a animação do cliente termina antes.

A tropa cava junto por `scripts/wunny_burrowarmy.lua`: só mergulha quem está livre (`CanDive`), e embaixo ninguém arranja briga. Não existe "rede de tocas" para a tropa de propósito: o componente `follower` do jogo já traz os seguidores (medido: a 170 unidades, 0,1 s para reaparecer perto e 2 a 3 s para encostar).

## Itens que copiavam a arte de outros

Geladeira, estilingue, bengalas e máquinas da Winona têm builds próprios, gerados por `tools/gen_bunny_copies_art.py` (animações do jogo, desenho novo). Zip, bank e placer precisam de nome próprio: com o nome do jogo eles substituem o original para todo mundo. As receitas com `product` de outro personagem (lança da Wigfrid, Bernie, casas dos merms...) entregam o item original, com a arte original.

## Fome e dano da Wunny

Opções `wunny_hunger`, `hunger_costs` e `wunny_damage`: `wunny_balance.lua` (raiz) põe os números em TUNING e `scripts/wunny_balance.lua` cuida do dano (reduzido só fora das formas; `UpdateFrailty` o atualiza) e da fome máxima do save, que é guardada pronta: mudou a base, `GetSavedMax` soma a diferença.

## Altar de Sacrifício

Opções `sacrifice`, `sacrifice_growth` e `sacrifice_gain` (`wunny_sacrifice.lua` na raiz: receita, RPCs e janela). Regras em `scripts/wunny_sacrifice.lua`; atributo novo é uma entrada no FIM de `KINDS` (a janela e a mensagem usam a posição; o save usa o `id`). `how`: `up` soma, `down` reduz o que resta, `max` pontos no máximo, `day` pontos por dia de jogo.
- Os máximos salvos pelo jogo já incluem os pontos: `applied` guarda quanto foi somado, e `Apply` só mexe na diferença. Chame `Apply` depois de mudar níveis, `GAIN` ou `ENABLED`.
- Morta, os máximos não mudam; `ms_respawnedfromghost` aplica o que faltou.
- O altar usa o `activatable` do próprio jogo. Arte em `tools/gen_sacrifice_art.py`.

## Automação

- **Estação de robôs** (`wunny_dronehub.lua`, opção `drones`): regras do que pegar e em qual baú em `scripts/wunny_dronerules.lua`, voo em `scripts/components/wunny_dronehub.lua`. O item nunca sai do mundo enquanto voa. Longe dos jogadores não há robô: a estação guarda um item por vez.
- **Roda de Coelho** (`wunny_wheel.lua`, opção `wheel`): bateria do circuito da Winona; sem cenoura dorme e recupera até 25%. Entra na rede por `Machines.AddKind`.
- **Canhão** (`wunny_cannon.lua`, opção `cannon`): números, estados e voo em `scripts/wunny_cannonrules.lua`; a mira do cliente em `scripts/wunny_cannonaim.lua`.
- Arte em `tools/gen_automation_art.py`. Rodar `gen_bunnykit_art.py` regrava todos os zips: os de conteúdo igual mudam só na data, restaure-os.
- **Esteira** (`wunny_belt.lua`, opção `belt`): números, sentido, curva e transporte em `scripts/wunny_belts.lua`. O item continua no mundo e é empurrado; `item.wunny_onbelt` avisa a estação para não mexer. `Suggest` escolhe o sentido e vale igual no cliente (prévia) e no servidor. Arte e animação em `tools/gen_belt_art.py`; a velocidade do desenho acompanha `SPEED`.
- **Braço** (`wunny_arm.lua`, opção `arm`): regras em `scripts/wunny_arms.lua`; máquina que come de um espaço próprio entra em `Arms.FED`. Arte em `tools/gen_arm_art.py`.
- **Automação robótica** (`wunny_robotics.lua`, opção `automation_look`): as mesmas regras com outra aparência. Esteira, braço e roda têm uma lista `LOOKS` no prefab; estações entram em `VERSIONS` de `scripts/wunny_dronerules.lua`. Arte em `tools/gen_robot_art.py` (uma `Skin` por aparência). Regra nova vale para as duas.
- **Coisas do próprio jogo** (`wunny_vanilla.lua`): só por cima, com `AddPrefabPostInit`. Nunca crie em `scripts/prefabs` um arquivo com o nome de um do jogo: ele esconde o original para todos os jogadores, mesmo fora de `PrefabFiles`.
- `inst.prefab` ainda é nil dentro do construtor do prefab e dos componentes que ele adiciona: passe a versão por fora.

## Coisas que já custaram uma partida

- **Estado no cliente.** Quem entra na partida de outro só manda a ação ao servidor por `PerformPreviewBufferedAction`, dentro de um estado do `SGwilson_client`. Um actionhandler de cliente que devolve nil cancela a ação em silêncio (na forma de bunnyman ela não atacava). Teste ação nova com um cliente de verdade, não só no servidor.
- **Lealdade** (`scripts/wunny_homecoming.lua`, opção `loyal_bunnies`): seguidor da Wunny não expira, volta quando ela revive e vem com "Parar e seguir" (`Home.Recall`).
- **Porta das casas** (`CheckDoor`, no mesmo arquivo): a hora de sair (`ShouldBeOut`) tem de ser a mesma em que o cérebro dele não quer entrar. Bunnyman novo com outro horário precisa entrar ali.
- **Bolsa da barba** (`wunny_beardbag.lua`, opção `beard_bag`): `beard_sack_1..3` só aceitam comida e estão sempre abertas, então entram em toda lista de baús abertos. A comida "sumia" lá pelo shift + clique.
- **Woby**: busca sozinho o que está no chão (habilidade do Walter). O que a Wunny larga de propósito fica marcado (`_wunny_leftbehind`, `wunny_woby.lua`) e ele deixa; a marca não é salva.
