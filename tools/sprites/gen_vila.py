"""Arte provisória da vila, nos nomes e tamanhos finais (assets/vila).

Cada arquivo pode ser trocado pela arte definitiva sem mexer no código. Por
isso o gerador só cria o que falta: use --tudo para refazer por cima.
"""
import sys
from PIL import Image, ImageDraw
from sprite_utils import ROOT, OUTLINE, save_png, preview
from gen_world import tile, leaves, outlined, MASKS

OUT = ROOT / "assets/vila"
WOOD = ("#916444", "#63452f", "#bb8754")
STONE = ("#8d8a99", "#625e72", "#b9b6c4")
DOOR = "#2a2036"


def new(w, h):
    im = Image.new("RGBA", (w, h))
    return im, ImageDraw.Draw(im)


def box(d, xy, colors):
    """Bloco com contorno, luz em cima e sombra embaixo."""
    x0, y0, x1, y1 = xy
    base, shade, light = colors
    d.rectangle(xy, fill=base, outline=OUTLINE)
    if x1 - x0 > 2 and y1 - y0 > 2:
        d.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=light)
        d.line((x0 + 1, y1 - 1, x1 - 1, y1 - 1), fill=shade)


def roof(d, x0, y0, x1, y1, colors):
    base, shade, light = colors
    slope = 7
    d.polygon([(x0 + slope, y0), (x1 - slope, y0), (x1, y1), (x0, y1)], fill=base, outline=OUTLINE)
    for i, y in enumerate(range(y0 + 4, y1, 5)):
        inset = slope * (y1 - y) // (y1 - y0) + 2
        d.line((x0 + inset, y, x1 - inset, y), fill=shade)
        for x in range(x0 + inset + (i % 2) * 3, x1 - inset, 6):
            d.point((x, y - 1), fill=light)


def door(d, x, bottom, width=10, height=15):
    d.rectangle((x, bottom - height, x + width - 1, bottom), fill=OUTLINE)
    d.rectangle((x + 1, bottom - height + 1, x + width - 2, bottom), fill=WOOD[1])
    d.point((x + width - 4, bottom - 6), fill="#e4b761")


def window(d, x, y, glow="#ffd98a"):
    d.rectangle((x, y, x + 8, y + 7), fill=OUTLINE)
    d.rectangle((x + 1, y + 1, x + 7, y + 6), fill=glow)
    d.line((x + 4, y + 1, x + 4, y + 6), fill=OUTLINE)


def sign(d, x, y, color):
    d.rectangle((x, y, x + 8, y + 8), fill=WOOD[1], outline=OUTLINE)
    d.rectangle((x + 3, y + 2, x + 5, y + 6), fill=color)


