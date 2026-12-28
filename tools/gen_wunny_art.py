"""Redesenha o corpo da Wunny no traço dos bunnymen do jogo.

Parte da arte original dela (só para herdar posição, tamanho e silhueta de cada quadro, e assim
servir em todas as animações e roupas) e gera quatro builds completos em anim/:

  wunny, wunny_beardlord                normal e com sanidade baixa
  wunny_royal, wunny_royal_beardlord    versão de batalha, quando há rei coelho

Orelhas, cabeça, bochechas, tronco, braços e pernas são desenhados aqui; mãos e pés ganham só sombra;
rosto e quadros de esqueleto (choque) ficam como eram.

Precisa de Pillow, numpy, scipy e opencv-python:
    python tools/gen_wunny_art.py "<pasta com os wunny.zip e wunny_beardlord.zip ORIGINAIS>"
Os originais estão no git: commit ab34e1a, anim/wunny.zip e anim/wunny_beardlord.zip.
"""
import os, sys, zipfile
from multiprocessing import Pool
import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from gen_royal_art import OUT, frame_image, read_build, read_tex, write_build, write_tex

S = 6      # desenha neste múltiplo e reduz no fim
PAD = 26   # folga em volta de cada quadro, para tufos e pinceladas

LIGHT = dict(fur=(255, 255, 255), soft=(222, 221, 224), shade=(178, 177, 182), dark=(140, 139, 146),
             inner=(236, 170, 172), inner_dark=(196, 116, 124), tick=(0, 0, 0), tip=(236, 186, 74))
BLACK = dict(fur=(52, 50, 56), soft=(72, 70, 78), shade=(34, 32, 38), dark=(22, 21, 25),
             inner=(196, 124, 130), inner_dark=(138, 74, 84), tick=(0, 0, 0), tip=(198, 146, 52))


# ------------------------------------------------------------------ pincel

