"""Gera anim/wunny_belt.zip: a esteira, deitada no chão, e o rolo que se carrega no inventário.

Tudo sai de uma textura só, contínua e periódica: a reta é ela mesma e a curva é ela dobrada em um quarto de volta,
por isso as emendas casam. As cenouras apontam para onde os itens vão.
    python tools/gen_belt_art.py
"""
import math, os, zipfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from gen_bunny_armor_anim import dump, smallhash
from gen_royal_art import write_tex
from gen_burrow_art import ROOT, make_build, element, animation

NAME = "wunny_belt"
CELL = 150  # uma unidade do mundo
PERIOD = CELL // 2  # distância entre duas cenouras
FRAMES = 5  # 75 unidades em 5 quadros = 3 unidades do mundo por segundo, a velocidade dos itens
SS = 4
RAIL = 21
INK = (30, 18, 14)


def wobble(u, seed, power):
    """Traço tremido que se repete a cada peça."""
    a = 2 * np.pi * u / CELL
    return power * (np.sin(a * 2 + seed) + .6 * np.sin(a * 5 + seed * 2.3) + .4 * np.sin(a * 9 + seed * 4.1))


def track():
    """Faixa que anda: um período, repetido três vezes para a cenoura poder cruzar a borda."""
    w, h, s = PERIOD * 3, CELL, SS
    img = Image.new("RGB", (w * s, h * s), (112, 76, 52))
    d = ImageDraw.Draw(img)
    for i in range(6):  # ripas de couro
        x = i * PERIOD / 2
        tone = (118, 80, 54) if i % 2 else (104, 69, 47)
        d.rectangle([x * s, 0, (x + PERIOD / 2) * s, h * s], fill=tone)
        d.line([((x + 1.2 * math.sin(y * .11)) * s, y * s) for y in range(0, h + 1, 3)], fill=(62, 40, 30), width=int(2.6 * s))
        d.line([((x + 3 + 1.2 * math.sin(y * .11)) * s, y * s) for y in range(0, h + 1, 3)], fill=(142, 100, 70), width=int(1.2 * s))
    for i in range(3):
        cx, cy = (i + .5) * PERIOD, h / 2
        body = [(24, 0), (17, 5.5), (4, 11), (-9, 13.5), (-15, 9), (-16.5, 0), (-15, -9), (-9, -13.5), (4, -11), (17, -5.5)]
        leaves = [[(-13, 0), (-24, -11), (-20, -3), (-30, 0), (-20, 3), (-24, 11)]]
        for poly in leaves:
            d.polygon([((cx + x) * s, (cy + y) * s) for x, y in grow(poly, 2.6)], fill=INK)
        d.polygon([((cx + x) * s, (cy + y) * s) for x, y in grow(body, 2.8)], fill=INK)
        for poly in leaves:
            d.polygon([((cx + x) * s, (cy + y) * s) for x, y in poly], fill=(118, 146, 50))
        d.polygon([((cx + x) * s, (cy + y) * s) for x, y in body], fill=(226, 122, 40))
        d.polygon([((cx + x) * s, (cy + y) * s) for x, y in [(20, -1.5), (4, -8), (-9, -10), (-12, -5), (4, -3.5)]], fill=(246, 164, 80))
        for x, a, b in ((8, 3, 9), (-2, 4, 11), (1, -10, -5), (-9, 5, 11)):
            d.line([((cx + x) * s, (cy + a) * s), ((cx + x - 1) * s, (cy + b) * s)], fill=(150, 70, 22), width=int(1.8 * s))
    return np.asarray(img).astype(float)


def grow(poly, by):
    out = []
    mx, my = (sum(p[i] for p in poly) / len(poly) for i in (0, 1))
    for x, y in poly:
        n = math.hypot(x - mx, y - my) or 1
        out.append((x + (x - mx) / n * by, y + (y - my) / n * by))
    return out


TRACK = track()


def surface(u, v, shift):
    """Cor e transparência em cada ponto; u ao longo da esteira, v de um lado ao outro."""
    tu = np.mod(u - shift, PERIOD) + PERIOD
    rgb = TRACK[np.clip(v * SS, 0, CELL * SS - 1).astype(int), np.clip(tu * SS, 0, PERIOD * 3 * SS - 1).astype(int)].copy()
    side = np.minimum(v, CELL - v)
    # sombra dos trilhos sobre a faixa
    rgb *= np.clip(.62 + (side - RAIL) / 26, .62, 1)[..., None]
    for low in (True, False):
        t = v if low else CELL - v
        edge, inner = 3 + wobble(u, 1 if low else 2.2, .7), RAIL + wobble(u, 3.1 if low else .4, .8)
        wood = (t > edge - 2) & (t < inner)
        grain = 10 * np.sin(t * 1.3 + wobble(u, 5, 1.6)) + 14 * (1 - (t - edge) / RAIL)
        color = np.stack([176 + grain, 122 + grain * .8, 76 + grain * .6], -1)
        joint = np.abs(np.mod(u, CELL) - CELL / 2)  # uma emenda por peça, no meio, e dois pregos
        color = np.where((joint < 1.5)[..., None], np.array(INK, float), color)
        nail = np.hypot(np.abs(joint - 13), t - RAIL * .55)
        color = np.where((nail < 3.1)[..., None], np.array([70, 48, 36.]), color)
        color = np.where((nail < 1.6)[..., None], np.array([214, 190, 150.]), color)
        rgb = np.where(wood[..., None], color, rgb)
        ink = (np.abs(t - inner) < 2.1) | (np.abs(t - edge) < 2.3) | (t < edge)
        rgb = np.where(ink[..., None], np.array(INK, float), rgb)
    alpha = np.clip((side - .6 + wobble(u, 1, .3)) * 1.4, 0, 1)
    return np.concatenate([rgb.clip(0, 255), alpha[..., None] * 255], -1)


