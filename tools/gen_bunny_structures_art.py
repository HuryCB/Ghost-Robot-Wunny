"""Estruturas dos coelhos com silhueta própria: torre, armaria, comedouro e horta.

As animações são as do jogo (as dos merms); aqui cada peça é trocada por outra montada com arte
de coelho do próprio jogo. Chamado por gen_bunnykit_art.py. As medidas são as da animação "idle":
o chão fica perto de y = 0 e y negativo é para cima.
"""
import math, random
import numpy as np
from PIL import Image, ImageDraw
from gen_royal_art import smallhash
from gen_bunnykit_art import Build, ramp, straight, join, CARROT, LEAF, CREAM

WOOD = [(0, (0, 0, 0)), (45, (52, 32, 20)), (90, (104, 68, 42)), (140, (164, 116, 74)), (200, (204, 156, 106)), (255, (222, 182, 134))]
STRAW = [(0, (0, 0, 0)), (60, (84, 66, 26)), (130, (176, 144, 66)), (200, (222, 194, 108)), (255, (246, 228, 160))]
BURNT = [(0, (0, 0, 0)), (120, (22, 19, 18)), (255, (52, 46, 43))]
NOTHING = Image.new("RGBA", (4, 4))


class Canvas:
    """Folha com origem no meio; as imagens do jogo são premultiplicadas, então a soma também é."""

    def __init__(self, size=1600, org=(800, 1300)):
        self.data, self.org = np.zeros((size, size, 4)), org

    def add(self, img, x, y, scale=1, angle=0, flip=False, sx=1):
        """(x, y) é o centro da imagem."""
        if flip:
            img = img.transpose(Image.FLIP_LEFT_RIGHT)
        img = img.resize((max(1, round(img.width * scale * sx)), max(1, round(img.height * scale))), Image.LANCZOS)
        if angle:
            img = img.rotate(angle, Image.BICUBIC, expand=True)
        a = np.asarray(img).astype(float)
        left, top = round(x + self.org[0] - img.width / 2), round(y + self.org[1] - img.height / 2)
        area = self.data[top:top + img.height, left:left + img.width]
        area[:] = a + area * (1 - a[..., 3:] / 255)
        return self

    def image(self):
        return Image.fromarray(self.data.clip(0, 255).round().astype("uint8"))

    def cut(self):
        img = self.image()
        box = img.getbbox()
        return img.crop(box), box[0] - self.org[0], box[1] - self.org[1]


