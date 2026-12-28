"""Gera a arte dos itens de wunny_bunnykit.lua: builds anim/*.zip e o atlas images/wunny_bunnykit.

Parte dos builds do próprio jogo (mesmas animações, desenho novo por cima). Precisa de Pillow e numpy:
    python tools/gen_bunnykit_art.py "<DST>/data/anim"
"""
import math, os, sys, zipfile
import numpy as np
from PIL import Image, ImageDraw
from gen_bunny_armor_anim import parse
from gen_royal_art import read_build, read_tex, write_build, write_tex, frame_image, smallhash

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DST = sys.argv[1] if len(sys.argv) > 1 else ""

# (luminância -> cor), do contorno ao brilho
CARROT = [(0, (0, 0, 0)), (45, (70, 28, 8)), (90, (158, 74, 22)), (140, (222, 122, 38)), (190, (243, 158, 66)), (255, (255, 206, 130))]
LEAF = [(0, (0, 0, 0)), (45, (34, 44, 12)), (95, (78, 98, 28)), (150, (118, 144, 46)), (255, (176, 200, 96))]
PUFF = [(0, (0, 0, 0)), (26, (30, 26, 28)), (52, (168, 156, 156)), (72, (232, 224, 216)), (95, (250, 246, 240)), (255, (255, 255, 255))]
FUR = [(0, (0, 0, 0)), (60, (26, 22, 30)), (120, (58, 50, 64)), (170, (88, 78, 96)), (210, (124, 112, 134)), (255, (170, 158, 180))]
CREAM = [(0, (0, 0, 0)), (60, (66, 54, 48)), (120, (164, 142, 122)), (170, (224, 206, 180)), (210, (246, 234, 212)), (255, (255, 250, 238))]
CLOTH = [(0, (0, 0, 0)), (45, (58, 50, 46)), (80, (176, 168, 160)), (122, (243, 238, 228)), (255, (255, 252, 246))]
GORE = [(0, (0, 0, 0)), (60, (48, 14, 34)), (110, (112, 28, 66)), (255, (214, 120, 160))]
FLAG = [(0, (0, 0, 0)), (35, (92, 14, 24)), (60, (150, 28, 36)), (120, (206, 150, 48)), (255, (250, 214, 110))]


def straight(img):
    a = np.asarray(img).astype(float)
    return np.where(a[..., 3:] > 0, a[..., :3] * 255 / np.maximum(a[..., 3:], 1), 0), a[..., 3:]


def join(rgb, alpha):
    return Image.fromarray(np.concatenate([rgb * alpha / 255, alpha], 2).clip(0, 255).round().astype("uint8"))


def ramp(img, stops, where=None):
    """Troca as cores pela luminância; `where(rgb)` limita aos pixels escolhidos."""
    rgb, alpha = straight(img)
    lum = rgb.mean(2)
    new = np.stack([np.interp(lum, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)], 2)
    if where is not None:
        new = np.where(where(rgb)[..., None], new, rgb)
    return join(new, alpha)


class Build:
    def __init__(self, name, folder=None):
        self.zip = zipfile.ZipFile(os.path.join(folder or DST, name + ".zip"))
        self.ver, _, atlases, self.symbols, self.verts, self.names = read_build(self.zip.read("build.bin"))
        self.atlases = [read_tex(self.zip.read(a)) for a in atlases]

    def frames(self, symbol):
        for h, frames in self.symbols:
            if self.names.get(h, "").lower() == symbol.lower():
                return frames

    def page(self, frame):
        return self.atlases[int(round(self.verts[frame[6], 5]))]

    def box(self, frame):
        v = self.verts[frame[6]:frame[6] + frame[7]]
        w, h = self.page(frame).size
        return [round(x) for x in (v[:, 3].min() * w, (1 - v[:, 4].max()) * h, v[:, 3].max() * w, (1 - v[:, 4].min()) * h)]

    def image(self, symbol, index=0):
        frame = self.frames(symbol)[index]
        return self.page(frame).crop(self.box(frame))

    def edit(self, symbol, fn):
        done = set()
        for i, frame in enumerate(self.frames(symbol)):
            box = tuple(self.box(frame))
            if not frame[7]:
                continue
            page = self.page(frame)
            if (id(page), box) not in done:  # quadros podem dividir o mesmo pedaço
                done.add((id(page), box))
                out = fn(page.crop(box), i)
                assert out.size == (box[2] - box[0], box[3] - box[1])
                page.paste(out, box)

    def save(self, name):
        pages = ["atlas-%d.tex" % i for i in range(len(self.atlases))]
        path = os.path.join(ROOT, "anim", name + ".zip")
        with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("build.bin", write_build(self.ver, name, pages, self.symbols, self.verts, self.names))
            for page, atlas in zip(pages, self.atlases):
                z.writestr(page, write_tex(atlas))
        print(name, os.path.getsize(path), "bytes")


