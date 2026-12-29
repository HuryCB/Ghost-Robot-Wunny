"""Baús da Wunny, a partir do baú do jogo: o de cenoura (10 espaços) e o real (12 espaços).
Chamado por gen_bunnykit_art.py; sozinho: python tools/gen_chests_art.py "<DST>/data/anim"
"""
from PIL import Image
from gen_bunnykit_art import Build, ramp
from gen_warbook_art import emblem, onto

WOOD_CARROT = [(0, (0, 0, 0)), (30, (60, 24, 8)), (62, (164, 80, 26)), (84, (214, 116, 40)), (150, (240, 158, 76)), (255, (255, 214, 150))]
METAL_LEAF = [(0, (0, 0, 0)), (60, (40, 54, 16)), (130, (92, 118, 38)), (165, (122, 150, 54)), (255, (190, 214, 116))]
WOOD_FUR = [(0, (0, 0, 0)), (30, (70, 58, 60)), (62, (190, 176, 168)), (84, (238, 228, 214)), (150, (252, 246, 236)), (255, (255, 255, 250))]
METAL_GOLD = [(0, (0, 0, 0)), (60, (92, 54, 8)), (130, (204, 142, 30)), (165, (240, 184, 56)), (255, (255, 236, 150))]

metal = lambda rgb: (rgb[..., 0] > rgb[..., 2] + 38) & (rgb[..., 1] > rgb[..., 0] * .88)


def chest(name, wood_ramp, metal_ramp, mark=False):
    b = Build("treasure_chest")

    def paint(im, i):
        from gen_bunnykit_art import straight
        is_metal = metal(straight(im)[0])
        out = ramp(ramp(im, wood_ramp, lambda _: ~is_metal), metal_ramp, lambda _: is_metal)
        if mark and i in (0, 1, 2):  # cabeça de coelho na lateral
            w, h = im.size
            top, size = {0: (.56, .30), 1: (.60, .28), 2: (.22, .56)}[i]
            out = onto(out, emblem(), (w * .64, h * (top + .02)), (w * .64 + h * size * (1 if i < 2 else .95), h * (top - .01)), (w * .64, h * (top + size)))
        return out
    b.edit("chest01", paint)
    b.edit("keyhole", lambda im, i: paint(im, 9))
    b.save(name)


def everything():
    chest("wunny_carrotchest", WOOD_CARROT, METAL_LEAF)
    chest("wunny_royalchest", WOOD_FUR, METAL_GOLD, True)


if __name__ == "__main__":
    everything()
