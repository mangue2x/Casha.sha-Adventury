"""Bonecos do campo de treino, feitos a partir do boneco da vila.

Uso, na raiz do projeto: python tools/sprites/bonecos_treino.py
Grava assets/creatures/boneco_{comum,blindado,movel}.png, com 7 quadros de 16 x 32.
"""
from PIL import Image

INK, STRAW, LIGHT = (27, 20, 36, 255), (217, 181, 106, 255), (236, 208, 145, 255)
STEEL, SHINE, SHADE = (139, 151, 176, 255), (196, 207, 224, 255), (98, 107, 134, 255)
WOOD, GOLD = (145, 100, 68, 255), (255, 203, 84, 255)

sheet = Image.open("assets/vila/boneco_treino.png").convert("RGBA")
still, bent = sheet.crop((0, 0, 16, 32)), sheet.crop((16, 0, 32, 32))


def armored(frame):
    out = frame.copy()
    for y in range(32):
        for x in range(16):
            color = frame.getpixel((x, y))
            if y < 7 and color == LIGHT:  # elmo
                out.putpixel((x, y), SHINE if x < 7 else STEEL)
            elif y > 10 and color == STRAW:  # peitoral
                out.putpixel((x, y), SHINE if y == 12 else SHADE if y > 20 else STEEL)
    for y in (13, 22):  # rebites
        for x in (4, 11):
            if out.getpixel((x, y))[3] and out.getpixel((x, y)) != INK:
                out.putpixel((x, y), GOLD)
    return out


def wheeled(frame, turn):
    out = frame.copy()
    for y in range(27, 32):
        for x in range(16):
            out.putpixel((x, y), (0, 0, 0, 0))
    for x in range(1, 15):
        out.putpixel((x, 26), INK)
        out.putpixel((x, 27), WOOD if 1 < x < 14 else INK)
        out.putpixel((x, 28), INK)
    for left in (2, 10):
        for y in range(4):
            for x in range(4):
                if (x, y) not in ((0, 0), (3, 0), (0, 3), (3, 3)):
                    out.putpixel((left + x, 28 + y), INK)
        for x, y in ((1, 1), (2, 1), (1, 2), (2, 2)):
            out.putpixel((left + x, 28 + y), WOOD)
        x, y = [(1, 1), (2, 1), (2, 2), (1, 2)][turn % 4]
        out.putpixel((left + x, 28 + y), GOLD)
    return out


def save(name, frames):
    out = Image.new("RGBA", (16 * 7, 32))
    for i, frame in enumerate(frames):
        out.paste(frame, (16 * i, 0))
    out.save("assets/creatures/%s.png" % name)


save("boneco_comum", [still, bent] * 3 + [still])
save("boneco_blindado", [armored(f) for f in ([still, bent] * 3 + [still])])
save("boneco_movel", [wheeled(still, i) for i in range(7)])
