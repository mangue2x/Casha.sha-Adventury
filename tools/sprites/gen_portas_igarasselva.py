"""Entradas das masmorras de Igarasselva: o arco de pedra da região, escuro por
dentro e com o sinal do chefe. Uso: python tools/sprites/gen_portas_igarasselva.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parents[2] / "assets/tilesets/igarasselva"
# Garrafa de pé, como a do Comandante
BOTTLE = ["...##...", "...##...", "...##...", "..####..", "..####..", ".######.", ".######.", ".#oooo#.", ".#oooo#.", ".######.", ".######.", ".######.", "..####.."]
# Pedra, papel e tesoura
HANDS = ["....##......", "...####.....", "...####.....", "............", "####...#...#", "#oo#....#.#.", "####.....#..", "#oo#....#.#.", "####...##.##"]


def gate(name, glyph, light, pale, inside):
    arch = Image.open(ART / "arco_pedra.png").convert("RGBA")
    w, h = arch.size
    out = arch.copy()
    # O vão é o que não se alcança pelas bordas de cima e dos lados
    seen, stack = set(), [(x, 0) for x in range(w)] + [(x, y) for x in (0, w - 1) for y in range(h)]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h) or arch.getpixel((x, y))[3] > 0:
            continue
        seen.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    for y in range(h):
        for x in range(w):
            if arch.getpixel((x, y))[3] == 0 and 15 < x < w - 15 and y > 12 and (x, y) not in seen:
                out.putpixel((x, y), inside if y < h - 12 else tuple(min(255, c + 14) for c in inside[:3]) + (255,))
    d = ImageDraw.Draw(out)
    for i in range(3):   # degraus
        d.rectangle((23 - i, h - 7 + i * 2, w - 24 + i, h - 6 + i * 2), fill=(150 - i * 22, 126 - i * 20, 108 - i * 18, 255))
    s = 2
    x0, y0 = w // 2 - len(glyph[0]) * s // 2, 28 if len(glyph) > 10 else 32
    for j, row in enumerate(glyph):
        for i, c in enumerate(row):
            if c != ".":
                d.rectangle((x0 + i * s, y0 + j * s, x0 + i * s + s - 1, y0 + j * s + s - 1), fill=light if c == "#" else pale)
    out.save(ART / f"{name}.png", optimize=True)


gate("porta_salao", BOTTLE, (226, 52, 60, 255), (255, 214, 190, 255), (30, 12, 24, 255))
gate("porta_jokenpo", HANDS, (255, 203, 84, 255), (120, 70, 30, 255), (22, 20, 44, 255))
