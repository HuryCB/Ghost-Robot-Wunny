"""Toca-Depósito: uma pilha de baús com um coelho de pedra em cima. Usa a animação do altar do coelho do jogo.
Chamado por gen_bunnykit_art.py.
"""
from gen_bunnykit_art import Build, ramp, straight
from gen_bunny_structures_art import Canvas, Parts, bunny_head, statue_parts, dark, WOOD
from gen_chests_art import WOOD_CARROT, METAL_LEAF, WOOD_FUR, METAL_GOLD, metal


def paint(img, wood, trim):
    is_metal = metal(straight(img)[0])
    return ramp(ramp(img, wood, lambda _: ~is_metal), trim, lambda _: is_metal)


def depot():
    b, parts = Parts("yotr_rabbitshrine"), statue_parts()
    chest = Build("treasure_chest").image("chest01", 0)
    size = 190 / chest.width
    body = Canvas()
    body.add(ramp(Build("yotr_rabbitshrine").image("box"), WOOD), 0, -42, 1.25, sx=1.3)
    bunny_head(body, 0, -324, .95, parts)
    for x, wood, trim in ((-98, WOOD_CARROT, METAL_LEAF), (98, WOOD_CARROT, METAL_LEAF)):
        body.add(paint(chest, wood, trim), x, -132, size, flip=x > 0)
    body.add(paint(chest, WOOD_FUR, METAL_GOLD), 0, -214, size)
    b.put("box", 0, body, (21.85, -54.65), 1.06)
    for symbol in ("head", "horns", "straw", "boards", "snow"):
        if b.frames(symbol):
            b.drop(symbol)
    if b.frames("burnt"):
        b.put("burnt", 0, dark(body))
    b.save("wunny_depot")
