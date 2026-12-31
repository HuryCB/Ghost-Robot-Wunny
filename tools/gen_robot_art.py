"""Arte robótica da automação: esteira, braço, estações com robôs, dínamo e canhão, sem nada de coelho.

Aço rebitado, cobre do WX-78, fios vermelho e azul da Winona e luz amarela. Esteira e braço são desenhados aqui, no traço
de gen_belt_art.py; o resto monta peças do próprio jogo sobre as mesmas animações da versão coelho.
    python tools/gen_robot_art.py "<DST>/data/anim"
"""
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw
import gen_belt_art as belt, gen_arm_art as arm
from gen_belt_art import Sheet, SS, CELL, RAIL, INK
from gen_arm_art import Page, oval

STEEL, STEEL_DARK, STEEL_LIGHT = (134, 148, 156), (92, 104, 114), (176, 190, 194)
PLATES = [(88, 92, 98), (74, 78, 86), (82, 87, 94)]
COPPER, COPPER_DARK, COPPER_LIGHT = (190, 112, 62), (138, 76, 42), (224, 156, 98)
YELLOW, YELLOW_DARK = (238, 200, 62), (184, 142, 34)
RED, BLUE, GLOW, RUBBER = (170, 50, 44), (52, 106, 158), (255, 236, 120), (58, 58, 66)


# ---------------------------------------------------------------- esteira
def chevron(s, cx, cy, k):
    at = lambda pts: [(cx + x * k, cy + y * k) for x, y in pts]
    s.outlined(at([(-17, -27), (-3, -27), (17, 0), (-3, 27), (-17, 27), (2, 0)]), YELLOW, 4)  # seta pintada em uma chapa só
    s.poly(at([(2, 0), (17, 0), (-3, 27), (-17, 27)]), YELLOW_DARK)
    for x, y in ((-9, -20), (6, 6)):  # tinta gasta
        s.line(cx + x * k, cy + y * k, cx + (x + 8) * k, cy + (y + 5) * k, 3, 1, fill=PLATES[1])


def track(size=1.75):
    s = Sheet(11, INK + (255,))
    step = CELL / len(PLATES)
    for i, tone in enumerate(PLATES):
        x0, x1, lo, hi = i * step + 3, (i + 1) * step - 3, 22, CELL - 22
        s.poly(s.rough([(x0, lo), (x1, lo), (x1, hi), (x0, hi)], .5), tone)
        s.poly([(x0, lo), (x0 + 5, lo), (x0 + 5, hi), (x0, hi)], tuple(int(c * 1.25) for c in tone))
        s.line(x1 - 3, lo + 2, x1 - 3, hi - 2, 7, .3, fill=tuple(int(c * .72) for c in tone), start=.8, end=.6)
        for y in (35, CELL - 35):  # parafusos
            s.outlined(oval((x0 + x1) / 2, y, 3.4, 3.4, 0, 9), STEEL_LIGHT, 2.6)
    chevron(s, step * 1.5, CELL / 2, size / 1.75)
    for i in range(len(PLATES)):
        s.line(i * step, 20, i * step, CELL - 20, 6, .4, start=.95, end=.9)
    return s.array()


