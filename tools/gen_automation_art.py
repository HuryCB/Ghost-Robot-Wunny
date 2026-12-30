"""Arte da automação: estação e robôs coletores, roda de coelho e canhão. Chamado por gen_bunnykit_art.py.

Usa as animações do jogo: escâner do WX-78, máquina de neve, roda da cenourata, canhão do barco e altar do coelho.
"""
import numpy as np
from gen_bunnykit_art import Build, ramp, CARROT, LEAF, PUFF, FUR, CREAM
from gen_bunny_copies_art import WHITE, GOLD, metal
from gen_bunny_structures_art import Canvas, Parts, bunny_head, statue_parts, dark, WOOD

VIOLET = [(0, (0, 0, 0)), (60, (44, 26, 66)), (120, (106, 72, 146)), (170, (154, 116, 196)), (255, (234, 216, 250))]


def top_left(b, frame):
    v = b.verts[frame[6]:frame[6] + frame[7]]
    return v[:, 0].min(), v[:, 1].min()


def drone(name, shell, trim):
    b, ears = Parts("wx_scanner"), statue_parts()["ears"]
    ears = [ramp(e, trim) for e in ears]
    for i, frame in enumerate(b.frames("body")):
        if not frame[7]:
            continue
        im = b.image("body", i)
        if frame[0] not in (0, 1, 2, 12):  # o resto são luzes, antena e fole
            continue
        page = Canvas()
        x, y = top_left(b, frame)
        if frame[0] == 0:  # a tampa ganha as orelhas
            for ear, side in ((ears[0], -1), (ears[1], 1)):
                page.add(ear, x + im.width * (.5 + side * .24), y - im.height * .28, im.width / 260, side * -14, sx=1.3)
        page.add(ramp(im, shell), x + im.width / 2, y + im.height / 2)
        b.put("body", i, page)
    b.save(name)


def hub(name, shell, trim, head):
    b, parts = Parts("yotr_rabbitshrine"), statue_parts()
    parts = {n: [ramp(i, head) for i in p] for n, p in parts.items()}
    barrel = render_barrel()
    barrel = ramp(ramp(barrel, trim, lambda c: ~metal(c)), shell, lambda c: metal(c))
    body = Canvas()
    body.add(ramp(Build("yotr_rabbitshrine").image("box"), WOOD), 0, -42, 1.2, sx=1.2)
    k = 250 / barrel.width
    bunny_head(body, 0, -286, .82, parts)
    body.add(barrel, 0, -168, k)
    b.put("box", 0, body, (21.85, -54.65), 1.06)
    for symbol in ("head", "horns", "straw", "boards", "snow"):
        if b.frames(symbol):
            b.drop(symbol)
    if b.frames("burnt"):
        b.put("burnt", 0, dark(body))
    b.save(name)


def render_barrel():
    """A máquina de neve desligada, desenhada a partir da própria animação."""
    import os
    from gen_bunnykit_art import DST, draw
    img = draw("firefighter", "firefighter", "idle_off", ("shadow",), folder=DST)
    img = img.crop(img.getbbox())
    a = np.asarray(img).astype(float)
    from gen_bunnykit_art import join
    return join(a[..., :3], a[..., 3:])


def wheel():
    b = Parts("yotc_carrat_gym_speed")

    def paint(im, i):
        out = ramp(im, CARROT, lambda c: (c[..., 0] > 90) & (c[..., 1] > c[..., 0] * .7) & (c[..., 2] < c[..., 0] * .55))
        return ramp(out, LEAF, lambda c: (c[..., 0] > c[..., 1] * 1.8) & (c[..., 0] > 60) & (c[..., 1] < 70))

    for h, frames in list(b.symbols):
        name = b.names[h]
        if name not in ("gym_speed_shadow", "gym_speed_wheelburnt", "gym_speed_crown"):
            b.edit(name, paint)
    frame = b.frames("gym_speed_crown")[0]
    x, y = top_left(b, frame)
    crown = b.image("gym_speed_crown")
    page = Canvas()
    bunny_head(page, x + crown.width / 2 + 14, y + crown.height * 1.4 + 32, .56, statue_parts())
    b.put("gym_speed_crown", 0, page)
    b.save("wunny_wheel")

    # quem corre: a cenourata vestida de coelho
    b, ears = Parts("carrat_build"), statue_parts()["ears"]
    fur = [(l * .72, c) for l, c in CREAM]
    for symbol in ("carrat_body", "carrat_leg", "carrat_feet"):
        b.edit(symbol, lambda im, i: ramp(im, fur))
    round_head = ramp(b.image("carrat_head", 8), fur)
    hx, hy = top_left(b, b.frames("carrat_head")[8])
    nose = ramp(Build("manrabbit_tail").image("manrabbit_tail01"), [(0, (0, 0, 0)), (60, (190, 96, 104)), (255, (236, 150, 150))])
    for i in range(len(b.frames("carrat_head"))):
        page = Canvas().add(round_head, hx + round_head.width / 2, hy + round_head.height / 2)
        page.add(nose, hx + round_head.width * .95, hy + round_head.height * .56, 14 / nose.width)
        b.put("carrat_head", i, page)
    length = ears[0].height * .5
    for i in range(len(b.frames("carrat_ear"))):  # presa pela base; o jogo já inclina uma para cada lado
        b.put("carrat_ear", i, Canvas().add(ears[0], -.57 * length / 2, -.82 * length / 2, .5, 35, sx=1.4))
    puff = ramp(Build("manrabbit_tail").image("manrabbit_tail01"), PUFF)
    b.drop("carrat_tail", 0, 1)
    b.put("carrat_tail", 2, Canvas().add(puff, 0, 0, .42))
    b.save("wunny_wheelrunner")


def cannon():
    b = Parts("boat_cannon")
    for h, _ in list(b.symbols):
        name = b.names[h]
        if name.startswith("cannon_") and name not in ("cannon_shadow", "cannon_burnt", "cannon_fuse"):
            red = LEAF if "flap" in name else CARROT
            gain = .55
            b.edit(name, lambda im, i, r=red: ramp(ramp(im, [(l * gain, c) for l, c in r], lambda c: (c[..., 0] > c[..., 1] * 1.5) & (c[..., 0] > 30)),
                                                   WHITE, lambda c: metal(c) & (c.mean(2) > 24)))
    b.save("wunny_cannon")


def everything():
    drone("wunny_drone", CARROT, CREAM)
    drone("wunny_royaldrone", GOLD, VIOLET)
    hub("wunny_dronehub", WHITE, CARROT, CREAM)
    hub("wunny_royaldronehub", GOLD, FUR, VIOLET)
    wheel(), cannon()
