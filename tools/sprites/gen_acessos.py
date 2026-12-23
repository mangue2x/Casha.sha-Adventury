"""Acessos temáticos da vila, no lugar das fachadas de torre, e a gruta de Igarasselva.

Uso: python tools/sprites/gen_acessos.py   (depois de recortar_mapa.py)
Os arcos são o arco de pedra do mapa, encurtado para 64 px, com o tema de cada expedição.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ISLAND = ROOT / "assets/tilesets/igarasselva"
INK = "#231a30"


def arch(tint, inside, glow):
    src = Image.open(ISLAND / "arco_pedra.png").convert("RGBA")
    im = Image.new("RGBA", (64, 72))
    body = Image.new("RGBA", (64, 69))
    body.paste(src.crop((0, 0, 32, 69)), (0, 0))
    body.paste(src.crop((49, 0, 81, 69)), (32, 0))
    px = body.load()
    for y in range(69):
        for x in range(64):
            r, g, b, a = px[x, y]
            if a:
                grey = (r + g + b) / 3
                px[x, y] = tuple(int((c * 0.45 + grey * 0.55) * t / 255) for c, t in zip((r, g, b), tint)) + (255,)
    d = ImageDraw.Draw(im)
    d.polygon([(20, 70), (20, 30), (25, 19), (32, 16), (39, 19), (44, 30), (44, 70)], fill=inside, outline=INK)
    for i, y in enumerate(range(64, 40, -6)):  # degraus de luz lá dentro
        d.line((23 + i, y, 41 - i, y), fill=glow)
    im.alpha_composite(body, (0, 3))
    return im, ImageDraw.Draw(im)


def slime():
    im, d = arch((190, 235, 170), "#123021", "#2f7a3a")
    for x, h in ((21, 16), (27, 9), (33, 20), (38, 8), (42, 14)):
        d.rectangle((x, 20, x + 3, 20 + h), fill="#7bd64a", outline="#2f7a3a"); d.point((x + 1, 20 + h - 2), fill="#d9ff9a")
    d.ellipse((14, 62, 34, 71), fill="#7bd64a", outline="#2f7a3a"); d.line((18, 65, 24, 64), fill="#d9ff9a")
    for x in (4, 56):
        for y in range(16, 56, 5):
            d.ellipse((x + y % 3, y, x + 4 + y % 3, y + 3), fill="#4f9a4a", outline="#2f6b3f")
    d.arc((44, 56, 58, 70), 20, 160, fill="#ffd84a", width=4)  # a banana de sempre
    return im


def threads():
    im, d = arch((225, 200, 240), "#26123f", "#6b3fa8")
    for i, x in enumerate((22, 26, 31, 36, 41)):
        d.line((x, 20, 32 + (i - 2) * 6, 68), fill=("#e07bff", "#ff9ad6", "#b98cff")[i % 3])
    d.line((8, 12, 56, 22), fill="#ff9ad6"); d.line((6, 26, 58, 14), fill="#e07bff")
    for x, y in ((2, 58), (52, 56), (9, 62)):
        d.polygon([(x, y + 12), (x + 4, y), (x + 8, y + 12)], fill="#b06aff", outline=INK); d.line((x + 4, y + 3, x + 4, y + 9), fill="#f0d9ff")
    d.ellipse((27, 3, 37, 13), fill="#ffcb54", outline=INK); d.line((29, 6, 35, 10), fill="#a8512f"); d.line((29, 9, 34, 5), fill="#a8512f")
    return im


def smoke():
    im, d = arch((170, 165, 180), "#2b1b1c", "#a8512f")
    for x, y, r in ((24, 56, 7), (36, 60, 8), (30, 44, 6), (40, 40, 5), (26, 32, 4)):
        d.ellipse((x - r, y - r, x + r, y + r), fill="#8d8799"); d.ellipse((x - r + 2, y - r + 1, x + r - 3, y + r - 4), fill="#b9b3c4")
    d.line((55, 18, 55, 26), fill=INK)
    d.rectangle((50, 26, 60, 40), fill="#4a4152", outline=INK); d.rectangle((52, 29, 58, 37), fill="#ff9a4a"); d.rectangle((54, 31, 56, 36), fill="#ffe9a8")
    for x, y in ((4, 66), (10, 68), (48, 68)):
        d.rectangle((x, y, x + 5, y + 3), fill="#3a2a30", outline=INK); d.point((x + 2, y + 1), fill="#ff8a3c")
    return im


def cave():
    """Fundo da gruta: 304x140, com a queda vista por trás e um fio de água."""
    rnd = random.Random(9)
    im = Image.new("RGB", (304, 140), "#2a2740")
    d = ImageDraw.Draw(im)
    for _ in range(170):  # parede de pedra
        x, y, r = rnd.randrange(-8, 304), rnd.randrange(-8, 60), rnd.randrange(8, 17)
        base = rnd.choice(["#4a4660", "#565270", "#3d3a54"])
        d.rounded_rectangle((x, y, x + r * 1.5, y + r), 4, fill=base, outline=INK); d.line((x + 4, y + 2, x + r, y + 2), fill="#7d789a")
    d.rectangle((0, 64, 303, 139), fill="#4b4a5e")
    for _ in range(150):
        x, y = rnd.randrange(0, 300), rnd.randrange(66, 138)
        w = rnd.randrange(6, 20)
        d.rounded_rectangle((x, y, x + w, y + 5), 2, fill=rnd.choice(["#55546a", "#5e5c74", "#444357"])); d.line((x + 1, y, x + w - 2, y), fill="#6b6985")
    d.line((0, 64, 303, 64), fill=INK); d.line((0, 65, 303, 65), fill="#33304a")
    d.rounded_rectangle((116, -6, 188, 62), 20, fill="#1f6f8f", outline=INK)  # a queda, por trás
    for x in range(120, 186, 3):
        y = rnd.randrange(0, 20)
        d.line((x, y, x, min(60, y + rnd.randrange(20, 46))), fill=rnd.choice(["#bff3ff", "#6fd8f7", "#e9fdff", "#3fa8d0"]))
    d.ellipse((112, 54, 192, 72), fill="#bff3ff"); d.ellipse((120, 57, 184, 74), fill="#3aa3b8")
    for x in range(8, 300, 11):
        if not 104 < x < 196:
            h = rnd.randrange(4, 14)
            d.polygon([(x, 0), (x + 7, 0), (x + 3, h)], fill="#2a2740")
    for x, y in ((30, 40), (70, 26), (228, 30), (270, 44), (90, 50)):  # musgo aceso
        d.line((x, y, x + 9, y), fill="#6ff7d6"); d.line((x + 2, y + 1, x + 6, y + 1), fill="#2f9a86")
    d.rectangle((0, 0, 9, 139), fill="#1d1a2c"); d.rectangle((294, 0, 303, 139), fill="#1d1a2c")
    d.rectangle((0, 132, 136, 139), fill="#1d1a2c"); d.rectangle((168, 132, 303, 139), fill="#1d1a2c")
    return im


if __name__ == "__main__":
    for name, draw in (("gosma", slime), ("fios", threads), ("fumaca", smoke)):
        draw().save(ROOT / f"assets/vila/acesso_{name}.png")
    cave().save(ROOT / "assets/interiores/fundo_gruta.png")