def rail(s, outer, side, joint=True):
    v = lambda t: outer + side * t
    n = 25
    wave = lambda i, seed, power: power * (math.sin(2 * math.pi * i / n * 2 + seed) + .5 * math.sin(2 * math.pi * i / n * 7 + seed * 3))
    band = lambda a, b, seed, power: [(i * CELL / n, v(a + wave(i, seed, power))) for i in range(n + 1)] + [(i * CELL / n, v(b + wave(i, seed + 2, power))) for i in range(n, -1, -1)]
    for _ in range(8):  # riscos no chão
        x, t = s.r.uniform(0, CELL), s.r.uniform(-7.5, -2)
        s.line(x, v(t), x + s.r.uniform(14, 34), v(t + s.r.uniform(-.8, .8)), s.r.uniform(1.4, 2.8), 1)
    for i in range(10):  # sombra riscada em cima das chapas
        x = (i + s.r.uniform(.1, .9)) * CELL / 10
        s.line(x, v(RAIL - 1), x + s.r.uniform(1, 5), v(RAIL + s.r.uniform(6, 15)), s.r.uniform(3.4, 5), .6, start=1)
    s.poly(band(-2.4, RAIL + 2, side + 2, .4), INK)
    s.poly(band(3, RAIL - 3.4, side + 2, .35), STEEL)
    s.poly(band(3, 7, side + 2, .35), STEEL_LIGHT)
    s.poly(band(RAIL - 9, RAIL - 3.4, side + 7, .35), STEEL_DARK)
    wire = RED if side > 0 else BLUE  # fio preso por fora, um de cada cor
    s.poly(band(11, 18.4, side + 9, .8), INK)
    s.poly(band(13, 16.6, side + 9, .8), wire)
    for x in (20, 128):  # rebites
        s.outlined(oval(x, v(8.5), 3, 3, 0, 9), STEEL_LIGHT, 2.4)
    if joint:  # braçadeira de cobre
        x = CELL / 2
        clamp = [(x - 11, v(-3.6)), (x + 11, v(-3.6)), (x + 11, v(RAIL + 1.6)), (x - 11, v(RAIL + 1.6))]
        s.outlined(clamp, COPPER, 4)
        s.poly([(x + 3, v(-3.6)), (x + 11, v(-3.6)), (x + 11, v(RAIL + 1.6)), (x + 3, v(RAIL + 1.6))], COPPER_DARK)
        for t in (3.5, 19):
            s.outlined(oval(x - 2, v(t), 2.7, 2.7, 0, 8), COPPER_LIGHT, 2.4)


def cog(cx, cy, r, teeth, depth, turn=0):
    pts = []
    for i in range(teeth * 4):
        a = turn + 2 * math.pi * (i + .5) / (teeth * 4)
        k = r if i % 4 < 2 else r - depth
        pts.append((cx + k * math.cos(a), cy + k * math.sin(a)))
    return pts


def post():
    """Engrenagem no canto de dentro da curva."""
    p = Page(56, 56, 5)
    p.poly(cog(0, 0, 25, 9, 6), INK)
    p.poly(cog(0, 0, 20, 9, 5.4), STEEL)
    p.poly(oval(0, 0, 11.5, 11.5), INK), p.poly(oval(0, 0, 8.4, 8.4), COPPER)
    p.poly(oval(0, 0, 3, 3, 0, 8), INK)
    return np.asarray(p.img).astype(float)


BELT = belt.Skin("wunny_robobelt", track, rail, post, (PLATES[1], STEEL_DARK))


# ---------------------------------------------------------------- braço
def arm_base():
    p = Page(170, 170, 31)
    for i in range(9):
        x, y = p.r.uniform(-74, 40), p.r.choice((-1, 1)) * p.r.uniform(64, 72)
        p.line(x, y, x + p.r.uniform(18, 36), y + p.r.uniform(-1, 1), p.r.uniform(2, 3.4), 1)
    corner = lambda r, c: [(-r + c, -r), (r - c, -r), (r, -r + c), (r, r - c), (r - c, r), (-r + c, r), (-r, r - c), (-r, -r + c)]
    p.poly(p.rough(corner(68, 16), .9), INK)
    p.poly(p.rough(corner(62, 15), .6), STEEL)
    p.poly([(-62, 47), (62, 47), (62, 47), (47, 62), (-47, 62)], STEEL_DARK)
    p.poly([(-62, -47), (-47, -62), (47, -62), (62, -47), (56, -47), (45, -56), (-45, -56), (-56, -47)], STEEL_LIGHT)
    for a, b in (((-20, -62), (-24, -34)), ((-62, 22), (-40, 18)), ((16, 40), (14, 62))):  # emendas da chapa
        p.line(*a, *b, 3.4, 1, start=.9, end=.5)
    for x in (-49, 49):
        for y in (-49, 49):
            p.outlined(oval(x, y, 4.4, 4.4, 0, 9), COPPER_LIGHT, 3)
    p.outlined([(38, -20), (45, -20), (61, 0), (45, 20), (38, 20), (45, 0)], YELLOW, 4)  # aponta para a frente
    p.poly([(45, 0), (61, 0), (45, 20), (38, 20)], YELLOW_DARK)
    p.poly(cog(-6, 0, 45, 12, 8), INK)
    p.poly(cog(-6, 0, 39.5, 12, 7.4), COPPER)
    p.poly(oval(-6, 0, 28, 28), COPPER_DARK), p.poly(oval(-6, 0, 24, 24), INK), p.poly(oval(-6, 0, 20, 20), RUBBER)
    return p.done()


