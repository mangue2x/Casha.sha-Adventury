"""Desenha as fachadas, os quiosques e o interior do Bora Bora.
Uso: python tools/sprites/gen_bora.py
Saídas: assets/vila/bora/*.png e assets/bora_bora/{interior,balcao,saida,vaso}.png
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
INK = "#1b1424"
WOOD, WOOD_D, WOOD_L = "#8f6243", "#5f3f2c", "#b98455"
RED, CREAM, GOLD = "#e2405a", "#f4e7c9", "#ffcb54"
# telhado: [base, sombra, brilho]; parede: [base, sombra]
STYLES = {
    "palha": (["#d8a84a", "#a87830", "#f0cc74"], ["#a5714a", "#7a4f34"]),
    "folhas": (["#4c9a50", "#2f6b3c", "#7cc46a"], ["#7a5238", "#5a3a28"]),
    "cobre": (["#8a5a48", "#5e3a34", "#c98a5a"], ["#6a4a3c", "#4a3230"]),
}
CRAB = ["1.......1", "11..1..11", ".1.111.1.", "..11111..", ".1111111.", "1.11111.1", ".1.1.1.1."]
B = ["110", "101", "110", "101", "110"]
BOTTLES = ["#e2405a", "#ffcb54", "#5cb3ff", "#63b35a", "#f4e7c9", "#c98a5a"]


def stamp(d, x, y, rows, color):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c == "1":
                d.point((x + i, y + j), fill=color)


def sign(d, x, y):
    """Placa com o aratu vermelho entre as duas letras B, 25x11."""
    d.rectangle((x, y, x + 24, y + 10), fill=CREAM, outline=INK)
    stamp(d, x + 3, y + 3, B, WOOD_D)
    stamp(d, x + 8, y + 2, CRAB, "#d8322c")
    stamp(d, x + 19, y + 3, B, WOOD_D)


def roof(d, w, h, style):
    base, dark, light = STYLES[style][0]
    for y in range(h):
        inset = max(0, round((h - 1 - y) * 5 / h))
        d.line((1 + inset, y, w - 2 - inset, y), fill=base)
        d.point([(inset, y), (w - 1 - inset, y)], fill=INK)
    d.line((5, 0, w - 6, 0), fill=INK)
    for y in range(4, h - 1, 5):
        inset = round((h - 1 - y) * 5 / h)
        d.line((1 + inset, y, w - 2 - inset, y), fill=dark)
        for x in range(4 + inset + (y % 2) * 3, w - 4 - inset, 7):
            if style == "folhas":
                d.line((x, y - 2, x + 2, y), fill=light)
            else:
                d.line((x, y - 3, x, y - 1), fill=light if style == "palha" else dark)
    if style in ("palha", "folhas"):  # franja irregular
        for x in range(1, w - 1):
            d.line((x, h - 1, x, h + (x * 7 % 4 > 1)), fill=dark)
    else:
        d.line((0, h - 1, w - 1, h - 1), fill=INK)


def lamp(d, x, y, style):
    d.line((x + 1, y - 2, x + 1, y), fill=INK)
    d.rectangle((x, y, x + 2, y + 4), fill="#c9733a" if style == "cobre" else GOLD, outline=None)
    d.point((x + 1, y + 2), fill="#fff3b0")


def door(d, x, bottom):
    d.rectangle((x, bottom - 16, x + 11, bottom), fill="#2a1c26", outline=INK)
    d.rectangle((x + 1, bottom - 10, x + 5, bottom - 3), fill=WOOD)   # porta vaivém
    d.rectangle((x + 6, bottom - 10, x + 10, bottom - 3), fill=WOOD_L)
    d.line((x + 1, bottom, x + 10, bottom), fill="#6a5a72")


def shelf(d, x, y, w):
    d.rectangle((x, y, x + w, y + 11), fill="#2a1c26", outline=INK)
    for i, bx in enumerate(range(x + 3, x + w - 2, 5)):
        c = BOTTLES[(i + x) % len(BOTTLES)]
        d.rectangle((bx, y + 5, bx + 2, y + 9), fill=c)
        d.point((bx + 1, y + 4), fill=c)
        d.point((bx + 1, y + 3), fill=CREAM)


def front(style):
    im = Image.new("RGBA", (80, 64)); d = ImageDraw.Draw(im)
    wall, shade = STYLES[style][1]
    d.rectangle((2, 24, 77, 63), fill=wall, outline=INK)
    for x in range(10, 76, 8):
        d.line((x, 26, x, 61), fill=shade)
    shelf(d, 7, 36, 23)
    shelf(d, 49, 36, 23)
    d.rectangle((5, 49, 31, 52), fill=WOOD_L, outline=INK)  # balcões da varanda
    d.rectangle((48, 49, 74, 52), fill=WOOD_L, outline=INK)
    for x in (9, 19, 27, 52, 62, 70):  # bancos altos
        d.rectangle((x, 55, x + 4, 56), fill=RED)
        d.line((x + 2, 57, x + 2, 61), fill=INK)
    door(d, 34, 62)
    roof(d, 80, 26, style)
    sign(d, 27, 21)
    lamp(d, 21, 29, style); lamp(d, 56, 29, style)
    return im


def kiosk(style):
    im = Image.new("RGBA", (48, 48)); d = ImageDraw.Draw(im)
    wall, shade = STYLES[style][1]
    d.rectangle((3, 18, 44, 47), fill=wall, outline=INK)
    for x in range(9, 44, 7):
        d.line((x, 20, x, 45), fill=shade)
    shelf(d, 5, 29, 11); shelf(d, 31, 29, 11)
    d.rectangle((4, 41, 16, 44), fill=WOOD_L, outline=INK)
    d.rectangle((31, 41, 43, 44), fill=WOOD_L, outline=INK)
    door(d, 18, 46)
    roof(d, 48, 18, style)
    sign(d, 11, 14)
    return im


def interior():
    im = Image.new("RGB", (304, 140), "#a56a46"); d = ImageDraw.Draw(im)
    for j, y in enumerate(range(47, 140, 10)):  # assoalho
        d.line((0, y, 303, y), fill="#87553a")
        for x in range((j * 23) % 44, 304, 44):
            d.line((x, y, x, y + 9), fill="#87553a")
    d.rectangle((0, 0, 227, 46), fill="#6a4632")  # parede de tábuas
    for x in range(0, 228, 12):
        d.line((x, 4, x, 44), fill="#573828")
    d.rectangle((0, 0, 227, 3), fill="#3f281f")
    d.line((0, 46, 227, 46), fill=INK)
    for x0 in (36, 148):  # prateleiras do engenho e da coleção
        for y in (10, 25):
            d.rectangle((x0, y, x0 + 62, y + 13), fill="#2a1c26", outline=INK)
            for i, bx in enumerate(range(x0 + 4, x0 + 60, 7)):
                c = BOTTLES[(i * 5 + y + x0) % len(BOTTLES)]
                d.rectangle((bx, y + 6, bx + 3, y + 11), fill=c)
                d.rectangle((bx + 1, y + 3, bx + 2, y + 5), fill=c)
                d.point((bx + 1, y + 2), fill=CREAM)
    s = Image.new("RGBA", (25, 11)); sign(ImageDraw.Draw(s), 0, 0)
    s = s.resize((50, 22), Image.NEAREST); im.paste(s, (98 , 10), s)
    d.rectangle((228, 0, 303, 40), fill="#8fd3e8")  # varanda aberta
    d.rectangle((228, 26, 303, 40), fill="#4fae9a")
    d.line((228, 26, 303, 26), fill="#bfeee0")
    for x, y in ((236, 6), (268, 11), (288, 5)):
        d.rectangle((x, y, x + 10, y + 1), fill="#ffffff")
    d.rectangle((228, 0, 303, 4), fill="#d8a84a")
    for x in range(229, 304, 4):
        d.line((x, 5, x, 6 + x * 7 % 3), fill="#a87830")
    d.rectangle((226, 0, 230, 48), fill=WOOD_D, outline=INK)
    d.rectangle((299, 0, 303, 48), fill=WOOD_D, outline=INK)
    d.rectangle((230, 36, 300, 38), fill=WOOD_L, outline=INK)
    for x in range(238, 298, 10):
        d.rectangle((x, 38, x + 1, 46), fill=WOOD_D)
    d.line((228, 47, 303, 47), fill=INK)
    for x in (244, 278):  # lampiões da varanda
        d.line((x, 5, x, 11), fill=INK); d.rectangle((x - 2, 12, x + 2, 17), fill=GOLD, outline=INK)
    return im


def counter():
    """Balcão em L: a frente do bar e a perna da esquerda, que fecha o canto."""
    im = Image.new("RGBA", (204, 62)); d = ImageDraw.Draw(im)
    def top(box):
        d.rectangle(box, fill=WOOD_L, outline=INK)
        d.line((box[0] + 1, box[1] + 1, box[2] - 1, box[1] + 1), fill="#d6a874")
    d.rectangle((0, 6, 203, 26), fill=WOOD, outline=INK)
    for x in range(12, 202, 12):
        d.line((x, 12, x, 25), fill=WOOD_D)
    d.rectangle((0, 6, 23, 61), fill=WOOD, outline=INK)
    for y in range(34, 60, 9):
        d.line((2, y, 21, y), fill=WOOD_D)
    top((0, 0, 203, 8)); top((0, 0, 23, 46))
    d.rectangle((1, 1, 30, 7), fill=WOOD_L)
    d.line((1, 1, 202, 1), fill="#d6a874")
    for x in (44, 74, 120, 150, 182):  # bancos altos
        d.rectangle((x, 24, x + 11, 27), fill=RED, outline=INK)
        d.line((x + 3, 28, x + 2, 35), fill=INK); d.line((x + 8, 28, x + 9, 35), fill=INK)
    return im


def way_out():
    im = Image.new("RGBA", (40, 14)); d = ImageDraw.Draw(im)
    d.rectangle((0, 2, 39, 13), fill="#c0504a", outline=INK)
    d.rectangle((3, 4, 36, 11), outline=GOLD)
    for i in range(4):
        d.line((20 - i, 9 - i + 1, 20 + i, 9 - i + 1), fill=CREAM)
    return im


def plant():
    im = Image.new("RGBA", (18, 24)); d = ImageDraw.Draw(im)
    d.polygon([(4, 15), (13, 15), (12, 23), (5, 23)], fill="#b5563c", outline=INK)
    for a, b in (((8, 15), (1, 6)), ((9, 15), (16, 5)), ((8, 14), (5, 1)), ((9, 14), (12, 1)), ((9, 14), (9, 0))):
        d.line((*a, *b), fill="#2f6b3c", width=3); d.line((*a, *b), fill="#4c9a50")
    return im


if __name__ == "__main__":
    out = ROOT / "assets/vila/bora"; out.mkdir(parents=True, exist_ok=True)
    for name in STYLES:
        front(name).save(out / f"{name}.png")
        kiosk(name).save(out / f"{name}_quiosque.png")
    base = ROOT / "assets/bora_bora"
    interior().save(base / "interior.png")
    counter().save(base / "balcao.png")
    way_out().save(base / "saida.png")
    plant().save(base / "vaso.png")
