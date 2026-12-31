"""Gera anim/wunny_arm.zip: o braço coelho, visto de cima e deitado no chão como a esteira.

Um coelho de pelo claro num toco, com um braço de madeira que gira de trás (onde pega) para a frente (onde põe).
O símbolo "held" é vazio: o jogo o troca pela imagem do item carregado.
    python tools/gen_arm_art.py
"""
import math, os, zipfile
from PIL import Image
from gen_bunny_armor_anim import dump, smallhash
from gen_royal_art import write_tex
from gen_burrow_art import ROOT, make_build, element, animation
import gen_belt_art as belt
from gen_belt_art import Sheet, SS, CELL, PAD, INK, WOOD, WOOD_DARK, SLATS, ROPE, ROPE_DARK, premultiply, carrot

FUR, FUR_DARK, PINK = (232, 220, 196), (186, 170, 142), (206, 142, 130)
REACH = 122  # do meio do toco até a palma


class Page(Sheet):
    """Folha solta (não se repete), com o meio em (0, 0)."""

    def __init__(self, w, h, seed):
        super().__init__(seed)
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        from PIL import ImageDraw
        self.d = ImageDraw.Draw(self.img)

    def poly(self, pts, fill):
        self.d.polygon([((x + self.w / 2) * SS, (y + self.h / 2) * SS) for x, y in pts], fill=tuple(fill) + (255,))

    def done(self):
        return premultiply(self.img.resize((self.w, self.h), Image.BOX))


def oval(cx, cy, rx, ry, turn=0, n=22):
    c, s = math.cos(turn), math.sin(turn)
    pts = [(rx * math.cos(2 * math.pi * i / n), ry * math.sin(2 * math.pi * i / n)) for i in range(n)]
    return [(cx + x * c - y * s, cy + x * s + y * c) for x, y in pts]


def base():
    """Estrado com a cenoura apontando para a frente e o toco onde o coelho fica."""
    p = Page(170, 170, 31)
    for i in range(9):  # riscos no chão
        x, y = p.r.uniform(-74, 40), p.r.choice((-1, 1)) * p.r.uniform(62, 72)
        p.line(x, y, x + p.r.uniform(18, 36), y + p.r.uniform(-1, 1), p.r.uniform(2, 3.4), 1)
    p.poly(p.rough([(-68, -64), (68, -64), (68, 64), (-68, 64)], 1.6), INK)
    for i in range(3):
        y0, y1 = -60 + i * 41, -60 + i * 41 + 36
        a, b = p.r.uniform(-3, 2), p.r.uniform(-2, 3)
        p.poly(p.rough([(-63 + a, y0), (63 + b, y0 + p.r.uniform(-1, 1)), (63 + b, y1), (-63 + a, y1)], 1), SLATS[i])
        p.line(-60, y1 - 3, 60, y1 - 3, 7, .5, fill=tuple(int(c * .74) for c in SLATS[i]), start=.8, end=.6)
        for x in (-56, 30):
            p.line(x, y0 + p.r.uniform(8, 24), x + p.r.uniform(20, 32), y0 + p.r.uniform(8, 24), 3.2, 1.5)
        for x in (-55, 55):
            p.outlined(oval(x, (y0 + y1) / 2, 2.4, 2.4, 0, 7), (176, 172, 156), 2)
    carrot(p, 40, 0, 1.05)
    p.poly(p.rough(oval(-6, 0, 39, 38), 1.2), INK)
    p.poly(p.rough(oval(-6, 0, 33.5, 32.5), .9), WOOD_DARK)
    p.poly(p.rough(oval(-6, 0, 29, 28), .9), (196, 174, 134))
    p.poly(p.rough(oval(-6, 0, 22, 21), 1), INK)
    p.poly(p.rough(oval(-6, 0, 19, 18), 1), (180, 158, 120))
    return p.done()


def arm():
    """Aponta para +x; o pivô é o meio do toco."""
    p = Page(330, 110, 47)
    p.poly(p.rough([(4, -12), (96, -10), (96, 10), (4, 12)], 1.2), INK)
    p.poly(p.rough([(6, -7), (96, -5.4), (96, 5), (6, 7)], .8), WOOD)
    p.poly([(6, 2.4), (96, 1.6), (96, 5), (6, 7)], WOOD_DARK)
    p.line(30, -2, 62, -1, 3, 1)
    p.line(52, 2, 88, 1, 2.6, 1)
    for x in (74, 86):  # corda que prende a pata
        loop = [(x - 5, -12), (x + 4, -12.5), (x + 6, 12), (x - 3, 12.5)]
        p.outlined(loop, ROPE, 3.2)
        p.poly([loop[1], loop[2], (loop[2][0] - 3, loop[2][1]), (loop[1][0] - 3, loop[1][1])], ROPE_DARK)
        for y in (-7, 0, 7):
            p.line(x - 5, y + 3, x + 6, y - 2, 2.8, .3, start=.9, end=.6)
    cx = REACH - 6
    for side in (-1, 0, 1):  # dedos, abertos para pegar
        p.outlined(p.rough(oval(cx + 25 - abs(side) * 5, side * 17, 13, 8.5, side * .35), .7), FUR, 4.6)
    p.outlined(p.rough(oval(cx + 4, 0, 24, 23), 1), FUR, 4.8)
    p.poly(oval(cx + 21 - 5, -16, 9, 5, -.35), FUR), p.poly(oval(cx + 23, 0, 9, 6), FUR), p.poly(oval(cx + 16, 16, 9, 5, .35), FUR)
    p.poly(p.rough([(cx - 16, 8), (cx - 4, 20), (cx + 12, 20), (cx + 4, 13), (cx - 8, 9)], .8), FUR_DARK)
    p.outlined(p.rough(oval(cx + 4, 0, 9, 8), .6), PINK, 2.6)
    for y in (-9, 10):  # pelo
        p.line(cx - 16, y, cx - 7, y * .8, 2.8, 1)
    return p.done()


