"""Desenha a fonte da sala de cura das Ruínas Antigas: 4 quadros de 48x48.
Uso, na raiz do projeto: python3 tools/ruinas/fonte.py"""
from PIL import Image, ImageDraw

INK, DARK, MID, LIGHT, RIM = "#1b1424", "#4a4560", "#6f6b8c", "#a3a5c2", "#d5d8ea"
DEEP, WATER, SHINE, FOAM = "#1f6f9c", "#38a8d8", "#8fe3f7", "#e9fcff"
SIZE, FRAMES = 48, 4

sheet = Image.new("RGBA", (SIZE * FRAMES, SIZE))
for f in range(FRAMES):
    im = Image.new("RGBA", (SIZE, SIZE))
    d = ImageDraw.Draw(im)
    # bacia: parede de pedra com blocos
    d.ellipse((2, 24, 45, 46), fill=INK)
    d.ellipse((3, 25, 44, 45), fill=DARK)
    d.rectangle((3, 31, 44, 35), fill=DARK)
    d.ellipse((3, 21, 44, 41), fill=MID)
    for x in (9, 17, 25, 33, 40):
        d.line((x, 38, x, 43), fill=INK if x in (17, 33) else DARK)
    # borda e água
    d.ellipse((2, 18, 45, 38), fill=INK)
    d.ellipse((3, 19, 44, 37), fill=LIGHT)
    d.arc((3, 19, 44, 37), 180, 330, fill=RIM)
    d.ellipse((7, 21, 40, 35), fill=INK)
    d.ellipse((8, 22, 39, 34), fill=DEEP)
    d.ellipse((9, 24, 38, 34), fill=WATER)
    grow = f * 2
    d.arc((16 - grow, 26 - f // 2, 31 + grow, 32 + f // 2), 0, 360, fill=SHINE)
    # coluna e taça de cima
    d.rectangle((20, 14, 27, 29), fill=INK)
    d.rectangle((21, 14, 26, 28), fill=MID)
    d.line((22, 15, 22, 28), fill=LIGHT)
    d.ellipse((12, 8, 35, 18), fill=INK)
    d.ellipse((13, 9, 34, 17), fill=LIGHT)
    d.ellipse((15, 9, 32, 14), fill=INK)
    d.ellipse((16, 10, 31, 14), fill=WATER)
    # jato e quedas
    top = (3, 2, 3, 4)[f]
    d.rectangle((23, top, 24, 12), fill=SHINE)
    d.point([(23, top), (24, top + 1), (22, top + 2), (25, top + 2)], fill=FOAM)
    for x in (14, 33):
        d.line((x, 14, x, 27), fill=SHINE)
        for y in range(14, 28):
            if (y - f * 2) % 8 < 3:
                d.point((x, y), fill=FOAM)
        d.point([(x - 1 - f % 2, 27), (x + 1 + f % 2, 27)], fill=FOAM)
    sheet.paste(im, (f * SIZE, 0))
sheet.save("assets/masmorras/comum/fonte.png")
