"""Aparência própria para os itens da Wunny que usavam a arte de outro item do jogo.

Geladeira, estilingue, bengalas-ferramenta e as máquinas da Winona. Só os itens com prefab próprio:
as receitas que entregam o item original de outro personagem continuam com a arte original.
Chamado por gen_bunnykit_art.py.
"""
import os, struct, subprocess, tempfile, zipfile
import numpy as np
from PIL import Image
from gen_royal_art import smallhash
from gen_bunnykit_art import Build, ROOT, ramp, straight, join, CARROT, FUR
from gen_bunny_structures_art import Canvas, Parts

WHITE = [(0, (0, 0, 0)), (40, (58, 54, 60)), (85, (158, 150, 152)), (125, (216, 208, 204)), (170, (244, 238, 230)), (255, (255, 253, 248))]
GOLD = [(0, (0, 0, 0)), (60, (96, 74, 6)), (130, (190, 150, 20)), (180, (250, 214, 44)), (255, (255, 246, 170))]
IVORY = [(0, (0, 0, 0)), (40, (70, 58, 50)), (90, (190, 172, 150)), (130, (236, 224, 204)), (255, (255, 252, 244))]


def hue(rgb):
    return rgb.max(2) - rgb.min(2)


def metal(rgb):
    return hue(rgb) < 26


