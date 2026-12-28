"""Gera as artes de "há um rei coelho":

  anim/royal_*manrabbit_build.zip  bunnymen e formas da Wunny: a pelagem do manrabbit_enforcer
                                   (guarda do Rei Coelho do jogo) na cor de cada variante, com
                                   os tufos claros em ouro.
  anim/wunny_royal[_beardlord].zip só as orelhas da Wunny (símbolos hair e HAIR_HAT): maiores,
                                   com argolas de ouro e uma coroa pequena.

Precisa de Pillow e numpy. Rodar de novo se a arte de origem mudar:
    python tools/gen_royal_art.py "<DST>/data/anim" "<pasta anim com wunny.zip>"
"""
import io, os, struct, sys, zipfile
import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim")
GOLD = (238, 190, 62)

# nome do build novo -> (cor do pelo, cor da sombra, cor da barriga, opacidade)
VARIANTS = {
    "royal_manrabbit_build": ((248, 248, 248), (178, 176, 182), (226, 214, 200), 1),
    "royal_daymanrabbit_build": ((227, 180, 125), (160, 106, 45), (246, 220, 180), 1),
    "royal_everythingmanrabbit_build": ((92, 118, 130), (54, 62, 70), (150, 172, 180), 1),
    "royal_shadowmanrabbit_build": ((26, 26, 30), (10, 10, 12), (48, 46, 54), .62),
    "royal_ultramanrabbit_build": ((168, 82, 118), (104, 6, 50), (214, 138, 166), 1),
}


def smallhash(s):
    h = 0
    for c in s.lower():
        h = (ord(c) + (h << 6) + (h << 16) - h) & 0xFFFFFFFF
    return h


def read_tex(data):
    spec = struct.unpack_from("<I", data, 4)[0]
    assert (spec >> 4) & 31 == 2, "esperava DXT5"
    mips = (spec >> 13) & 31
    w, h, _, size = struct.unpack_from("<HHHI", data, 8)
    start = 8 + mips * 10
    dds = b"DDS " + struct.pack("<7I44x", 124, 0x81007, h, w, size, 0, 1) + struct.pack("<2I4s5I", 32, 4, b"DXT5", 0, 0, 0, 0, 0) + struct.pack("<5I", 0x1000, 0, 0, 0, 0)
    return Image.open(io.BytesIO(dds + data[start:start + size])).convert("RGBA").transpose(Image.FLIP_TOP_BOTTOM)


