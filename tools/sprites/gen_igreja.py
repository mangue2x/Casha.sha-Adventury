"""Fundos, portas e placas da Igreja dos Mariapolus, e os sons do sino e da lagoa.

Uso: python tools/sprites/gen_igreja.py
Os móveis vêm das artes de referência, por recortar_interiores.py.
"""
import math
import random
import struct
import wave

from PIL import Image, ImageDraw

from gen_interiores import H, INK, OUT, W, WALL, box, new, shade

BLUE, DEEP, GOLD, CYAN = "#3a64c8", "#263f8a", "#f2c84a", "#6fe6f7"


def flower(d, x, y, r, petal, heart):
    """A flor de cinco pétalas do vitral, da pedra da lagoa e do altar."""
    for i in range(5):
        a = -math.pi / 2 + i * math.tau / 5
        px, py = x + math.cos(a) * r, y + math.sin(a) * r
        k = r * 0.62
        d.ellipse((px - k, py - k, px + k, py + k), fill=petal)
    d.ellipse((x - r * 0.35, y - r * 0.35, x + r * 0.35, y + r * 0.35), fill=heart)


def church(name, floor, floor2):
    rng = random.Random(name)
    im, d = new(W, H)
    d.rectangle((0, 0, W, WALL), fill="#f1e6d6")
    for y in range(8, WALL - 14, 9):  # blocos de pedra clara
        d.line((0, y, W, y), fill="#e2d3c2")
        for x in range(rng.randrange(14), W, 26):
            d.line((x, y, x, y + 8), fill="#e2d3c2")
    d.rectangle((0, 0, W, 3), fill=DEEP)
    d.line((0, 4, W, 4), fill=GOLD)
    d.line((0, 5, W, 5), fill=INK)
    d.rectangle((0, 6, W, 7), fill="#d3c2b2")
    d.rectangle((0, WALL - 13, W, WALL - 2), fill="#e9eef8")  # barrado de azulejo
    d.line((0, WALL - 14, W, WALL - 14), fill=DEEP)
    for x in range(0, W, 11):
        d.line((x, WALL - 13, x, WALL - 2), fill="#b9c8ea")
        d.line((x + 2, WALL - 8, x + 5, WALL - 11), fill=BLUE)
        d.line((x + 5, WALL - 11, x + 8, WALL - 8), fill=BLUE)
        d.line((x + 2, WALL - 7, x + 5, WALL - 4), fill=BLUE)
        d.line((x + 5, WALL - 4, x + 8, WALL - 7), fill=BLUE)
        d.point((x + 5, WALL - 7), fill=DEEP)
    d.line((0, WALL - 2, W, WALL - 2), fill=DEEP)
    d.rectangle((0, WALL - 1, W, WALL - 1), fill=INK)
    d.rectangle((0, WALL, W, H), fill=floor)
    for row, y in enumerate(range(WALL, H, 11)):
        for x in range(-(row % 2) * 9, W, 18):
            d.rectangle((x, y, x + 18, y + 11), fill=shade(floor, rng.choice([0.97, 1.0, 1.0, 1.03])), outline=floor2)
    border(im, "#e6d8c8", BLUE, floor)
    im.save(f"{OUT}/fundo_{name}.png")


def border(im, side, trim, floor):
    veil, v = new(W, H)
    v.rectangle((0, WALL, W, WALL + 3), fill=(30, 16, 40, 70))
    v.rectangle((0, WALL + 4, W, WALL + 7), fill=(30, 16, 40, 34))
    im.alpha_composite(veil)
    d = ImageDraw.Draw(im)
    for x in (0, W - 5):
        d.rectangle((x, 0, x + 4, H), fill=side)
        d.line((x + 2, 0, x + 2, H), fill=trim)
        d.line((x + (4 if x == 0 else 0), 0, x + (4 if x == 0 else 0), H), fill=INK)
    d.rectangle((0, H - 5, W, H), fill=side)
    d.line((0, H - 3, W, H - 3), fill=trim)
    d.line((0, H - 5, W, H - 5), fill=INK)


def street_door(name, floor):
    im = Image.open(f"{OUT}/fundo_{name}.png")
    d = ImageDraw.Draw(im)
    d.rectangle((138, H - 5, 166, H), fill=shade(floor, 1.05))
    for x in (134, 166):
        box(d, x, H - 9, 5, 9, "#f6efe4")
    im.save(f"{OUT}/fundo_{name}.png")


