"""Altar de Sacrifício: um coelho de pedra escura atrás de uma bacia em chamas, entre duas cenouras de pedra fincadas.
Usa a animação do altar do coelho do jogo. Chamado por gen_bunnykit_art.py.
"""
import math
from PIL import Image, ImageDraw
from gen_bunnykit_art import Build, ramp
from gen_bunny_structures_art import Canvas, Parts, bunny_head, statue_parts, dark, pre, whole_carrot

BASALT = [(0, (0, 0, 0)), (45, (26, 22, 28)), (95, (62, 54, 64)), (150, (98, 88, 100)), (210, (134, 122, 134)), (255, (176, 164, 172))]
EMBER = [(0, (0, 0, 0)), (60, (70, 20, 12)), (120, (158, 52, 22)), (180, (226, 112, 36)), (255, (255, 206, 120))]
K = 4


def sheet(w, h):
    img = Image.new("RGBA", (w * K, h * K))
    return img, ImageDraw.Draw(img)


def tongue(d, x, base, w, h, lean, fill):
    """Uma língua de fogo: barriga larga embaixo, ponta fina e torta em cima."""
    left, right = [], []
    for i in range(25):
        t = i / 24
        half = w / 2 * math.sin(math.pi * min(1, .32 + t * .68)) ** .9 * (1 - t * .25)
        cx = x + lean * t ** 2 + math.sin(t * 5) * w * .07
        y = base - h * t
        left.append(((cx - half) * K, y * K))
        right.append(((cx + half) * K, y * K))
    d.polygon(left + right[::-1], fill=fill + (255,))


def flame(w=190, h=210):
    img, d = sheet(w, h)
    tongues = ((.5, .56, .98, 12), (.27, .36, .66, -14), (.74, .36, .72, 16))
    for grow, fill in ((7, (28, 8, 6)), (0, (206, 62, 24)), (-16, (242, 138, 38)), (-32, (255, 222, 126))):
        for x, tw, th, lean in tongues:
            tw, th = w * tw + grow * 1.6, h * th * .92 + grow * 2
            if tw > 8 and th > 10:
                tongue(d, w * x, h - 8 + grow * .3, tw, th, lean, fill)
    return pre(img.resize((w, h), Image.LANCZOS))


def bowl(w=250, h=96):
    img, d = sheet(w, h)
    line, stone, shade, light = (8, 6, 8, 255), (92, 82, 94, 255), (56, 48, 58, 255), (140, 128, 140, 255)
    px = lambda *v: [n * K for n in v]
    d.pieslice(px(8, -h * .62, w - 8, h - 4), 0, 180, fill=line)
    d.pieslice(px(15, -h * .58, w - 15, h - 11), 0, 180, fill=stone)
    d.chord(px(15, -h * .58, w - 15, h - 11), 28, 152, fill=shade)
    for i in range(7):  # riscos a pena, como na arte do jogo
        x = w * (.2 + i * .035)
        d.line(px(x, 40 + i * 2, x + 9, 52 + i * 3), fill=line, width=2 * K)
    d.rounded_rectangle(px(2, 8, w - 2, 34), 12 * K, fill=line)
    d.rounded_rectangle(px(8, 14, w - 8, 28), 7 * K, fill=light)
    d.rounded_rectangle(px(8, 21, w - 8, 28), 4 * K, fill=stone)
    return pre(img.resize((w, h), Image.LANCZOS))


def sacrifice():
    b, parts = Parts("yotr_rabbitshrine"), statue_parts()
    stone = {n: [ramp(i, BASALT) for i in p] for n, p in parts.items()}
    base = ramp(Build("yotr_rabbitshrine").image("box"), BASALT)
    carrot = ramp(whole_carrot(), EMBER)
    body = Canvas()
    body.add(base, 0, -62, 1.35, sx=1.35)
    body.add(stone["body"][0], 0, -232, 1.0)
    bunny_head(body, 0, -356, 1.06, stone)
    for side in (-1, 1):
        body.add(carrot, side * 160, -178, 150 / carrot.width, -side * 98, flip=side > 0)
    body.add(flame(), 0, -226)
    body.add(bowl(), 0, -112)
    b.put("box", 0, body, (21.85, -54.65), 1.06 * 1.14)  # 1.14: um pouco menor que o desenho
    for symbol in ("head", "horns", "straw", "boards", "snow"):
        if b.frames(symbol):
            b.drop(symbol)
    if b.frames("burnt"):
        b.put("burnt", 0, dark(body))
    b.save("wunny_sacrificealtar")
