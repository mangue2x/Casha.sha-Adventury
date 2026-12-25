"""Hexu na Linha: o Hexu fora do corpo, só a silhueta preta com contorno e olhos
vermelhos. Também monta a folha das peças do Ferro-Velho.
Uso: python tools/sprites/gen_hexu_sombra.py"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "assets"
RED = "#ff2a35"
SIDE = 48


def shade(im):
    body = Image.new("L", im.size)
    src, b = im.load(), body.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, bl, a = src[x, y]
            if a and not (bl > r + 12 and bl > g + 25):  # o fogo roxo não é corpo
                b[x, y] = 255
    grow = body
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        moved = Image.new("L", im.size)
        moved.paste(body, (dx, dy))
        grow = ImageChops.lighter(grow, moved)
    out = Image.new("RGBA", im.size)
    out.paste(RED, (0, 0), grow)
    out.paste("#050308", (0, 0), body)
    return out


def eyes(im, left, bob):
    d = ImageDraw.Draw(im)
    x = 21 if left else 25
    for k in (0, 4):
        d.rectangle((x + k - 1, 13 + bob, x + k, 14 + bob), fill=RED)
        d.point((x + k - (0 if left else 1), 13 + bob), fill="#ffd0c8")


def ghost():
    sheet = Image.open(ROOT / "characters/formas/hexu.png").convert("RGBA")
    out = Image.new("RGBA", sheet.size)
    for row in range(4):
        for col in range(9):
            box = (col * SIDE, row * SIDE, (col + 1) * SIDE, (row + 1) * SIDE)
            im = shade(sheet.crop(box))
            eyes(im, row == 3, 1 if col in (1, 3, 5) else 0)
            out.paste(im, box)
    out.save(ROOT / "characters/formas/hexu_sombra.png")


# Uma linha por peça: engrenagem, parafuso, lata, mola e placa.
PIECES = (
    ("..#.#.#..", ".#aaaaa#.", "#aabbbaa#", ".ab...ba.", "#ab...ba#", ".ab...ba.", "#aabbbaa#", ".#aaaaa#.", "..#.#.#.."),
    ("...###...", "..#aaa#..", "..#bab#..", "...#a#...", "...#b#...", "...#a#...", "...#b#...", "...#a#...", "....#...."),
    (".#######.", "#aaaaaaa#", "#ccccccc#", "#cacccac#", "#ccaaacc#", "#cacccac#", "#ccccccc#", "#bbbbbbb#", ".#######."),
    (".#####...", "#aaaaa#..", ".####aa#.", "..#aaa#..", ".#aa##...", ".#aaaa#..", "..###aa#.", ".#aaaa#..", "..####..."),
    ("#########", "#aabbaab#", "#a#aaa#b#", "#aaabbaa#", "#bbaaabb#", "#aabbaaa#", "#a#aaa#b#", "#abbaabb#", "#########"),
)
INK = {"#": "#2b2438", "a": "#b9c2d3", "b": "#747f9f", "c": "#e2583e"}


def pieces():
    out = Image.new("RGBA", (10 * len(PIECES), 10))
    for i, art in enumerate(PIECES):
        for y, line in enumerate(art):
            for x, c in enumerate(line):
                if c in INK:
                    out.putpixel((i * 10 + x, y), tuple(bytes.fromhex(INK[c][1:])) + (255,))
    out.save(ROOT / "effects/sucata.png")


if __name__ == "__main__":
    ghost()
    pieces()
