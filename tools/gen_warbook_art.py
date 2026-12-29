"""Arte do livro de guerra da Wunny (wunny_warbook) e dos coelhos que saem dele.

O livro parte do 'On Tentacles' do jogo: capa cor de cenoura com uma cabeça de coelho no lugar da
espiral. Os coelhos são feitos do papel do livro: pelo de pergaminho com sombra de tinta.
Chamado por gen_bunnykit_art.py; sozinho: python tools/gen_warbook_art.py "<DST>/data/anim"
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from gen_bunnykit_art import Build, draw, join, ramp, straight
from gen_bunny_copies_art import old_build

COVER = [(0, (0, 0, 0)), (40, (84, 34, 10)), (72, (168, 80, 24)), (92, (214, 112, 34)), (255, (255, 206, 130))]
PAPER = [(0, (0, 0, 0)), (40, (30, 32, 54)), (104, (112, 116, 150)), (150, (214, 204, 186)), (177, (247, 236, 208)), (255, (255, 252, 240))]
CREAM, INK = (250, 240, 214, 255), (24, 12, 10, 255)
SIDE = 400

purple = lambda rgb: (rgb[..., 2] > rgb[..., 1] + 12) & (rgb[..., 0] > rgb[..., 1] + 4)


def emblem():
    """Cabeça de coelho num quadrado, vista de frente: silhueta simples, que aguenta a redução."""
    img = Image.new("RGBA", (SIDE, SIDE))
    d = ImageDraw.Draw(img)
    for grow, color in ((13, INK), (0, CREAM)):
        for side in (-1, 1):
            ear = Image.new("RGBA", (SIDE, SIDE))
            ImageDraw.Draw(ear).ellipse([200 - 34 - grow, 34 - grow, 200 + 34 + grow, 220 + grow], fill=color)
            img.alpha_composite(ear.rotate(-side * 17, Image.BICUBIC, center=(200, 260)))
        d.ellipse([200 - 104 - grow, 176 - grow, 200 + 104 + grow, 350 + grow], fill=color)
    for side in (-1, 1):
        d.ellipse([200 + side * 48 - 17, 240, 200 + side * 48 + 17, 280], fill=INK)
    d.polygon([(182, 290), (218, 290), (200, 312)], fill=(214, 90, 90, 255))
    return img


def onto(img, art, corner, right, down):
    """Cola a arte quadrada no paralelogramo da capa (canto, ponta da direita, ponta de baixo)."""
    m = np.array([[(right[0] - corner[0]) / SIDE, (down[0] - corner[0]) / SIDE, corner[0]],
                  [(right[1] - corner[1]) / SIDE, (down[1] - corner[1]) / SIDE, corner[1]], [0, 0, 1]])
    k = 4
    inv = np.linalg.inv(np.diag([k, k, 1]) @ m)
    big = art.convert("RGBa").transform((img.width * k, img.height * k), Image.AFFINE, tuple(inv[0]) + tuple(inv[1]), Image.BILINEAR)
    small = big.resize(img.size, Image.BOX)
    a, b = np.asarray(img).astype(float), np.asarray(small).astype(float)
    return Image.fromarray((b + a * (1 - b[..., 3:] / 255)).clip(0, 255).round().astype("uint8"))  # premultiplicado, como o jogo


def keep(b, symbols, page_size):
    """Só os símbolos e quadros pedidos, numa folha do tamanho certo."""
    sheet, verts, kept, x, y, row = Image.new("RGBA", page_size), [], [], 0, 0, 0
    for h, frames in b.symbols:
        wanted = symbols.get(b.names.get(h))
        if wanted is None:
            continue
        out = []
        for f in frames:
            if wanted is not True and f[0] not in wanted:
                continue
            page, (x0, y0, x1, y1) = b.page(f), b.box(f)
            piece = page.crop((x0, y0, x1, y1))
            if x + piece.width > page_size[0]:
                x, y, row = 0, y + row + 4, 0
            assert y + piece.height <= page_size[1]
            sheet.paste(piece, (x, y))
            v = np.array(b.verts[f[6]:f[6] + f[7]])
            v[:, 3] = (v[:, 3] * page.width - x0 + x) / page_size[0]
            v[:, 4] = 1 - ((1 - v[:, 4]) * page.height - y0 + y) / page_size[1]
            v[:, 5] = 0
            f = list(f)
            f[6] = sum(len(i) for i in verts)
            verts.append(v)
            out.append(tuple(f))
            x, row = x + piece.width + 4, max(row, piece.height)
        kept.append((h, out))
    b.symbols, b.verts, b.atlases = kept, np.concatenate(verts), [sheet]


def book():
    def cover(im, i, quad, art):
        rgb, _ = straight(im)
        # A espiral sai de baixo do emblema: o miolo da capa vira cor lisa
        out = ramp(im, COVER, purple)
        if art is None:
            return out
        corner, right, down = (np.array(p, float) for p in quad)
        inner = lambda u, v: tuple(corner + (right - corner) * u + (down - corner) * v)
        flat = Image.new("RGBA", (SIDE, SIDE), (214, 112, 34, 255))
        out = onto(out, flat, inner(.1, .08), inner(.9, .08), inner(.1, .92))
        return onto(out, art, inner(.12, .08), inner(.88, .08), inner(.12, .92))

    art = emblem()
    b = Build("books")
    # no chão, o livro está deitado: a "cabeça" aponta para o canto de cima
    b.edit("books01", lambda im, i: cover(im, i, ((28, 54), (108, 9), (112, 96)), art) if i == 3 else im)
    keep(b, {"books01": {3}}, (256, 256))
    b.save("wunny_warbook")

    b = Build("swap_books")
    b.edit("book_tentacles_closed", lambda im, i: cover(im, i, ((88, 64), (152, 24), (46, 212)), art))
    b.edit("book_tentacles_open", lambda im, i: cover(im, i, None, None))
    keep(b, {"book_tentacles_closed": True, "book_tentacles_open": True}, (1024, 256))
    b.save("swap_wunny_warbook")


def bunnyman():
    b = Build("daymanrabbit_build", old_build("daymanrabbit_build"))
    fur = lambda rgb: (rgb[..., 0] > rgb[..., 2] + 8) & (rgb[..., 0] - rgb[..., 1] < 70)
    known = dict(b.names)
    for h, _ in b.symbols:  # o build antigo não guarda o nome de todas as peças
        b.names.setdefault(h, "peca%d" % h)
        b.edit(b.names[h], lambda im, i: ramp(im, PAPER, fur))
    b.names = known
    b.save("wunny_bookbunnyman_build")


def everything():
    book()
    bunnyman()


if __name__ == "__main__":
    everything()
