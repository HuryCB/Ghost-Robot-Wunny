"""Gera anim/wunny_manrabbit.zip: as animações vanilla do bunnyman com um encaixe de armadura.

O rig "manrabbit" não tem o símbolo swap_body, que é onde toda armadura do jogo se desenha
(OverrideSymbol("swap_body", ...) no onequip). Aqui cada elemento manrabbit_torso ganha um
swap_body logo na frente, com a mesma matriz e escala maior. O bank sai como "wunny_manrabbit".
Sem armadura nada muda na tela: nenhum build de coelho tem esse símbolo.

Rodar de novo se a Klei mudar as animações do bunnyman:
    python tools/gen_bunny_armor_anim.py "<DST>/data/anim"
"""
import os, struct, sys, zipfile

SOURCES = ["manrabbit_basic", "manrabbit_actions", "manrabbit_attacks", "manrabbit_boat_jump",
           "manrabbit_beard_basic", "manrabbit_beard_actions", "manrabbit_parasite_death", "manrabbit_halloween"]
BANK = "wunny_manrabbit"

# frame do torso -> (frame do swap_body, escala x, escala y, desloc. x, desloc. y no espaço do torso)
FIT = {
    0: (0, 2.75, 2.30, 0, 50),    # frente: mais baixo, senão some atrás da cabeça e dos braços
    1: (3, 2.75, 2.30, -4, 25),   # lado
    2: (6, 2.80, 2.50, 0, 12),    # costas
    3: (3, 2.75, 2.30, -4, 25),
    4: (6, 2.10, 2.50, -20, 12),  # caído, de costas
    5: (3, 2.20, 2.30, -10, 20),  # caído, de lado
    6: (6, 2.10, 2.50, 0, 12),
}


def smallhash(s):
    h = 0
    for c in s.lower():
        h = (ord(c) + (h << 6) + (h << 16) - h) & 0xFFFFFFFF
    return h


def parse(path):
    b, p = zipfile.ZipFile(path).read("anim.bin"), 4

    def r(f):
        nonlocal p
        v = struct.unpack_from("<" + f, b, p)
        p += struct.calcsize("<" + f)
        return v

    def text(n):
        nonlocal p
        p += n
        return b[p - n:p].decode()

    assert b[:4] == b"ANIM"
    ver, _, _, _, count = r("iIIII")
    anims = []
    for _ in range(count):
        name = text(r("i")[0])
        facing, bank, rate, nframes = r("BIfI")
        frames = []
        for _ in range(nframes):
            box = r("ffff")
            events = [r("I")[0] for _ in range(r("I")[0])]
            frames.append([box, events, [r("IIIfffffff") for _ in range(r("I")[0])]])
        anims.append([name, facing, bank, rate, frames])
    names = {}
    for _ in range(r("I")[0]):
        h, n = r("Ii")
        names[h] = text(n)
    assert p == len(b)
    return ver, anims, names


def dump(ver, anims, names):
    frames = [f for a in anims for f in a[4]]
    o = [b"ANIM", struct.pack("<iIIII", ver, sum(len(f[2]) for f in frames), len(frames), sum(len(f[1]) for f in frames), len(anims))]
    for name, facing, bank, rate, frs in anims:
        o.append(struct.pack("<i", len(name)) + name.encode() + struct.pack("<BIfI", facing, bank, rate, len(frs)))
        for box, events, els in frs:
            o.append(struct.pack("<ffffI", *box, len(events)) + struct.pack("<%dI" % len(events), *events))
            o.append(struct.pack("<I", len(els)) + b"".join(struct.pack("<IIIfffffff", *e) for e in els))
    o.append(struct.pack("<I", len(names)))
    o += [struct.pack("<Ii", h, len(s)) + s.encode() for h, s in names.items()]
    return b"".join(o)


def add_armor(elements):
    torso, body = smallhash("manrabbit_torso"), smallhash("swap_body")
    out = []
    for e in elements:
        if e[0] == torso:
            frame, sx, sy, ox, oy = FIT[e[1]]
            a, b, c, d, tx, ty = e[3:9]
            out.append((body, frame, body, a * sx, b * sx, c * sy, d * sy, tx + a * ox + c * oy, ty + b * ox + d * oy, e[9]))
        out.append(e)
    if len(out) == len(elements):
        return elements
    # z é só a ordem de desenho, de -5 (frente) a 5 (trás)
    step = 10.0 / len(out)
    return [e[:9] + (-5 + i * step,) for i, e in enumerate(out)]


def build(anim_dir):
    all_anims, names, seen, ver = [], {}, set(), None
    for src in SOURCES:
        ver, anims, n = parse(os.path.join(anim_dir, src + ".zip"))
        names.update(n)
        for name, facing, bank, rate, frames in anims:
            if n[bank] != "manrabbit" or (name, facing) in seen:
                continue
            seen.add((name, facing))
            all_anims.append([name, facing, smallhash(BANK), rate, [[b, ev, add_armor(els)] for b, ev, els in frames]])
    names[smallhash(BANK)] = BANK
    names[smallhash("swap_body")] = "swap_body"
    return ver, all_anims, names


if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "anim", BANK + ".zip")
    data = dump(*build(sys.argv[1]))
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("anim.bin", data)
    print(os.path.normpath(out), os.path.getsize(out), "bytes")
