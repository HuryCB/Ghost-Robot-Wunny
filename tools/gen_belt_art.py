"""Gera anim/wunny_belt.zip: a esteira, deitada no chão, e o pedaço que se carrega no inventário.

Ripas de madeira amarradas com corda, no traço do jogo: contorno preto grosso e torto, riscos que afinam na ponta, cor
chapada em dois tons e sombra feita de hachura. Cores tiradas da ponte de corda, das tábuas e da cenoura do jogo.
São duas texturas periódicas, a faixa que anda e os trilhos parados: a reta usa as duas como são e a curva as dobra em um
quarto de volta, por isso as emendas casam. As cenouras pintadas apontam para onde os itens vão.
    python tools/gen_belt_art.py
"""
import math, os, random, zipfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from gen_bunny_armor_anim import dump, smallhash
from gen_royal_art import write_tex
from gen_burrow_art import ROOT, make_build, element, animation

CELL = 150  # uma unidade do mundo; também o período das texturas
FRAMES = 10  # 150 unidades em 10 quadros = 3 unidades do mundo por segundo, a velocidade dos itens
PAD = 14  # o que passa da célula: corda, tábua torta e riscos no chão
SS = 4
RAIL = 26
INK = (0, 0, 0)
WOOD, WOOD_DARK = (164, 144, 110), (124, 106, 79)
SLATS = [(116, 97, 69), (98, 81, 57), (108, 90, 63)]
ROPE, ROPE_DARK = (204, 174, 92), (150, 122, 58)
CARROT, CARROT_DARK, LEAF = (222, 138, 58), (172, 94, 36), (128, 126, 44)