class Parts(Build):
    """Build com peças de tamanho novo: vão para uma folha extra, em retângulos próprios."""

    def __init__(self, name):
        super().__init__(name)
        self.new = []

    def put(self, symbol, index, canvas, at=(0, 0), scale=1):
        """`at` e `scale` são a posição da peça na animação, descontados do desenho."""
        img, x, y = canvas.cut() if isinstance(canvas, Canvas) else (canvas, 0, 0)
        if scale != 1:
            img = img.resize((max(1, round(img.width / scale)), max(1, round(img.height / scale))), Image.LANCZOS)
        self.new.append((symbol, index, img, (x - at[0]) / scale, (y - at[1]) / scale))

    def drop(self, symbol, *indexes):
        for i in indexes or range(len(self.frames(symbol))):
            self.put(symbol, i, NOTHING)

    def snow(self, moves):
        """Neve no lugar certo da silhueta nova: {quadro: (matriz a, b, c, d na animação, deslocamento)}.

        Vira o símbolo "wunny_snow", que wunny_bunnystructures.lua usa no lugar da neve do jogo."""
        source = Build("snow")
        frames = source.frames("snow")
        key = smallhash("wunny_snow")
        self.names[key] = "wunny_snow"
        self.symbols.append((key, [(i, 1, 0, 0, 0, 0, 0, 0) for i in range(max(moves) + 1)]))
        self.symbols.sort(key=lambda item: item[0])
        for i in range(max(moves) + 1):
            if i not in moves:
                self.put("wunny_snow", i, NOTHING)
                continue
            frame = next(f for f in frames if f[0] <= i < f[0] + f[1])
            v = source.verts[frame[6]:frame[6] + frame[7]]
            (a, b, c, d), (dx, dy) = moves[i]
            sx, sy = np.linalg.solve([[a, c], [b, d]], [dx, dy])
            img = source.page(frame).crop(source.box(frame))
            self.new.append(("wunny_snow", i, img, float(v[:, 0].min() + sx), float(v[:, 1].min() + sy)))

    def save(self, name):
        width, x, y, row, spots = 2048, 2, 2, 0, []
        for _, _, img, _, _ in self.new:
            if x + img.width + 2 > width:
                x, y, row = 2, y + row + 4, 0
            spots.append((x, y))
            x, row = x + img.width + 4, max(row, img.height)
        height = 2 ** math.ceil(math.log2(y + row + 2))
        page, number = Image.new("RGBA", (width, height)), len(self.atlases)
        verts = [self.verts]
        total = len(self.verts)
        for (symbol, index, img, left, top), (px, py) in zip(self.new, spots):
            page.paste(img, (px, py))
            right, bottom = left + img.width, top + img.height
            u0, u1, v0, v1 = px / width, (px + img.width) / width, 1 - py / height, 1 - (py + img.height) / height
            quad = [(left, top, u0, v0), (right, top, u1, v0), (left, bottom, u0, v1), (right, top, u1, v0), (right, bottom, u1, v1), (left, bottom, u0, v1)]
            verts.append(np.array([(a, b, 0, u, v, number) for a, b, u, v in quad], "<f4"))
            frames = self.frames(symbol)
            old = frames[index]
            frames[index] = (old[0], old[1], (left + right) / 2, (top + bottom) / 2, img.width, img.height, total, 6)
            total += 6
        self.verts = np.concatenate(verts)
        self.atlases.append(page)
        super().save(name)


def dark(canvas):
    """Versão queimada da mesma silhueta."""
    out = Canvas()
    out.data = np.asarray(ramp(canvas.image(), BURNT)).astype(float)
    return out


def pre(img):
    a = np.asarray(img).astype(float)
    return join(a[..., :3], a[..., 3:])


