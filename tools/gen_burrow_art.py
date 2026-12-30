"""Gera anim/wunny_burrow_fx.zip: o monte de terra com as orelhas da Wunny (toca-relâmpago) e o espirro
de terra da entrada e da saída. Ao contrário dos outros gen_*, aqui a ANIMAÇÃO também é nossa.

As pedras vêm do montinho da toupeira do jogo; as orelhas, do build da própria Wunny.
    python tools/gen_burrow_art.py "<DST>/data/anim"
"""
import math, os, random, sys, zipfile
import numpy as np
from PIL import Image
from gen_bunny_armor_anim import dump, smallhash
from gen_royal_art import read_build, read_tex, write_build, write_tex, frame_image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
NAME = "wunny_burrow_fx"
FPS = 30


def symbol_images(path, symbol):
    """frame -> (imagem, x, y) de um símbolo, em unidades da animação."""
    z = zipfile.ZipFile(path)
    _, _, atlases, symbols, verts, names = read_build(z.read("build.bin"))
    pages = [read_tex(z.read(a)) for a in atlases]
    frames = next(f for h, f in symbols if names.get(h, "").lower() == symbol)
    return {f[0]: frame_image(pages, verts[f[6]:f[6] + f[7]]) for f in frames if f[7]}


def make_build(symbols, name=None, size=512):
    """symbols: nome -> [(imagem premultiplicada, x, y)]; x, y do canto superior esquerdo até o pivô."""
    x, y, row = 2, 2, 0
    atlas, verts, out, names = Image.new("RGBA", (size, size)), [], [], {}
    for symbol, images in symbols.items():
        frames = []
        for i, (img, ox, oy) in enumerate(images):
            w, h = img.size
            if x + w + 2 > size:
                x, y, row = 2, y + row + 4, 0
            assert y + h < size, "atlas cheio"
            atlas.paste(img, (x, y))
            u0, u1, v0, v1 = x / size, (x + w) / size, 1 - y / size, 1 - (y + h) / size
            a, b, c, d = (ox, oy, 0, u0, v0, 0), (ox + w, oy, 0, u1, v0, 0), (ox, oy + h, 0, u0, v1, 0), (ox + w, oy + h, 0, u1, v1, 0)
            frames.append((i, 1, ox + w / 2, oy + h / 2, w, h, len(verts), 6))
            verts += [a, b, c, b, d, c]
            x, row = x + w + 4, max(row, h)
        names[smallhash(symbol)] = symbol
        out.append((smallhash(symbol), frames))
    out.sort()
    return write_build(6, name or NAME, ["atlas-0.tex"], out, np.array(verts), names), atlas


def element(symbol, frame, x, y, angle=0, sx=1, sy=None):
    sy = sx if sy is None else sy
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    h = smallhash(symbol)
    return [h, frame, h, c * sx, s * sx, -s * sy, c * sy, x, y]


def animation(name, frames, box=(0, -90, 420, 420), bank=None):
    """frames: listas de elementos da FRENTE para trás."""
    out = [[box, [], [tuple(e) + (-5 + 10.0 * i / max(1, len(els)),) for i, e in enumerate(els)]] for els in frames]
    return [name, 255, smallhash(bank or NAME), float(FPS), out]


def mound(size, shake=0, wobble=0, ears=1, lean=0, twitch=0):
    """size 0..1 (altura do monte), shake em unidades, lean inclina as duas orelhas, twitch só uma."""
    jx = shake * math.sin(wobble * 2.3)
    k = .25 + .75 * size
    els = [
        element("rock", 3, -46 + jx, 22, 0, k * .8),
        element("rock", 3, 52 - jx, 20, 0, -k * .78, k * .78),
        element("rock", 7, 2, 24, 0, k * 1.05, k * .8),
        element("rock", 5, -16 - jx, 4 + abs(jx), 2 * math.sin(wobble), k * 1.0),
    ]
    if ears > .05:  # crescem a partir da base, que fica sempre atrás das pedras
        for side, turn in ((-1, twitch), (1, 0)):
            els.append(element("ear", 0 if side < 0 else 1, side * 20 + jx * .5, -8, side * 9 + lean + turn + 3 * math.sin(wobble + side), 1, ears))
    els.append(element("rock", 6, 14 + jx, 2 + abs(jx) * .7, -2 * math.sin(wobble), k * .95))
    return els


def clod(t, seed, count, power):
    """Um torrão em voo, em leque; None depois de cair."""
    r = random.Random(seed * 7 + count)
    side = (seed + .5) / count * 2 - 1
    vx, vy = side * 300 * power + r.uniform(-40, 40), -r.uniform(430, 760) * power * (1 - .35 * abs(side))
    t += .04
    x, y = side * 35 + vx * t, vy * t + 1500 * t * t / 2
    if y > 14:
        return None
    return element("clod", seed % 3, x, y, r.uniform(0, 360) + t * r.uniform(-450, 450), r.uniform(.45, 1))


def burst(power, count):
    frames = []
    for i in range(22):
        t = i / FPS
        els = [c for c in (clod(t, s, count, power) for s in range(count)) if c]
        # a cratera que sobe com o golpe e assenta
        k = min(1, i / 3) * (1 if i < 14 else max(.05, 1 - (i - 13) / 9))
        els += [element("rock", 3, -58, 20, 0, .8 * k * power), element("rock", 3, 60, 18, 0, -.75 * k * power, .75 * k * power),
                element("rock", 7, 0, 24, 0, 1.1 * k * power, .7 * k * power)]
        frames.append(els)
    return frames


def main(dst):
    rocks = symbol_images(os.path.join(dst, "mole_move_fx.zip"), "molemovefx")
    hair = symbol_images(os.path.join(ROOT, "anim", "wunny.zip"), "hair")[0][0]
    # as duas orelhas de frente, separadas e com o pivô na base
    cols = np.asarray(hair)[..., 3].max(0) > 20
    gap = int(len(cols) * .3 + np.argmin(cols[int(len(cols) * .3):]))
    ears = []
    for part in (hair.crop((0, 0, gap, hair.height)), hair.crop((gap, 0, hair.width, hair.height))):
        part = part.crop(part.getbbox())
        ears.append((part, -part.width / 2, -part.height))
    build, atlas = make_build({
        "rock": [rocks[i] for i in range(9)],
        "clod": [rocks[i] for i in range(3)],
        "ear": ears,
    })
    wave = lambda i, n: 2 * math.pi * i / n
    anims = [
        animation("appear", [mound((i + 1) / 8, 3, i, max(0, (i - 3) / 5)) for i in range(8)]),
        animation("idle", [mound(.8 + .02 * math.sin(wave(i, 60)), 0, wave(i, 60), 1, 0, 22 * max(0, math.sin(wave(i, 12))) if 30 <= i < 42 else 0) for i in range(60)]),
        animation("move", [mound(1 + .06 * math.sin(wave(i, 8)), 5, wave(i, 8), .85, 5 * math.sin(wave(i, 16))) for i in range(16)]),
        animation("shake", [mound(1 + .012 * i, 7, i * 2.1, max(0, 1 - i / 4)) for i in range(10)]),
        animation("burst", burst(1, 16)),
        animation("dig", burst(.6, 9)),
    ]
    names = {smallhash(n): n for n in (NAME, "rock", "clod", "ear")}
    path = os.path.join(ROOT, "anim", NAME + ".zip")
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("anim.bin", dump(4, anims, names))
        z.writestr("build.bin", build)
        z.writestr("atlas-0.tex", write_tex(atlas))
    print(NAME, os.path.getsize(path), "bytes")


if __name__ == "__main__":
    main(sys.argv[1])
