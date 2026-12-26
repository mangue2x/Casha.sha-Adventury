"""Inimigos da Corte do Jokenpô: Dobradinha, Juizinho e as três variações
dos de Igarasselva. A Rochinha, a Tesourinha e os subchefes estão em gen_corte.py.

Folhas de 112x16, no mesmo formato de gen_mobs_chefes.py.
    python tools/sprites/gen_jokenpo_mobs.py [pasta de saída]
"""
import colorsys
import sys
from pathlib import Path

from PIL import Image

from gen_mobs_chefes import OUTLINE, frame, px, rgb

GOLD = {"g": "#ffbe3a", "G": "#a8641c", "l": "#fff1a6"}
MOBS = {}

# Papel: garça dobrada, que se desfaz no primeiro golpe e se dobra de novo em outro lugar.
UP = px((3, 2, "w"), (3, 3, 2, "w"), (3, 4, 3, "w"), (4, 5, 3, "p"), (5, 6, 3, "p"), (12, 2, "P"), (11, 3, 2, "P"), (10, 4, 3, "P"), (9, 5, 3, "p"))
DOWN = px((2, 10, "w"), (2, 9, 3, "w"), (3, 8, 3, "p"), (11, 8, 2, "P"), (11, 9, 3, "P"), (13, 10, "P"))
MOBS["dobradinha"] = {
    "colors": {"w": "#ffffff", "p": "#dfe4f0", "P": "#a3afc8", "b": "#6ea2e8", "r": "#ff3b4f", "o": OUTLINE, **GOLD},
    "top": 5,
    "body": ["............ww..", "............wor.", "...........pp...", "..P..wwwwwpp....", "..PPwwwbpppP....", "....ppbppPP.....", ".....pppP......."],
    "legs": [],
    "extra": {0: UP, 1: DOWN, 2: UP, 3: DOWN, 4: UP, 5: DOWN, 6: UP},
    "free": {4: px((0, 6, "b"), (0, 9, "b")), 5: px((15, 8, "w"), (14, 10, "b")), 6: px((15, 11, "P"))},
}

# O juiz: canta "jokenpô" e deixa os outros mais fortes.
MOBS["juizinho"] = {
    "colors": {"s": "#e0b48c", "S": "#a87a5e", "w": "#f4f0fa", "k": "#2a2038", "K": "#120c1c", "m": "#a3264a", "r": "#ff3b4f", "o": OUTLINE, **GOLD},
    "top": 2,
    "body": ["....g..g..g.....", "....ggggggg.....", "....GggrggG.....", "...ksssssssk....", "...ksossosSk....", "...ksossosSk....", "....ssssssS.....", "....ssSoosS.....",
             "....wkwkwkw.....", "....wkwkwkw.....", "....mmmmmmm....."],
    "legs": [(4, "K"), (8, "K")],
    "extra": {0: px((3, 10, "w"), (3, 11, "s"), (11, 10, "w"), (12, 10, "s")), 1: px((3, 10, "w"), (3, 11, "s"), (11, 10, "w"), (12, 9, "s")), 2: px((3, 10, "w"), (3, 11, "s"), (11, 10, "w"), (12, 10, "s")),
              3: px((3, 10, "w"), (3, 11, "s"), (11, 10, "w"), (12, 9, "s")), 4: px((11, 9, "w"), (12, 8, "w"), (12, 6, 3, "s"), (12, 7, 3, "S"), (3, 9, "w"), (2, 8, "s")),
              5: px((11, 9, "w"), (12, 8, "w"), (12, 6, 3, "s"), (12, 7, 3, "S"), (12, 4, "s"), (12, 5, "s"), (14, 4, "s"), (14, 5, "s"), (7, 9, 2, "r"), (3, 9, "w"), (2, 8, "s")),
              6: px((3, 10, "w"), (3, 11, "s"), (11, 10, "w"), (12, 10, "s"))},
    "free": {5: px((10, 2, "l"), (15, 2, "l"), (1, 5, "l"))},
}

# Variações: o mesmo bicho, na cor de cada mão, com uma coroinha.
TONES = {
    "cipoaldo_pedra": ("cipoaldo", ("#2e1f26", "#5a4146", "#8a6a62", "#b8968a"), "#ff8a3a", (6, 1)),
    "mutucao_tesoura": ("mutucao", ("#2c3850", "#5d7391", "#a9c0d6", "#f2fbff"), "#ff3b4f", (5, 0)),
    "jacarelho_papel": ("jacarelho", ("#7d89a6", "#b9c3d8", "#e9ecf5", "#ffffff"), "#6ea2e8", (4, 1)),
}


def variant(name):
    base, tones, lit, (cx, cy) = TONES[name]
    im = Image.open(Path(__file__).resolve().parents[2] / f"assets/creatures/{base}.png").convert("RGBA")
    out = im.copy()
    for y in range(16):
        for x in range(112):
            r, g, b, a = im.getpixel((x, y))
            if a == 0 or (r, g, b, 255) == rgb(OUTLINE):
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            light = (r * 3 + g * 6 + b) / 2550
            red = s > .5 and (h < .06 or h > .92) or name == "jacarelho_papel" and s > .3 and .08 < h < .17 and v > .8
            out.putpixel((x, y), rgb(lit) if red else (r, g, b, a) if s < .2 and v > .85 else rgb(tones[min(3, int(light * (3.9 if "papel" in name else 4.6)))]))
    for n in range(7):  # a coroa segue o alto da cabeça
        col = [y for y in range(16) if im.getpixel((n * 16 + cx + 2, y))[3]]
        top = max(2, min(col) + 1)
        for x in range(5):
            out.putpixel((n * 16 + cx + x, top), rgb(GOLD["g"]))
            out.putpixel((n * 16 + cx + x, top - 1), rgb(GOLD["g"] if x % 2 == 0 else OUTLINE))
            if x % 2 == 0:
                out.putpixel((n * 16 + cx + x, top - 2), rgb(GOLD["l"]))
    return out


def sheet(name):
    im = Image.new("RGBA", (112, 16))
    for n in range(7):
        im.paste(frame(MOBS[name], n), (n * 16, 0))
    return im


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/creatures")
    out.mkdir(parents=True, exist_ok=True)
    for name in MOBS:
        sheet(name).save(out / f"{name}.png")
    for name in TONES:
        variant(name).save(out / f"{name}.png")
    print(len(MOBS) + len(TONES), "folhas")