def finish(px):
    """Reduz com média, já premultiplicado."""
    a = px[..., 3:] / 255
    px = np.concatenate([px[..., :3] * a, px[..., 3:]], -1)
    h, w = px.shape[0] // SS, px.shape[1] // SS
    px = px.reshape(h, SS, w, SS, 4).mean((1, 3))
    return Image.fromarray(px.round().astype("uint8"), "RGBA")


def grid(w, h):
    y, x = np.mgrid[0:h * SS, 0:w * SS]
    return (x + .5) / SS, (y + .5) / SS


def straight_piece(shift, cells=1):
    x, y = grid(CELL * cells, CELL)
    return finish(surface(x, y, shift))


def curve_piece(shift):
    """Entra por cima da imagem e sai pela direita."""
    x, y = grid(CELL, CELL)
    r, angle = np.hypot(CELL - x, y), np.arctan2(y, CELL - x)  # centro no canto superior direito
    u = angle / (math.pi / 2) * CELL
    px = surface(u, np.clip(r, 0, CELL), shift)
    px[..., 3] *= r < CELL
    return finish(px)


def roll():
    """Um pedaço de esteira visto de lado: serve de ícone e de item no chão."""
    top = straight_piece(0, 2).crop((0, 0, 225, 150))
    m = np.array([[.62, .52, 0], [-.30, .40, 0]])  # deita e gira
    pts = [m[:, :2] @ np.array(p) for p in ((0, 0), (225, 0), (0, 150), (225, 150))]
    x0, y0 = min(p[0] for p in pts) - 4, min(p[1] for p in pts) - 4
    size = (int(max(p[0] for p in pts) - x0 + 5), int(max(p[1] for p in pts) - y0 + 24))
    full = np.array([[m[0, 0], m[0, 1], -x0], [m[1, 0], m[1, 1], -y0], [0, 0, 1]])
    inv = np.linalg.inv(full)
    flat = top.transform(size, Image.AFFINE, tuple(inv[0]) + tuple(inv[1]), Image.BICUBIC)
    out = Image.new("RGBA", size)
    alpha = flat.getchannel("A")
    for dy, tone in ((17, INK), (15, (92, 58, 38)), (12, (112, 72, 46)), (8, (92, 58, 38)), (3, INK)):
        for y in range(dy, dy - 3, -1):
            layer = Image.new("RGBA", size, tone + (255,))
            layer.putalpha(alpha)
            out.alpha_composite(shifted(layer, y))
    out.alpha_composite(unpremultiply(flat))
    return out


def shifted(img, dy):
    out = Image.new("RGBA", img.size)
    out.paste(img, (0, dy))
    return out


def unpremultiply(img):
    a = np.asarray(img).astype(float)
    k = np.maximum(a[..., 3:], 1) / 255
    return Image.fromarray(np.concatenate([(a[..., :3] / k).clip(0, 255), a[..., 3:]], -1).round().astype("uint8"), "RGBA")


def premultiply(img):
    a = np.asarray(img).astype(float)
    return Image.fromarray(np.concatenate([a[..., :3] * a[..., 3:] / 255, a[..., 3:]], -1).round().astype("uint8"), "RGBA")


def belt():
    shifts = [i * PERIOD / FRAMES for i in range(FRAMES)]
    half = CELL / 2
    straight = [straight_piece(s) for s in shifts]
    curve = [curve_piece(s) for s in shifts]
    other = [c.transpose(Image.FLIP_TOP_BOTTOM) for c in curve]
    item = premultiply(roll())
    item = item.resize((int(item.width * .5), int(item.height * .5)), Image.LANCZOS)
    build, atlas = make_build({
        "belt_straight": [(i, -half, -half) for i in straight],
        "belt_curve": [(i, -half, -half) for i in curve],
        "belt_other": [(i, -half, -half) for i in other],
        "belt_item": [(item, -item.width / 2, -item.height + 6)],
    }, NAME, 1024)
    k = 1.012  # encosta uma peça na outra, sem fresta
    box = (0, 0, CELL, CELL)
    anims = [animation(anim, [[element(symbol, i, 0, 0, 0, k)] for i in range(FRAMES)], box, NAME)
             for anim, symbol in (("straight", "belt_straight"), ("curve", "belt_curve"), ("other", "belt_other"))]
    anims.append(animation("item", [[element("belt_item", 0, 0, 0)]], (0, -item.height / 2, item.width, item.height), NAME))
    names = {smallhash(n): n for n in (NAME, "belt_straight", "belt_curve", "belt_other", "belt_item")}
    path = os.path.join(ROOT, "anim", NAME + ".zip")
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("anim.bin", dump(4, anims, names))
        z.writestr("build.bin", build)
        z.writestr("atlas-0.tex", write_tex(atlas))
    print(NAME, os.path.getsize(path), "bytes")
    return straight, curve, other


if __name__ == "__main__":
    belt()
