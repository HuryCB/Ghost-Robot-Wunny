"""Coelho carregador: o baú nas costas (desenhado no próprio torso) e a mochila-baú.

O torso tem um desenho por lado (0 frente, 1 e 3 perfil, 2 costas, 4 e 5 meio de costas e meio de
frente), então basta pôr o baú em cada um: ele acompanha todas as animações, some com a toca e não
precisa de entidade extra. Chamado por gen_bunnykit_art.py.
"""
import os
import numpy as np
from PIL import Image, ImageDraw
from gen_bunnykit_art import Build, ROOT, CARROT, draw, ramp, straight
from gen_bunny_structures_art import Canvas, Parts, pre, whole_carrot

STRAP = (122, 78, 44, 255)
STRAP_DARK = (84, 50, 26, 255)


def chest():
    b = Build("treasure_chest")
    gold = lambda rgb: (rgb[..., 0] > rgb[..., 2] + 45) & (rgb[..., 1] > rgb[..., 0] * .82)
    for name in ("chest01", "keyhole"):
        b.edit(name, lambda im, i: ramp(im, CARROT, gold))
    b.save("wunny_bunnypack")


def chest_image():
    """O baú fechado, sem a sombra do chão."""
    img = draw("wunny_bunnypack", "treasure_chest", "closed", ("shadow",))
    img = img.crop(img.getbbox())
    img = img.crop((0, 0, img.width, round(img.height * .93)))
    w, h = img.size
    ImageDraw.Draw(img).line([(w * .07, h - 3), (w * .91, h - 3)], fill=(0, 0, 0, 255), width=6)  # sem os riscos do chão
    return pre(img)


def strap(points, width):
    """Correia de couro com contorno, em coordenadas da folha 600 x 600 (origem no meio)."""
    k = 3
    img = Image.new("RGBA", (600 * k, 600 * k))
    d = ImageDraw.Draw(img)
    pts = [((x + 300) * k, (y + 300) * k) for x, y in points]
    for color, w in (((0, 0, 0, 255), width + 9), (STRAP, width), (STRAP_DARK, 3)):
        d.line(pts, fill=color, width=round(w * k), joint="curve")
        for x, y in (pts[0], pts[-1]) if w > 3 else ():
            r = w * k / 2
            d.ellipse([x - r, y - r, x + r, y + r], fill=color)
    return pre(img.resize((600, 600), Image.LANCZOS))


def clip(img, body):
    """Só a parte da correia que passa por cima do pelo."""
    a, m = np.asarray(img).astype(float), np.asarray(body).astype(float)[..., 3:] / 255
    return Image.fromarray((a * m).clip(0, 255).round().astype("uint8"))


def bunnyman(source, name, folder=None):
    b = Parts(source) if folder is None else Parts.__new__(Parts)
    if folder is not None:
        Build.__init__(b, source, folder)
        b.new = []
    box, carrot = chest_image(), whole_carrot()
    for i, frame in enumerate(list(b.frames("manrabbit_torso"))):
        body = b.image("manrabbit_torso", i)
        x, y = frame[2], frame[3]  # centro da peça na animação
        w = body.width
        sheet = Canvas(600, (300, 300)).add(body, 0, 0).image()
        out = Canvas(600, (300, 300))

        def straps(*lines):
            for line in lines:
                out.add(clip(strap(line, 20), sheet), 0, 0)
        # Canvas põe o novo por cima do que já existe
        if i == 0:  # frente: o baú aparece por trás dos ombros
            out.add(box, 0, -88, 1.36).add(body, 0, 0)
            straps([(-62, -170), (-74, -40), (-104, 60)], [(62, -170), (74, -40), (104, 60)])
        elif i in (1, 3):  # perfil, virado para a direita
            out.add(box, -w * .5, -22, 1.12, 6, sx=.74).add(body, 0, 0)
            straps([(-10, -170), (44, -70), (30, 20), (0, 44)])
        elif i == 2:  # costas
            out.add(body, 0, 0)
            straps([(-62, -170), (-70, -60)], [(62, -170), (70, -60)])
            out.add(box, 0, -6, 1.16)
        elif i == 4:  # meio de costas
            out.add(body, 0, 0)
            straps([(0, -170), (10, -60)])
            out.add(box, -30, -8, 1.05, sx=.86)
        else:  # meio de frente: o baú sai por trás
            out.add(box, -w * .42, -30, 1.1, sx=.7).add(body, 0, 0)
            straps([(20, -170), (40, -40), (20, 60)])
        b.put("manrabbit_torso", i, out, (-x, -y))
    b.save(name)


def everything():
    chest()
    bunnyman("manrabbit_build", "wunny_packbunnyman_build")
    bunnyman("royal_manrabbit_build", "royal_wunny_packbunnyman_build", os.path.join(ROOT, "anim"))