def arm_beam():
    """Pistão com fios e garra de três dentes; aponta para +x."""
    p = Page(330, 110, 47)
    for side, tone, seed in ((-1, RED, 0), (1, BLUE, 2)):  # fios soltos dos dois lados
        pts = [(8 + i * 8, side * (13 + 6 * math.sin(i * .62 + seed))) for i in range(12)]
        p.stroke(pts, 11, start=.9, end=.9), p.stroke(pts, 5.2, fill=tone, start=.95, end=.95)
    p.poly(p.rough([(2, -15), (58, -14), (58, 14), (2, 15)], .7), INK)
    p.poly(p.rough([(4, -9.6), (53, -9), (53, 9), (4, 9.6)], .4), STEEL)
    p.poly([(4, 3), (53, 3), (53, 9), (4, 9.6)], STEEL_DARK), p.poly([(4, -9.6), (53, -9), (53, -5.5), (4, -6)], STEEL_LIGHT)
    p.poly(p.rough([(53, -9), (104, -8.4), (104, 8.4), (53, 9)], .5), INK)
    p.poly([(56, -4.4), (104, -4), (104, 4), (56, 4.4)], STEEL_LIGHT), p.poly([(56, 1), (104, 1), (104, 4), (56, 4.4)], STEEL)
    for x in (18, 46):
        p.outlined([(x - 4, -13.5), (x + 4, -13.5), (x + 4, 13.5), (x - 4, 13.5)], COPPER, 3)
        p.poly([(x + 1, -13.5), (x + 4, -13.5), (x + 4, 13.5), (x + 1, 13.5)], COPPER_DARK)
    for side in (-1, 1):  # dentes de fora, dobrados
        tooth = [(104, side * 10), (112, side * 26), (134, side * 33), (156, side * 21), (150, side * 13), (134, side * 21), (122, side * 17), (117, side * 7)]
        p.outlined(p.rough(tooth, .5), STEEL, 5)
        p.poly([(112, side * 26), (134, side * 33), (156, side * 21), (152, side * 17), (134, side * 27), (115, side * 21)], STEEL_LIGHT if side < 0 else STEEL_DARK)
    p.outlined(p.rough([(116, -7), (142, -5.5), (149, 0), (142, 5.5), (116, 7)], .4), STEEL, 4.6)
    p.outlined(oval(108, 0, 16, 16), COPPER, 5)
    p.poly([(108 + 16 * math.cos(a), 16 * math.sin(a)) for a in np.linspace(.1, math.pi - .5, 9)], COPPER_DARK)
    p.outlined(oval(108, 0, 5.4, 5.4, 0, 9), STEEL_LIGHT, 3.4)
    return p.done()