class Canvas:
    """Quadro em construção, em coordenadas de pixel do quadro original."""

    def __init__(self, size, colors, seed):
        self.w, self.h = size
        self.size = ((self.w + 2 * PAD) * S, (self.h + 2 * PAD) * S)
        self.img = Image.new("RGBA", self.size)
        self.c = colors
        self.rng = np.random.default_rng(seed)

    def pts(self, p):
        return [((x + PAD) * S, (y + PAD) * S) for x, y in p]

    def mask(self, poly):
        m = Image.new("L", self.size)
        ImageDraw.Draw(m).polygon(self.pts(poly), fill=255)
        return m

    def fill(self, color, mask):
        self.img.paste(tuple(color) + (255,), (0, 0), mask)

    def stroke(self, p0, p1, width, color=(0, 0, 0), bend=0., clip=None):
        """Pincelada que afina nas duas pontas."""
        p0, p1 = np.array(p0, float), np.array(p1, float)
        d = p1 - p0
        n = np.array([-d[1], d[0]])
        t = np.linspace(0, 1, 12)[:, None]
        mid = p0 + d * t + n * bend * 4 * t * (1 - t)
        half = width / 2 * np.sin(np.pi * np.clip(t * .92 + .06, 0, 1)) ** .8
        nn = n / (np.linalg.norm(n) + 1e-6)
        poly = np.concatenate([mid + nn * half, (mid - nn * half)[::-1]])
        if clip is None:
            ImageDraw.Draw(self.img).polygon(self.pts(poly), fill=tuple(color) + (255,))
        else:
            self.fill(color, Image.fromarray(np.minimum(np.asarray(self.mask(poly)), np.asarray(clip))))

    def outline(self, path, width=3.4, spread=.16, step=9., skip=None):
        """Contorno do jogo: pinceladas curtas que acompanham a forma e escapam um pouco."""
        path = resample(path, 1.)
        n = len(path)
        line = [p for p in path]
        if skip is None:
            ImageDraw.Draw(self.img).line(self.pts(line + line[:2]), fill=(0, 0, 0, 255), width=round(width * .62 * S), joint="curve")
        i = 0
        cx, cy = path.mean(0)
        while i < n:
            size = int(step * self.rng.uniform(.8, 1.5))
            a, b = path[i % n], path[(i + size) % n]
            if skip is None or not (skip(a) or skip(b)):
                m = path[(i + size // 2) % n]
                d = b - a
                nrm = np.array([d[1], -d[0]])
                if np.dot(nrm, m - (cx, cy)) < 0:
                    nrm = -nrm
                nrm = nrm / (np.linalg.norm(nrm) + 1e-6)
                chord = (a + b) / 2
                bulge = np.dot(m - chord, np.array([-d[1], d[0]])) / (np.dot(d, d) + 1e-6)
                # descendo o corpo, a ponta de baixo abre para fora, como pelo
                low, high = (b, a) if b[1] > a[1] else (a, b)
                out = nrm * size * spread * self.rng.uniform(.3, 1.2)
                if low is b:
                    self.stroke(a, b + out, width * self.rng.uniform(.9, 1.3), bend=bulge)
                else:
                    self.stroke(a + out, b, width * self.rng.uniform(.9, 1.3), bend=bulge)
            i += max(3, int(size * .62))

    def tuft(self, x, y, angle, length, width, fill):
        """Mecha de pelo pontuda, com contorno, apontando para `angle` (graus; 90 = baixo)."""
        a = np.radians(angle)
        d, n = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        base = np.array([x, y], float)
        tip = base + d * length + n * width * .25
        body = np.array([base - n * width / 2, base + d * length * .5 - n * width * .32, tip,
                         base + d * length * .45 + n * width * .42, base + n * width / 2])
        self.fill(fill, self.mask(body))
        self.stroke(body[0], tip, 2., bend=-.06)
        self.stroke(body[-1], tip, 2., bend=.08)

    def finish(self, box_offset):
        im = self.img.resize((self.w + 2 * PAD, self.h + 2 * PAD), Image.BOX)
        # média com alfa: o BOX mistura cor com transparente; refaz a cor pelo premultiplicado
        a = np.asarray(self.img).astype(float)
        a[..., :3] *= a[..., 3:] / 255
        h, w = a.shape[0] // S, a.shape[1] // S
        a = a.reshape(h, S, w, S, 4).mean((1, 3))
        a[..., :3] = np.where(a[..., 3:] > 0, a[..., :3] * 255 / np.maximum(a[..., 3:], 1e-6), 0)
        im = Image.fromarray(a.clip(0, 255).round().astype("uint8"))
        return im, box_offset[0] - PAD, box_offset[1] - PAD


def resample(path, step):
    p = np.asarray(path, float)
    q = np.concatenate([p, p[:1]])
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    t = np.arange(0, d[-1], step)
    return np.stack([np.interp(t, d, q[:, 0]), np.interp(t, d, q[:, 1])], 1)


def silhouette(img, sigma=2.):
    """Contorno suave do quadro original, linha a linha (formas mais altas que largas)."""
    a = np.asarray(img)[..., 3] > 128
    ys = np.where(a.any(1))[0]
    L = np.array([np.where(a[y])[0][0] for y in ys], float)
    R = np.array([np.where(a[y])[0][-1] for y in ys], float) + 1
    L, R = ndi.gaussian_filter1d(L, sigma, mode="nearest"), ndi.gaussian_filter1d(R, sigma, mode="nearest")
    return ys.astype(float), L, R


def smooth_mask(img, grow):
    """Silhueta do original em alta resolução, sem serrilhado; `grow` em pixels."""
    a = np.pad(np.asarray(img)[..., 3].astype(float) / 255, PAD)
    a = np.clip(ndi.zoom(a, S, order=1), 0, 1)
    a = ndi.gaussian_filter(a, S * .9) > .5
    dist = ndi.distance_transform_edt(a) - ndi.distance_transform_edt(~a)
    return dist / S + grow


def distance(mask):
    """Distância com sinal até a borda da máscara, em pixels (positiva dentro)."""
    return (ndi.distance_transform_edt(mask) - ndi.distance_transform_edt(~mask)) / S


def contour(d, level=1.4):
    """Maior contorno de d > level, em coordenadas do quadro."""
    found = cv2.findContours((d > level).astype("uint8"), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]
    c = max(found, key=len)[:, 0, :].astype(float)
    return c / S - PAD


def lock(x, y, angle, length, width, curl=.18):
    """Polígono de uma mecha grossa e curva; a raiz fica dentro do corpo."""
    a = np.radians(angle)
    d, n = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
    t = np.linspace(0, 1, 14)[:, None]
    mid = np.array([x, y], float) - d * length * .35 + d * length * 1.35 * t + n * curl * length * t ** 2
    half = width / 2 * (1 - t ** 1.7)
    return np.concatenate([mid + n * half, (mid - n * half)[::-1]]), mid[-1], d


def grow_mane(cv, mask, locks):
    """Junta mechas à máscara. Devolve a máscara e as pontas, para o dourado."""
    tips = []
    for args in locks:
        poly, tip, d = lock(*args)
        mask = mask | (np.asarray(cv.mask(poly)) > 128)
        tips.append((tip, d, args[3]))
    return mask, tips


def gild(cv, tips, clip):
    for tip, d, length in tips:
        n = np.array([-d[1], d[0]])
        for k, w in ((-1.3, 1.9), (1.2, 1.5)):
            cv.stroke(tip - d * length * .62 + n * k * 1.6, tip - d * length * .06, w, cv.c["tip"], clip=clip)
        cv.stroke(tip - d * length * .95 + n * 2.6, tip - d * length * .45 + n * 1.2, 1.2, cv.c["tick"], clip=clip)


def bristle(cv, path, every, length, width=2.8, where=lambda x, y: True):
    """Pinceladas pretas que saltam do contorno para fora e para baixo, como nos guardas."""
    path = resample(path, 1.)
    cx = path[:, 0].mean()
    i = 0
    while i < len(path):
        x, y = path[i]
        if where(x, y):
            side = np.sign(x - cx) or 1
            a = np.radians(90 - side * cv.rng.uniform(8, 34))
            d = np.array([np.cos(a), np.sin(a)])
            ln = length * cv.rng.uniform(.7, 1.35)
            start = np.array([x - side * cv.rng.uniform(0, 3), y]) - d * ln * .45
            cv.stroke(start, start + d * ln, width * cv.rng.uniform(.7, 1.15), bend=-side * .08)
        i += int(every * cv.rng.uniform(.6, 1.4))


def teeth(cv, x, y, w, h):
    c = (222, 214, 148)
    for k in (-1, 1):
        cv.fill((0, 0, 0), cv.mask([(x + k * w * .5 - w * .5 - 1.4, y - 1.4), (x + k * w * .5 + w * .5 + 1.4, y - 1.4), (x + k * w * .40 + w * .36 + 1.4, y + h + 1.6), (x + k * w * .40 - w * .36 - 1.4, y + h + 1.6)]))
    for k in (-1, 1):
        cv.fill(c, cv.mask([(x + k * w * .5 - w * .5 + .5, y), (x + k * w * .5 + w * .5 - .5, y), (x + k * w * .40 + w * .36 - .4, y + h), (x + k * w * .40 - w * .36 + .4, y + h)]))
        cv.fill((178, 168, 104), cv.mask([(x + k * w * .5 - w * .5 + .5, y), (x + k * w * .5 + w * .5 - .5, y), (x + k * w * .5 + w * .45 - .5, y + h * .3), (x + k * w * .5 - w * .45 + .5, y + h * .3)]))


def to_mask(arr):
    return Image.fromarray((arr * 255).clip(0, 255).astype("uint8"))


def shade(cv, inside, level, color, wobble=2.5, freq=.16, seed=0):
    """Pinta `color` abaixo de level(x), com a borda ondulada das sombras do jogo."""
    H, W = inside.shape
    x = np.arange(W) / S - PAD
    line = level(x) + wobble * np.sin(x * freq * 2 + seed) + wobble * .6 * np.sin(x * freq * 5 + seed * 2)
    y = (np.arange(H) / S - PAD)[:, None]
    m = to_mask((y > line[None, :]) & (inside > 0))
    cv.fill(color, m)
    return m


def hatch(cv, clip, x0, x1, y0, y1, step, slant, width=1.1):
    for x in np.arange(x0, x1, step):
        top = y0 + cv.rng.uniform(0, .45) * (y1 - y0)
        cv.stroke((x + cv.rng.uniform(-1, 1), top), (x + slant + cv.rng.uniform(-1, 1), y1), width * cv.rng.uniform(.7, 1.2), cv.c["tick"], bend=.05, clip=clip)


# ------------------------------------------------------------------ peças

def draw_torso(img, num, c, battle, seed):
    cv = Canvas(img.size, c, seed)
    ys, L, R = silhouette(img, 5)
    top, bottom = ys[0], ys[-1]
    t = (ys - top) / (bottom - top)
    # tira o corte reto da camiseta: ombro redondo, quadril cheio, base arredondada
    mid, half = (L + R) / 2, (R - L) / 2
    want = half.max() * (.60 + .44 * np.sin(np.pi * np.clip(t * .80 + .03, 0, 1)) ** 1.0)
    half = np.minimum(half * .35 + want * .65, half.max() * 1.05) * np.sqrt(np.clip((1.012 - t) / .16, 0, 1)) ** .8 * np.clip(.55 + t * 5, 0, 1)
    mid = ndi.gaussian_filter1d(mid, 6, mode="nearest")
    path = np.concatenate([np.stack([mid - half, ys], 1), np.stack([mid + half, ys], 1)[::-1]])
    hh = half.max()
    front, side, back = num in (0, 1, 2), num in (3, 4, 5), num in (6, 7, 8)
    low = int(len(ys) * .78)

    tips = []
    if battle:
        locks = []
        for f in ((.26, .42, .58, .74) if not back else (.2, .36, .52, .68, .82)):
            i = int(len(ys) * f)
            for s in (-1, 1):
                locks.append((mid[i] + s * (half[i] - 3), ys[i], 90 - s * cv.rng.uniform(24, 36), cv.rng.uniform(9, 12), 11, -s * .12))
        body, tips = grow_mane(cv, np.asarray(cv.mask(path)) > 128, locks)
        path = contour(distance(body), 0.)

    if side:  # rabo atrás (o personagem olha para a direita)
        draw_tail(cv, mid[low] - half[low] - 1, ys[low] + 1, 9.5, True)

    inside = np.asarray(cv.mask(path)).astype(float) / 255
    cv.fill(c["fur"], to_mask(inside))
    clip = to_mask(inside)
    # sombra da cabeça no alto do tronco
    neck = top + (bottom - top) * .20
    cv.fill(c["soft"], to_mask((((np.arange(inside.shape[0]) / S - PAD)[:, None] < neck) & (inside > 0)).astype(float)))
    m = shade(cv, inside, lambda x: bottom - 20 + .012 * (x - mid[low]) ** 2 * -1 + (4 if back else 0), c["shade"], seed=num)
    if front or side:  # barriga
        bx = mid[low] + (hh * .52 if side else 0)
        by, bw, bh = top + (bottom - top) * .66, hh * (.62 if side else .60), (bottom - top) * .24
        ang = np.linspace(0, 2 * np.pi, 40)
        belly = np.asarray(cv.mask(np.stack([bx + bw * np.cos(ang), by + bh * np.sin(ang)], 1))).astype(float) / 255
        bm = to_mask(belly * inside)
        cv.fill(c["soft"], bm)
        shade(cv, belly * inside, lambda x: by + bh * .45 + 0 * x, c["shade"], 1.2, seed=num)
        for k in (-172, -150, -128, -52, -30, -8):  # franja da barriga, penteada para os lados
            a = np.radians(k + cv.rng.uniform(-6, 6))
            s = 1 if np.cos(a) > 0 else -1
            p = np.array([bx + bw * np.cos(a), by + bh * np.sin(a)])
            cv.stroke(p - (s * 3, 1), p + (s * cv.rng.uniform(3, 5), cv.rng.uniform(1, 3.5)), 1.5, c["tick"], bend=s * .16, clip=clip)
    hatch(cv, m, mid[low] - hh, mid[low] + hh, bottom - 15, bottom - 1, 4.2, 4 if not side else 5)
    if back:
        draw_tail(cv, mid[low], ys[low] - 1, 10., False)
    if front or side:  # peito: mechas caindo em leque sobre a barriga
        cx, cy = mid[int(len(ys) * .16)] + (hh * .35 if side else 0), top + 9
        rows = ((3, 15, 13), (1, 20, 11)) if not battle else ((3, 19, 15), (2, 25, 13))
        for count, length, spread in rows:
            for k in range(-count, count + 1):
                if side and k < -1:
                    continue
                cv.tuft(cx + k * spread / max(count, 1) * .8, cy, 90 - k * 13, length * (1 - .09 * abs(k)) * cv.rng.uniform(.9, 1.08), 8., c["fur"])
        # cobre as raízes
        rx = spread + 6
        yy, xx = np.mgrid[0:inside.shape[0], 0:inside.shape[1]] / S - PAD
        cv.fill(c["fur"], to_mask(((((xx - cx) / rx) ** 2 + ((yy - cy + 1) / 6.5) ** 2 < 1) & (inside > 0)).astype(float)))
        cv.fill(c["soft"], to_mask(((yy < cy - 1) & (inside > 0)).astype(float)))
    for k in range(5 if back else 3):  # riscos soltos no pelo
        i = int(len(ys) * cv.rng.uniform(.22, .55))
        x = mid[i] + half[i] * (cv.rng.uniform(-.7, .7) if back else cv.rng.choice([-.7, .72] if front else [-.55, -.3]))
        cv.stroke((x, ys[i]), (x + 1.5, ys[i] + 6), 1.1, c["tick"], clip=clip)
    cv.outline(path, 3.4 if not battle else 3.7, .16 if not battle else .05, 9. if not battle else 6.)
    if battle:
        gild(cv, tips[1::5], clip)
        bristle(cv, path, 7, 9, 2.4, lambda x, y: y > top + 14)
    return cv


def draw_tail(cv, x, y, r, side):
    c = cv.c
    ang = np.linspace(0, 2 * np.pi, 46)[:-1]
    rr = r * (1 + .10 * np.sin(ang * 7))
    path = np.stack([x + rr * np.cos(ang) * (1. if side else .92), y + rr * np.sin(ang)], 1)
    m = np.asarray(cv.mask(path)).astype(float) / 255
    cv.fill(c["fur"], to_mask(m))
    sm = shade(cv, m, lambda q: y + r * .25 + 0 * q, c["shade"], 1.)
    hatch(cv, sm, x - r, x + r, y + r * .3, y + r, 3.4, 2, 1.)
    cv.outline(path, 2.4, .32, 6)


def draw_limb(img, name, c, battle, seed, width):
    """Braços e pernas: silhueta original, contorno mais fino e sombra de um lado."""
    cv = Canvas(img.size, c, seed)
    d = smooth_mask(img, .15)
    ys, L, R = silhouette(img, 2)
    sleeve = name == "arm_upper" and seed[-1] <= 3
    if sleeve:  # era a manga da camiseta: afina até o cotovelo
        t = np.linspace(0, 1, len(ys))
        k = 1 - .30 * np.clip((t - .35) / .65, 0, 1) ** 1.3
        mid, half = (L + R) / 2, (R - L) / 2 * k * np.sqrt(np.clip((1.02 - t) / .12, 0, 1))
        d = distance(np.asarray(cv.mask(np.concatenate([np.stack([mid - half, ys], 1), np.stack([mid + half, ys], 1)[::-1]]))) > 128)
    core = d > width * .82
    yy = np.arange(d.shape[0])[:, None] / S - PAD
    if sleeve:  # sem linha preta no cotovelo: o braço continua no antebraço
        end = ys[-1] - 7
        core = core | ((d > .4) & (yy > end) & (ndi.binary_erosion(d > 0, np.ones((1, round(width * 1.5 * S))))))
    cv.fill((0, 0, 0), to_mask((d > 0).astype(float)))
    cv.fill(c["fur"], to_mask(core.astype(float)))
    # sombra no lado direito/baixo: a parte de dentro que some ao deslocar a forma para a esquerda
    off = int(2.6 * S)
    lit = np.roll(d, -off, 1) > width * .82
    if not sleeve:
        lit &= np.roll(d, -off, 0) > width * .82
    cv.fill(c["shade"], to_mask((core & ~lit & (d > width * .5)).astype(float)))
    if battle and len(ys) > 22:
        clip = to_mask((d > 0).astype(float))
        for f in (.35, .5, .62, .74, .84):
            i = int(len(ys) * f)
            x = L[i] + (R[i] - L[i]) * cv.rng.uniform(.1, .9)
            cv.stroke((x, ys[i] - 3), (x + cv.rng.uniform(-1, 2), ys[i] + 7), 1.8, clip=clip)
    return cv


def add_shadow(img, c):
    """Mãos e pés: mantém o desenho, limpa o serrilhado do branco e põe sombra embaixo."""
    a = np.asarray(img).astype(float)
    solid = a[..., 3] > 0
    lum = a[..., :3].mean(2) / 255
    ys = np.where((a[..., 3] > 128).any(1))[0]
    y = np.arange(a.shape[0])[:, None]
    cut = ys[0] + (ys[-1] - ys[0]) * .62 + 1.5 * np.sin(np.arange(a.shape[1]) * .5)[None, :]
    color = np.where((y > cut)[..., None], np.array(c["shade"], float), np.array(c["fur"], float))
    k = np.clip((lum - .25) / .55, 0, 1)[..., None]
    vivid = (a[..., :3].max(2) - a[..., :3].min(2) > 40)[..., None]
    out = np.where(vivid, a[..., :3], color * k)
    return Image.fromarray(np.dstack([np.where(solid[..., None], out, 0), a[..., 3]]).round().astype("uint8"))


def draw_cheek(img, num, c, seed):
    """Bochecha cheia (ao comer): traço só do lado de fora, para não parecer aro de óculos."""
    cv = Canvas(img.size, c, seed)
    ys, xs = np.where(np.asarray(img)[..., 3] > 128)
    cx, cy, rx, ry = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, (xs.max() - xs.min()) / 2 - 1, (ys.max() - ys.min()) / 2 - 1
    ang = np.linspace(0, 2 * np.pi, 60)[:-1]
    path = np.stack([cx + rx * np.cos(ang), cy + ry * np.sin(ang)], 1)
    m = np.asarray(cv.mask(path)).astype(float) / 255
    cv.fill(c["fur"], to_mask(m))
    shade(cv, m, lambda x: cy + ry * .45 + 0 * x, c["soft"], 1.)
    out = -1 if num == 0 else 1
    cv.outline(path, 2.4, .1, 7, lambda p: (p[0] - cx) * out < rx * .15)
    return cv


HEAD_TOP = {0: (90, 6), 1: (74, 17), 2: (90, 6)}


def draw_head(img, num, c, battle, seed):
    cv = Canvas(img.size, c, seed)
    a = np.asarray(img)
    ys, L, R = silhouette(img, 1.2)
    d = smooth_mask(img, 0.)
    top, bottom = ys[0], ys[-1]
    side, back = num == 1, num == 2
    cx = (L[len(L) // 2] + R[len(R) // 2]) / 2
    tips = []
    if battle:  # juba de guarda: bochechas, queixo e topete, fundidos na silhueta
        locks = []
        for f, ln, w in ((.50, 13, 17), (.63, 18, 20), (.76, 21, 22), (.88, 18, 20)):
            i = int(len(ys) * f)
            for s in (-1, 1):
                if side and s > 0:
                    continue
                x = L[i] + 6 if s < 0 else R[i] - 6
                locks.append((x, ys[i], 90 - s * (62 - 40 * f) * cv.rng.uniform(.9, 1.1), ln * cv.rng.uniform(.92, 1.1), w, s * .16))
        chin = ((-30, 9), (-15, 13), (0, 18), (15, 13), (30, 9)) if not side else ((-34, 13), (-16, 13), (4, 11), (22, 8))
        for dx, ln in chin:
            i = int(np.clip(len(ys) - 4 - abs(dx) * (.12 if not side else -.0), 0, len(ys) - 1))
            y = max((yy for yy, a0, b0 in zip(ys, L, R) if a0 < cx + dx < b0), default=ys[i])
            locks.append((cx + dx, y - 5, 90 - dx * .5, ln, 17, .1 if dx < 0 else -.1))
        tx, ty = HEAD_TOP[num]
        crest = [(tx + k, ty + 12, -90 + k * 1.3 + (0 if not side else -14), ln, 15, .16) for k, ln in ((-24, 13), (-11, 19), (4, 20), (18, 13))]
        body, tips = grow_mane(cv, d > 0, locks)
        body, _ = grow_mane(cv, body, crest)
        d = distance(body)
    path = contour(d)
    cv.fill((0, 0, 0), to_mask((d > 0).astype(float)))
    inside = (d > 3.1).astype(float)
    cv.fill(c["fur"], to_mask(inside))
    if battle and not back:  # olheiras de quem vai brigar, atrás dos olhos
        for ex, tilt in (((-24, 15), (22, -15)) if not side else ((37, -15),)):
            q = np.linspace(0, 2 * np.pi, 40)
            r = np.radians(tilt)
            u, v = 21 * np.cos(q), 15 * np.sin(q)
            ey = top + (bottom - top) * .50
            cv.fill(tuple((np.array(c["soft"]) * .6 + np.array(c["shade"]) * .4).astype(int)), cv.mask(np.stack([cx + ex + u * np.cos(r) - v * np.sin(r), ey + u * np.sin(r) + v * np.cos(r)], 1)))
    m = shade(cv, inside, lambda x: bottom - 21 - .0035 * (x - cx) ** 2 * (1 if not side else .4), c["soft"], 2.6, .09, num)
    m2 = shade(cv, inside, lambda x: bottom - 11 - .0030 * (x - cx) ** 2 * (1 if not side else .4), c["shade"], 2., .11, num + 1)
    if back:
        shade(cv, inside, lambda x: bottom - 30 - .004 * (x - cx) ** 2, c["soft"], 3, .09, 4)
        m2 = shade(cv, inside, lambda x: bottom - 17 - .004 * (x - cx) ** 2, c["shade"], 2.4, .11, 5)
    hatch(cv, m2, cx - 62, cx + 62, bottom - 17, bottom - 3, 6.5, 5)
    clip = to_mask(inside)
    # riscos de pelo: testa e bochechas (o rosto fica no meio, livre)
    spots = [(-26, .20), (24, .18), (-52, .60), (50, .60), (-58, .72), (55, .73)] if not side else [(-36, .28), (-46, .52), (-40, .70), (-8, .12), (-22, .82)]
    if back:
        spots += [(-10, .34), (12, .42), (-30, .5), (32, .54), (2, .62), (-14, .72), (20, .74)]
    for dx, f in spots:
        x, y = cx + dx, top + (bottom - top) * f
        for k in range(2 + (cv.rng.random() > .5)):
            cv.stroke((x + k * 3, y + k * 1.5), (x + k * 3 + np.sign(dx) * 1.5, y + 7 + k), 1.2, c["tick"], bend=.08, clip=clip)
    # pinceladas do contorno, por fora
    cv.outline(path, 3.0, .08 if not battle else .04, 10 if not battle else 7)
    # nariz da vista de lado e outras cores vivas do original
    rgb = a[..., :3].astype(int)
    vivid = (rgb.max(2) - rgb.min(2) > 45) & (a[..., 3] > 128)
    if vivid.any():
        yy, xx = np.where(vivid)
        x, y = xx.mean() + .5, yy.mean() + .5
        r = max(4.2, np.sqrt(vivid.sum() / np.pi))
        for rad, col in ((r + 2.2, (0, 0, 0)), (r, c["inner"]), (r * .35, (255, 226, 226))):
            o = 0 if col != (255, 226, 226) else -r * .35
            cv.fill(col, cv.mask([(x + o + rad * np.cos(q), y + o + rad * np.sin(q)) for q in np.linspace(0, 6.3, 24)]))
    if battle:
        gild(cv, tips, clip)
        muzzle = R[len(R) // 2] - 34  # de lado, o focinho fica limpo
        bristle(cv, path, 6, 13, 3., lambda x, y: y > top + 34 and (not side or x < muzzle))
        if num == 0:
            teeth(cv, cx + .5, top + (bottom - top) * .825, 7, 11)
        elif side:
            teeth(cv, R.max() - 24, bottom - 14, 5.5, 12)
    return cv


# Orelhas: (base, ponta, largura, curva, mostra o rosa). Mesma posição das originais; a que está
# atrás vem primeiro.
EARS = {
    0: [((38, 142), (27, 6), 34, -.10, True), ((118, 137), (134, 4), 34, .10, True)],
    1: [((69, 146), (38, 18), 25, .10, False), ((47, 164), (10, 14), 33, .10, True)],
    2: [((33, 150), (24, 21), 34, -.08, False), ((108, 150), (117, 21), 34, .08, False)],
}


def ear_path(base, tip, width, bend, k=1., t0=0., t1=1.):
    base, tip = np.array(base, float), np.array(tip, float)
    d = tip - base
    n = np.array([-d[1], d[0]])
    t = np.linspace(t0, t1, 40)[:, None]
    mid = base + d * t + n * bend * 4 * t * (1 - t) * .5
    u = (t - t0) / (t1 - t0)
    half = width / 2 * k * (.52 + .9 * u - .25 * u ** 2) * (1 - u ** 3.2) ** .75 / .86
    nn = n / np.linalg.norm(n)
    return np.concatenate([mid + nn * half, (mid - nn * half)[::-1]]), mid, nn, half


def draw_ears(size, num, c, battle, seed):
    cv = Canvas(size, c, seed)
    for base, tip, width, bend, pink in EARS[num]:
        base, tip = np.array(base, float), np.array(tip, float)
        if battle:
            tip = base + (tip - base) * 1.12
        path, mid, nn, half = ear_path(base, tip, width, bend)
        if battle:  # borda rasgada em mechas que sobem para a ponta
            axis0 = (tip - base) / np.linalg.norm(tip - base)
            up = np.degrees(np.arctan2(axis0[1], axis0[0]))
            body = np.asarray(cv.mask(path)) > 128
            for f in (.18, .32, .46, .60, .73, .85):
                i = int(f * 39)
                for s in (-1, 1):
                    q = mid[i] + s * nn * (half[i] - 3)
                    side_n = np.sign(axis0[0] * s * nn[1] - axis0[1] * s * nn[0])
                    body, _ = grow_mane(cv, body, [(q[0], q[1], up + side_n * cv.rng.uniform(14, 22), cv.rng.uniform(13, 18), 9, 0)])
            path = contour(distance(body), 0.)
        m = np.asarray(cv.mask(path)).astype(float) / 255
        clip = to_mask(m)
        cv.fill(c["fur"], clip)
        yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]] / S - PAD
        axis = (tip - base) / np.linalg.norm(tip - base)
        along = ((xx - base[0]) * axis[0] + (yy - base[1]) * axis[1]) / np.linalg.norm(tip - base)
        if pink:
            ip, imid, inn, ihalf = ear_path(base, tip, width, bend, .60, .07, .86)
            im = np.asarray(cv.mask(ip)).astype(float) / 255
            cv.fill(c["inner"], to_mask(im))
            cv.fill(c["inner_dark"], to_mask(im * (along < .30 + .035 * np.sin(xx * .9))))
            # dobra: sombra acompanhando um dos lados
            ip2 = ear_path(base, tip, width, bend, .60, .07, .86)[0] + inn * (4.5 if base[0] < size[0] / 2 or num == 1 else -4.5)
            keep = np.asarray(cv.mask(ip2)).astype(float) / 255
            cv.fill(c["inner_dark"], to_mask(im * (1 - keep)))
            iclip = to_mask(im)
            for f in (.14, .22, .30, .40, .52):
                p = imid[int(f * 39)]
                cv.stroke(p - axis * 5 + inn * cv.rng.uniform(-4, 4), p + axis * 9 + inn * cv.rng.uniform(-4, 4), 1.2, (70, 26, 34), clip=iclip)
            # contorno interno irregular, em pinceladas, e pelo da base por cima do rosa
            for s in (1, -1):
                for i in range(1, 34, 6):
                    p, q = imid[i] + s * inn * ihalf[i], imid[min(39, i + 7)] + s * inn * ihalf[min(39, i + 7)]
                    cv.stroke(p, q, 1.7)
            for k in (-1, 0, 1):
                p = base + axis * 2 + nn * k * width * .17
                cv.tuft(p[0], p[1], np.degrees(np.arctan2(axis[1], axis[0])) + k * 9, 21 - 4 * abs(k), 7.5, c["fur"])
        else:
            off = nn * (5 if base[0] < size[0] / 2 or num == 1 else -5)
            keep = np.asarray(cv.mask(path + off)).astype(float) / 255
            cv.fill(c["soft"], to_mask(m * (1 - keep) * (along > .16)))
            for f in (.16, .28, .42, .56, .7):
                p = mid[int(f * 39)]
                cv.stroke(p + nn * cv.rng.uniform(-6, 6), p + axis * 11 + nn * cv.rng.uniform(-5, 5), 1.2, c["tick"], clip=clip)
        if battle:  # ponta escura que desce em fios, com alguns dourados, como nos guardas
            cv.fill((0, 0, 0), to_mask(m * (along > .93)))
            for k in range(26):
                q = tip - axis * cv.rng.uniform(-2, 10) + nn * cv.rng.uniform(-.42, .42) * width
                ln = cv.rng.uniform(16, 52)
                gold = k % 6 == 5
                cv.stroke(q, q - axis * ln + nn * cv.rng.uniform(-2, 2), 3.2 if not gold else 2., c["tip"] if gold else (0, 0, 0), clip=clip)
        # nas costas a orelha emenda na cabeça: sem contorno na raiz
        skip = (lambda p, b=base, x=axis: np.dot(p - b, x) < 13) if num == 2 else None
        cv.outline(path, 3.4 if not battle else 3., .10 if not battle else .04, 13 if not battle else 7, skip)
        if battle:  # fios escapando para cima
            for f in np.linspace(.3, .95, 8):
                i = int(f * 39)
                s = cv.rng.choice([-1, 1])
                q = mid[i] + s * nn * half[i]
                cv.stroke(q - axis * 8, q + axis * 9 + s * nn * cv.rng.uniform(2, 5), 2.6)
        if num == 2:
            for k in (-1, 0, 1):
                p = base + axis * (13 - 3 * abs(k)) + nn * k * width * .24
                cv.stroke(p, p - axis * 8 - nn * k * 2.5, 1.5, c["tick"])
    return cv


# ------------------------------------------------------------------ montagem

SKELETON = {"torso": (10,), "headbase": (3,), "headbase_hat": (3,), "hair": (3,), "hair_hat": (3,),
            "arm_upper": (5, 6), "arm_lower": (3, 4), "leg": (9, 10), "hand": (11, 12)}


def redraw(name, num, img, c, battle, seed):
    """Canvas, imagem pronta, ou None para manter o quadro."""
    if num in SKELETON.get(name, ()):
        return None
    if name == "torso" and num <= 8:
        return draw_torso(img, num, c, battle, seed)
    if name in ("arm_upper", "arm_lower", "leg") or name == "torso":
        return draw_limb(img, name, c, battle, seed, 2.7 if name != "leg" else 2.4)
    if name == "cheeks":
        return draw_cheek(img, num, c, seed)
    if name in ("hand", "foot"):
        return add_shadow(img, c)
    if name in ("headbase", "headbase_hat"):
        return draw_head(img, num if num != 4 else 0, c, battle, seed)
    if name in ("hair", "hair_hat"):
        return draw_ears(img.size, num, c, battle, seed)
    return None


class Atlas:
    def __init__(self, w=2048, h=2048):
        self.img, self.x, self.y, self.row, self.seen = Image.new("RGBA", (w, h)), 4, 4, 0, {}

    def add(self, im):
        key = (im.size, im.tobytes())
        if key not in self.seen:
            if self.x + im.width + 4 > self.img.width:
                self.x, self.y, self.row = 4, self.y + self.row + 4, 0
            assert self.y + im.height + 4 <= self.img.height, "atlas cheio"
            pm = np.asarray(im).astype(float)
            pm[..., :3] *= pm[..., 3:] / 255
            self.img.paste(Image.fromarray(pm.round().astype("uint8")), (self.x, self.y))
            self.seen[key] = (self.x, self.y)
            self.x, self.row = self.x + im.width + 4, max(self.row, im.height)
        return self.seen[key]


def straight(img):
    a = np.asarray(img).astype(float)
    a[..., :3] = np.where(a[..., 3:] > 0, a[..., :3] * 255 / np.maximum(a[..., 3:], 1), 0)
    return Image.fromarray(a.clip(0, 255).round().astype("uint8"))


def make(src, face_from, out_name, colors, battle):
    """`src` dá as formas; `face_from` dá rosto e esqueletos (a versão barbada tem os dela)."""
    def load(path):
        z = zipfile.ZipFile(path)
        b = read_build(z.read("build.bin"))
        return z, b, [read_tex(z.read(a)) for a in b[2]]
    (_, (ver, _, _, symbols, verts, names), tex), (z2, (_, _, _, symbols2, verts2, _), tex2) = load(src), load(face_from)
    atlas, new_symbols, new_verts = Atlas(), [], []
    where2 = {(h, f[0]): f[6:8] for h, frames in symbols2 for f in frames}
    for si, (h, frames) in enumerate(symbols):
        name, new_frames = names[h].lower(), []
        for num, dur, x, y, w, hh, first, count in frames:
            if count == 0:
                new_frames.append((num, dur, x, y, w, hh, len(new_verts), 0))
                continue
            img, x0, y0 = frame_image(tex, verts[first:first + count])
            seed = [ord(name[0]), len(name) if "hat" not in name else 8, num]
            if name.startswith("h"):
                seed = [1, 1 if name.startswith("hair") else 2, num % 4]  # com e sem chapéu iguais
            if name in ("hair", "hair_hat") and num <= 2:
                full = dict((f[0], f) for f in next(fr for q, fr in symbols if names[q].lower() == "hair"))[num]
                fi, x0, y0 = frame_image(tex, verts[full[6]:full[6] + full[7]])
                res = draw_ears(fi.size, num, colors, battle, seed)
            else:
                res = redraw(name, num, straight(img), colors, battle, seed)
            if isinstance(res, Canvas):
                img, x0, y0 = res.finish((x0, y0))
                if name == "hair_hat":  # o chapéu cobre daqui para cima
                    cut = {0: 57, 1: 54, 2: 54}[num] + PAD
                    img, y0 = img.crop((0, cut, img.width, img.height)), y0 + cut
            elif res is not None:
                img = res
            else:
                img, x0, y0 = frame_image(tex2, verts2[where2[h, num][0]:sum(where2[h, num])])
                img = straight(img)
            box = img.getbbox()
            if box is None:
                new_frames.append((num, dur, x, y, w, hh, len(new_verts), 0))
                continue
            img, x0, y0 = img.crop(box), x0 + box[0], y0 + box[1]
            px, py = atlas.add(img)
            W, H = atlas.img.size
            u0, u1, v0, v1 = px / W, (px + img.width) / W, 1 - py / H, 1 - (py + img.height) / H
            x1, y1 = x0 + img.width, y0 + img.height
            a, b, c_, d = (x0, y0, u0, v0), (x1, y0, u1, v0), (x0, y1, u0, v1), (x1, y1, u1, v1)
            start = len(new_verts)
            new_verts += [(q[0], q[1], 0, q[2], q[3], 0) for q in (a, b, c_, b, d, c_)]
            # o tamanho declarado do símbolo não muda: o jogo o usa para caixa de clique
            new_frames.append((num, dur, x, y, w, hh, start, 6))
        new_symbols.append((h, new_frames))
    used = atlas.y + atlas.row
    im = atlas.img if used > 1024 else atlas.img.crop((0, 0, atlas.img.width, 1024))
    if used <= 1024:
        new_verts = [(q[0], q[1], q[2], q[3], 1 - (1 - q[4]) * 2, q[5]) for q in new_verts]
    path = os.path.join(OUT, out_name + ".zip")
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        if out_name in ("wunny", "wunny_beardlord") and "anim.bin" in z2.namelist():
            z.writestr("anim.bin", z2.read("anim.bin"))
        z.writestr("build.bin", write_build(ver, out_name, ["atlas-0.tex"], new_symbols, new_verts, names))
        z.writestr("atlas-0.tex", write_tex(im))
    print(out_name, im.size, "altura usada", used, os.path.getsize(path), "bytes")


if __name__ == "__main__":
    src = sys.argv[1]
    only = sys.argv[2:]  # nomes, para refazer só alguns
    white, black = os.path.join(src, "wunny.zip"), os.path.join(src, "wunny_beardlord.zip")
    jobs = (("wunny", white, LIGHT, False), ("wunny_beardlord", black, BLACK, False),
            ("wunny_royal", white, LIGHT, True), ("wunny_royal_beardlord", black, BLACK, True))
    with Pool(4) as pool:
        pool.starmap(make, [(white, face, name, colors, battle) for name, face, colors, battle in jobs if not only or name in only])
