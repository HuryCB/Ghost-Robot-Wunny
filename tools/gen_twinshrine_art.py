"""Santuário dos Gêmeos: dois coelhos de pedra, um claro e um roxo, com um orbe entre eles.
Usa a animação do altar do coelho do jogo. Chamado por gen_bunnykit_art.py.
"""
import numpy as np
from PIL import Image
from gen_bunnykit_art import Build, ramp, CREAM
from gen_bunny_structures_art import Canvas, Parts, bunny_head, statue_parts, dark

STONE = [(0, (0, 0, 0)), (45, (40, 36, 48)), (95, (92, 86, 104)), (150, (142, 136, 154)), (255, (206, 200, 214))]
VIOLET = [(0, (0, 0, 0)), (60, (44, 26, 66)), (120, (106, 72, 146)), (170, (154, 116, 196)), (210, (194, 162, 228)), (255, (234, 216, 250))]


def orb(size=150):
    k = 3
    yy, xx = np.mgrid[0:size * k, 0:size * k] / (size * k / 2) - 1
    r = np.hypot(xx, yy)
    light = np.clip(1 - np.hypot(xx + .3, yy + .35), 0, 1)
    swirl = .5 + .5 * np.sin(6 * np.arctan2(yy, xx) + 9 * r)
    rgb = np.stack([110 + 130 * light + 24 * swirl, 80 + 150 * light + 30 * swirl, 190 + 65 * light], 2)
    rgb[r > .86] = 0
    alpha = np.clip((.98 - r) * 60, 0, 1)[..., None]
    out = np.concatenate([rgb.clip(0, 255) * alpha, alpha * 255], 2)
    return Image.fromarray(out.astype("uint8")).resize((size, size), Image.LANCZOS)


def twinshrine():
    b, parts = Parts("yotr_rabbitshrine"), statue_parts()
    other = {n: [ramp(i, VIOLET) for i in p] for n, p in parts.items()}
    base = ramp(Build("yotr_rabbitshrine").image("box"), STONE)
    body = Canvas()
    body.add(base, 0, -58, 1.3, sx=1.25)
    for p, side in ((parts, -1), (other, 1)):
        body.add(p["body"][0], side * 98, -170, .74)
        bunny_head(body, side * 98, -282, .82, p)
    body.add(orb(), 0, -182)
    for p, side in ((parts, -1), (other, 1)):
        body.add(p["arms"][1 if side < 0 else 0], side * 58, -146, .56)
    b.put("box", 0, body, (21.85, -54.65), 1.06)
    for symbol in ("head", "horns", "straw", "boards", "snow"):
        if b.frames(symbol):
            b.drop(symbol)
    if b.frames("burnt"):
        b.put("burnt", 0, dark(body))
    b.save("wunny_twinshrine")