def crypt():
    rng = random.Random("cripta")
    im, d = new(W, H)
    d.rectangle((0, 0, W, WALL), fill="#3f3a5c")
    for y in range(4, WALL - 3, 9):
        x = -rng.randrange(14)
        while x < W:
            w = rng.randrange(14, 24)
            d.rectangle((x, y, x + w, y + 9), fill=shade("#4a4468", rng.choice([0.88, 1.0, 1.08])), outline="#2e2947")
            x += w
    d.rectangle((0, 0, W, 4), fill="#262038")
    for x in (72, 232):  # janelas de runas
        d.rounded_rectangle((x - 9, 12, x + 9, 60), 9, fill="#1d1a38", outline="#6a6390")
        for i, y in enumerate(range(20, 50, 9)):
            if i % 2:
                d.line((x, y - 2, x, y + 3), fill=CYAN)
            else:
                d.ellipse((x - 3, y - 3, x + 3, y + 3), outline=CYAN)
    d.rectangle((0, WALL - 1, W, WALL), fill=INK)
    d.rectangle((0, WALL, W, H), fill="#5a5478")
    for row, y in enumerate(range(WALL, H, 10)):
        for x in range(-(row % 2) * 9, W, 18):
            d.rectangle((x, y, x + 18, y + 10), fill=shade("#5a5478", rng.choice([0.92, 1.0, 1.0, 1.06])), outline="#474166")
    border(im, "#4a4468", "#6a6390", "#5a5478")
    d = ImageDraw.Draw(im)
    for _ in range(26):  # musgo e hera
        x, y = rng.randrange(6, W - 8), rng.choice([rng.randrange(5, 22), rng.randrange(H - 13, H - 7)])
        leaf = rng.choice(["#3f7a3e", "#5a9a45", "#2f6040"])
        d.rectangle((x, y, x + rng.randrange(2, 6), y + rng.randrange(1, 4)), fill=leaf)
    for side in (8, W - 26):
        for x in range(side, side + 18, 4):
            for y in range(5, rng.randrange(18, 44), 3):
                d.rectangle((x + rng.randrange(-1, 2), y, x + 2, y + 1), fill=rng.choice(["#3f7a3e", "#5a9a45", "#7fbf4f"]))
    im.save(f"{OUT}/fundo_cripta.png")


def doors():
    # Porta das salas: arco azul, folhas de madeira e a flor em cima
    im, d = new(28, 48)
    d.rounded_rectangle((0, 2, 27, 60), 12, fill=BLUE, outline=INK)
    d.rounded_rectangle((2, 4, 25, 60), 10, outline="#7ea0ee")
    d.rounded_rectangle((4, 7, 23, 60), 8, fill="#8a4f2c", outline=INK)
    d.line((13, 8, 13, 47), fill=INK); d.line((14, 8, 14, 47), fill="#5e3220")
    for x in (7, 17):
        d.rectangle((x, 17, x + 4, 28), outline="#5e3220"); d.rectangle((x, 33, x + 4, 43), outline="#5e3220")
        d.line((x, 16, x + 4, 16), fill="#b4744a")
    d.point([(11, 31), (16, 31)], fill=GOLD)
    flower(d, 13.5, 4, 2.4, GOLD, "#ffffff")
    im.save(f"{OUT}/porta_igreja.png")
    # Passagem atrás do altar: grade fechada, grade aberta
    im, d = new(56, 44)
    for i in range(2):
        x = i * 28
        d.rounded_rectangle((x, 0, x + 27, 56), 12, fill="#8f86a8", outline=INK)
        d.rounded_rectangle((x + 3, 3, x + 24, 56), 10, fill="#16122c", outline=INK)
        if i:
            for k in range(4):  # degraus que descem, com a luz da cripta
                d.rectangle((x + 5 + k, 40 - k * 6, x + 22 - k, 43 - k * 6), fill=shade("#5f7fa8", 1.0 - k * 0.2))
            d.ellipse((x + 10, 9, x + 17, 16), outline=CYAN)
        else:
            for bar in range(7, 23, 4):
                d.line((x + bar, 6, x + bar, 43), fill="#7c6a4a"); d.line((x + bar + 1, 6, x + bar + 1, 43), fill="#3e3326")
            d.rectangle((x + 5, 22, x + 22, 24), fill="#7c6a4a")
            box(d, x + 11, 20, 6, 8, GOLD)
    im.save(f"{OUT}/passagem_cripta.png")
    # Escada de volta
    im, d = new(28, 44)
    d.rounded_rectangle((0, 0, 27, 56), 12, fill="#6a6390", outline=INK)
    d.rounded_rectangle((3, 3, 24, 56), 10, fill="#fff0c0", outline=INK)
    for k in range(5):
        d.rectangle((4, 40 - k * 6, 23, 44 - k * 6), fill=shade("#b8a888", 0.72 + k * 0.09), outline="#5a5070")
    im.save(f"{OUT}/escada_nave.png")
    # Três placas: círculo, traço e flor; em cima apagadas, embaixo acesas
    im, d = new(108, 40)
    for lit in range(2):
        for i in range(3):
            x, y = i * 36, lit * 20
            d.ellipse((x + 1, y + 3, x + 34, y + 19), fill="#2f2a48")
            d.ellipse((x + 1, y, x + 34, y + 16), fill="#5fb8d8" if lit else "#7d76a0", outline=INK)
            d.ellipse((x + 4, y + 2, x + 31, y + 14), fill="#1f4a6a" if lit else "#4a4468", outline="#3a3558")
            mark = "#f4ffff" if lit else "#b9b2dc"
            if i == 0:
                d.ellipse((x + 12, y + 4, x + 23, y + 12), outline=mark, width=2)
            elif i == 1:
                d.rectangle((x + 16, y + 3, x + 19, y + 13), fill=mark)
            else:
                flower(d, x + 17.5, y + 8, 3.4, mark, "#ffcb54")
    im.save(f"{OUT}/placas_runicas.png")