def arm_head():
    """Cúpula de cobre vista de cima, com olho de lente e lâmpada atrás."""
    p = Page(170, 110, 59)
    p.line(-20, 0, -46, -6, 7, 3, start=.9, end=.9)
    p.poly(oval(-52, -7, 15, 15), INK), p.poly(oval(-52, -7, 10.6, 10.6), YELLOW), p.poly(oval(-55, -10, 4.6, 4.2), (255, 250, 214))
    p.poly(p.rough(oval(0, 0, 31, 29), .8), INK)
    p.poly(p.rough(oval(0, 0, 26, 24.4), .5), COPPER)
    p.poly([(26 * math.cos(a), 24.4 * math.sin(a)) for a in np.linspace(.15, math.pi - .4, 12)] + [(-14, 9), (4, 11)], COPPER_DARK)
    p.poly([(-17, -11), (-6, -18), (7, -18), (3, -13), (-7, -12)], COPPER_LIGHT)
    p.line(-2, -23, -5, 23, 3.4, 2, start=.8, end=.6)  # emenda da chapa
    for x, y in ((-15, 0), (5, -14), (3, 15)):
        p.poly(oval(x, y, 2.4, 2.4, 0, 8), INK)
    p.outlined([(16, -12), (31, -9), (31, 9), (16, 12)], STEEL, 4.6)
    p.poly([(16, 3), (31, 2.4), (31, 9), (16, 12)], STEEL_DARK)
    p.outlined([(30, -7), (35, -6), (35, 6), (30, 7)], GLOW, 3)
    return p.done()


ARM = arm.Skin("wunny_roboarm", arm_base, arm_beam, arm_head)


