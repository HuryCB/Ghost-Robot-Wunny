"""Gera a pelagem dos bunnymen (e das formas de coelho da Wunny) quando há um rei coelho:
anim/royal_*manrabbit_build.zip, a arte do manrabbit_enforcer (guarda do Rei Coelho do jogo) na cor
de cada variante, com os tufos claros em ouro. O corpo da Wunny sai de gen_wunny_art.py.

Precisa de Pillow e numpy:
    python tools/gen_royal_art.py "<DST>/data/anim"
"""
import io, os, struct, sys, zipfile
import numpy as np
from PIL import Image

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
    # builds antigos vêm sem a tabela de nomes
    for _ in range(r("i")[0] if p < len(data) else 0):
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


def frame_image(atlases, verts):
    """Imagem do frame e o canto superior esquerdo dela no espaço do símbolo."""
    x0, x1, y0, y1 = verts[:, 0].min(), verts[:, 0].max(), verts[:, 1].min(), verts[:, 1].max()
    tex = atlases[int(round(verts[0, 5]))]
    w, h = tex.size
    box = (verts[:, 3].min() * w, (1 - verts[:, 4].max()) * h, verts[:, 3].max() * w, (1 - verts[:, 4].min()) * h)
    return tex.crop([round(v) for v in box]).resize((round(x1 - x0), round(y1 - y0))), x0, y0


if __name__ == "__main__":
    make_bunnymen(sys.argv[1])