def head():
    """Cabeça vista de cima: olha para +x e as orelhas caem para trás."""
    p = Page(170, 110, 59)
    for side in (-1, 1):
        ear = [(-8, side * 6), (-24, side * 9), (-46, side * 15), (-66, side * 25), (-72, side * 32), (-60, side * 34), (-40, side * 29), (-18, side * 20)]
        p.outlined(p.rough(ear, 1), FUR, 4.8)
        p.poly([(-20, side * 13), (-42, side * 18), (-61, side * 27), (-58, side * 30), (-40, side * 25), (-22, side * 17)], PINK)
        p.line(-24, side * 18.5, -50, side * 26, 2.6, 1)
    p.outlined(p.rough([(24, 0), (20, -12), (8, -20), (-8, -21), (-20, -13), (-24, 0), (-20, 13), (-8, 21), (8, 20), (20, 12)], 1, 7), FUR, 5)
    p.poly(p.rough([(18, 8), (8, 18), (-8, 19), (-18, 12), (-8, 12), (6, 10)], .8), FUR_DARK)
    for side in (-1, 1):  # olhos e bochechas
        p.poly(p.rough(oval(11, side * 11, 4.4, 5), .4), INK)
        p.poly(oval(12, side * 10, 1.6, 1.8, 0, 8), (190, 50, 44))
        p.line(17, side * 5, 24, side * 11, 2, .5)
    p.outlined(oval(22.5, 0, 3.4, 4, 0, 10), PINK, 2.4)
    for y in (-8, 0, 7):  # topete
        p.line(-14, y, -2, y * .7, 3, 1.5)
    return p.done()


def pose(angle, stretch=1, tilt=0, held=True):
    """Da frente para trás. tilt: a cabeça chega um pouco depois do braço."""
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    x0 = -6
    els = [element("arm_head", 0, x0, 0, angle + tilt, 1)]
    if held:
        d = REACH * stretch
        els.append(element("held", 0, x0 + c * d, s * d, 0, 1))
    els.append(element("arm_beam", 0, x0, 0, angle, stretch, 1))
    els.append(element("arm_base", 0, 0, 0))
    return els


def ease(t):
    return t * t * (3 - 2 * t)


def swing(first, last, n, held):
    out = []
    for i in range(n):
        t = i / (n - 1)
        out.append(pose(first + (last - first) * ease(t), 1 - .10 * math.sin(math.pi * t), -(last - first) / 180 * 22 * math.sin(math.pi * t), held))
    return out


class Skin:
    """Uma aparência do braço. Outra: gen_robot_art.py."""

    def __init__(self, name, base, arm, head):
        self.name, self.base, self.arm, self.head = name, base, arm, head


BUNNY = Skin("wunny_arm", base, arm, head)


def everything(skin=BUNNY):
    NAME = skin.name
    half = lambda img: (img, -img.width / 2, -img.height / 2)
    build, atlas = make_build({
        "arm_base": [half(skin.base())], "arm_beam": [half(skin.arm())], "arm_head": [half(skin.head())],
        "held": [half(Image.new("RGBA", (64, 64)))],
    }, NAME, 512)
    box = (0, 0, 330, 330)
    nod = lambda i: 4 * math.sin(2 * math.pi * i / 45) + (9 * math.sin(math.pi * (i - 30) / 6) if 30 <= i < 36 else 0)
    anims = [
        animation("wait", [pose(180, 1, nod(i), False) for i in range(45)], box, NAME),
        animation("swing", swing(180, 360, 13, True), box, NAME),
        animation("hold", [pose(360, 1, nod(i) * .6, True) for i in range(45)], box, NAME),
        animation("back", swing(360, 180, 12, False), box, NAME),
        animation("item", [[element("arm_head", 0, 4, -22, -20, .6), element("arm_beam", 0, 0, -20, -28, .6), element("arm_base", 0, 0, -18, 0, .6, .4)]], (0, -20, 200, 90), NAME),
    ]
    names = {smallhash(n): n for n in (NAME, "arm_base", "arm_beam", "arm_head", "held")}
    path = os.path.join(ROOT, "anim", NAME + ".zip")
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("anim.bin", dump(4, anims, names))
        z.writestr("build.bin", build)
        z.writestr("atlas-0.tex", write_tex(atlas))
    print(NAME, os.path.getsize(path), "bytes")


def still(angle=180, tilt=0, size=(420, 220), skin=BUNNY):
    """O desenho montado, para o ícone e para conferir sem abrir o jogo."""
    out = Image.new("RGBA", size)
    def put(img, x, turn):
        img = belt.unpremultiply(img).rotate(-turn, Image.BICUBIC, expand=True)
        out.alpha_composite(img, (int(size[0] / 2 + x - img.width / 2), int(size[1] / 2 - img.height / 2)))
    put(skin.base(), 0, 0), put(skin.arm(), -6, angle), put(skin.head(), -6, angle + tilt)
    return out


def icon(skin=BUNNY):
    return still(-38, -8, (420, 420), skin)


if __name__ == "__main__":
    everything()
