"""Saco de Mudança: o saco de batatas do jogo em pano claro, com a cabeça de coelho no lugar da batata.
Chamado por gen_bunnykit_art.py.
"""
import numpy as np
from gen_bunnykit_art import Build, ramp, straight
from gen_warbook_art import emblem, onto

SACK = [(0, (0, 0, 0)), (45, (44, 30, 30)), (85, (132, 96, 74)), (125, (196, 156, 116)), (175, (226, 194, 150)), (255, (255, 238, 206))]
PATCH = [(0, (0, 0, 0)), (60, (120, 54, 16)), (130, (214, 116, 40)), (175, (240, 150, 62)), (255, (255, 206, 130))]


def is_patch(rgb):  # a batata: amarelo-esverdeado; a corda é mais clara
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (np.minimum(r, g) > b * 1.45) & (r < 205) & (r > 70)


def movesack():
    b = Build("potato_sack")

    def paint(im, i):
        rgb, alpha = straight(im)
        mask = is_patch(rgb)
        out = ramp(ramp(im, SACK, lambda _: ~mask), PATCH, lambda _: mask)
        ys, xs = np.nonzero(mask & (alpha[..., 0] > 128))
        if im.height > 200 and len(xs) > 6000:  # de frente: o coelho em cima do remendo
            x0, x1, y0, y1 = (np.percentile(v, p) for v, p in ((xs, 1), (xs, 99), (ys, 1), (ys, 99)))
            side = min(x1 - x0, y1 - y0) * .82
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            out = onto(out, emblem(), (cx - side / 2, cy - side / 2), (cx + side / 2, cy - side / 2), (cx - side / 2, cy + side / 2))
        return out

    for symbol in ("potato_sack_empty01", "swap_body"):
        b.edit(symbol, paint)
    b.save("wunny_movesack")