def write_tex(img):
    """KTEX DXT5 com mipmaps, no formato dos .tex do jogo (de cabeça para baixo)."""
    img = img.transpose(Image.FLIP_TOP_BOTTOM)
    levels, (w, h) = [], img.size
    while True:
        level = img if (w, h) == img.size else img.resize((w, h), Image.BOX)
        padded = Image.new("RGBA", (max(4, w), max(4, h)))
        padded.paste(level)
        out = io.BytesIO()
        padded.save(out, "DDS", pixel_format="DXT5")
        levels.append((w, h, max(4, w) * 4, out.getvalue()[128:]))
        if w == h == 1:
            break
        w, h = max(1, w // 2), max(1, h // 2)
    spec = (0xFFFD8220 & ~(31 << 13)) | (len(levels) << 13)
    return b"KTEX" + struct.pack("<I", spec) + b"".join(struct.pack("<HHHI", a, b, p, len(d)) for a, b, p, d in levels) + b"".join(l[3] for l in levels)


def read_build(data):
    p = 4

    def r(f):
        nonlocal p
        v = struct.unpack_from("<" + f, data, p)
        p += struct.calcsize("<" + f)
        return v

    def text():
        nonlocal p
        n = r("i")[0]
        p += n
        return data[p - n:p].decode()

    assert data[:4] == b"BILD"
    ver, nsym, _ = r("iii")
    name = text()
    atlases = [text() for _ in range(r("i")[0])]
    symbols = []
    for _ in range(nsym):
        h, n = r("Ii")
        symbols.append((h, [r("iiffffii") for _ in range(n)]))
    n = r("i")[0]
    verts = np.frombuffer(data, "<f4", n * 6, p).reshape(-1, 6)
    p += n * 24
    names = {}
    for _ in range(r("i")[0]):
        h = r("I")[0]
        names[h] = text()
    assert p == len(data)
    return ver, name, atlases, symbols, verts, names


def write_build(ver, name, atlases, symbols, verts, names):
    def text(s):
        return struct.pack("<i", len(s)) + s.encode()

    o = [b"BILD", struct.pack("<iii", ver, len(symbols), sum(len(f) for _, f in symbols)), text(name), struct.pack("<i", len(atlases))]
    o += [text(a) for a in atlases]
    for h, frames in symbols:
        o.append(struct.pack("<Ii", h, len(frames)) + b"".join(struct.pack("<iiffffii", *f) for f in frames))
    o.append(struct.pack("<i", len(verts)) + np.asarray(verts, "<f4").tobytes())
    o.append(struct.pack("<i", len(names)) + b"".join(struct.pack("<I", h) + text(s) for h, s in names.items()))
    return b"".join(o)


def save(name, build, atlas):
    path = os.path.join(OUT, name + ".zip")
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("build.bin", build)
        z.writestr("atlas-0.tex", write_tex(atlas))
    print(name, os.path.getsize(path), "bytes")


# ---------------------------------------------------------------- bunnymen

def recolor(atlas, main, shade, belly, opacity):
    a = np.asarray(atlas).astype(float)
    alpha = a[..., 3:4]
    rgb = np.where(alpha > 0, a[..., :3] * 255 / np.maximum(alpha, 1), 0)  # textura vem premultiplicada
    lum = rgb.mean(2)
    # tons do enforcer: 0 contorno, ~53 sombra, ~77 pelo, ~135 barriga, 180+ tufos claros
    stops = [0, 24, 53, 74, 84, 118, 145, 175, 255]
    colors = [(0, 0, 0), tuple(c * .35 for c in shade), shade, main, main, belly, belly, GOLD, (255, 238, 170)]
    new = np.stack([np.interp(lum, stops, [c[i] for c in colors]) for i in range(3)], 2)
    vivid = (rgb.max(2) - rgb.min(2)) > 30  # olhos e dentes ficam como são
    new[vivid] = rgb[vivid]
    alpha = alpha * opacity
    return Image.fromarray(np.concatenate([new * alpha / 255, alpha], 2).round().astype("uint8"))


def make_bunnymen(dst):
    z = zipfile.ZipFile(os.path.join(dst, "manrabbit_enforcer_build.zip"))
    ver, _, atlases, symbols, verts, names = read_build(z.read("build.bin"))
    atlas = read_tex(z.read(atlases[0]))
    for name, args in VARIANTS.items():
        save(name, write_build(ver, name, ["atlas-0.tex"], symbols, verts, names), recolor(atlas, *args))


# ------------------------------------------------------------------- Wunny

EAR_SX, EAR_SY = 1.12, 1.24
BANDS = (.30, .42)  # altura das argolas, da base para a ponta


def frame_image(atlases, verts):
    """Imagem do frame e o canto superior esquerdo dela no espaço do símbolo."""
    x0, x1, y0, y1 = verts[:, 0].min(), verts[:, 0].max(), verts[:, 1].min(), verts[:, 1].max()
    tex = atlases[int(round(verts[0, 5]))]
    w, h = tex.size
    box = (verts[:, 3].min() * w, (1 - verts[:, 4].max()) * h, verts[:, 3].max() * w, (1 - verts[:, 4].min()) * h)
    return tex.crop([round(v) for v in box]).resize((round(x1 - x0), round(y1 - y0))), x0, y0


def paint_bands(img):
    a = np.asarray(img).copy()
    ys = np.where((a[..., 3] > 128).any(1))[0]
    top, bottom = ys.min(), ys.max()
    for frac in BANDS:
        mid = bottom - frac * (bottom - top)
        for y in range(int(mid) - 6, int(mid) + 7):
            row = a[y]
            solid = row[:, 3] > 128
            if abs(y - mid) > 4.5:
                row[solid, :3] = (20, 12, 0)
                continue
            inside = solid & ((row[:, :3].max(1) > 90) | (np.abs(y - mid) < 3))
            # contorno preto da orelha continua: só pinta o que não é a borda
            edge = solid & ~(np.roll(solid, 3) & np.roll(solid, -3))
            shine = 1.12 - .06 * abs(y - mid + 2)
            row[inside & ~edge, :3] = np.clip(np.array(GOLD) * shine, 0, 255)
    return Image.fromarray(a)


def draw_crown(size, side):
    """Coroa de três pontas, desenhada em 4x e reduzida."""
    w, h = size
    k = 4
    im = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(im)
    W, H, line = w * k - 1, h * k - 1, 3 * k
    pts = [(.06, .92), (.02, .30), (.27, .58), (.5, .06), (.73, .58), (.98, .30), (.94, .92)]
    if side:
        pts = [(.12, .92), (.04, .34), (.36, .56), (.56, .06), (.72, .56), (.96, .34), (.88, .92)]
    pts = [(line + x * (W - 2 * line), line + y * (H - 2 * line)) for x, y in pts]
    d.polygon(pts, fill=GOLD + (255,))
    d.rectangle([pts[0][0], H * .74, pts[-1][0], pts[0][1]], fill=(205, 150, 40, 255))
    d.line(pts + [pts[0], pts[1]], fill=(18, 10, 0, 255), width=line, joint="curve")
    r = h * k * .09
    d.ellipse([W * .5 - r, H * .60 - r, W * .5 + r, H * .60 + r], fill=(178, 20, 36, 255), outline=(18, 10, 0, 255), width=k)
    return im.resize(size, Image.LANCZOS)


# frame do símbolo hair -> (x, y da base, largura, altura, de lado?). 0 frente, 1 lado, 2 costas; 3 é o choque.
CROWN = {0: (-3, -26, 62, 50, False), 1: (14, -24, 54, 48, True), 2: (-3, -26, 62, 50, False)}


def make_wunny(src, source, name):
    z = zipfile.ZipFile(os.path.join(src, source))
    ver, _, atlases, symbols, verts, names = read_build(z.read("build.bin"))
    atlases = [read_tex(z.read(a)) for a in atlases]
    out = Image.new("RGBA", (1024, 1024))
    px = py = rowh = 4
    new_symbols, new_verts, new_names = [], [], {}
    for h, frames in symbols:
        if names[h].lower() not in ("hair", "hair_hat"):
            continue
        new_names[h] = names[h]
        new_frames = []
        for num, dur, _, _, _, _, first, count in frames:
            img, x0, y0 = frame_image(atlases, verts[first:first + count])
            bottom = y0 + img.height
            alpha = np.asarray(img)[..., 3] > 128
            base = y0 + np.where(alpha.any(1))[0].max()
            cx = x0 + np.where(alpha.any(0))[0].mean()
            img = img.resize((round(img.width * EAR_SX), round(img.height * EAR_SY)), Image.LANCZOS)
            x0, y0 = cx + (x0 - cx) * EAR_SX, base + (y0 - base) * EAR_SY
            if num != 3:
                img = paint_bands(img)
            crown = CROWN.get(num) if names[h].lower() == "hair" else None
            canvas = Image.new("RGBA", (img.width + 40, img.height + 60))
            canvas.alpha_composite(img, (20, 30))
            x0, y0 = x0 - 20, y0 - 30
            if crown is not None:
                x, y, w, ch, side = crown
                canvas.alpha_composite(draw_crown((w, ch), side), (round(x - w / 2 - x0), round(y - ch - y0)))
            box = canvas.getbbox()
            canvas = canvas.crop(box)
            x0, y0 = x0 + box[0], y0 + box[1]
            w, hh = canvas.size
            if px + w + 4 > out.width:
                px, py, rowh = 4, py + rowh + 4, 0
            pm = np.asarray(canvas).astype(float)
            pm[..., :3] *= pm[..., 3:4] / 255
            out.paste(Image.fromarray(pm.round().astype("uint8")), (px, py))
            u0, u1 = px / out.width, (px + w) / out.width
            v0, v1 = 1 - py / out.height, 1 - (py + hh) / out.height
            a, b, c, d = (x0, y0, u0, v0), (x0 + w, y0, u1, v0), (x0, y0 + hh, u0, v1), (x0 + w, y0 + hh, u1, v1)
            start = len(new_verts)
            new_verts += [(q[0], q[1], 0, q[2], q[3], 0) for q in (a, b, c, b, d, c)]
            new_frames.append((num, dur, x0 + w / 2, y0 + hh / 2, w, hh, start, 6))
            px, rowh = px + w + 4, max(rowh, hh)
        new_symbols.append((h, new_frames))
    assert py + rowh <= out.height
    save(name, write_build(ver, name, ["atlas-0.tex"], new_symbols, new_verts, new_names), out)


if __name__ == "__main__":
    make_bunnymen(sys.argv[1])
    make_wunny(sys.argv[2], "wunny.zip", "wunny_royal")
    make_wunny(sys.argv[2], "wunny_beardlord.zip", "wunny_royal_beardlord")