# ---------------------------------------------------------------- peças do jogo
def pieces():
    """Precisa da pasta de animações do jogo."""
    from gen_bunnykit_art import Build, ramp, draw, DST
    from gen_bunny_copies_art import WHITE, GOLD, metal
    from gen_bunny_structures_art import Canvas, Parts, dark
    from gen_automation_art import VIOLET, render_barrel, top_left

    IRON = [(0, (0, 0, 0)), (50, (36, 42, 48)), (110, (92, 104, 114)), (165, (140, 154, 162)), (255, (206, 218, 220))]
    BRONZE = [(0, (0, 0, 0)), (45, (62, 32, 16)), (90, (138, 76, 42)), (140, (190, 112, 62)), (200, (224, 156, 98)), (255, (250, 210, 160))]
    DARK = [(0, (0, 0, 0)), (60, (30, 32, 38)), (140, (66, 68, 78)), (255, (120, 124, 136))]
    LAMP = [(0, (0, 0, 0)), (60, (120, 86, 20)), (130, (238, 200, 62)), (255, (255, 246, 190))]
    robot, winona = Build("storage_robot"), Build("winona_storage_robot")
    gears = [robot.image("gear", i) for i in range(3)]

    def drone(name, shell, trim):
        """O escâner em chapa, com uma garra embaixo no lugar da lente."""
        b = Parts("wx_scanner")
        for i, frame in enumerate(b.frames("body")):
            if not frame[7] or frame[0] not in (0, 1, 2, 5, 12):
                continue
            im = b.image("body", i)
            page, (x, y) = Canvas(), top_left(b, frame)
            if frame[0] == 1:
                for side in (-1, 1):  # garrinhas dos lados
                    page.add(ramp(winona.image("Bolt", 1), trim), x + im.width * (.5 + side * .5), y + im.height * .45, im.width / 150, side * 12, flip=side > 0)
            page.add(ramp(im, trim if frame[0] in (2, 12) else DARK if frame[0] == 5 else shell), x + im.width / 2, y + im.height / 2)
            b.put("body", i, page)
        b.save(name)

    def hub(name, shell, trim, lamp):
        """Tanque da máquina de neve sobre uma base de metal, com a cabeça do robô coletor em cima e engrenagens dos lados."""
        b = Parts("yotr_rabbitshrine")
        barrel = render_barrel()
        barrel = ramp(ramp(barrel, trim, lambda c: ~metal(c)), shell, lambda c: metal(c))
        k = 262 / barrel.width
        body = Canvas()
        base = ramp(Build("boat_cannon").image("cannon_basebottom"), DARK)
        body.add(base, 0, -34, 2.1, sx=.92)
        body.add(ramp(gears[0], shell), -128, -92, 1.0, 10)
        body.add(ramp(gears[2], trim), 122, -78, .95)
        body.add(barrel, 0, -146, k)
        for wire, x, flip in ((RED, -66, False), (BLUE, 66, True)):  # cabos que sobem do tanque para a cabeça
            body.add(cable(wire), x, -262, 1, 0, flip)
        top = robot.image("body_top")
        body.add(robot.image("antenna", 0), 22, -400, .8)
        body.add(ramp(winona.image("ball_overlay"), lamp), 46, -438, .95)
        body.add(ramp(robot.image("sac", 0), DARK), 0, -262, .86, sx=.9)
        body.add(ramp(robot.image("antenna_base", 0), shell), 0, -342, 1.0)
        body.add(ramp(top, trim, lambda c: c[..., 1] < c[..., 0] * .8), 0, -304, 1.05)
        b.put("box", 0, body, (21.85, -54.65), 1.06)
        for symbol in ("head", "horns", "straw", "boards", "snow"):
            if b.frames(symbol):
                b.drop(symbol)
        if b.frames("burnt"):
            b.put("burnt", 0, dark(body))
        b.save(name)

    def cable(tone):
        p = Page(90, 110, 3)
        pts = [(28 * math.cos(a) + 8, 44 * math.sin(a)) for a in np.linspace(math.pi * .5, math.pi * 1.5, 14)]
        p.stroke(pts, 17, start=.95, end=.95), p.stroke(pts, 9, fill=tone, start=.98, end=.98)
        return p.done()

    def wheel():
        """Roda de aço e cobre; quem corre é um rato de corda."""
        b = Parts("yotc_carrat_gym_speed")
        skip = ("gym_speed_shadow", "gym_speed_wheelburnt", "gym_speed_crown", "gym_speed_bcarrot_stand", "gym_speed_fcarrot_stand")

        def paint(im, i):
            gold = lambda c: (c[..., 0] > 90) & (c[..., 1] > c[..., 0] * .7) & (c[..., 2] < c[..., 0] * .55)
            red = lambda c: (c[..., 0] > c[..., 1] * 1.8) & (c[..., 0] > 60) & (c[..., 1] < 70)
            return ramp(ramp(ramp(im, DARK, lambda c: ~gold(c) & ~red(c)), IRON, gold), BRONZE, red)

        for h, _ in list(b.symbols):
            if b.names[h] not in skip:
                b.edit(b.names[h], paint)
        for symbol, gear, tone in (("gym_speed_bcarrot_stand", 0, IRON), ("gym_speed_fcarrot_stand", 2, BRONZE)):
            b.put(symbol, 0, Canvas().add(ramp(gears[gear], tone), 0, -58, 1.15 if gear else .95))
        page = Canvas().add(robot.image("antenna", 1), 0, -100, 1).add(ramp(winona.image("ball_overlay"), LAMP), 4, -164, 1.25)
        page.add(ramp(robot.image("antenna_base", 0), IRON), 0, -30, .95)
        b.put("gym_speed_crown", 0, page)
        b.save("wunny_robowheel")

        b = Parts("carrat_build")
        for symbol in ("carrat_body", "carrat_leg", "carrat_feet"):
            tone = [(l * .72, c) for l, c in (BRONZE if symbol == "carrat_body" else IRON)]
            b.edit(symbol, lambda im, i, t=tone: ramp(im, t))
        skull = ramp(b.image("carrat_head", 8), [(l * .72, c) for l, c in BRONZE])
        hx, hy = top_left(b, b.frames("carrat_head")[8])
        for i in range(len(b.frames("carrat_head"))):
            page = Canvas().add(skull, hx + skull.width / 2, hy + skull.height / 2)
            page.add(ramp(winona.image("antenna_base", 1), IRON), hx + skull.width * .98, hy + skull.height * .58, .72, -90)  # focinho
            b.put("carrat_head", i, page)
        for i in range(len(b.frames("carrat_ear"))):  # orelhas redondas de engrenagem
            b.put("carrat_ear", i, Canvas().add(ramp(gears[2], IRON), -6, -14, .36))
        b.drop("carrat_whiskers", 0)
        b.edit("carrat_whiskers", lambda im, i: ramp(im, IRON) if i else im)
        b.edit("carrat_eye", lambda im, i: ramp(im, LAMP, lambda c: c.mean(2) > 120))  # olhos acesos
        b.drop("carrat_tail", 0, 1)
        b.put("carrat_tail", 2, key())
        b.save("wunny_robowheelrunner")

    def key():
        """A chave de dar corda, nas costas."""
        p = Page(90, 90, 9)
        p.outlined([(-4, -4), (22, -3), (22, 5), (-4, 5)], STEEL, 4)
        for side in (-1, 1):
            p.outlined(oval(-16, side * 13, 13, 11, side * .3), STEEL_LIGHT, 5), p.poly(oval(-16, side * 13, 6, 5, 0, 12), INK)
        return Canvas().add(p.done(), -8, -10, .95)

    def cannon():
        """Casco de cobre, aro de aço e a boca de lâminas."""
        b = Parts("boat_cannon")
        red = lambda c: (c[..., 0] > c[..., 1] * 1.5) & (c[..., 0] > 30)
        for h, _ in list(b.symbols):
            name = b.names[h]
            if name.startswith("cannon_") and name not in ("cannon_shadow", "cannon_burnt", "cannon_fuse"):
                tone = [(l * .55, c) for l, c in (IRON if "muzzle" in name or "flap" in name else BRONZE)]
                b.edit(name, lambda im, i, t=tone: ramp(ramp(im, t, red), DARK if "base" in name else IRON, lambda c: metal(c) & (c.mean(2) > 24)))
        for i, frame in enumerate(b.frames("cannon_muzzle")):  # a boca: engrenagem no lugar das pétalas; 3 e 4 são por trás
            x, y = top_left(b, frame)
            im = b.image("cannon_muzzle", i)
            b.put("cannon_muzzle", i, Canvas().add(mouth(i < 3), x + im.width / 2, y + im.height / 2, 1, sx=im.width / 223))
        b.save("wunny_robocannon")

    def mouth(front):
        p = Page(216, 216, 21)
        p.poly(cog(0, 0, 100, 11, 20, .1), INK), p.poly(cog(0, 0, 92, 11, 19, .1), STEEL)
        p.poly(oval(0, 0, 66, 66), INK), p.poly(oval(0, 0, 60, 60), COPPER)
        p.poly([(60 * math.cos(a), 60 * math.sin(a)) for a in np.linspace(.2, math.pi - .3, 14)] + [(-46, 14), (46, 6)], COPPER_DARK)
        for i in range(6):
            a = math.pi / 3 * i + .4
            p.outlined(oval(51 * math.cos(a), 51 * math.sin(a), 5, 5, 0, 9), STEEL_LIGHT, 3)
        if front:
            p.poly(oval(0, 0, 42, 42), INK), p.poly(oval(0, -3, 36, 32), (26, 24, 30))
            for a in (-2.4, -1.9, -1.4):
                p.line(34 * math.cos(a), 30 * math.sin(a), 24 * math.cos(a), 20 * math.sin(a), 4, 1, fill=COPPER_DARK)
        else:
            p.outlined(oval(0, 0, 20, 20), STEEL_DARK, 5)
        return p.done()

    drone("wunny_robodrone", IRON, BRONZE)
    drone("wunny_robodrone2", DARK, GOLD)
    hub("wunny_robohub", IRON, BRONZE, LAMP)
    hub("wunny_robohub2", DARK, GOLD, VIOLET)
    wheel(), cannon()


ICONS = {
    "wunny_robobelt_item": lambda: belt.roll(BELT),
    "wunny_roboarm_item": lambda: arm.icon(ARM),
    "wunny_robohub": ("yotr_rabbitshrine", "idle", ("offering",)),
    "wunny_robohub2": ("yotr_rabbitshrine", "idle", ("offering",)),
    "wunny_robowheel": ("yotc_carrat_gym_speed", "idle", ("shadow",)),
    "wunny_robocannon": ("boat_cannon", "idle", ("shadow",)),
}


def everything():
    belt.belt(BELT), arm.everything(ARM), pieces()


if __name__ == "__main__":
    everything()
