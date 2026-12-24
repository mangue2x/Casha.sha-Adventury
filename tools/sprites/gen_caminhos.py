"""Ícones 20x20 dos caminhos das classes e a folha do Mestre de Habilidades.
python tools/sprites/gen_caminhos.py (precisa do Pillow)"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "assets"
INK = (27, 20, 36, 255)
WHITE = (255, 246, 217, 255)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def outlined(draw_shape):
    """Desenha sem contorno e põe um pixel escuro em volta."""
    im = Image.new("RGBA", (20, 20))
    draw_shape(ImageDraw.Draw(im))
    out = Image.new("RGBA", (20, 20))
    for y in range(20):
        for x in range(20):
            if im.getpixel((x, y))[3]:
                out.putpixel((x, y), im.getpixel((x, y)))
            elif any(0 <= x + a < 20 and 0 <= y + b < 20 and im.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), INK)
    return out


def boxeador(d):
    d.rounded_rectangle((4, 3, 15, 12), 3, fill=rgb("e2505a"))
    d.rectangle((2, 7, 5, 11), fill=rgb("b93546"))
    d.rectangle((6, 13, 14, 16), fill=WHITE)
    d.line((6, 5, 11, 5), fill=rgb("ff9aa0"))


def monge(d):
    for x, top in ((5, 5), (8, 2), (11, 3), (14, 6)):
        d.rectangle((x, top, x + 1, 11), fill=rgb("f0b84a"))
    d.rectangle((5, 10, 15, 15), fill=rgb("f0b84a"))
    d.rectangle((2, 9, 4, 12), fill=rgb("d3923a"))
    d.ellipse((8, 11, 12, 15), outline=WHITE)


def brigao(d):
    d.rectangle((9, 2, 11, 17), fill=rgb("9a5a3a"))
    d.rectangle((4, 3, 16, 9), fill=rgb("ee7b3a"))
    d.line((4, 4, 16, 4), fill=rgb("ffb27c"))
    d.rectangle((5, 6, 6, 7), fill=WHITE)
    d.rectangle((14, 6, 15, 7), fill=WHITE)


def samurai(d):
    d.line((4, 15, 16, 3), fill=WHITE, width=2)
    d.line((5, 16, 17, 4), fill=rgb("c9d2e6"))
    d.line((3, 12, 7, 16), fill=rgb("ffcb54"), width=2)
    d.line((2, 17, 4, 15), fill=rgb("d8485f"), width=2)


def duelista(d):
    d.line((3, 3, 15, 15), fill=rgb("5fb4ea"), width=2)
    d.line((16, 3, 4, 15), fill=WHITE, width=2)
    d.line((12, 16, 16, 12), fill=rgb("ffcb54"), width=2)
    d.line((3, 12, 7, 16), fill=rgb("ffcb54"), width=2)


def cavaleiro(d):
    d.polygon(((3, 3), (16, 3), (16, 10), (10, 17), (9, 17), (3, 10)), fill=rgb("c9d2e6"))
    d.rectangle((9, 4, 10, 14), fill=rgb("4d7fc4"))
    d.rectangle((4, 7, 15, 8), fill=rgb("4d7fc4"))


def elementalista(d):
    d.ellipse((7, 2, 12, 7), fill=rgb("ff7a3c"))
    d.ellipse((2, 11, 7, 16), fill=rgb("9fe4ff"))
    d.ellipse((12, 11, 17, 16), fill=rgb("ffe45c"))
    for at in ((8, 3), (3, 12), (13, 12)):
        d.point(at, fill=WHITE)


def conjurador(d):
    d.ellipse((4, 2, 15, 13), fill=rgb("54d6b4"))
    d.rectangle((4, 8, 15, 14), fill=rgb("54d6b4"))
    for x in (4, 8, 12):
        d.rectangle((x, 15, x + 1, 16), fill=rgb("54d6b4"))
    d.rectangle((7, 7, 8, 10), fill=INK)
    d.rectangle((11, 7, 12, 10), fill=INK)


def arcanista(d):
    d.polygon(((10, 1), (12, 7), (18, 10), (12, 12), (10, 18), (7, 12), (1, 10), (7, 7)), fill=rgb("a678f0"))
    d.rectangle((9, 8, 10, 11), fill=WHITE)


FRONT = [
    "......xxxx......",
    ".....xwwwwx.....",
    "....xwwbbwwx....",
    "...xwbwwwwbwx...",
    "...xwaaaaaawx...",
    "...xwxaaaaxwx...",
    "...xwxaaaaxwx...",
    "...xwwaaaawwx...",
    "..xpgwwwwwwgpx..",
    ".xppugwwwwguppx.",
    ".xpuuugwwguuupx.",
    ".xaxccccccccxax.",
    ".xxxcyvccryvxxx.",
    "...xccccccccx...",
    "...xpuuggupux...",
    "....xxxxxxxx....",
]
COLORS = {"x": "1b1424", "w": "f4f0ff", "b": "b9b4dc", "a": "d79a6c", "p": "2b3f8f", "u": "4668c8", "g": "ffcb54",
          "c": "7c4a2c", "y": "ff7a3c", "v": "76ffcd", "r": "ffe45c"}


def master():
    sheet = Image.new("RGBA", (96, 64))
    for row in range(4):
        for frame in range(6):
            lift = 1 if frame % 2 else 0
            for y in range(16):
                for x in range(16):
                    key = FRONT[y][x]
                    if key == ".":
                        continue
                    if row == 1:  # de costas: só cabelo e manto
                        key = {"a": "w" if y < 9 else "u", "c": "u", "y": "u", "v": "u", "r": "u"}.get(key, key)
                        if y in (5, 6) and x in (5, 10):
                            key = "w"
                    elif row > 1 and y in (5, 6) and x == 5:  # de lado: um olho só
                        key = "w"
                    dx = 15 - x if row == 3 else x
                    dy = y + (lift if y < 11 else 0)
                    if y == 15 and ((frame == 2 and x < 8) or (frame == 4 and x > 7)):
                        continue
                    sheet.putpixel((frame * 16 + dx, row * 16 + dy), rgb(COLORS[key]))
    return sheet


if __name__ == "__main__":
    folder = ROOT / "classes" / "caminhos"
    folder.mkdir(parents=True, exist_ok=True)
    for shape in (boxeador, monge, brigao, samurai, duelista, cavaleiro, elementalista, conjurador, arcanista):
        outlined(shape).save(folder / f"{shape.__name__}.png")
    master().save(ROOT / "characters" / "npcs" / "mestre_habilidades.png")
