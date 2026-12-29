"""Arte do laço de criação (wunny_farmbow): laço vermelho com uma cenoura no nó.

Usa a animação parada de um livro do jogo ("books", "book_tentacles"), que mostra uma imagem só.
Chamado por gen_bunnykit_art.py; sozinho: python tools/gen_farmbow_art.py "<DST>/data/anim"
"""
from PIL import Image, ImageDraw
from gen_bunnykit_art import Build
from gen_warbook_art import keep

INK = (22, 12, 14, 255)
RED, SHADE, LIGHT = (190, 44, 48, 255), (128, 26, 38, 255), (226, 96, 88, 255)
CARROT, TOP, LEAF = (232, 126, 40, 255), (250, 172, 84, 255), (104, 138, 52, 255)


def bow(w, h):
    k = 4
    img = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(img)
    X, Y = w * k / 100, h * k / 100
    P = lambda pts, m=1: [((50 + (x - 50) * m) * X, y * Y) for x, y in pts]

    def blob(pts, color, line=9):
        d.polygon(pts, fill=color)
        d.line(pts + pts[:2], fill=INK, width=line, joint="curve")

    for m in (-1, 1):  # pontas, alças e a dobra escura de cada alça
        blob(P([(52, 48), (66, 60), (82, 92), (68, 86), (60, 97), (50, 60)], m), SHADE)
    for m in (-1, 1):
        blob(P([(50, 42), (66, 18), (84, 7), (94, 14), (96, 38), (92, 62), (82, 70), (66, 62), (50, 52)], m), RED)
        d.polygon(P([(55, 45), (76, 34), (89, 32), (88, 48), (76, 52)], m), fill=SHADE)
        d.line(P([(67, 23), (83, 13), (90, 18)], m), fill=LIGHT, width=9, joint="curve")
    for x0, x1 in ((50, 43), (50, 50), (50, 57)):
        d.line([(x0 * X, 34 * Y), (x1 * X, 13 * Y)], fill=INK, width=22)
    for x0, x1 in ((50, 43), (50, 50), (50, 57)):
        d.line([(x0 * X, 34 * Y), (x1 * X, 14 * Y)], fill=LEAF, width=11)
    blob(P([(42, 32), (50, 28), (58, 32), (60, 42), (56, 60), (50, 78), (44, 60), (40, 42)]), CARROT)
    d.line(P([(45, 37), (45, 48)]), fill=TOP, width=9)
    for x0, x1, y in ((52, 58, 44), (43, 49, 54), (51, 55, 62)):
        d.line([(x0 * X, y * Y), (x1 * X, y * Y)], fill=(158, 74, 22, 255), width=6)
    return img.convert("RGBa").resize((w, h), Image.BOX)


def everything():
    b = Build("books")

    def paint(im, i):
        if i != 3:
            return im
        a = bow(round(im.width * .62), im.height - 4)
        out = Image.new("RGBA", im.size)
        out.paste(Image.frombytes("RGBA", a.size, a.tobytes()), ((im.width - a.width) // 2, 2))
        return out
    b.edit("books01", paint)
    keep(b, {"books01": {3}}, (256, 256))
    b.save("wunny_farmbow")


if __name__ == "__main__":
    everything()