def wood(rgb):
    """Marrom: vermelho >= verde > azul, sem ser amarelo vivo nem vermelho puro (fios)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r >= g - 2) & (g > b) & (hue(rgb) >= 14) & (r < 205) & (g > r * .5) & ~((r > 150) & (b < r * .35))


def repaint(b, symbols, metal_ramp=WHITE, wood_ramp=CARROT, gain=.8):
    def fn(im, i):
        rgb, _ = straight(im)
        m, w = metal(rgb) & (rgb.mean(2) > 24), wood(rgb)
        out = ramp(im, metal_ramp, lambda _: m) if metal_ramp else im
        return ramp(out, [(l * gain, c) for l, c in wood_ramp], lambda _: w) if wood_ramp else out

    for symbol in symbols:
        b.edit(symbol, fn)


def icebox():
    b = Parts("ice_box")
    for symbol in ("base", "door"):
        b.edit(symbol, lambda im, i: ramp(im, WHITE))
    decor = Build("yotr_decor_1")
    face = ramp(decor.image("body", 1), IVORY)
    ears = [ramp(decor.image("ears", i), IVORY) for i in range(2)]
    k = 112 / face.width

    def smile(im, i):
        if i == 2:  # a porta aberta, deitada
            return im
        page = Canvas(600, (300, 300)).add(im, 0, 0).add(face, -im.width * .06 if i else 0, -im.height * .22, k)
        x, y = 300 - round(im.width / 2), 300 - round(im.height / 2)
        return page.image().crop((x, y, x + im.width, y + im.height))

    b.edit("door", smile)
    frame = b.frames("base")[0]
    v = b.verts[frame[6]:frame[6] + frame[7]]
    x0, y0, x1 = v[:, 0].min(), v[:, 1].min(), v[:, 0].max()
    body = b.image("base", 0)
    page = Canvas()
    for ear, side in ((ears[0], -1), (ears[1], 1)):
        page.add(ear, (x0 + x1) / 2 + side * 26, y0 - 44, .78, side * -5, sx=1.3)
    page.add(body, x0 + body.width / 2, y0 + body.height / 2)
    b.put("base", 0, page)
    b.save("wunny_icebox")


def old_build(name):
    """Zip antigo do próprio mod (no clone parcial ele só existe dentro do git)."""
    data = subprocess.run(["git", "-C", ROOT, "show", "HEAD:anim/%s.zip" % name], capture_output=True, check=True).stdout
    path = os.path.join(tempfile.mkdtemp(), name + ".zip")
    with open(path, "wb") as f:
        f.write(data)
    return os.path.dirname(path)


def slingshot():
    """Parte do estilingue antigo que o mod já trazia; bank próprio para não mexer no do Walter."""
    for source, name in (("slingshot", "wunny_slingshot"), ("swap_slingshot", "swap_wunny_slingshot")):
        folder = old_build(source)
        b = Build(source, folder)

        def paint(im, i):
            rgb, _ = straight(im)
            r, g, bl = rgb[..., 0], rgb[..., 1], rgb[..., 2]
            yellow, red = (r > 110) & (g > r * .6) & (bl < r * .3), (r > g * 1.7) & (r > 70)
            out = ramp(im, IVORY, lambda _: ~yellow & ~red)
            return ramp(out, [(l * .8, c) for l, c in CARROT], lambda _: yellow)

        for h, _ in b.symbols:
            b.edit(b.names[h], paint)
        b.save(name)
        if "anim.bin" in b.zip.namelist():
            anim = b.zip.read("anim.bin")
            old, new = struct.pack("<I", smallhash("slingshot")), struct.pack("<I", smallhash(name))
            text = struct.pack("<i", 9) + b"slingshot"
            assert anim.count(old + text) == 1  # a linha da tabela de nomes
            anim = anim.replace(old + text, new + struct.pack("<i", len(name)) + name.encode()).replace(old, new)
            with zipfile.ZipFile(os.path.join(ROOT, "anim", name + ".zip"), "a", zipfile.ZIP_DEFLATED) as z:
                z.writestr("anim.bin", anim)


def canes():
    """Cabo da bengala em cenoura, um pompom de coelho e a ponta da ferramenta que ela é."""
    fluff = Build("manrabbit_tail").image("manrabbit_tail01")
    axe, pick = ("swap_axe", 3), ("swap_pickaxe", 0)
    gold_axe, gold_pick = ("swap_goldenaxe", 3), ("gold", 0)  # a de ouro do jogo é pequena demais: tinge a comum

    def tip(source, index, height):
        if source == "gold":
            img = ramp(Build("swap_pickaxe").image("swap_pickaxe", index), GOLD, lambda rgb: hue(rgb) < 20)
        else:
            img = Build(source).image(source, index)
        return img.crop((0, 0, img.width, round(img.height * height)))

    for name, heads in (
        ("swap_wunnypickcane", ((pick, .33, .82, 0, False),)),
        ("swap_wunnyaxecane", ((axe, .5, 1, 18, False),)),
        ("swap_wunnypickaxecane", ((gold_pick, .33, .8, -4, True), (gold_axe, .5, .9, 20, False))),
    ):
        b = Parts("swap_cane")
        for symbol, angle in (("cane01", -18), ("swap_cane", 0)):
            frame = b.frames(symbol)[0]
            v = b.verts[frame[6]:frame[6] + frame[7]]
            im = b.image(symbol)
            rgb, alpha = straight(im)
            gold = (rgb[..., 0] > 150) & (rgb[..., 2] < 90)
            alpha[:round(im.height * .25)] = 0  # tira a presa de morsa
            shaft = ramp(join(rgb, alpha), [(l * .8, c) for l, c in CARROT], lambda _: ~gold)
            page = Canvas()
            cx, cy = v[:, 0].min() + im.width / 2, v[:, 1].min() + im.height / 2
            page.add(shaft, cx, cy)
            solid = np.asarray(shaft)[..., 3] > 128
            row = round(im.height * .32)  # o anel dourado: as pontas ficam centradas nele
            hx = v[:, 0].min() + np.nonzero(solid[row])[0].mean() + (4 if angle else 0)
            hy = v[:, 1].min() + np.nonzero(solid.any(1))[0][0]
            for (source, index), height, scale, dx, flip in heads:
                page.add(tip(source, index, height), hx + dx, hy + 2, scale, angle, flip)
            page.add(fluff, hx, hy + 40, .42)
            b.put(symbol, 0, page)
        b.save(name)


def machines():
    """As comuns em branco e cenoura; as reais em ouro e pelo roxo."""
    for royal, metal_ramp, wood_ramp in (("", WHITE, CARROT), ("royal", GOLD, FUR)):
        gain = 1 if royal else .8

        def paint(source, name, symbols):
            b = Parts(source)
            repaint(b, symbols, metal_ramp, wood_ramp, gain)
            b.save("wunny_" + royal + name)

        paint("winona_catapult", "catapult", ("arm", "nut", "base_bottom", "base_back", "base", "scoop"))
        paint("winona_battery_low", "battery_low", ("body", "plug", "plug_off", "body_2", "panel"))
        paint("winona_battery_high", "battery_high", ("body", "plug", "plug_off", "rack_base", "panel", "panel_back"))
        paint("winona_spotlight", "spotlight", ["light_base", "cap_OL", "bracket1", "bracket2", "leg1", "leg2", "leg3", "swivel"])


def everything():
    icebox(), slingshot(), canes(), machines()
