"""Salão do arcade, casa por dentro e peças de interação da vila.

Uso: python tools/sprites/gen_arcade.py
Refaz assets/arcade, assets/interiores, as peças novas de assets/vila e os dois
acessórios de pet que são prêmio do arcade.
"""
import os
import random
import shutil

from PIL import Image, ImageDraw

INK, WOOD, PLANK, LIGHT = "#231a30", "#63402f", "#a56b47", "#e8a860"
GOLD, CREAM, PURPLE, LILAC, TEAL = "#ffcb54", "#f4e7c9", "#5a3480", "#9857d8", "#6fffe0"
RED, WINE, GREEN, LEAF, BLUE, GRAY, STONE = "#d8433f", "#86324a", "#3f7a3c", "#62a850", "#3f7fd0", "#6d7391", "#a7adc4"
ROOM = (304, 140)
WALL = 46

FONT = {"A": "010101111101101", "R": "110101110101101", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111",
        "0": "111101101101111", "1": "010110010010111", "?": "110001010000010", "+": "000010111010000", "X": "101101010101101",
        ">": "100010001010100", "O": "111101101101111", "S": "111100111001111"}


def new(w, h):
    im = Image.new("RGBA", (w, h))
    return im, ImageDraw.Draw(im)


def box(d, x, y, w, h, fill, line=INK):
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=fill, outline=line)


def word(d, text, x, y, color, scale=1):
    for c in text:
        for i, bit in enumerate(FONT[c]):
            if bit == "1":
                px, py = x + i % 3 * scale, y + i // 3 * scale
                d.rectangle((px, py, px + scale - 1, py + scale - 1), fill=color)
        x += 4 * scale


def floor(d, a, b, seed):
    rng = random.Random(seed)
    d.rectangle((0, WALL, ROOM[0], ROOM[1]), fill=a)
    for row, y in enumerate(range(WALL, ROOM[1], 10)):
        d.line((0, y, ROOM[0], y), fill=b)
        for x in range(rng.randrange(30), ROOM[0], 44):
            d.line((x + row % 2 * 14, y, x + row % 2 * 14, y + 10), fill=b)


def hall():
    im, d = new(*ROOM)
    floor(d, "#3a2a52", "#2f2145", 3)
    d.rectangle((0, 0, ROOM[0], WALL), fill="#2c1b44")
    for x in range(0, ROOM[0], 19):
        d.line((x, 4, x, WALL), fill="#241538")
    d.rectangle((0, 0, ROOM[0], 3), fill=LILAC)
    d.rectangle((0, WALL - 3, ROOM[0], WALL), fill=INK)
    for i, x in enumerate(range(4, ROOM[0], 10)):  # fio de lâmpadas
        d.rectangle((x, 5 + i % 2, x + 1, 6 + i % 2), fill=[GOLD, TEAL, "#ff7ab8"][i % 3])
    box(d, 116, 8, 72, 17, INK, LILAC)
    word(d, "ARCADE", 121, 11, GOLD, 2)
    d.line((122, 23, 181, 23), fill=TEAL)
    # Tapete vermelho, da porta até as máquinas
    d.rectangle((20, 82, 283, 96), fill=WINE, outline=GOLD)
    d.rectangle((136, 96, 167, 139), fill=WINE)
    d.line((136, 97, 136, 139), fill=GOLD)
    d.line((167, 97, 167, 139), fill=GOLD)
    for x in range(26, 280, 12):
        d.point([(x, 89), (x + 1, 88), (x + 1, 90), (x + 2, 89)], fill="#b8506a")
    im.save("assets/arcade/salao.png")


SCREENS = ["pescaria", "aratus", "memoria", "alvo", "labirinto", "reflexos", "ritmo", "obstaculos"]
SHELL = [BLUE, RED, "#c0528c", "#d07a2c", GREEN, "#c9a227", LILAC, "#2f9c8f"]


