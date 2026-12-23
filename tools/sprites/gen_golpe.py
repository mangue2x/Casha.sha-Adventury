"""Armas corpo a corpo: o desenho em 24 ângulos (golpe/) e o ícone (mao/).

Uso: python tools/sprites/gen_golpe.py [ids]. Cada quadro tem 64x64, com a mão no centro, e gira 15 graus
no sentido do relógio; 8 por linha. A arma já sai girada para o jogo nunca girar pixels. Quem tem a
forma "golpe" ganha mais 3 linhas, usadas só durante o ataque.
"""
import math
import sys
import numpy as np
from PIL import Image, ImageDraw
from sprite_utils import ROOT, save_png, preview
from golpe_desenhos import W

SIZE, TURNS, COLUMNS, S = 64, 24, 8, 6
OUTLINE = (0x1b, 0x14, 0x24, 255)
OUT = ROOT / "assets/weapons"


def raster(art, angle=0.0, size=SIZE, scale=1.0, at=None):
    """Pinta as formas ampliadas e deixa em cada pixel a cor que mais o cobre: borda limpa em qualquer ângulo."""
    at = at or (size / 2, size / 2)
    colors = sorted({c for c, _ in art})
    big = Image.new("L", (size * S, size * S), 0)
    d = ImageDraw.Draw(big)
    ca, sa = math.cos(math.radians(angle)) * scale, math.sin(math.radians(angle)) * scale
    for c, pts in art:
        d.polygon([((x * ca - y * sa + at[0]) * S - .5, (x * sa + y * ca + at[1]) * S - .5) for x, y in pts], fill=colors.index(c) + 1)
    blocks = np.asarray(big).reshape(size, S, size, S).swapaxes(1, 2).reshape(size, size, S * S)
    count = np.stack([(blocks == i + 1).sum(2) for i in range(len(colors))])
    solid = count.sum(0) >= S * S * .48
    table = np.array([tuple(bytes.fromhex(c)) + (255,) for c in colors], dtype=np.uint8)
    out = np.zeros((size, size, 4), dtype=np.uint8)
    out[solid] = table[count.argmax(0)[solid]]
    return out


def outline(px):
    a = np.pad(px[..., 3] > 0, 1)
    near = a[:-2, 1:-1] | a[2:, 1:-1] | a[1:-1, :-2] | a[1:-1, 2:]
    out = px.copy()
    out[near & (px[..., 3] == 0)] = OUTLINE
    return Image.fromarray(out, "RGBA")


def sheet(d):
    shapes = [d["art"]] + ([d["golpe"]] if "golpe" in d else [])
    out = Image.new("RGBA", (SIZE * COLUMNS, SIZE * TURNS // COLUMNS * len(shapes)))
    for s, art in enumerate(shapes):
        for i in range(TURNS):
            k = i + s * TURNS
            out.paste(outline(raster(art, i * 360 / TURNS)), (k % COLUMNS * SIZE, k // COLUMNS * SIZE))
    return out


def icon(d):
    """16x16 na diagonal, com o cabo embaixo à esquerda. Arma comprida mostra a ponta e perde parte do cabo."""
    art = d.get("icone", d["art"])
    c = math.sqrt(.5)
    spin = [((x + y) * c, (y - x) * c) for _, pts in art for x, y in pts]
    x0, x1, y0, y1 = min(p[0] for p in spin), max(p[0] for p in spin), min(p[1] for p in spin), max(p[1] for p in spin)
    scale = max(d.get("zoom", .72), min(1, 14 / max(x1 - x0, y1 - y0)))
    wide, tall = (x1 - x0) * scale, (y1 - y0) * scale
    at = (15 - x1 * scale if wide > 14 else 8 - (x0 + x1) / 2 * scale, 1 - y0 * scale if tall > 14 else 8 - (y0 + y1) / 2 * scale)
    px = raster(art, -45, 16, scale, at)
    px[0], px[-1], px[:, 0], px[:, -1] = 0, 0, 0, 0
    return outline(px)


def main():
    asked = sys.argv[1:] or list(W)
    for name in asked:
        save_png(sheet(W[name]), OUT / f"golpe/{name}.png")
        save_png(icon(W[name]), OUT / f"mao/{name}.png")
    preview([(name, icon(d)) for name, d in W.items()], ROOT / "docs/img/armas_corpo_x4.png", 11)


if __name__ == "__main__":
    main()