def door(w, h, knob=(236, 134, 44)):
    """Porta de tábuas em arco, com puxador cor de cenoura."""
    k, rnd = 4, random.Random(7)
    img = Image.new("RGBA", (w * k, h * k))
    arch = Image.new("L", img.size)
    d = ImageDraw.Draw(arch)
    d.rectangle([0, w * k // 2, w * k, h * k], fill=255)
    d.ellipse([0, 0, w * k, w * k], fill=255)
    inner = arch.resize((w * k - 14 * k, h * k - 12 * k))
    wood = Image.new("RGBA", img.size, (0, 0, 0, 255))
    d = ImageDraw.Draw(wood)
    planks = 4
    for i in range(planks):
        x0, x1 = w * k * i / planks, w * k * (i + 1) / planks
        shade = rnd.uniform(.86, 1.08)
        d.rectangle([x0 + 5, 0, x1 - 5, h * k], fill=tuple(int(c * shade) for c in (134, 86, 50)) + (255,))
        d.rectangle([x0 + 5, 0, x0 + (x1 - x0) * .3, h * k], fill=tuple(int(c * shade) for c in (106, 66, 38)) + (255,))
        for _ in range(5):
            x, y, n = rnd.uniform(x0 + 20, x1 - 14), rnd.uniform(0, h * k), rnd.uniform(60, 200)
            d.line([(x, y), (x + rnd.uniform(-8, 8), y + n / 2), (x + rnd.uniform(-5, 5), y + n)], fill=(44, 26, 14, 255), width=6)
    for y in (.38, .8):
        d.rectangle([0, h * k * y, w * k, h * k * y + 13 * k], fill=(88, 54, 32, 255), outline=(0, 0, 0, 255), width=3 * k)
    d.ellipse([w * k * .7, h * k * .55, w * k * .7 + 17 * k, h * k * .55 + 17 * k], fill=knob + (255,), outline=(0, 0, 0, 255), width=3 * k)
    img.paste((0, 0, 0, 255), (0, 0), arch)
    img.paste(wood.crop((0, 0) + inner.size), (7 * k, 7 * k), inner)
    return pre(img.resize((w, h), Image.LANCZOS))


def statue_parts():
    b = Build("yotr_decor_1")
    return {n: [ramp(b.image(n, i), CREAM) for i in range(2)] for n in ("body", "ears", "arms")}


def bunny_head(canvas, x, y, scale, parts, spread=1):
    """Cabeça de estátua com as orelhas; (x, y) é o centro do rosto."""
    for ear, side, angle in ((parts["ears"][0], -1, 6), (parts["ears"][1], 1, -6)):
        canvas.add(ear, x + side * 46 * scale * spread, y - 128 * scale, scale * 1.15, angle, sx=1.25)
    return canvas.add(parts["body"][1], x, y, scale)


def whole_carrot():
    b = Build("carrot")
    return ramp(b.image("carrot01", 0), CARROT, lambda rgb: rgb[..., 0] > rgb[..., 1] + 30)


def pennant(w, h):
    """Bandeira de pano creme com uma cenoura."""
    k = 4
    img = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(img)
    pts = [(6, 8), (w - 6, 14), (w - 10, h * .62), (w * .5, h - 6), (8, h * .66)]
    pts = [(x * k, y * k) for x, y in pts]
    d.polygon(pts, fill=(238, 226, 200, 255))
    d.polygon([pts[0], (w * .3 * k, 11 * k), (w * .34 * k, h * .8 * k), pts[4]], fill=(206, 188, 158, 255))
    d.line(pts + pts[:2], fill=(0, 0, 0, 255), width=6 * k, joint="curve")
    out = pre(img.resize((w, h), Image.LANCZOS))
    c = whole_carrot()
    page = Canvas(600, (300, 300)).add(out, 0, 0).add(c, 0, -h * .08, min(w, h) * .74 / c.width, 62)
    return page.cut()[0]


def tower():
    """Uma casa-cenoura alta com mirante e uma cabeça de coelho de vigia."""
    b, house, parts = Parts("merm_guard_tower"), Build("rabbit_house"), statue_parts()
    body = Canvas().add(ramp(house.image("rabbit_house", 0), CARROT), 0, -252, .86, sx=1.12)
    body.add(door(170, 400), 6, -112)  # cobre a porta da casa-cenoura, que o tom laranja mancharia
    b.put("tree_bottom", 0, body, (3.6, 33.5))
    head = bunny_head(Canvas(), 10, -674, 1.6, parts)
    b.put("tree_top", 0, head, (24, -515))
    b.drop("tree_top", 1)
    b.drop("spear")
    b.edit("boards", lambda im, i: ramp(im, WOOD))
    # bandeiras, só com o rei: uma no mastro atrás da cabeça e duas penduradas no mirante
    mast = Image.new("RGBA", (16, 440), (0, 0, 0, 255))
    ImageDraw.Draw(mast).rectangle([5, 5, 10, 434], fill=(128, 84, 50, 255))
    b.put("flag", 0, Canvas().add(mast, 178, -770).add(pennant(160, 170), 262, -900), (-22.8, -773))
    for i in (1, 2):
        b.put("flag", i, Canvas().add(pennant(150, 170), 0, 84))
    b.put("burnt", 0, dark(body), (8, 71))
    b.save("wunny_bunnytower")


def armory():
    """Estátua de coelho com porta na barriga e as armas dos coelhos cruzadas nas costas."""
    b, parts = Parts("merm_armory"), statue_parts()
    lance = Build("merm_guard_tower").image("spear", 1)
    body = Canvas()
    body.add(lance, -150, -330, 1.3, 30).add(lance, 174, -330, 1.3, -30, True)
    trunk = parts["body"][0]
    rgb, alpha = straight(trunk)
    yy, xx = np.mgrid[0:trunk.height, 0:trunk.width]
    hole = ((xx - trunk.width * .5) / 72) ** 2 + ((yy - trunk.height * .52) / 92) ** 2 < 1
    rgb[hole] *= .3
    body.add(join(rgb, alpha), 12, -112, 1.24)
    bunny_head(body, 12, -300, 1.4, parts)
    body.add(parts["arms"][0], -98, -40, .95).add(parts["arms"][1], 122, -40, .95)
    b.put("armory", 0, body, (12.6, 35))
    b.put("door", 0, Canvas().add(door(136, 196), 12, -92), (-63.8, -167.6))
    b.drop("dirt"), b.drop("reed")
    b.put("burnt", 0, dark(body), (24, 49))
    b.snow({2: ((1, 0, 0, 1), (-25, 78))})
    b.save("wunny_bunnyarmory")


def feeder():
    """Um caixote com cara e orelhas de coelho, transbordando de cenouras."""
    b, box, parts = Parts("offering_pot"), Build("yotr_rabbitshrine"), statue_parts()
    k, at = 1.16, (-1.4, -16.1)
    crate = ramp(box.image("box"), WOOD)
    front = Canvas().add(ramp(box.image("straw"), STRAW), 0, 22, 1.1)
    b.put("offering_pot_01", 3, front, at, k)
    base = Canvas().add(crate, 0, -78, 1.25).add(parts["body"][1], 0, -74, .84)
    b.put("offering_pot_01", 0, base, at, k)
    back = Canvas()
    for ear, side in ((parts["ears"][0], -1), (parts["ears"][1], 1)):
        back.add(ear, side * 92, -232, 1.35, side * -10, sx=1.35)
    b.put("offering_pot_01", 1, back, (-1.4, -231.1), k)
    b.drop("offering_pot_01", 4, 5, 7, 8)
    # montes: um no chão e cinco dentro do caixote, cada um mais alto e estreito
    carrot = whole_carrot()

    def pile(cols, width, y, seed):
        rnd, out = random.Random(seed), Canvas()
        for c in range(cols):
            x = -width / 2 + width * (c / (cols - 1) if cols > 1 else .5)
            out.add(carrot, x + rnd.uniform(-6, 6), y + rnd.uniform(-5, 5), .56, rnd.uniform(-28, 28), rnd.random() < .5)
        return out

    top = -142
    b.put("kelp", 0, pile(3, 210, 34, 3), (-4.85, -22.1))
    b.put("kelp", 1, pile(6, 200, top, 1), (-4.85, -282.1))
    second = pile(5, 176, top - 22, 2)
    # o quadro 2 do monte serve a duas posições (kelp_2 no alto e no lado): o do lado some
    b.put("kelp", 2, second, (-1.85, -295.15))
    b.drop("kelp", 3)
    for i, (cols, width) in enumerate(((5, 146), (4, 112), (3, 74), (2, 34))):
        if 4 + i < len(b.frames("kelp")):
            b.put("kelp", 4 + i, pile(cols, width, top - 44 - i * 22, 5 + i), (-1.85, -295.15))
    whole = Canvas()
    whole.data = back.data.copy()
    whole.add(base.image(), 0, -500)
    b.put("offering_pot_01", 6, dark(whole), at, k)
    b.snow({0: ((.22, .97, -.97, .22), (-164, 168)), 3: ((1.16, 0, 0, 1.18), (118, 94))})
    b.save("wunny_carrotfeeder")


def garden():
    """A casa do jardineiro: um maço de cenouras gigantes com porta."""
    b, plant = Parts("merm_toolshed"), Build("farm_plant_carrot")
    hole = Build("rabbit_hole")
    body = Canvas().add(plant.image("swap_body", 0), 6, -262, 1.22)
    body.add(hole.image("rabbithole01", 0), 14, 8, 1.05)
    way = np.asarray(door(104, 142)).astype(float)
    way[..., :3] *= .08
    body.add(Image.fromarray(way.astype("uint8")), 2, -58)  # o vão, visto quando a porta abre
    b.put("toolshed", 0, body, (6.3, 21.5))
    b.put("toolshed", 1, body, (6.3, 21.5))
    b.drop("toolshed", 2, 3, 4, 5)
    b.put("door", 0, Canvas().add(door(104, 142), 2, -58), (-61.2, -159))
    b.put("burnt", 0, dark(body), (11, -214))
    b.snow({2: ((1, .09, -.09, 1), (16, 162)), 3: ((.82, -.05, .05, .82), (-39, 335))})
    b.save("wunny_bunnygarden")