def fit(img, w, h):
    img = img.crop(img.getbbox())
    k = min(w / img.width, h / img.height)
    return img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)


def tower():
    b = Build("merm_guard_tower")
    b.edit("tree_bottom", lambda im, i: ramp(im, CARROT))
    b.edit("tree_top", lambda im, i: ramp(im, LEAF))
    b.edit("flag", lambda im, i: ramp(im, FLAG))
    b.save("wunny_bunnytower")


def armory():
    b = Build("merm_armory")
    b.edit("armory", lambda im, i: ramp(im, CARROT))
    b.edit("reed", lambda im, i: ramp(im, LEAF))
    b.save("wunny_bunnyarmory")


def feeder():
    b = Build("offering_pot")
    carrot = Build("carrot")
    whole = max((carrot.image("carrot01", i) for i in range(len(carrot.frames("carrot01")))), key=lambda im: (im.width > im.height * 1.4) * im.width)
    statue = Build("yotr_decor_1")

    def carrots(im, i):
        """Um monte de cenouras no lugar do de alga; os fiapos soltos somem."""
        out = Image.new("RGBA", im.size)
        if im.width < 90 or i == 3:  # o 3 cobriria a cara do coelho
            return out
        size = min(im.width, 118)
        base = round(im.height * .66) if im.height > 120 else im.height  # os altos escorreriam da tigela
        rows = max(1, round((base - 34) / 27))
        for row in range(rows - 1, -1, -1):  # as de baixo ficam na frente
            span = (im.width - size) * (1 - row / rows)
            cols = max(1, round(span / 40) + 1)
            for col in range(cols):
                c = whole if (row + col + i) % 2 else whole.transpose(Image.FLIP_LEFT_RIGHT)
                c = fit(c.rotate((row * 37 + col * 53 + i * 29) % 36 - 18, Image.BICUBIC, expand=True), size, 70)
                x = (im.width - span) / 2 + (span * col / (cols - 1) if cols > 1 else span / 2) - c.width / 2
                y = base - c.height - row * 27
                out.alpha_composite(c, (int(min(max(0, x), im.width - c.width)), int(max(0, y))))
        return out

    b.edit("kelp", carrots)
    head = ramp(statue.image("body", 1), CREAM)
    if head.height > head.width:
        head = ramp(statue.image("body", 0), CREAM)

    def pot(im, i):
        rgb, alpha = straight(im)
        area = (alpha[..., 0] > 60).sum()
        if im.width > 90 and .5 < im.width / im.height < 1.3 and area > 6000:
            out = ramp(im, CREAM)  # corpo da estátua, com a cara do coelho por cima
            face = fit(head, im.width, im.height)
            # cobre a cara do peixe antes de pôr a nova
            out.paste(Image.new("RGBA", (im.width, int(face.height * .8))), (0, 0))
            out.alpha_composite(face, ((im.width - face.width) // 2, 0))
            return out
        blue = (rgb[..., 2] > rgb[..., 0] + 8).mean()
        if blue > .1 and im.width > 90:  # tigela
            return ramp(im, CARROT)
        # braços: finos e com manchas roxas (os juncos são verdes)
        return ramp(im, CREAM) if im.width < 60 and (rgb[..., 2] > rgb[..., 1] + 12).mean() > .02 else im

    b.edit("offering_pot_01", pot)
    b.save("wunny_carrotfeeder")


def lantern():
    b = Build("yotr_decor_2")
    for h, _ in b.symbols:
        name = b.names[h]
        if name == "shadow" or name == "candle":
            continue
        if name == "carrot":
            b.edit(name, lambda im, i: ramp(im, CARROT))
        elif name == "carrot_top":
            b.edit(name, lambda im, i: ramp(im, LEAF))
        else:
            b.edit(name, lambda im, i: ramp(im, CREAM))
    b.save("wunny_carrotlantern")


def heart(size, fill=(206, 44, 52), line=(20, 8, 10)):
    k = 4
    img = Image.new("RGBA", (size * k, size * k))
    pts = []
    for i in range(80):
        t = 2 * math.pi * i / 80
        pts.append((16 * math.sin(t) ** 3, -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    place = lambda f: [(size * k / 2 + x * f, size * k * .47 + y * f) for x, y in pts]
    d = ImageDraw.Draw(img)
    d.polygon(place(size * k / 34), fill=line + (255,))
    d.polygon(place(size * k / 43), fill=fill + (255,))
    d.ellipse([size * k * .27, size * k * .25, size * k * .4, size * k * .36], fill=(240, 128, 128, 255))
    return img.resize((size, size), Image.LANCZOS)


def clinic():
    """A tenda do jogo em pano branco, com um coração na lona acima da porta."""
    b = Build("tent")

    def cloth(im, i):
        rgb, alpha = straight(im)
        return ramp(im, CLOTH, lambda _: rgb[..., 1] > rgb[..., 2] + 12)

    def body(im, i):
        out = cloth(im, i)
        if i == 0:
            mark = heart(round(im.width * .24))
            out.alpha_composite(mark, (round(im.width * .5 - mark.width / 2), round(im.height * .36)))
        return out

    b.edit("tent_body", body)
    b.edit("tent_flap", cloth)
    b.save("wunny_bunnyclinic")


def bell():
    """O sino do ringue vira uma cenoura de ponta-cabeça, com o badalo de folhas."""
    b = Build("yotr_fightring_bell")
    gold = lambda rgb: (rgb[..., 0] > rgb[..., 2] + 60) & (rgb[..., 1] > rgb[..., 2] + 50)
    b.edit("fightingbell_bell", lambda im, i: ramp(im, CARROT))
    b.edit("fightingbell_tongue", lambda im, i: ramp(im, [(l * .55, c) for l, c in LEAF]))
    for symbol in ("fightingbell_base", "fightingbell_frame", "fightingbell_hammer"):
        b.edit(symbol, lambda im, i: ramp(im, CARROT, gold))
    b.save("wunny_bunnyring")


def shrine():
    """O altar do coelho em pedra clara."""
    b = Build("yotr_rabbitshrine")
    b.edit("head", lambda im, i: ramp(im, CREAM))
    b.edit("horns", lambda im, i: ramp(im, CREAM))
    b.save("wunny_carrotshrine")


def garden():
    """O galpão dos merms como uma vagem, com galhos de cenoura."""
    b = Build("merm_toolshed")
    b.edit("toolshed", lambda im, i: ramp(im, LEAF))
    b.edit("branch", lambda im, i: ramp(im, [(l * .7, c) for l, c in CARROT]))
    b.edit("flag", lambda im, i: ramp(im, FLAG))
    b.save("wunny_bunnygarden")


def bomb():
    for source, name, symbols in (("mosquitobomb", "wunny_carrotbomb", None), ("swap_mosquitobomb", "swap_wunny_carrotbomb", ("swap_mosquitobomb",))):
        b = Build(source)
        red = lambda rgb: rgb[..., 0] > rgb[..., 1] + 40
        pale = lambda rgb: (rgb.max(2) - rgb.min(2) < 40) & (rgb.mean(2) > 90)  # as asinhas viram folhas

        def paint(im, i):
            rgb, _ = straight(im)
            was_red, was_pale = red(rgb), pale(rgb)
            out = ramp(im, [(l * .55, c) for l, c in CARROT], lambda _: was_red)
            return ramp(out, LEAF, lambda _: was_pale)

        for symbol in symbols or [b.names[h] for h, _ in b.symbols if b.names[h] not in ("fx_puff", "shadow") and not b.names[h].startswith("Symbol")]:
            b.edit(symbol, paint)
        b.save(name)


def armors():
    b = Build("armor_trunkvest_winter")
    b.edit("swap_body", lambda im, i: ramp(im, PUFF))
    b.save("armor_bunnyman")
    b = Build("armor_grass")
    b.edit("swap_body", lambda im, i: ramp(im, FUR))
    b.save("armor_beardlord")


def bat():
    for source, symbol, name in (("ham_bat", "ham_bat01", "beardlordbat"), ("swap_ham_bat", "swap_ham_bat", "swap_beardlordbat")):
        b = Build(source)

        def paint(im, i):
            q, _ = straight(im)
            meat = (q[..., 2] > q[..., 1] + 6) & (q[..., 0] > q[..., 1] + 14)
            leather = (q[..., 0] > q[..., 2] + 25) & (q[..., 1] > q[..., 2] + 8)
            return ramp(ramp(im, GORE, lambda _: meat), [(0, (0, 0, 0)), (40, (24, 20, 28)), (85, (66, 57, 74)), (110, (98, 86, 108)), (255, (170, 158, 180))], lambda _: leather)

        b.edit(symbol, paint)
        b.save(name)


# ícone -> (zip das animações, animação, camadas escondidas)
ICONS = {
    "wunny_bunnytower": ("merm_guard_tower", "idle", ()),
    "wunny_bunnyarmory": ("merm_armory", "idle", ("UPGRADED",)),
    "wunny_carrotfeeder": ("offering_pot", "idle", ()),
    "wunny_carrotlantern": ("yotr_decor_2", "idle", ("shadow",)),
    "armor_bunnyman": ("armor_trunkvest_winter", "anim", ()),
    "armor_beardlord": ("armor_grass", "anim", ()),
    "beardlordbat": ("ham_bat", "idle", ()),
    "wunny_bunnyclinic": ("tent", "idle", ("shadow",)),
    "wunny_bunnyring": ("yotr_fightring_bell", "idle", ("shadow",)),
    "wunny_carrotshrine": ("yotr_rabbitshrine", "idle", ()),
    "wunny_bunnygarden": ("merm_toolshed", "idle", ("UPGRADED",)),
    "wunny_carrotbomb": ("mosquitobomb", "idle", ("shadow",)),
}


def draw(name, source, anim, hidden):
    """Primeiro quadro da animação com o build novo."""
    b = Build(name, os.path.join(ROOT, "anim"))
    symbols = dict(b.symbols)
    hidden = {smallhash(h) for h in hidden}
    frame = next(a for a in parse(os.path.join(DST, source + ".zip"))[1] if a[0] == anim)[4][0]
    out = Image.new("RGBA", (1400, 1600))
    for sym, num, layer, a, bb, c, d, tx, ty, _ in reversed(frame[2]):
        found = [f for f in symbols.get(sym, ()) if f[0] <= num < f[0] + f[1] and f[7]]
        if layer in hidden or not found:
            continue
        img, x0, y0 = frame_image(b.atlases, b.verts[found[0][6]:found[0][6] + found[0][7]])
        rgb, alpha = straight(img)
        m = np.array([[a, c, tx + 700], [bb, d, ty + 1300], [0, 0, 1]]) @ np.array([[1, 0, x0], [0, 1, y0], [0, 0, 1]])
        img = Image.fromarray(np.concatenate([rgb, alpha], 2).clip(0, 255).astype("uint8"))
        inv = np.linalg.inv(m)
        out.alpha_composite(img.transform(out.size, Image.AFFINE, tuple(inv[0]) + tuple(inv[1]), Image.BILINEAR))
    return out


def icons():
    """Atlas de ícones (inventário e minimapa), desenhados a partir das próprias animações."""
    k = 64
    width = 2 ** math.ceil(math.log2(len(ICONS) * k))
    sheet = Image.new("RGBA", (width, k))
    for i, (name, args) in enumerate(ICONS.items()):
        img = fit(draw(name, *args), k - 4, k - 4)
        sheet.alpha_composite(img, (i * k + (k - img.width) // 2, (k - img.height) // 2))
    os.makedirs(os.path.join(ROOT, "images"), exist_ok=True)
    rgb, alpha = np.asarray(sheet)[..., :3].astype(float), np.asarray(sheet)[..., 3:].astype(float)
    with open(os.path.join(ROOT, "images", "wunny_bunnykit.tex"), "wb") as f:
        f.write(write_tex(join(rgb, alpha)))
    rows = "".join('<Element name="%s.tex" u1="%.6f" u2="%.6f" v1="%.6f" v2="%.6f" />' % (n, (i * k + .5) / width, ((i + 1) * k - .5) / width, .5 / 64, 63.5 / 64) for i, n in enumerate(ICONS))
    with open(os.path.join(ROOT, "images", "wunny_bunnykit.xml"), "w") as f:
        f.write('<Atlas><Texture filename="wunny_bunnykit.tex" /><Elements>' + rows + "</Elements></Atlas>")


if __name__ == "__main__":
    tower(), armory(), feeder(), lantern(), armors(), bat(), clinic(), bell(), shrine(), garden(), bomb()
    icons()