def shop(w, h, wall, tiles, door_x):
    im, d = new(w, h)
    box(d, (2, h // 2 - 4, w - 3, h - 1), wall)
    roof(d, 0, 6, w - 1, h // 2, tiles)
    door(d, door_x + 3, h - 1)
    return im, d


def row(frames):
    w, h = frames[0].size
    im = Image.new("RGBA", (w * len(frames), h))
    for i, frame in enumerate(frames):
        im.paste(frame, (i * w, 0))
    return im


def tower(kind):
    im, d = new(64, 112)
    wall = {"ludgreen": ("#8a9a7c", "#66755c", "#b3c0a4"), "piratobas": ("#78879a", "#505f76", "#acb8bb"),
            "nobre": ("#d8d0dc", "#a89db4", "#f6f0f8")}[kind]
    box(d, (8, 28, 55, 111), wall)
    for i, y in enumerate(range(36, 108, 8)):
        d.line((9, y, 54, y), fill=wall[1])
        for x in range(16 + (i % 2) * 6, 54, 12):
            d.line((x, y, x, y + 7), fill=wall[1])
    if kind == "ludgreen":
        for x in range(4, 56, 12):
            box(d, (x, 14, x + 7, 24), wall)
        box(d, (4, 22, 59, 32), wall)
        for x, y in [(10, 40), (12, 48), (10, 56), (14, 62), (50, 70), (48, 80), (51, 90), (12, 94), (10, 102)]:
            d.rectangle((x, y, x + 4, y + 5), fill="#4f7a3a")
            d.point((x + 1, y + 1), fill="#96c66b")
        d.rectangle((26, 40, 37, 62), fill="#4f7a3a", outline=OUTLINE)
        d.line((31, 44, 31, 57), fill="#f4e7c9")
        d.line((29, 48, 33, 48), fill="#f4e7c9")
    elif kind == "piratobas":
        box(d, (16, 10, 47, 28), WOOD)
        d.rectangle((22, 14, 41, 25), fill="#ffd98a", outline=OUTLINE)
        d.polygon([(12, 11), (31, 0), (51, 11)], fill="#338eae", outline=OUTLINE)
        box(d, (4, 26, 59, 32), WOOD)
        d.ellipse((24, 66, 39, 81), outline="#b88650", width=2)
        d.line((31, 64, 31, 83), fill="#b88650")
        d.line((22, 73, 41, 73), fill="#b88650")
        d.rectangle((22, 40, 41, 52), fill="#338eae", outline=OUTLINE)
        d.ellipse((26, 43, 34, 49), fill="#f4e7c9")
        d.polygon([(34, 46), (38, 43), (38, 49)], fill="#f4e7c9")
    else:
        d.polygon([(4, 30), (31, 0), (32, 0), (59, 30)], fill="#7a4aa0", outline=OUTLINE)
        d.line((31, 3, 14, 26), fill="#a272d6")
        box(d, (6, 28, 57, 33), ("#e4b761", "#a97a35", "#ffe39b"))
        d.ellipse((24, 40, 39, 58), fill="#6fb7ee", outline="#e4b761")
        d.line((31, 40, 31, 58), fill="#e4b761")
        d.line((24, 49, 39, 49), fill="#e4b761")
        for x in (9, 53):
            d.line((x, 34, x, 110), fill="#e4b761")
    d.rectangle((18, 88, 45, 111), fill=OUTLINE)
    d.ellipse((18, 80, 45, 100), fill=OUTLINE)
    d.rectangle((21, 90, 42, 111), fill=DOOR)
    d.ellipse((21, 83, 42, 99), fill=DOOR)
    d.rectangle((29, 103, 34, 111), fill="#6a4a2c")
    return im


def smithy():
    frames = []
    for f in range(4):
        im, d = shop(80, 64, STONE, ("#c06a3a", "#8a4530", "#e79a58"), 48)
        d.rectangle((12, 0, 22, 14), fill=STONE[0], outline=OUTLINE)
        d.ellipse((8, 40, 36, 66), fill=OUTLINE)
        d.rectangle((8, 52, 36, 63), fill=OUTLINE)
        for i, x in enumerate(range(12, 33, 4)):
            top = 52 - (f * 3 + i * 5) % 7
            d.rectangle((x, top, x + 3, 62), fill="#e2583e")
            d.rectangle((x + 1, top + 4, x + 2, 62), fill="#ffcb54")
        sign(d, 67, 40, "#cfd4e2")
        frames.append(im)
    return row(frames)


def lab():
    frames = []
    for f in range(4):
        im, d = shop(80, 64, WOOD, ("#4a9a52", "#2f6a40", "#86cf74"), 16)
        for x in (52, 60):
            d.polygon([(x, 12), (x + 3, 1), (x + 6, 12)], fill="#a272d6", outline=OUTLINE)
        d.point((55 + (f % 2) * 8, 6), fill="#ffffff")
        d.rectangle((36, 38, 64, 53), fill=OUTLINE)
        for i, color in enumerate(["#58ad4a", "#3f8fd6", "#ee7fae"]):
            d.rectangle((39 + i * 9, 45, 44 + i * 9, 51), fill=color)
            d.point((41 + i * 9, 43 - (f + i) % 4), fill=color)
        d.rectangle((5, 55, 11, 63), fill="#a96143", outline=OUTLINE)
        d.rectangle((4, 49, 12, 55), fill="#4a9a52")
        sign(d, 68, 40, "#b98cff")
        frames.append(im)
    return row(frames)


def zefinha():
    im, d = shop(64, 64, ("#ead9b8", "#c0a582", "#fff3d6"), ("#c2453f", "#8a2f38", "#ec7a62"), 16)
    d.rectangle((44, 0, 52, 12), fill=STONE[0], outline=OUTLINE)
    window(d, 40, 40)
    d.rectangle((38, 48, 51, 51), fill="#8a5bb8", outline=OUTLINE)
    d.line((3, 60, 14, 60), fill=WOOD[0])
    d.line((32, 60, 60, 60), fill=WOOD[0])
    for x in range(34, 61, 5):
        d.line((x, 56, x, 63), fill=WOOD[1])
    return im


def market():
    im, d = shop(80, 64, WOOD, ("#b57a45", "#7c4f30", "#dba768"), 32)
    d.rectangle((10, 0, 18, 12), fill=STONE[0], outline=OUTLINE)
    for i, x in enumerate(range(3, 77, 6)):
        d.rectangle((x, 32, x + 5, 40), fill="#e2405a" if i % 2 else "#f4e7c9")
    d.line((3, 41, 76, 41), fill=OUTLINE)
    for x0, colors in [(5, ("#e2583e", "#f0c341")), (50, ("#58ad4a", "#3f8fd6"))]:
        box(d, (x0, 54, x0 + 23, 63), WOOD)
        for i in range(5):
            d.ellipse((x0 + 2 + i * 4, 50, x0 + 5 + i * 4, 54), fill=colors[i % 2])
    return im


def depot():
    im, d = new(80, 48)
    d.rectangle((3, 18, 76, 47), fill="#3a2a30", outline=OUTLINE)
    for x in (3, 26, 50, 73):
        d.rectangle((x, 18, x + 3, 47), fill=WOOD[0], outline=OUTLINE)
    roof(d, 0, 2, 79, 20, WOOD)
    for x, y in [(8, 36), (17, 36), (12, 27), (55, 36), (64, 36)]:
        box(d, (x, y, x + 8, y + 10), ("#b57a45", "#7c4f30", "#dba768"))
    return im


def hut():
    im, d = shop(48, 48, WOOD, ("#a8743f", "#6f4a30", "#cf9d60"), 16)
    for i in range(4):
        d.line((35, 26 + i * 4, 45, 30 + i * 4), fill="#f0e3c0")
        d.line((45, 26 + i * 4, 35, 30 + i * 4), fill="#f0e3c0")
    sign(d, 4, 25, "#6fb7ee")
    return im


def chimney_smoke():
    frames = []
    for f in range(4):
        im, d = new(16, 24)
        for i in range(3):
            y = 21 - (i * 8 + f * 2) % 24
            r = 1 + (21 - y) // 7
            if y >= 1:
                d.ellipse((7 - r, y - r, 7 + r, y + r), fill="#d8d2de")
        frames.append(im)
    return row(frames)


def monument():
    im, d = new(48, 64)
    box(d, (2, 52, 45, 63), STONE)
    box(d, (9, 44, 38, 53), STONE)
    d.polygon([(16, 44), (18, 10), (24, 2), (30, 10), (32, 44)], fill=STONE[0], outline=OUTLINE)
    d.line((19, 12, 18, 42), fill=STONE[2])
    d.line((24, 14, 24, 34), fill="#8ffdf2")
    d.ellipse((20, 18, 28, 26), outline="#8ffdf2")
    d.line((20, 32, 28, 32), fill="#8ffdf2")
    for x in (4, 9, 36, 41):
        d.rectangle((x, 54, x + 2, 56), fill="#ffffff")
        d.point((x + 1, 57), fill="#58ad4a")
    return im


def lantern():
    frames = []
    for light in ("#ffcb54", "#ffe9a8"):
        im, d = new(16, 32)
        d.rectangle((7, 10, 8, 31), fill="#4b4660", outline=OUTLINE)
        d.rectangle((5, 29, 10, 31), fill=OUTLINE)
        d.rectangle((4, 2, 11, 11), fill=OUTLINE)
        d.rectangle((5, 4, 10, 10), fill=light)
        d.rectangle((10, 14, 13, 20), fill="#8a5bb8")
        frames.append(im)
    return row(frames)


def bench():
    im, d = new(32, 16)
    box(d, (1, 3, 30, 7), WOOD)
    box(d, (1, 9, 30, 12), WOOD)
    for x in (3, 27):
        d.rectangle((x, 12, x + 1, 15), fill=OUTLINE)
    return im


def gate():
    im, d = new(64, 48)
    for x in (2, 50):
        for i in range(2):
            box(d, (x + i * 6, 14, x + i * 6 + 5, 47), WOOD)
        d.rectangle((x + 3, 24, x + 8, 31), fill="#ffcb54", outline=OUTLINE)
    box(d, (0, 8, 63, 15), WOOD)
    box(d, (22, 0, 41, 15), WOOD)
    d.line((26, 3, 37, 12), fill="#f4e7c9")
    d.line((37, 3, 26, 12), fill="#f4e7c9")
    return im


def fence():
    im, d = new(64, 16)
    for y in (6, 11):
        d.rectangle((0, y, 15, y + 1), fill=WOOD[0])
        d.line((0, y + 2, 15, y + 2), fill=OUTLINE)
    box(d, (6, 2, 9, 15), WOOD)
    for x in (22, 25):
        d.line((x, 0, x, 15), fill=WOOD[0])
    box(d, (21, 3, 26, 13), WOOD)
    box(d, (37, 1, 42, 15), WOOD)
    for x in (48, 60):
        box(d, (x, 2, x + 3, 15), WOOD)
    return im


def crops():
    im, d = new(64, 16)
    for i, (leaf, fruit) in enumerate([("#58ad4a", "#f08a3c"), ("#86cf74", "#4a9a52"), ("#3f8a45", "#e2405a"), ("#6aa84a", "#f0c341")]):
        x = i * 16
        d.rectangle((x, 0, x + 15, 15), fill="#7a4b38")
        for y in (4, 12):
            d.line((x, y + 2, x + 15, y + 2), fill="#5a3630")
            for px in (x + 3, x + 11):
                d.rectangle((px - 1, y - 2, px + 2, y + 1), fill=leaf)
                d.rectangle((px, y, px + 1, y + 1), fill=fruit)
    return im


def details():
    im, d = new(112, 16)
    for x in (0, 16):
        bush = Image.new("RGBA", (16, 16))
        leaves(bush, [(4.5, 10.5, 3.5), (11, 10.5, 3.5), (7.5, 7, 4), (7.5, 11, 3.5)], ["#24503a", "#3a7340", "#58994a", "#93c765"])
        im.alpha_composite(outlined(bush), (x, 0))
    for x, y in [(20, 8), (24, 4), (27, 9), (23, 12)]:
        d.rectangle((x, y, x + 1, y + 1), fill="#fff0d0")
        d.point((x + 1, y + 1), fill="#f0b83c")
    d.ellipse((34, 5, 45, 15), fill=STONE[0], outline=OUTLINE)
    d.line((37, 8, 40, 7), fill=STONE[2])
    d.ellipse((49, 8, 57, 15), fill=STONE[0], outline=OUTLINE)
    d.ellipse((55, 4, 63, 14), fill=STONE[0], outline=OUTLINE)
    box(d, (67, 6, 76, 15), WOOD)
    d.ellipse((66, 4, 77, 9), fill="#dba768", outline=OUTLINE)
    box(d, (83, 2, 92, 15), WOOD)
    for y in (5, 12):
        d.line((83, y, 92, y), fill="#5d5a6b")
    box(d, (97, 3, 110, 15), ("#b57a45", "#7c4f30", "#dba768"))
    d.line((98, 14, 109, 4), fill="#7c4f30")
    return im


def dummy():
    frames = []
    for lean in (0, 3):
        im, d = new(16, 32)
        d.rectangle((7, 22, 8, 31), fill=WOOD[1], outline=OUTLINE)
        d.rectangle((1 + lean // 2, 14, 14, 16), fill=WOOD[0], outline=OUTLINE)
        d.rectangle((3 + lean // 2, 11, 12 + lean // 2, 24), fill="#d9b56a", outline=OUTLINE)
        d.ellipse((4 + lean, 2, 11 + lean, 11), fill="#ecd091", outline=OUTLINE)
        d.ellipse((5 + lean // 2, 14, 10 + lean // 2, 19), fill="#e2405a")
        d.point((7 + lean // 2, 16), fill="#ffffff")
        frames.append(im)
    return row(frames)


def rack():
    im, d = new(32, 32)
    for x in (6, 13, 20):
        d.line((x, 4, x, 29), fill=WOOD[2])
        d.polygon([(x - 2, 6), (x, 0), (x + 2, 6)], fill="#cfd4e2", outline=OUTLINE)
    box(d, (1, 16, 30, 19), WOOD)
    box(d, (1, 27, 30, 31), WOOD)
    d.ellipse((20, 17, 31, 28), fill="#3f8fd6", outline=OUTLINE)
    return im


def scarecrow():
    im, d = new(16, 32)
    d.rectangle((7, 12, 8, 31), fill=WOOD[1])
    d.rectangle((1, 14, 14, 16), fill=WOOD[0], outline=OUTLINE)
    d.rectangle((4, 13, 11, 23), fill="#c2453f", outline=OUTLINE)
    d.ellipse((4, 5, 11, 13), fill="#ecd091", outline=OUTLINE)
    d.rectangle((2, 5, 13, 6), fill="#d9a441", outline=OUTLINE)
    d.rectangle((5, 1, 10, 5), fill="#d9a441", outline=OUTLINE)
    return im


def anvil():
    im, d = new(16, 16)
    box(d, (4, 9, 11, 15), WOOD)
    d.polygon([(1, 3), (14, 3), (12, 7), (9, 10), (6, 10), (5, 7)], fill="#6c7088", outline=OUTLINE)
    d.line((3, 4, 12, 4), fill="#aebed5")
    return im


def sparks():
    im, d = new(64, 16)
    for f, points in enumerate([[(7, 9), (8, 7)], [(5, 6), (10, 5), (8, 3)], [(3, 4), (12, 3), (7, 1)], [(2, 6)]]):
        for x, y in points:
            d.rectangle((f * 16 + x, y, f * 16 + x + (1 if f < 2 else 0), y), fill="#ffcb54" if f < 2 else "#f08a3c")
    return im


def lake():
    im = Image.new("RGBA", (64, 16 * len(MASKS)))
    for j, mask in enumerate(MASKS):
        for f in range(4):
            im.paste(tile("agua", ("#2f86c9", "#6f5a48", "#8fd3f2"), mask, f), (f * 16, j * 16))
    return im


def pier():
    im, d = new(48, 32)
    for x in range(0, 48, 6):
        d.rectangle((x, 0, x + 5, 31), fill=WOOD[0])
        d.line((x + 5, 0, x + 5, 31), fill=WOOD[1])
        d.point((x + 2, 3), fill=WOOD[2])
        d.point((x + 2, 28), fill=WOOD[2])
    d.line((0, 0, 47, 0), fill=OUTLINE)
    d.line((0, 31, 47, 31), fill=OUTLINE)
    for y in (0, 27):
        box(d, (43, y, 47, y + 4), WOOD)
    return im


def plants():
    im, d = new(64, 32)
    for x in (0, 16):
        d.ellipse((x + 1, 20, x + 13, 29), fill="#4a9a52", outline="#2f6a40")
        d.polygon([(x + 7, 24), (x + 14, 21), (x + 14, 26)], fill=(0, 0, 0, 0))
    d.ellipse((20, 17, 26, 23), fill="#f6d6ea", outline="#c77aa6")
    for x, top in [(35, 8), (39, 3), (43, 10)]:
        d.line((x, top, x, 31), fill="#4a9a52")
        d.rectangle((x - 1, top, x, top + 6), fill="#7c4f30")
    d.ellipse((50, 20, 62, 30), fill=STONE[0], outline=OUTLINE)
    d.line((53, 23, 57, 22), fill=STONE[2])
    return im


def fish_shadow():
    im, d = new(64, 16)
    for f in range(4):
        x, tail = f * 16, (0, 1, 0, -1)[f]
        d.ellipse((x + 5, 5, x + 14, 10), fill="#1f5c94")
        d.polygon([(x + 6, 7), (x + 1, 4 + tail), (x + 1, 11 + tail)], fill="#1f5c94")
    return im


# Ponta da vara em cada quadro, a partir do cabo. Igual a TIPS em fishing_view.gd.
TIPS = [(-7, -12), (0, -15), (12, -11), (18, -4), (17, -7), (17, -6), (14, -10), (13, -12), (15, -10), (12, -12), (8, -14), (3, -15)]


def rod():
    im, d = new(384, 32)
    for f, (x, y) in enumerate(TIPS):
        hx, hy = f * 32 + 10, 16
        mid = (hx + x * 0.55, hy + y * 0.55 - (3 if f in (6, 7) else 1))
        d.line([(hx, hy), mid, (hx + x, hy + y)], fill="#bb8754", width=1)
        d.line([(hx - x * 0.15, hy - y * 0.15), (hx + x * 0.2, hy + y * 0.2)], fill="#63452f", width=2)
    return im


def rod_icon(pole="#bb8754", grip="#63452f"):
    im, d = new(16, 16)
    d.line((2, 14, 13, 2), fill=pole, width=2)
    d.line((2, 14, 6, 10), fill=grip, width=2)
    d.line((14, 2, 14, 10), fill="#f4e7c9")
    d.rectangle((13, 10, 15, 12), fill="#d1404f", outline=OUTLINE)
    return im


def bobber():
    im, d = new(96, 16)
    for f, y in enumerate((6, 7, 8, 7)):
        x = f * 16 + (5 if f < 2 else 4 + (f - 2) * 2)
        d.ellipse((x, y, x + 5, y + 5), fill="#f4e7c9", outline=OUTLINE)
        d.rectangle((x + 1, y + 1, x + 4, y + 2), fill="#d1404f")
        d.line((f * 16 + 3, 13, f * 16 + 12, 13), fill="#8fd3f2")
    d.ellipse((67, 9, 77, 13), outline="#d8f1fb")
    d.point([(72, 10), (71, 11), (73, 11)], fill="#d1404f")
    d.ellipse((82, 8, 94, 14), outline="#d8f1fb")
    for x, y in ((84, 5), (88, 3), (92, 5)):
        d.rectangle((x, y, x, y + 1), fill="#d8f1fb")
    return im


def catch():
    im, d = new(192, 32)
    for f in range(6):
        cx, cy, r = f * 32 + 15, 15, 9 + f
        for x, y in ((0, -1), (1, 0), (0, 1), (-1, 0)):
            d.line((cx + x * 9, cy + y * 9, cx + x * r, cy + y * r), fill="#ffcb54")
        if f < 5:
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                d.point((cx + x * (r - 2), cy + y * (r - 2)), fill="#8fd3f2")
    return im


def fish(body, shade, tall, glow=None, teeth=False):
    im, d = new(16, 16)
    d.polygon([(4, 8), (0, 4), (0, 12)], fill=shade, outline=OUTLINE)
    d.ellipse((3, 8 - tall, 14, 8 + tall), fill=body, outline=OUTLINE)
    d.line((6, 8 + tall - 1, 11, 8 + tall - 1), fill=shade)
    d.point((12, 7), fill=OUTLINE)
    if teeth:
        d.point([(13, 9), (11, 10)], fill="#f4e7c9")
    if glow:
        d.line((11, 8 - tall, 13, 2), fill=glow)
        d.rectangle((13, 1, 14, 2), fill="#fff6c0")
    return im


def fish_plate(color, soup=False):
    im, d = new(16, 16)
    d.ellipse((0, 7, 15, 14), fill="#b9b6c4", outline=OUTLINE)
    if soup:
        d.rectangle((2, 7, 13, 11), fill="#916444")
        d.ellipse((1, 4, 14, 10), fill=color, outline=OUTLINE)
        d.line((5, 1, 5, 2), fill="#f4e7c9")
        d.line((9, 0, 9, 2), fill="#f4e7c9")
    else:
        d.ellipse((4, 6, 13, 11), fill=color, outline=OUTLINE)
        d.polygon([(4, 8), (1, 6), (1, 11)], fill=color, outline=OUTLINE)
        d.line((7, 7, 7, 9), fill=OUTLINE)
        d.line((10, 7, 10, 9), fill=OUTLINE)
    return im


def bait(special=False):
    im, d = new(16, 16)
    if special:
        d.ellipse((3, 3, 12, 12), fill="#8a5bb8", outline=OUTLINE)
        d.ellipse((5, 5, 8, 8), fill="#f4b3ff")
        for x, y in ((13, 2), (2, 13), (13, 13)):
            d.rectangle((x, y, x + 1, y + 1), fill="#ffcb54")
    else:
        d.line([(3, 12), (5, 8), (8, 11), (11, 6), (13, 3)], fill=OUTLINE, width=4)
        d.line([(3, 12), (5, 8), (8, 11), (11, 6), (13, 3)], fill="#e08a8a", width=2)
    return im


def elixir(liquid, shine):
    im, d = new(16, 16)
    d.rectangle((6, 1, 9, 3), fill="#bb8754", outline=OUTLINE)
    d.rectangle((6, 4, 9, 6), fill="#d8f1fb", outline=OUTLINE)
    d.ellipse((2, 5, 13, 15), fill="#d8f1fb", outline=OUTLINE)
    d.pieslice((3, 6, 12, 14), 0, 180, fill=liquid)
    d.rectangle((3, 9, 12, 10), fill=liquid)
    d.rectangle((5, 11, 6, 12), fill=shine)
    return im


def fruit(kind):
    im, d = new(16, 16)
    if kind == "cuscuz":
        d.ellipse((1, 9, 14, 15), fill="#b8b4c8", outline=OUTLINE)
        d.pieslice((3, 2, 12, 18), 180, 360, fill="#f0c341", outline=OUTLINE)
        d.point([(6, 5), (9, 6), (5, 8), (8, 9), (10, 8)], fill="#fff0a8")
    elif kind == "manga":
        d.ellipse((2, 4, 13, 14), fill="#f0a030", outline=OUTLINE)
        d.ellipse((8, 5, 12, 10), fill="#d9503c")
        d.line((8, 4, 10, 1), fill="#58ad4a", width=2)
    elif kind == "banana":
        d.arc((-3, -5, 13, 13), 5, 95, fill=OUTLINE, width=6)
        d.arc((-2, -4, 12, 12), 8, 92, fill="#ffd84a", width=4)
    else:
        d.ellipse((2, 3, 13, 14), fill="#6fae4a", outline=OUTLINE)
        for x, y in ((5, 6), (9, 6), (4, 9), (7, 9), (11, 9), (6, 12), (9, 12)):
            d.rectangle((x, y, x + 1, y), fill="#b8dc7a")
        d.line((8, 3, 8, 1), fill="#63452f")
    return im


PIECES = {
    "torre_ludgreen": lambda: tower("ludgreen"), "torre_piratobas": lambda: tower("piratobas"),
    "torre_nobre": lambda: tower("nobre"), "ferraria": smithy, "laboratorio": lab, "casa_zefinha": zefinha,
    "mercado": market, "armazem": depot, "cabana_pesca": hut, "fumaca_chamine": chimney_smoke,
    "monumento": monument, "lanterna": lantern, "banco": bench, "portao_arredores": gate, "cerca": fence,
    "horta": crops, "detalhes": details, "boneco_treino": dummy, "suporte_armas": rack, "espantalho": scarecrow,
    "bigorna": anvil, "faiscas": sparks, "pesca/lago": lake, "pesca/pier": pier, "pesca/plantas_lago": plants,
    "pesca/sombra_peixe": fish_shadow, "pesca/vara": rod, "pesca/vara_icone": rod_icon, "pesca/boia": bobber,
    "pesca/captura": catch, "pesca/piabinha": lambda: fish("#c9d3de", "#8795a8", 2),
    "pesca/tilapia": lambda: fish("#c79a98", "#8a6a72", 4), "pesca/cara_dourado": lambda: fish("#f0b93a", "#b87a24", 5),
    "pesca/traira_sombria": lambda: fish("#6a4a94", "#3d2a5c", 3, teeth=True),
    "pesca/peixe_luminoso": lambda: fish("#8fe3f2", "#4a9ac0", 4, glow="#4a9ac0"),
    "pesca/vara_reforcada": lambda: rod_icon("#c9d3de", "#3f5a8a"), "pesca/vara_encantada": lambda: rod_icon("#c78af0", "#ffcb54"),
    "pesca/isca_comum": bait, "pesca/isca_especial": lambda: bait(True),
    "../foods/cuscuz": lambda: fruit("cuscuz"), "../foods/manga": lambda: fruit("manga"),
    "../foods/banana": lambda: fruit("banana"), "../foods/pinha": lambda: fruit("pinha"),
    "../foods/elixir_cura": lambda: elixir("#e2583e", "#ffb09a"), "../foods/elixir_escudo": lambda: elixir("#a9744a", "#e8c79a"),
    "../foods/elixir_velocidade": lambda: elixir("#6fc7bd", "#d8fff8"), "../foods/elixir_forca": lambda: elixir("#e08a2a", "#ffe0a0"),
    "../foods/elixir_elemental": lambda: elixir("#8a5bb8", "#f4b3ff"),
    "../foods/piabinha_frita": lambda: fish_plate("#d9a441"), "../foods/caldo_de_tilapia": lambda: fish_plate("#e8c07a", True),
    "../foods/cara_assado": lambda: fish_plate("#e07a30"), "../foods/traira_na_brasa": lambda: fish_plate("#7a4a5a"),
    "../foods/sopa_luminosa": lambda: fish_plate("#8fe3f2", True),
}


def main():
    images = []
    for name, draw in PIECES.items():
        path = OUT / (name + ".png")
        if "--tudo" in sys.argv or not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            save_png(draw(), path)
        if name != "pesca/lago":
            images.append((name, Image.open(path).convert("RGBA")))
    preview(images, ROOT / "docs/img/vila_provisoria_x4.png", 4)


if __name__ == "__main__":
    main()
