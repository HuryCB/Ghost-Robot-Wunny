"""Ícones do menu de construção que destoavam ou sumiam no tamanho em que o jogo os mostra (64 px).

- Chapéus, mochilas e canteiro: refeitos da arte grande do próprio item (os antigos, em
  images/inventoryimages, eram uma redução serrilhada). No atlas levam o prefixo menu_, porque
  images/map_icons já usa os nomes sem prefixo no minimapa.
- Construções altas e finas: a parte que identifica o item ocupa o quadro.
- Mochila-baú: ganha o coelho que a carrega, para não parecer um baú comum.

Só mexe no ícone, nunca no item no mundo. Chamado por icons() de gen_bunnykit_art.py; para voltar
um ícone ao desenho automático, tire-o de MENU_ICONS (os menu_* também são usados nas receitas).
"""
from functools import partial
import numpy as np
from PIL import Image, ImageFilter
from gen_bunnykit_art import Build, ICONS, draw, fit, ramp, straight
from gen_bunny_copies_art import old_build
from gen_bunny_houses_icons import SIZE, head, outline, put

INK = (18, 14, 14, 255)
RIM = (122, 104, 140, 255)  # item preto: contorno claro, senão some no fundo escuro
SNOW = [(0, (14, 12, 16)), (60, (70, 64, 74)), (130, (176, 168, 172)), (200, (236, 230, 224)), (255, (255, 252, 246))]
STRIPES = [(0, (14, 12, 18)), (50, (44, 38, 52)), (110, (150, 142, 158)), (170, (236, 232, 240)), (255, (255, 253, 255))]
BEARD = [(0, (8, 6, 12)), (60, (150, 138, 164)), (130, (92, 82, 104)), (200, (58, 50, 66)), (255, (44, 38, 52))]  # risco claro no escuro


def flat(img):
    rgb, alpha = straight(img)
    return Image.fromarray(np.concatenate([rgb, alpha], 2).clip(0, 255).astype("uint8"))


def framed(img, px=4, color=INK):
    """Ocupa o quadro inteiro, com um contorno que aguenta a redução."""
    room = SIZE - 4 * px
    img = img.crop(img.getbbox())
    k = min(room / img.width, room / img.height)
    img = img.convert("RGBa").resize((round(img.width * k), round(img.height * k)), Image.LANCZOS).convert("RGBA")
    return outline(img, px, color)


def hat(build):
    """O chapéu de frente, como aparece na cabeça."""
    b = Build(build, old_build(build))
    frame = b.symbols[0][1][0]  # os dois só têm a peça swap_hat
    img = b.page(frame).crop(b.box(frame))
    if build == "beardlordhat":
        return framed(flat(ramp(img, STRIPES)), 4, RIM)
    return framed(flat(img))


def pack(dark):
    """A trouxa do chão; a escura sai do mesmo desenho, porque a arte dela é preta lisa."""
    b = Build("swap_coolerpack", old_build("swap_coolerpack"))
    img = b.image("swap_body", 11)
    img = img.crop(img.getbbox())
    img = img.crop((0, 0, img.width, round(img.height * .95)))  # sem os riscos do chão
    return framed(flat(ramp(img, BEARD if dark else SNOW)), 4, RIM if dark else INK)


def planter():
    """O canteiro inclinado, com as cenouras brotando dentro."""
    b = Build("cinnabunnfarm", old_build("cinnabunnfarm"))
    big = lambda img, w: img.resize((w, round(img.height * w / img.width)), Image.LANCZOS)
    page = Image.new("RGBA", (500, 460))
    page.alpha_composite(big(flat(b.image("planter", 5)), 460), (20, 250))
    sprout = flat(b.image("carrot", 4))
    for x, y, w in ((205, 120, 105), (300, 150, 92)):
        img = big(sprout, w)
        page.alpha_composite(img, (x, 325 - img.height + (y - 120) // 3))
    page = page.crop(page.getbbox())
    page = page.resize((page.width, round(page.height * 1.5)), Image.LANCZOS).rotate(-14, Image.BICUBIC, True)
    return framed(vivid(page, 1.45))


def vivid(img, gain):
    rgb = np.asarray(img).astype(float)
    grey = rgb[..., :3].mean(2, keepdims=True)
    rgb[..., :3] = (grey + (rgb[..., :3] - grey) * gain) * 1.3
    return Image.fromarray(rgb.clip(0, 255).astype("uint8"))


def tall(name, stretch, top=0, bottom=1):
    """Mesma arte, só com o trecho [top, bottom] da altura e um pouco mais larga."""
    source, *rest = ICONS_AUTO[name]
    img = draw(name, source, *rest)
    img = img.crop(img.getbbox())
    img = img.crop((0, round(img.height * top), img.width, round(img.height * bottom)))
    img = img.crop(img.getbbox())
    return framed(img.resize((round(img.width * stretch), img.height), Image.LANCZOS))


def bunnypack():
    """O baú e, na frente, o rosto de quem o carrega (mesma composição das casas)."""
    out = Image.new("RGBA", (SIZE, SIZE))
    box = draw("wunny_bunnypack", "treasure_chest", "closed", ("shadow",))
    box = outline(fit(box, SIZE * .84, SIZE), 4)
    out.alpha_composite(box, (0, SIZE - box.height - 14))
    put(out, outline(fit(head("manrabbit_build"), SIZE, SIZE * .84), 4), SIZE, SIZE)
    return out


ICONS_AUTO = dict(ICONS)
MENU_ICONS = {
    "menu_birchnuthat": partial(hat, "birchnuthat"),
    "menu_beardlordhat": partial(hat, "beardlordhat"),
    "menu_coolerpack": partial(pack, False),
    "menu_beardlordpack": partial(pack, True),
    "menu_cinnabunnfarm": planter,
    "bunny_face": lambda: head("manrabbit_build"),  # botões das telas
    "wunny_bunnypack": bunnypack,
    "wunny_bunnytower": partial(tall, "wunny_bunnytower", 1.2, 0, .8),
    "wunny_carrotlantern": partial(tall, "wunny_carrotlantern", 1.1),
    "wunny_catapult": partial(tall, "wunny_catapult", 1.4),
    "wunny_battery_high": partial(tall, "wunny_battery_high", 1, .32),
    "wunny_spotlight": partial(tall, "wunny_spotlight", 1.3, 0, .72),
    "wunny_icebox": partial(tall, "wunny_icebox", 1.15),
}