def bell_quest():
    # Mural que acende quando as placas abrem: três arcos, o sino e os riscos
    im, d = new(32, 40)
    d.rounded_rectangle((0, 0, 31, 39), 4, fill="#241f3c", outline=INK)
    d.rounded_rectangle((2, 2, 29, 37), 3, outline="#4d6a94")
    for x, y, w, h in ((3, 21, 8, 15), (12, 15, 8, 21), (21, 21, 8, 15)):
        d.rounded_rectangle((x, y, x + w - 1, y + h + 6), 4, fill="#12344e", outline=CYAN)
    d.rectangle((2, 36, 29, 37), fill="#4d6a94"); d.rectangle((1, 38, 30, 38), fill="#241f3c"); d.rectangle((0, 39, 31, 39), fill=INK)
    d.polygon([(14, 10), (15, 5), (16, 5), (17, 10)], fill=GOLD); d.point([(15, 11), (16, 11)], fill="#fff4c8")
    for a, b in (((13, 11), (7, 19)), ((18, 11), (24, 19))):
        d.line((*a, *b), fill="#c9f6ff")
    for x, y in ((5, 28), (14, 23), (23, 28)):  # um macaco em cada arco
        d.rectangle((x, y, x + 2, y + 2), fill="#ffe9a8"); d.point([(x - 1, y), (x + 3, y)], fill="#ffe9a8")
    im.save(f"{OUT}/mural_arcos.png")
    # Sino com a corda nova
    im, d = new(13, 62)
    d.rectangle((1, 0, 11, 1), fill="#5e3220", outline=INK)
    d.polygon([(4, 3), (8, 3), (10, 11), (2, 11)], fill=GOLD, outline=INK)
    d.line((1, 12, 11, 12), fill=INK); d.line((2, 11, 10, 11), fill="#b87a2a"); d.line((5, 4, 4, 9), fill="#fff4c8")
    for y in range(13, 56):
        d.point((5, y), fill=INK); d.point((7, y), fill=INK); d.point((6, y), fill="#f0d9a0" if y % 4 < 2 else "#b98a52")
    d.rectangle((4, 55, 8, 60), fill="#3a6fe0", outline=INK); d.point((6, 57), fill=GOLD)
    im.save(f"{OUT}/corda_sino.png")


def tone(path, parts, seconds, rate=22050):
    """Soma de senos que somem: (frequência, volume, tempo de queda)."""
    data = bytearray()
    for i in range(int(seconds * rate)):
        t = i / rate
        v = sum(vol * math.sin(math.tau * f * t) * math.exp(-t / fall) for f, vol, fall in parts)
        v *= min(1.0, t * 400) * min(1.0, (seconds - t) * 20)
        data += struct.pack("<h", int(max(-1, min(1, v)) * 30000))
    with wave.open(path, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(rate); f.writeframes(bytes(data))


if __name__ == "__main__":
    church("nave", "#d9c4b4", "#c6afa0")
    church("arquivo", "#d6c0ae", "#c2aa99")
    church("enfermaria", "#ddcabc", "#cab5a7")
    street_door("nave", "#d9c4b4")
    crypt()
    doors()
    bell_quest()
    tone("assets/audio/sino.wav", [(392, .34, .9), (786, .2, .6), (1050, .14, .4), (196, .16, 1.1), (1568, .06, .2)], 1.8)
    tone("assets/audio/pulso_zero.wav", [(294, .4, .35), (588, .12, .2)], 0.7)
    tone("assets/audio/pulso_um.wav", [(587, .34, .12), (1174, .14, .08)], 0.35)