class Sheet:
    """Folha que se repete a cada CELL na horizontal; v vai de -PAD a CELL + PAD."""

    def __init__(self, seed, fill=None):
        self.img = Image.new("RGBA", (CELL * SS, (CELL + 2 * PAD) * SS), fill or (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.r = random.Random(seed)

    def poly(self, pts, fill):
        for shift in (-CELL, 0, CELL):
            self.d.polygon([((x + shift) * SS, (y + PAD) * SS) for x, y in pts], fill=tuple(fill) + (255,))

    def rough(self, pts, by=1, step=9):
        """Contorno redesenhado à mão: pontos no meio das retas, todos um pouco fora do lugar."""
        out = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
            for i in range(n):
                t = i / n
                out.append((x0 + (x1 - x0) * t + self.r.uniform(-by, by), y0 + (y1 - y0) * t + self.r.uniform(-by, by)))
        return out

    def stroke(self, pts, width, fill=INK, start=.15, end=0):
        """Risco de pincel: cheio no meio, fino nas pontas."""
        left, right, n = [], [], len(pts) - 1
        for i, (x, y) in enumerate(pts):
            x0, y0 = pts[max(0, i - 1)]
            x1, y1 = pts[min(n, i + 1)]
            k = math.hypot(x1 - x0, y1 - y0) or 1
            t = i / n
            w = width / 2 * (start + (1 - start) * min(1, t * 3.5) if t < .5 else end + (1 - end) * min(1, (1 - t) * 2.2)) * self.r.uniform(.8, 1.15)
            nx, ny = -(y1 - y0) / k * w, (x1 - x0) / k * w
            left.append((x + nx, y + ny))
            right.append((x - nx, y - ny))
        self.poly(left + right[::-1], fill)

    def line(self, x0, y0, x1, y1, width, bend=1.5, **kw):
        b = self.r.uniform(-bend, bend)
        k = math.hypot(x1 - x0, y1 - y0) or 1
        nx, ny = -(y1 - y0) / k, (x1 - x0) / k
        pts = []
        for i in range(9):
            t = i / 8
            c = b * math.sin(math.pi * t) + self.r.uniform(-.25, .25)
            pts.append((x0 + (x1 - x0) * t + nx * c, y0 + (y1 - y0) * t + ny * c))
        self.stroke(pts, width, **kw)

    def outlined(self, pts, fill, width):
        """Forma cheia com contorno de grossura desigual."""
        cx, cy = (sum(p[i] for p in pts) / len(pts) for i in (0, 1))
        big = []
        for x, y in pts:
            k = math.hypot(x - cx, y - cy) or 1
            w = width * self.r.uniform(.75, 1.25)
            big.append((x + (x - cx) / k * w, y + (y - cy) / k * w))
        self.poly(big, INK)
        self.poly(pts, fill)

    def array(self):
        return np.asarray(self.img).astype(float)


def track(size=1.75):
    s = Sheet(11, INK + (255,))
    step = CELL / len(SLATS)  # poucas e largas: no jogo uma peça tem uns 55 pixels
    for i, tone in enumerate(SLATS):  # ripas de ponta irregular sobre o fundo preto
        x0, x1 = i * step + 3, (i + 1) * step - 3
        lo, hi = 24 + s.r.uniform(-1, 3), CELL - 24 + s.r.uniform(-3, 1)
        tilt = s.r.uniform(-1.4, 1.4)
        s.poly(s.rough([(x0 + tilt, lo), (x1 + tilt, lo + s.r.uniform(-2, 2)), (x1 - tilt, hi), (x0 - tilt, hi + s.r.uniform(-2, 2))], .9), tone)
        s.line(x1 + tilt - 3, lo + 2, x1 - tilt - 3, hi - 2, 8, .5, fill=tuple(int(c * .74) for c in tone), start=.7, end=.5)
        for y in (31, CELL - 62):  # veios
            x = s.r.uniform(x0 + 9, x1 - 12)
            s.line(x, y, x + s.r.uniform(-2, 2), y + s.r.uniform(20, 34), 3.4, 2)
    carrot(s, step * 1.5 - 4 + (size - 1.75) * 6, CELL / 2, size)
    for i in range(len(SLATS)):  # a fresta passa por cima: a cenoura é pintada na madeira
        s.line(i * step, 20, i * step + s.r.uniform(-1, 1), CELL - 20, 5.4, 1.5, start=.9, end=.8)
    return s.array()


def carrot(s, cx, cy, k):
    at = lambda pts: [(cx + x * k, cy + y * k) for x, y in pts]
    for x, y, bend in ((-31, -13, 5), (-35, 1, -2), (-30, 14, -4)):  # folhas pontudas
        s.outlined(at([(-13, -3), (-23, y * .5 - 5 + bend * .3), (x, y), (-22, y * .5 + 5), (-13, 4)]), LEAF, 4.4)
    body = at([(31, 1), (20, -5.5), (6, -11), (-8, -14.5), (-15, -10), (-17, 0), (-15, 10), (-8, 14), (6, 11.5), (20, 6.5)])
    s.outlined(s.rough(body, 1.1), CARROT, 5)
    s.poly(at([(28, 1.5), (18, 5.8), (6, 10.8), (-8, 13.4), (-14, 9.5), (-6, 6.5), (8, 4.5)]), CARROT_DARK)
    for x, a, b in ((-8, -13.5, -3), (1, 11.5, 2), (9, -9, -1), (18, 6, 0)):
        s.stroke(at([(x, a), (x + 1.4, (a * 2 + b) / 3), (x + 1.3, (a + b * 2) / 3), (x, b)]), 4.4, start=.9)


def rail(s, outer, side, rope=True):
    """Tábua corrida de um lado. outer: v da borda de fora; side: 1 se o meio da esteira fica para v maior."""
    v = lambda t: outer + side * t
    n = 25
    wave = lambda i, seed, power: power * (math.sin(2 * math.pi * i / n * 2 + seed) + .7 * math.sin(2 * math.pi * i / n * 5 + seed * 3) + .4 * math.sin(2 * math.pi * i / n * 9 + seed * 7))
    band = lambda a, b, sa, sb, power: [(i * CELL / n, v(a + wave(i, sa, power))) for i in range(n + 1)] + [(i * CELL / n, v(b + wave(i, sb, power))) for i in range(n, -1, -1)]
    # riscos no chão, para assentar
    for _ in range(9):
        x, t = s.r.uniform(0, CELL), s.r.uniform(-7.5, -1.5)
        s.line(x, v(t), x + s.r.uniform(14, 34), v(t + s.r.uniform(-.8, .8)), s.r.uniform(1.4, 2.8), 1)
    # sombra riscada em cima das ripas
    for i in range(10):
        x = (i + s.r.uniform(.1, .9)) * CELL / 10
        s.line(x, v(RAIL - 1), x + s.r.uniform(1, 5), v(RAIL + s.r.uniform(6, 15)), s.r.uniform(3.4, 5), .6, start=1)
    s.poly(band(-2.4, RAIL + 2, side + 2, side + 4.4, .9), INK)
    s.poly(band(3.4, RAIL - 3.6, side + 2.3, side + 5.2, .8), WOOD)
    s.poly(band(RAIL - 9, RAIL - 3.6, side + 7, side + 5.2, .8), WOOD_DARK)
    for _ in range(3):  # veios compridos
        x, t = s.r.uniform(0, CELL), s.r.uniform(6, RAIL - 6)
        s.line(x, v(t), x + s.r.uniform(24, 50), v(t + s.r.uniform(-1, 1)), s.r.uniform(2.6, 3.6), 1)
    # emenda da madeira, com a corda por cima
    x = CELL / 2 + side * 5
    for i in range(2 if rope else 0):  # duas voltas grossas
        a, lean = x - 8 + i * 12, 4
        loop = [(a - 5, v(-3.5)), (a + 5, v(-4.5)), (a + 5 + lean, v(RAIL + 3)), (a - 5 + lean, v(RAIL + 2.4))]
        s.poly([(p + q, w + z) for (p, w), (q, z) in zip(loop, ((-3.2, -3 * side), (3.2, -3 * side), (3.2, 3 * side), (-3.2, 3 * side)))], INK)
        s.poly(loop, ROPE)
        s.poly([loop[1], loop[2], (loop[2][0] - 3.4, loop[2][1]), (loop[1][0] - 3.4, loop[1][1])], ROPE_DARK)
        for t in (2, 11, 20):  # torcida
            s.line(a - 5 + lean * t / RAIL, v(t + 4), a + 5.4 + lean * t / RAIL, v(t - 1), 3, .3, start=.9, end=.6)


def rails(sides=(0, 1), rope=True, rail=rail):
    s = Sheet(23)
    if 0 in sides:
        rail(s, 0, 1, rope)
    if 1 in sides:
        rail(s, CELL, -1, rope)
    return s.array()


class Skin:
    """Uma aparência da esteira. Outra: gen_robot_art.py."""

    def __init__(self, name, track, rail, post, sides):
        self.name, self.make_track, self.make_rail, self.post = name, track, rail, post
        self.track, self.rails, self.outer = track(), rails(rail=rail), rails((1,), rail=rail)
        self.sides = sides  # grossura do pedaço que se carrega, em dois tons


def pick(sheet, u, v):
    y = np.clip((v + PAD) * SS, 0, sheet.shape[0] - 1).astype(int)
    return sheet[y, (np.mod(u, CELL) * SS).astype(int) % sheet.shape[1]]


def surface(u, v, shift, over, under):
    """Cor e transparência em cada ponto; u ao longo da esteira, v de um lado ao outro."""
    base = pick(under, u - shift, v).copy()
    base[..., 3] = 255.0 * ((v > 6) & (v < CELL - 6))
    top = pick(over, u, v)
    a = top[..., 3:] / 255
    rgb = base[..., :3] * (1 - a) + top[..., :3] * a
    return np.concatenate([rgb, np.maximum(base[..., 3:], top[..., 3:])], -1)


def finish(px):
    """Reduz com média, já premultiplicado."""
    a = px[..., 3:] / 255
    px = np.concatenate([px[..., :3] * a, px[..., 3:]], -1)
    h, w = px.shape[0] // SS, px.shape[1] // SS
    px = px.reshape(h, SS, w, SS, 4).mean((1, 3))
    return Image.fromarray(px.round().astype("uint8"))


def grid(w, h, x0=0, y0=0):
    y, x = np.mgrid[0:h * SS, 0:w * SS]
    return (x + .5) / SS + x0, (y + .5) / SS + y0


def straight_piece(skin, shift, cells=1):
    x, y = grid(CELL * cells, CELL + 2 * PAD, 0, -PAD)
    return finish(surface(x, y, shift, skin.rails, skin.track))


def post():
    """Toco que segura o canto de dentro da curva, visto de cima."""
    size = 56
    img = Image.new("RGBA", (size * SS, size * SS))
    d, r = ImageDraw.Draw(img), random.Random(5)

    def ring(radius, rough, fill, seed):
        pts = []
        for i in range(26):
            a = 2 * math.pi * i / 26
            k = radius + rough * (math.sin(a * 3 + seed) + .6 * math.sin(a * 7 + seed * 2)) + r.uniform(-.4, .4)
            pts.append(((size / 2 + k * math.cos(a)) * SS, (size / 2 + k * math.sin(a)) * SS))
        d.polygon(pts, fill=fill + (255,))

    ring(23, .7, INK, 1)
    ring(17.6, .6, WOOD_DARK, 1.2)
    ring(14.5, .6, (196, 174, 134), 1.4)
    for radius, width in ((8.5, 2.8), (2.4, 2.4)):  # anéis da madeira
        ring(radius, .5, INK, radius)
        ring(radius - width, .5, (196, 174, 134), radius)
    for a in (.5, 2.4, 4.4):  # rachaduras
        c, s = math.cos(a), math.sin(a)
        d.polygon([((size / 2 + x) * SS, (size / 2 + y) * SS) for x, y in ((c * 16 - s * 1.6, s * 16 + c * 1.6), (c * 5, s * 5), (c * 16 + s * 1.6, s * 16 - c * 1.6))], fill=INK + (255,))
    return np.asarray(img).astype(float)


def curve_piece(skin, shift):
    """Entra por cima da imagem e sai pela direita."""
    x, y = grid(CELL + 2 * PAD, CELL + 2 * PAD, -PAD, -PAD)
    r, angle = np.hypot(CELL - x, y), np.arctan2(y, CELL - x)  # centro no canto superior direito
    px = surface(np.clip(angle / (math.pi / 2), 0, 1) * (CELL - .01), r, shift, skin.outer, skin.track)
    px[..., 3] *= (x < CELL) & (y > 0)
    stump = skin.post()
    n = stump.shape[0]
    x0, y0 = int((CELL - 13 + PAD) * SS - n / 2), int((13 + PAD) * SS - n / 2)
    box = px[max(0, y0):y0 + n, x0:x0 + n]
    part = stump[max(0, -y0):, :box.shape[1]][:box.shape[0]]
    a = part[..., 3:] / 255
    box[..., :3] = box[..., :3] * (1 - a) + part[..., :3] * a
    box[..., 3:] = np.maximum(box[..., 3:], part[..., 3:])
    return finish(px)


def roll(skin=None):
    """Um pedaço de esteira visto de lado: serve de ícone e de item no chão."""
    skin = skin or BUNNY
    w, h = 150, CELL
    x, y = grid(w, h)
    px = surface(x, y, 3, rails(rope=False, rail=skin.make_rail), skin.make_track(2.15))  # sem corda e com a cenoura maior: o ícone tem 64 pixels
    px[..., 3] = 255
    top = finish(px)
    corners = [(0, 0), (w, 0), (0, h), (w, h)]
    m = np.array([[.80, .42], [-.40, .66]])  # deita e gira
    pts = [m @ np.array(p) for p in corners]
    x0, y0 = min(p[0] for p in pts) - 12, min(p[1] for p in pts) - 12
    size = (int(max(p[0] for p in pts) - x0 + 13), int(max(p[1] for p in pts) - y0 + 36))
    inv = np.linalg.inv(np.array([[*m[0], -x0], [*m[1], -y0], [0, 0, 1]]))
    flat = top.transform(size, Image.AFFINE, tuple(inv[0]) + tuple(inv[1]), Image.BICUBIC)
    alpha = np.asarray(flat)[..., 3] > 128
    solid = np.zeros_like(alpha)
    side = np.zeros(alpha.shape + (3,))
    for dy in range(20, 0, -1):  # a grossura, em dois tons
        moved = np.zeros_like(alpha)
        moved[dy:] = alpha[:-dy]
        side[moved] = skin.sides[0] if dy > 8 else INK if dy > 4 else skin.sides[1]
        solid |= moved
    solid |= alpha
    fat = Image.fromarray((solid * 255).astype("uint8")).filter(ImageFilter.MaxFilter(17))
    out = Image.new("RGBA", size, INK + (255,))
    out.putalpha(fat.filter(ImageFilter.GaussianBlur(1)))
    out.alpha_composite(Image.fromarray(np.dstack([side, solid * 255]).astype("uint8")))
    out.alpha_composite(unpremultiply(flat))
    return out


def unpremultiply(img):
    a = np.asarray(img).astype(float)
    k = np.maximum(a[..., 3:], 1) / 255
    return Image.fromarray(np.concatenate([(a[..., :3] / k).clip(0, 255), a[..., 3:]], -1).round().astype("uint8"))


def premultiply(img):
    a = np.asarray(img).astype(float)
    return Image.fromarray(np.concatenate([a[..., :3] * a[..., 3:] / 255, a[..., 3:]], -1).round().astype("uint8"))


BUNNY = Skin("wunny_belt", track, rail, post, (SLATS[1], WOOD_DARK))


def belt(skin=BUNNY):
    NAME = skin.name
    shifts = [i * CELL / FRAMES for i in range(FRAMES)]
    half = CELL / 2
    straight = [straight_piece(skin, s) for s in shifts]
    curve = [curve_piece(skin, s) for s in shifts]
    other = [c.transpose(Image.FLIP_TOP_BOTTOM) for c in curve]
    item = roll(skin)
    item = premultiply(item.resize((int(item.width * .72), int(item.height * .72)), Image.LANCZOS))
    build, atlas = make_build({
        "belt_straight": [(i, -half, -half - PAD) for i in straight],
        "belt_curve": [(i, -half - PAD, -half - PAD) for i in curve],
        "belt_other": [(i, -half - PAD, -half - PAD) for i in other],
        "belt_item": [(item, -item.width / 2, -item.height + 8)],
    }, NAME, 2048)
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


if __name__ == "__main__":
    belt()
