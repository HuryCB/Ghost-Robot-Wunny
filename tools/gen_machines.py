"""Gera as máquinas da Wunny a partir do código atual das da Winona. O que muda nelas está em scripts/wunny_machines.lua.

Uso: python tools/gen_machines.py "<pasta do jogo>/data/databundles/scripts.zip"
Rode de novo quando uma atualização do jogo mexer na Winona. Se uma troca não achar o que esperava, a ferramenta para
e diz qual: é sinal de que o jogo mudou aquele pedaço e a troca precisa ser revista.
"""
import os
import re
import sys
import zipfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
HEADER = """-- GERADO por tools/gen_machines.py a partir de prefabs/winona_%s.lua do jogo. Não edite: mude scripts/wunny_machines.lua
-- ou a ferramenta. K é a versão da máquina (comum ou real).
local Machines = require("wunny_machines")

local function Make(K)
"""
FOOTER = """
end

local list = {}
for _, K in ipairs(Machines.LIST.%s) do
	for _, prefab in ipairs({ Make(K) }) do
		table.insert(list, prefab)
	end
end
return unpack(list)
"""


def port(kind, text):
    me = "winona_" + kind

    def sub(pattern, new, count=None, flags=0):
        nonlocal text
        text, n = re.subn(pattern, new, text, flags=flags)
        assert n and (count is None or n == count), (kind, pattern, n)

    text = text.replace("\r", "")
    # as peças do jogo que continuam sendo as dele: bancos de animação, projétil, faíscas, cacos, nomes de rede
    sub(r'Asset\("ANIM", "anim/%s\.zip"\),' % me, r'\g<0>\n\tAsset("ANIM", "anim/" .. K.name .. ".zip"),')
    sub(r'SetBuild\("%s"\)' % me, "SetBuild(K.name)")
    sub(r'(OverrideSymbol\([^,\n]+, )"%s"(, (?!"dummy"))' % me, r"\1K.name\2") if kind.startswith(("bat", "spot")) else None
    sub(r'SetIcon\("%s\.png"\)' % me, 'SetIcon(K.name .. ".tex")', 1)
    sub(r'SpawnPrefab\("%s"' % me, "SpawnPrefab(K.name", 1)
    sub(r'SpawnPrefab\("%s_item"' % me, 'SpawnPrefab(K.name .. "_item"', 1)
    sub(r'SetPrefabNameOverride\("%s"\)' % me, "SetPrefabNameOverride(K.name)", 1)
    sub(r'^(\s*)"%s(_item|_head)?",$' % me, r'\1K.name .. "\2",', flags=re.M)
    if kind == "spotlight":
        sub(r'SpawnPrefab\("winona_spotlight_head"\)', 'SpawnPrefab(K.name .. "_head")', 1)
        sub(r'parent\.prefab == "winona_spotlight"', "parent.prefab == K.name", 1)
        sub(r"TUNING\.SKILLS\.WINONA\.SPOTLIGHT_RADIUS2|TUNING\.WINONA_SPOTLIGHT_RADIUS", r"\g<0> * K.RADIUS")
        sub(r"TUNING\.SKILLS\.WINONA\.SPOTLIGHT_MAX_RANGE2|TUNING\.WINONA_SPOTLIGHT_MAX_RANGE", r"\g<0> * K.REACH")
    if kind == "catapult":
        sub(r"TUNING\.WINONA_CATAPULT_MAX_RANGE", "K.MAX_RANGE")
        sub(r"TUNING\.WINONA_CATAPULT_ATTACK_PERIOD", "K.ATTACK_PERIOD", 2)
        sub(r"TUNING\.WINONA_CATAPULT_HEALTH\b(?!_)", "K.HEALTH")
        sub(r'(SetAddColour\(0, \.2, \.5, 0\)\n(?:.*\n){4}\s*inst\.AnimState:SetScale\()PLACER_SCALE, PLACER_SCALE',
            r"\1PLACER_SCALE * K.MAX_RANGE / 15, PLACER_SCALE * K.MAX_RANGE / 15", 1)
        sub(r'(LinkEntity\(placer2\)\n\n\s*inst\.AnimState:SetScale\()PLACER_SCALE, PLACER_SCALE',
            r"\1PLACER_SCALE * K.MAX_RANGE / 15, PLACER_SCALE * K.MAX_RANGE / 15", 1)
        # a da Winona dorme e precisa de um clique; a da Wunny fica acordada enquanto houver energia
        sub(r'if data\.name == "active_time" then\n', r"""\g<0>\t\t\tif inst._powertask then
				inst.components.timer:StartTimer("active_time", CalcSleepModeDelay(inst))
				return
			end
""", 1)
        sub(r"if inst\._autoactivetask then\n(\s*inst:SetActiveMode\(true\))", r"if inst._autoactivetask or not (POPULATING or inst:IsActiveMode()) then\n\1", 1)
        sub(r'inst:AddTag\("catapult"\)', r'\g<0>\n\tinst:AddTag("crazy") -- acerta criaturas das sombras', 1)
    if kind.startswith("battery"):
        sub(r"(return TUNING\.SKILLS\.WINONA\.BATTERY_EFFICIENCY_RATE_MULT\[override or inst\._efficiency\]) or 1", r"return K.RATE * (\1 or 1)", 1)
        text = text.replace("return K.RATE * (return ", "return K.RATE * (")
    if kind == "battery_low":
        sub(r"TUNING\.WINONA_BATTERY_LOW_MAX_FUEL_TIME", "K.FUEL")

    # o alcance do fio, e o círculo que o mostra
    sub(r"TUNING\.WINONA_BATTERY_RANGE", "K.CIRCUIT")
    sub(r"\n(local (?:PLACER_SCALE)) = 1\.5", r"\n\1 = 1.5", 1)
    if kind.startswith("battery"):
        sub(r"SetScale\(PLACER_SCALE, PLACER_SCALE\)", "SetScale(PLACER_SCALE * K.CIRCUIT / 6.6, PLACER_SCALE * K.CIRCUIT / 6.6)", 2)

    # ajuda visual ao posicionar: vale para as máquinas das duas
    sub(r'\t*inst\.components\.deployhelper:AddKeyFilter\("winona_battery_engineering"\)', r"\g<0>\n\t\tMachines.AddFilters(inst)", 1)
    if kind.startswith("battery"):
        sub(r'if placerinst and\n(?:.*~= "winona_battery_.*\n){4}\s*then', "if placerinst and not Machines.IsBattery(recipename, placerinst) then", 1)
    else:
        sub(r'if placerinst and \(\n(?:.*== "winona_battery_.*\n){4}\s*\) then', "if placerinst and Machines.IsBattery(recipename, placerinst) then", 1)
        sub(r'recipename == "%s" or \(placerinst and placerinst\.prefab == "%s_item_placer"\)' % (me, me), 'Machines.Is("%s", recipename, placerinst)' % kind, 1)

    # dona
    if kind.startswith("battery"):
        sub(r'return v\.prefab == "winona"', "return Machines.IsEngineer(v.prefab)", 1)
    sub(r'if user\.userid == inst\._engineerid and not inst:HasTag\("burnt"\) then\n(\s*)if ConfigureSkillTreeUpgrades',
        r'if Machines.IsMine(inst, user) and not inst:HasTag("burnt") then\n\1if ConfigureSkillTreeUpgrades', 1)

    # pegar com um clique
    body = re.search(r"local function ChangeToItem\(inst\)\n.*?\nend\n", text, re.S)
    assert body, kind
    text = text.replace(body[0], body[0][:-4] + "\treturn item\nend\n")
    end = re.search(r"(\nlocal function fn\(\)\n.*?)(\n\s*return inst\nend\n)", text, re.S)
    head = re.search(r"\nlocal function fn\(\)\n.*?\nend\n", text, re.S)[0]
    last = head.rindex("return inst")
    text = text.replace(head, head[:last].rstrip() + "\n\n\tMachines.SetUp(inst, K, ChangeToItem)\n\n\t" + head[last:])
    sub(r'(local function itemfn\(\)\n(?:.*\n)*?\s*inst:AddComponent\("inventoryitem"\)\n)', r"\1\tMachines.SetUpItem(inst, K)\n", 1)

    # o que o arquivo entrega
    start = text.index('return Prefab("%s"' % me)
    made = text[start:]
    text = text[:start]
    placer = re.search(r'MakePlacer\("%s_item_placer", (.*)\),' % me, made)[1]
    text += 'return Prefab(K.name, fn, assets, prefabs),\n'
    if kind == "spotlight":
        text += '\tPrefab(K.name .. "_head", headfn, assets_head),\n'
    text += '\tMakePlacer(K.name .. "_placer", %s),\n\tMakePlacer(K.name .. "_item_placer", %s),\n' % (placer, placer)
    text += '\tPrefab(K.name .. "_item", itemfn, assets_item, prefabs_item)'

    left = sorted(set(re.findall(r'(?:Prefab|SetBuild|SetIcon)\("%s[^)]*' % me, text)))
    print(kind, len(text.splitlines()), "linhas; continuam do jogo:", left)
    return HEADER % kind + text + FOOTER % kind


if __name__ == "__main__":
    with zipfile.ZipFile(sys.argv[1]) as z:
        for kind in ("catapult", "spotlight", "battery_low", "battery_high"):
            out = port(kind, z.read("scripts/prefabs/winona_%s.lua" % kind).decode("utf-8"))
            with open(os.path.join(ROOT, "scripts", "prefabs", "wunny_%s.lua" % kind), "w", encoding="utf-8", newline="\n") as f:
                f.write(out)
