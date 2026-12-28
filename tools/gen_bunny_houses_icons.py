"""Ícones das construções da Wunny que dividiam o mesmo desenho: as casas de coelho e as tocas.

Cada casa mostra o próprio build e, na frente, o rosto do coelho que mora nela. Vai para o atlas
images/wunny_bunnykit; chamado por icons() de gen_bunnykit_art.py.
"""
import os
from functools import partial
import numpy as np
from PIL import Image, ImageFilter
from gen_bunnykit_art import Build, DST, ROOT, draw, fit, straight
from gen_bunny_copies_art import old_build

SIZE = 240  # desenha grande e o atlas reduz para 64
HEAD = ("manrabbit_head", "manrabbit_ear")
RABBIT = ("head", "torso", "ear", "ear2", "eye", "tail", "mouth", "chest", "foot", "thigh", "arm_upper", "arm_lower")

# receita: (build da casa, build do coelho, altura da casa, detalhe)
HOUSES = {
    "newbunnyhouse": ("rabbit_house", "manrabbit_build", 1, "axe"),
    "daybunnyhouse": ("daybunnyhouse", "daymanrabbit_build", 1, None),
    "dwarfbunnyhouse": ("daybunnyhouse", "manrabbit_build", .62, None),
    "everythingbunnyhouse": ("everythingbunnyhouse", "everythingmanrabbit_build", 1, None),
    "shadowbunnyhouse": ("shadowbunnyhouse", "shadowmanrabbit_build", 1, None),
    "ultrabunnyhouse": ("ultrabunnyhouse", "ultramanrabbit_build", 1, None),
    "bunnykinghouse": ("rabbit_house", "manrabbit_build", 1, "crown"),
}


def folder_of(build):
    return DST if os.path.exists(os.path.join(DST, build + ".zip")) else old_build(build)


def solid(img):
    """A arte das sombras é translúcida: no ícone ela sumiria."""
    a = np.asarray(img).copy()
    a[..., 3] = np.minimum(a[..., 3] * 1.0 * 255 / max(1, np.percentile(a[..., 3][a[..., 3] > 0], 60)), 255)
    return Image.fromarray(a)


def outline(img, px, color=(18, 14, 14, 255)):
    """Contorno escuro, para o rosto não se misturar com a casa."""
    pad = Image.new("RGBA", (img.width + 4 * px, img.height + 4 * px))
    pad.alpha_composite(img, (2 * px, 2 * px))
    mask = pad.getchannel("A").point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(2 * px + 1))
    out = Image.new("RGBA", pad.size)
    out.paste(color, (0, 0), mask)
    out.alpha_composite(pad)
    return out


def symbol(build, name, index):
    rgb, alpha = straight(Build(build).image(name, index))
    return Image.fromarray(np.concatenate([rgb, alpha], 2).clip(0, 255).astype("uint8"))


def head(build):
    folder = folder_of(build)
    img = draw(build, "manrabbit_basic", "idle_loop", (), folder=folder, only=HEAD)
    # As orelhas de trás descem ao lado do rosto e, sem o corpo, parecem pernas: fica só o que está acima.
    x0, y0, x1, y1 = draw(build, "manrabbit_basic", "idle_loop", (), folder=folder, only=HEAD[:1]).getbbox()
    a = np.asarray(img).copy()
    a[y0 + (y1 - y0) // 4:, :x0] = a[y0 + (y1 - y0) // 4:, x1:] = 0
    img = Image.fromarray(a)
    img = img.crop(img.getbbox())
    return solid(img) if "shadow" in build else img


def put(canvas, img, right, bottom):
    canvas.alpha_composite(img, (max(0, round(right - img.width)), max(0, round(bottom - img.height))))


def house_icon(house, bunny, scale, detail):
    out = Image.new("RGBA", (SIZE, SIZE))
    rim = (132, 104, 168, 255) if "shadow" in house else (18, 14, 14, 255)  # preto no escuro não se vê
    home = draw(house, "rabbit_house", "idle", (), folder=folder_of(house))
    if "shadow" in house:
        home = outline(solid(home), 7, rim)
    home = fit(home, SIZE * .86 * scale, SIZE * scale)
    out.alpha_composite(home, (0 if scale == 1 else round(SIZE * .16), SIZE - home.height))
    face = head(bunny)
    face = outline(fit(face, SIZE, SIZE * (.78 if scale == 1 else .55)), 4, rim)
    put(out, face, SIZE if scale == 1 else SIZE * .88, SIZE)
    if detail == "axe":
        tool = outline(fit(symbol("swap_axe", "swap_axe", 0), SIZE * .36, SIZE * .46), 3)
        put(out, tool, SIZE * .6, SIZE)
    if detail == "crown":
        crown = outline(fit(symbol("hat_ruins", "swap_hat", 0), face.width * .95, SIZE), 3)
        put(out, crown, SIZE - (face.width - crown.width) / 2, SIZE - face.height * .37)
    return out


def hole_icon(peek):
    """Toca comum: só o coelhinho na beirada. Toca de viagem da Wunny: um bunnyman saindo dela."""
    out = Image.new("RGBA", (SIZE, SIZE))
    hole = fit(draw("rabbit_hole", "rabbit_hole", "idle", (), folder=DST), SIZE, SIZE)
    top = SIZE - hole.height
    if peek:
        out.alpha_composite(hole, (0, top))
        face = outline(fit(head("manrabbit_build"), SIZE * .8, SIZE * .95), 4)
        face = face.crop((0, 0, face.width, round(face.height * .84)))
        out.alpha_composite(face, ((SIZE - face.width) // 2, max(0, round(top + hole.height * .5 - face.height))))
        front = hole.crop((0, round(hole.height * .42), hole.width, hole.height))
        out.alpha_composite(front, (0, top + round(hole.height * .42)))
    else:
        out.alpha_composite(hole, (0, top))
        rabbit = outline(fit(draw("rabbit_build", "ds_rabbit_basic", "idle", (), folder=DST, only=RABBIT), SIZE * .75, SIZE * .7), 4)
        put(out, rabbit, SIZE * .9, SIZE * .9)
    return out


def lucy_cane():
    """Mesma bengala dupla, feita com a Lucy no lugar do machado."""
    cane = fit(draw("swap_wunnypickaxecane", "cane", "idle", ()), SIZE, SIZE)
    out = Image.new("RGBA", (SIZE, SIZE))
    out.alpha_composite(cane, ((SIZE - cane.width) // 2, 0))
    put(out, outline(fit(draw("Lucy_axe", "Lucy_axe", "idle", (), folder=DST), SIZE * .55, SIZE * .5), 4), SIZE, SIZE)
    return out


HOUSE_ICONS = {name: partial(house_icon, *args) for name, args in HOUSES.items()}
HOUSE_ICONS["wunny_burrow"] = partial(hole_icon, True)
HOUSE_ICONS["wunny_rabbithole"] = partial(hole_icon, False)
HOUSE_ICONS["wunnypicklucycane"] = lucy_cane