def screen(d, x, y, kind, f):
    """Tela de 14x12, dois quadros."""
    s = f * 2
    if kind == "pescaria":
        d.rectangle((x, y + 4, x + 13, y + 11), fill="#2b62b0")
        d.line((x + 6, y, x + 6, y + 5 + s), fill=CREAM)
        d.rectangle((x + 8 - s, y + 8, x + 11 - s, y + 9), fill=GOLD)
    elif kind == "aratus":
        for i in range(2):
            px = x + 2 + (4 if i == f else 0)
            d.rectangle((px, y + 2 + i * 6, px + 4, y + 4 + i * 6), fill=RED)
            d.point([(px - 1, y + 1 + i * 6), (px + 5, y + 1 + i * 6)], fill=RED)
    elif kind == "memoria":
        for i in range(6):
            d.rectangle((x + 1 + i % 3 * 4, y + 1 + i // 3 * 6, x + 3 + i % 3 * 4, y + 4 + i // 3 * 6), fill=GOLD if (i + f) % 3 == 0 else "#ff7ab8")
    elif kind == "alvo":
        d.ellipse((x + 2, y + 1, x + 11, y + 10), fill=CREAM)
        d.ellipse((x + 4, y + 3, x + 9, y + 8), fill=RED)
        d.rectangle((x + 6, y + 5, x + 7, y + 6), fill=GOLD if f else CREAM)
    elif kind == "labirinto":
        d.line([(x + 1, y + 1), (x + 12, y + 1), (x + 12, y + 10), (x + 4, y + 10), (x + 4, y + 4), (x + 9, y + 4), (x + 9, y + 7)], fill=LEAF)
        d.point((x + 2, y + 4 + s * 2), fill=GOLD)
    elif kind == "reflexos":
        for i, c in enumerate([RED, GOLD, LEAF, BLUE]):
            d.rectangle((x + 1 + i % 2 * 7, y + 1 + i // 2 * 6, x + 5 + i % 2 * 7, y + 4 + i // 2 * 6), fill=c if i % 2 == f else "#3a3350")
    elif kind == "ritmo":
        for i in range(4):
            h = [4, 8, 6, 10][(i + f) % 4]
            d.rectangle((x + 1 + i * 3, y + 11 - h, x + 2 + i * 3, y + 11), fill=[TEAL, GOLD, "#ff7ab8", LILAC][i])
    else:
        d.line((x, y + 10, x + 13, y + 10), fill=LEAF)
        d.rectangle((x + 9 - s, y + 7, x + 11 - s, y + 9), fill=GRAY)
        d.rectangle((x + 2, y + 6 - s, x + 4, y + 8 - s), fill=GOLD)


def machines():
    im, d = new(26 * 8, 42 * 2)
    for f in range(2):
        for i, kind in enumerate(SCREENS):
            x, y = i * 26, f * 42
            box(d, x + 1, y, 24, 8, INK, SHELL[i])
            for k in range(5):  # letreiro
                d.rectangle((x + 4 + k * 4, y + 3, x + 5 + k * 4, y + 4), fill=GOLD if (k + f) % 2 else CREAM)
            box(d, x + 2, y + 8, 22, 18, SHELL[i])
            box(d, x + 5, y + 10, 16, 14, "#142a3c", INK)
            screen(d, x + 6, y + 11, kind, f)
            box(d, x, y + 25, 26, 7, "#4a3a66")
            d.rectangle((x + 5, y + 26, x + 6, y + 29), fill=CREAM)
            d.rectangle((x + 4, y + 25, x + 7, y + 26), fill=RED)
            for k, c in enumerate([GOLD, TEAL, "#ff7ab8"]):
                d.rectangle((x + 13 + k * 4, y + 27, x + 14 + k * 4, y + 28), fill=c)
            box(d, x + 2, y + 31, 22, 11, SHELL[i])
            d.rectangle((x + 5, y + 34, x + 20, y + 38), fill="#2c2140")
    im.save("assets/arcade/maquinas.png")


def furniture():
    im, d = new(4 * 12, 14)  # troféus: vazio, bronze, prata, ouro
    for i, c in enumerate(["#3a3350", "#c07840", "#c4cbdc", GOLD]):
        x = i * 12
        d.arc((x, 1, x + 11, 8), 0, 360, fill=INK)
        d.rectangle((x + 3, 1, x + 8, 7), fill=c, outline=INK)
        d.rectangle((x + 5, 8, x + 6, 10), fill=c)
        d.rectangle((x + 3, 11, x + 8, 13), fill=WOOD, outline=INK)
        if i:
            d.line((x + 4, 2, x + 4, 5), fill=CREAM)
    im.save("assets/arcade/trofeus.png")
    im, d = new(34, 36)  # quadro de recordes
    box(d, 0, 0, 34, 26, WOOD)
    box(d, 2, 2, 30, 22, "#1f3b34")
    for i in range(4):
        d.line((5, 6 + i * 4, 8, 6 + i * 4), fill=GOLD)
        d.line((11, 6 + i * 4, 26 - i * 3, 6 + i * 4), fill=CREAM)
    d.rectangle((5, 26, 7, 35), fill=WOOD, outline=INK)
    d.rectangle((26, 26, 28, 35), fill=WOOD, outline=INK)
    im.save("assets/arcade/quadro.png")
    im, d = new(36, 36)  # estante de troféus
    box(d, 0, 0, 36, 36, WOOD)
    trophies = Image.open("assets/arcade/trofeus.png")
    for row in range(2):
        d.rectangle((2, 2 + row * 16, 33, 16 + row * 16), fill="#35223f")
        for k in range(2):
            im.alpha_composite(trophies.crop(((3 - (row + k) % 3) * 12, 0, (4 - (row + k) % 3) * 12, 14)), (5 + k * 14, 3 + row * 16))
    im.save("assets/arcade/estante.png")
    im, d = new(32, 24)  # mesa de desafio
    d.ellipse((0, 0, 31, 15), fill=INK)
    d.ellipse((1, 1, 30, 13), fill=GREEN)
    d.rectangle((14, 14, 17, 22), fill=WOOD, outline=INK)
    d.rectangle((9, 21, 22, 23), fill=WOOD, outline=INK)
    for x, y, c in [(9, 5, CREAM), (15, 8, RED), (20, 4, CREAM), (13, 3, RED)]:
        d.rectangle((x, y, x + 2, y + 2), fill=c)
    im.save("assets/arcade/mesa.png")


def decor():
    im, d = new(18, 28)  # planta
    for x, y, w, h in [(1, 6, 7, 10), (9, 4, 8, 11), (5, 0, 7, 13)]:
        d.ellipse((x, y, x + w, y + h), fill=LEAF, outline=GREEN)
    d.polygon([(4, 17), (14, 17), (12, 27), (6, 27)], fill="#c0643c", outline=INK)
    im.save("assets/arcade/decor_planta.png")
    im, d = new(44, 20)  # tapete de estrela
    d.ellipse((0, 0, 43, 19), fill=PURPLE, outline=GOLD)
    d.polygon([(22, 3), (25, 8), (33, 8), (27, 11), (30, 16), (22, 13), (14, 16), (17, 11), (11, 8), (19, 8)], fill=GOLD)
    im.save("assets/arcade/decor_tapete.png")
    im, d = new(30, 20)  # aratu de neon
    d.ellipse((7, 7, 22, 17), outline="#ff5a6a")
    for s in (1, -1):
        c = 15 if s > 0 else 14
        d.arc((c + s * 11 - 3, 1, c + s * 11 + 3, 7), 0, 360, fill="#ff5a6a")
        d.line((c + s * 7, 9, c + s * 10, 6), fill="#ff5a6a")
        for k in range(3):
            d.line((c + s * 7, 12 + k * 2, c + s * 11, 14 + k * 2), fill="#ff9aa6")
        d.point((c + s * 3, 10), fill=CREAM)
    im.save("assets/arcade/decor_neon.png")
    im, d = new(22, 22)  # globo
    d.line((11, 0, 11, 4), fill=STONE)
    d.ellipse((2, 4, 19, 21), fill=GRAY, outline=INK)
    for y in range(6, 20, 3):
        for x in range(4, 18, 3):
            if (x - 10.5) ** 2 + (y - 12.5) ** 2 < 58:
                d.rectangle((x, y, x + 1, y + 1), fill=[CREAM, TEAL, "#ff7ab8", STONE][(x + y) % 4])
    im.save("assets/arcade/decor_globo.png")
    pet = Image.open("assets/pets/caramelo.png").convert("RGBA").crop((0, 0, 24, 24))
    im, d = new(24, 34)  # estátua do Caramelo
    px = pet.load()
    for y in range(24):
        for x in range(24):
            r, g, b, a = px[x, y]
            if a:
                v = (r * 3 + g * 5 + b * 2) / 2550
                px[x, y] = (round(70 + 185 * v), round(48 + 155 * v), round(30 + 54 * v), 255)
    d.rectangle((2, 24, 21, 33), fill=STONE, outline=INK)
    d.rectangle((6, 27, 17, 30), fill=GOLD)
    im.alpha_composite(pet, (0, 3))
    im.save("assets/arcade/decor_estatua.png")


def house():
    im, d = new(*ROOM)
    floor(d, PLANK, "#8a5739", 5)
    d.rectangle((0, 0, ROOM[0], WALL), fill="#ead9b8")
    for x in range(8, ROOM[0], 16):
        for y in range(8 + x // 16 % 2 * 6, WALL - 10, 12):
            d.rectangle((x, y, x + 1, y + 1), fill="#dcbf94")
    d.rectangle((0, 0, ROOM[0], 3), fill=WOOD)
    d.rectangle((0, WALL - 7, ROOM[0], WALL), fill="#c9a06a")
    d.line((0, WALL, ROOM[0], WALL), fill=INK)
    for x in (92, 200):  # janelas
        box(d, x, 10, 26, 20, "#8fd0ee")
        d.line((x + 13, 10, x + 13, 29), fill=INK)
        d.line((x, 20, x + 25, 20), fill=INK)
        d.rectangle((x - 2, 9, x + 4, 28), fill="#d8635a")
        d.rectangle((x + 21, 9, x + 27, 28), fill="#d8635a")
    box(d, 146, 9, 18, 22, WOOD)  # retrato
    d.rectangle((149, 12, 160, 27), fill="#f6d9a8")
    d.rectangle((152, 15, 157, 20), fill="#8a5739")
    d.rectangle((151, 21, 158, 27), fill=RED)
    d.ellipse((96, 84, 208, 122), fill="#b8504a", outline=INK)  # tapete
    d.ellipse((104, 89, 200, 117), outline=GOLD)
    im.save("assets/interiores/casa_zefinha.png")
    im, d = new(34, 46)  # cama
    box(d, 0, 0, 34, 12, WOOD)
    box(d, 2, 8, 30, 36, CREAM)
    box(d, 6, 10, 22, 9, "#ffffff")
    box(d, 2, 21, 30, 23, "#4f8ac0")
    for y in range(24, 43, 5):
        for x in range(5 + y % 2 * 4, 30, 8):
            d.rectangle((x, y, x + 1, y + 1), fill=GOLD)
    im.save("assets/interiores/cama.png")
    im, d = new(38, 44)  # estante de livros
    box(d, 0, 0, 38, 44, WOOD)
    rng = random.Random(9)
    for row in range(3):
        d.rectangle((2, 2 + row * 14, 35, 13 + row * 14), fill="#3c2620")
        x = 3
        while x < 33:
            w, h = rng.choice([3, 4]), rng.randint(8, 11)
            d.rectangle((x, 14 + row * 14 - h, x + w - 1, 13 + row * 14), fill=rng.choice([RED, BLUE, GREEN, GOLD, LILAC, CREAM]), outline=INK)
            x += w + 1
    im.save("assets/interiores/estante.png")
    im, d = new(28 * 2, 28)  # cômoda, fechada e aberta
    for f in range(2):
        x = f * 28
        box(d, x, 0, 28, 28, PLANK)
        d.rectangle((x + 1, 1, x + 26, 4), fill=LIGHT)
        for k in range(2):
            box(d, x + 3, 6 + k * 10, 22, 9, WOOD if not (f and k == 0) else INK)
            d.rectangle((x + 12, 10 + k * 10, x + 15, 11 + k * 10), fill=GOLD)
        if f:
            box(d, x + 1, 9, 26, 8, LIGHT)
            d.rectangle((x + 12, 12, x + 15, 13), fill=GOLD)
    im.save("assets/interiores/comoda.png")
    im, d = new(36, 26)  # fogão a lenha com cuscuzeira
    box(d, 0, 8, 36, 18, "#b5654a")
    d.rectangle((1, 9, 34, 11), fill="#d98a68")
    box(d, 5, 15, 12, 10, INK)
    d.rectangle((8, 19, 13, 23), fill="#f08a30")
    d.rectangle((10, 21, 11, 23), fill=GOLD)
    box(d, 20, 1, 11, 9, STONE)
    d.rectangle((23, 0, 27, 1), fill=GRAY)
    im.save("assets/interiores/fogao.png")


def village():
    shutil.copy("assets/tilesets/igarasselva/arcade.png", "assets/vila/arcade.png")
    im, d = new(32 * 2, 40)  # poço: balde em cima, balde embaixo
    for f in range(2):
        x = f * 32
        d.rectangle((x + 4, 10, x + 6, 27), fill=WOOD, outline=INK)
        d.rectangle((x + 25, 10, x + 27, 27), fill=WOOD, outline=INK)
        d.polygon([(x + 16, 0), (x + 31, 11), (x, 11)], fill="#a8483c", outline=INK)
        d.line((x + 7, 14, x + 24, 14), fill=PLANK)
        d.ellipse((x + 2, 21, x + 29, 32), fill=STONE, outline=INK)
        d.ellipse((x + 6, 23, x + 25, 29), fill="#2b62b0", outline=INK)
        drop = 9 if f else 2
        d.line((x + 16, 14, x + 16, 14 + drop), fill=CREAM)
        if not f:
            box(d, x + 13, 16, 7, 6, PLANK)
        d.rectangle((x + 2, 27, x + 29, 38), fill=GRAY)
        d.line((x + 2, 27, x + 2, 38), fill=INK)
        d.line((x + 29, 27, x + 29, 38), fill=INK)
        d.line((x + 2, 39, x + 29, 39), fill=INK)
        d.arc((x + 2, 20, x + 29, 33), 0, 180, fill=INK)
        for r in range(2):
            for k in range(4):
                bx = x + 4 + k * 7 - r * 3
                d.rectangle((max(x + 3, bx), 33 - r * 0 + r * 4 - 1, min(x + 28, bx + 4), 34 + r * 4 - 1), fill=STONE)
        d.ellipse((x + 6, 23, x + 25, 29), fill="#2b62b0", outline=INK)
    im.save("assets/vila/poco.png")
    im, d = new(48, 32)  # rede entre dois mourões
    for x in (3, 42):
        d.rectangle((x, 2, x + 2, 31), fill=WOOD, outline=INK)
    for k in range(6):
        c = [RED, GOLD, CREAM][k % 3]
        d.arc((5, -8 + k, 42, 22 + k), 20, 160, fill=c)
    d.arc((5, -9, 42, 21), 20, 160, fill=INK)
    d.arc((5, -2, 42, 28), 20, 160, fill=INK)
    for x in range(14, 36, 3):
        d.line((x, 26, x, 28), fill=CREAM)
    im.save("assets/vila/rede.png")
    im, d = new(20, 22)  # placa de madeira
    d.rectangle((8, 10, 11, 21), fill=WOOD, outline=INK)
    box(d, 0, 0, 20, 13, PLANK)
    d.line((1, 1, 18, 1), fill=LIGHT)
    for y in (4, 7, 9):
        d.line((3, y, 16 - y % 3 * 2, y), fill=INK)
    im.save("assets/vila/placa.png")
    for name, crown, dark, fruit in [("cajueiro", LEAF, GREEN, "#f07a30"), ("acaizeiro", "#4f9a58", "#2f6b44", "#4a2260")]:
        im, d = new(36 * 2, 44)  # com fruta e sem fruta
        for f in range(2):
            x = f * 36
            if name == "cajueiro":
                d.rectangle((x + 15, 26, x + 20, 42), fill=WOOD, outline=INK)
                for a, b, r in [(9, 17, 9), (26, 17, 9), (18, 10, 10), (18, 21, 9)]:
                    d.ellipse((x + a - r, b - r, x + a + r, b + r), fill=crown, outline=dark)
                for a, b in [(8, 12), (20, 5), (25, 13), (14, 18)]:
                    d.rectangle((x + a, b, x + a + 3, b + 1), fill="#8ccf6a")
                spots = [(7, 19), (27, 20), (17, 13), (13, 25), (23, 9)]
            else:
                d.rectangle((x + 16, 14, x + 19, 42), fill=PLANK, outline=INK)
                for a, b in [(0, 12), (35, 12), (4, 2), (31, 2), (6, 21), (29, 21)]:
                    d.line((x + 18, 12, x + a, b), fill=dark, width=5)
                    d.line((x + 18, 11, x + a, b - 1), fill=crown, width=2)
                spots = [(12, 17), (21, 17), (12, 21), (21, 21), (14, 24), (20, 25)]
            if not f:
                for a, b in spots:
                    d.rectangle((x + a, b, x + a + 3, b + 3), fill=fruit, outline=INK)
        im.save(f"assets/vila/{name}.png")
    im, d = new(9 * 4, 9)  # brilho de coisa escondida
    for f, r in enumerate([1, 3, 4, 2]):
        c = f * 9 + 4
        d.line((c - r, 4, c + r, 4), fill=GOLD)
        d.line((c, 4 - r, c, 4 + r), fill=GOLD)
        d.point((c, 4), fill="#ffffff")
    im.save("assets/vila/brilho.png")


def accessories():
    im, d = new(13, 6)  # viseira
    d.rectangle((1, 1, 11, 4), fill="#2f9c8f", outline=INK)
    d.rectangle((3, 2, 7, 2), fill=TEAL)
    d.line((0, 5, 12, 5), fill=INK)
    im.save("assets/pets/acessorio_viseira.png")
    im, d = new(15, 9)  # fone
    d.arc((1, 0, 13, 12), 180, 360, fill=INK)
    d.arc((2, 1, 12, 11), 180, 360, fill=LILAC)
    box(d, 0, 4, 4, 5, GOLD)
    box(d, 11, 4, 4, 5, GOLD)
    im.save("assets/pets/acessorio_fone.png")


if __name__ == "__main__":
    os.makedirs("assets/arcade", exist_ok=True)
    os.makedirs("assets/interiores", exist_ok=True)
    for step in (hall, machines, furniture, decor, house, village, accessories):
        step()
