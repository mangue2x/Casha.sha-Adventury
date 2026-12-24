"""Formas do Estouro da Horda (Lobisomem, Gorila e Sapo), a corrida de quatro, o
retrato, o ícone do poder e os efeitos do Cachorro Ouvido.
Cada corpo é montado com volumes: elipses e membros com luz do alto à esquerda.
Uso: python tools/sprites/gen_cachorro_formas.py [pasta]; sem a pasta, troca a arte do jogo.
"""
import math
import sys
from pathlib import Path

from PIL import Image

from sprite_utils import ROOT, save_png

LINE = "#1b1424"


def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


# Da luz para a sombra.
FUR = [rgb(c) for c in ("#8d93b8", "#5f6590", "#434468", "#2e2a48")]
BELLY = [rgb(c) for c in ("#d8d3e0", "#b3aac4", "#8a7f9f", "#665c7c")]
MANE = [rgb(c) for c in ("#6a6f9c", "#454770", "#322f50", "#231f3a")]
APE = [rgb(c) for c in ("#a8683e", "#7c4630", "#5a2f2a", "#3e2026")]
SKIN = [rgb(c) for c in ("#f4c48c", "#d99a62", "#b06f48", "#7e4a38")]
SILVER = [rgb(c) for c in ("#f1e6d4", "#cdbda8", "#a08d80", "#74635e")]
FROG = [rgb(c) for c in ("#b8f06a", "#74cf48", "#3f9c40", "#28683a")]
CREAM = [rgb(c) for c in ("#fff6d0", "#f4e09a", "#d2b468", "#9a7f4a")]
COAT = [rgb(c) for c in ("#f8c878", "#e39a48", "#b3672d", "#7c3f28")]
WHITE = [rgb(c) for c in ("#ffffff", "#fff1d6", "#dcc3a2", "#b0967e")]
SCARF = [rgb(c) for c in ("#74c25e", "#4a9a48", "#2f6a34", "#2f6a34")]


class Canvas:
    def __init__(self, width, height=0):
        self.img = Image.new("RGBA", (width, height or width))

    def dot(self, x, y, color):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.img.width and 0 <= y < self.img.height:
            self.img.putpixel((x, y), rgb(color) if isinstance(color, str) else color)

    def dots(self, points, color):
        for x, y in points:
            self.dot(x, y, color)

    def blob(self, cx, cy, rx, ry, ramp, shade=0.0, edge=True, tuft=0):
        """Elipse com luz do alto à esquerda. `edge` separa a peça do que está
        atrás com o tom mais escuro; `tuft` deixa a borda de pelo irregular."""
        done = {}
        for y in range(int(cy - ry - 2), int(cy + ry + 3)):
            for x in range(int(cx - rx - 2), int(cx + rx + 3)):
                u, v = (x - cx) / rx, (y - cy) / ry
                angle = math.atan2(v, u)
                limit = 1.0 + (0.16 if tuft and int((angle + math.pi) * tuft / math.tau) % 2 else 0.0)
                far = math.hypot(u, v)
                if far > limit:
                    continue
                light = -(u * 0.55 + v * 0.75) - shade
                tone = 0 if light > 0.52 else (1 if light > -0.18 else (2 if light > -0.72 else 3))
                done[(x, y)] = tone
        for (x, y), tone in done.items():
            rim = edge and any((x + a, y + b) not in done for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            inside = rim and 0 <= x < self.img.width and 0 <= y < self.img.height and self.img.getpixel((x, y))[3] > 0
            self.dot(x, y, ramp[3] if inside and (x > cx or y > cy) else ramp[tone])

    def limb(self, points, r0, r1, ramp, shade=0.0):
        """Membro que passa pelos pontos e afina de r0 a r1."""
        done = {}
        parts = len(points) - 1
        for part in range(parts):
            (x0, y0), (x1, y1) = points[part], points[part + 1]
            for i in range(13):
                t = i / 12
                k = (part + t) / parts
                cx, cy, r = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * k
                for y in range(int(cy - r - 1), int(cy + r + 2)):
                    for x in range(int(cx - r - 1), int(cx + r + 2)):
                        far = math.hypot(x - cx, y - cy)
                        if far <= r + 0.2 and (done.get((x, y), (9,))[0] > far):
                            light = -((x - cx) * 0.6 + (y - cy) * 0.5) / max(r, 1) - shade
                            done[(x, y)] = (far, 0 if light > 0.6 else (1 if light > -0.25 else 2))
        for (x, y), (_far, tone) in done.items():
            rim = any((x + a, y + b) not in done for a, b in ((1, 0), (0, 1), (-1, 0)))
            inside = rim and 0 <= x < self.img.width and 0 <= y < self.img.height and self.img.getpixel((x, y))[3] > 0
            self.dot(x, y, ramp[3] if inside else ramp[tone])

    def tri(self, a, b, c, color):
        def side(p, q, r):
            return (p[0] - r[0]) * (q[1] - r[1]) - (q[0] - r[0]) * (p[1] - r[1])
        for y in range(int(min(a[1], b[1], c[1])), int(max(a[1], b[1], c[1])) + 1):
            for x in range(int(min(a[0], b[0], c[0])), int(max(a[0], b[0], c[0])) + 1):
                s = [side((x, y), a, b), side((x, y), b, c), side((x, y), c, a)]
                if not (min(s) < -0.01 and max(s) > 0.01):
                    self.dot(x, y, color)

    def outline(self):
        src = self.img.copy()
        w, h = src.size
        solid = lambda x, y: 0 <= x < w and 0 <= y < h and src.getpixel((x, y))[3] > 0
        for y in range(h):
            for x in range(w):
                if not solid(x, y) and any(solid(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    self.dot(x, y, LINE)
        return self.img


# Passo de cada coluna: parado (2), andando (4) e atacando (3).
# (altura do corpo, perna esquerda, perna direita, braço)
STEPS = [(0, 0, 0, 0), (1, 0, 0, 0), (0, 2, 0, 2), (1, 0, 0, 0), (0, 0, 2, -2), (1, 0, 0, 0), (-1, 0, 0, 0), (1, 1, 0, 0), (0, 0, 0, 0)]


def claws(c, x, y, way, color="#fff6e0"):
    for i in (-2, 0, 2):
        c.dot(x + i, y, color)
        c.dot(x + i + (way if i else 0), y + 1, color)


# --- Lobisomem, 40x40


def wolf(view, col):
    c = Canvas(40)
    bob, left, right, arm = STEPS[col]
    hit = col - 6  # 0 recolhe, 1 golpeia, 2 volta
    if view == "side":
        cx, y = 18 + (2 if hit == 1 else 0), bob
        c.limb([(cx - 6, 25 + y), (cx - 13, 24 + y - bob * 2), (cx - 16, 17 + y + bob * 2)], 2.6, 1.2, FUR, 0.3)  # cauda
        c.limb([(cx - 1, 27 + y), (cx + 3 - left * 2, 31), (cx + 1 + arm * 1.5, 37)], 3, 1.8, MANE, 0.3)
        c.limb([(cx + 1 + arm * 1.5, 37), (cx + 4 + arm * 1.5, 37)], 1.6, 1.4, MANE)
        far = {0: (cx + 8, 14 + y), 1: (cx + 13, 27 + y)}.get(hit, (cx + 7 + arm, 28 + y))
        c.limb([(cx + 4, 17 + y), (cx + 8, 22 + y), far], 2.6, 2, MANE, 0.3)
        c.blob(cx - 2, 25 + y, 5.5, 6, FUR, tuft=14)
        c.limb([(cx - 3, 28 + y), (cx - 1 + left, 32), (cx - 5 - arm * 1.5, 37)], 4, 2, FUR)
        c.limb([(cx - 5 - arm * 1.5, 37), (cx - 1 - arm * 1.5, 37)], 1.8, 1.5, FUR)
        c.dots([(cx - arm * 1.5, 38), (cx + 2 - arm * 1.5, 38)], "#fff6e0")
        c.blob(cx + 1, 18 + y, 8, 7, FUR, tuft=18)
        c.blob(cx + 5, 21 + y, 3.5, 4.5, BELLY, edge=False)
        c.blob(cx, 13 + y, 6.5, 5.5, MANE, tuft=16)
        hx, hy = cx + 7 + (1 if hit == 1 else 0), 11 + y
        c.tri((hx - 6, hy - 3), (hx - 5, hy - 9), (hx - 1, hy - 4), FUR[2])
        c.tri((hx - 2, hy - 3), (hx, hy - 9), (hx + 2, hy - 3), FUR[1])
        c.dots([(hx, hy - 6), (hx, hy - 5), (hx, hy - 4)], "#c8707c")
        c.blob(hx, hy, 5.2, 4.6, FUR)
        c.limb([(hx + 3, hy + 1), (hx + 9, hy + 1.5)], 2.5, 1.6, BELLY)
        c.dots([(hx + 10, hy), (hx + 10, hy + 1), (hx + 9, hy)], LINE)
        mouth = 2 if hit in (0, 1) else 0
        for i in range(6):
            c.dot(hx + 4 + i, hy + 3 + (0 if i else -1), LINE)
            if mouth:
                c.dot(hx + 3 + i, hy + 4, "#a02848")
                c.dot(hx + 3 + i, hy + 5, FUR[1])
        c.dots([(hx + 6, hy + 4), (hx + 8, hy + 4)], "#ffffff")
        c.dots([(hx + 2, hy - 1), (hx + 3, hy - 1)], "#ffe14a")
        c.dots([(hx + 3, hy), ], "#ff6a2a")
        c.dots([(hx + 1, hy - 2), (hx + 2, hy - 2), (hx + 3, hy - 2)], LINE)
        near = {0: [(cx - 6, 14 + y), (cx - 9, 7 + y)], 1: [(cx + 6, 21 + y), (cx + 14, 22 + y)], 2: [(cx + 2, 25 + y), (cx + 8, 29 + y)]}.get(
            hit, [(cx - 2 - arm / 2, 24 + y), (cx + 1 - arm * 1.5, 30 + y)])
        c.limb([(cx - 1, 16 + y)] + near, 3.6, 2.6, FUR)
        px, py = near[-1]
        c.blob(px, py, 2.8, 2.6, MANE)
        if hit == 1:
            c.dots([(px + 3, py - 2), (px + 4, py - 2), (px + 3, py), (px + 4, py), (px + 5, py), (px + 3, py + 2), (px + 4, py + 2)], "#fff6e0")
        elif hit == 0:
            c.dots([(px - 2, py - 3), (px, py - 4), (px + 2, py - 3), (px - 2, py - 4), (px + 2, py - 4)], "#fff6e0")
        else:
            claws(c, px, py + 3, 1)
        return c.outline()
    back = view == "up"
    cx, y = 20, bob
    tail = [(cx + 4, 28 + y), (cx + 12, 28 + y), (cx + 15 - bob, 20 + y + bob * 2)]
    if not back:
        c.limb(tail, 2.6, 1.2, MANE)
    for way, lift in ((-1, left), (1, right)):
        c.limb([(cx + way * 4, 27 + y), (cx + way * 6, 31 - lift), (cx + way * 5, 36 - lift)], 3.6, 2, FUR, 0.2 if way > 0 else 0)
        c.blob(cx + way * 5.5, 37 - lift, 3, 1.6, MANE)
        if not back:
            claws(c, cx + way * 5.5, 38 - lift, 0)
    c.blob(cx, 25 + y, 6, 6, FUR, tuft=12)
    c.blob(cx, 18 + y, 9.5, 7, FUR, tuft=20)
    if not back:
        c.blob(cx, 22 + y, 4.5, 6, BELLY, edge=False, tuft=12)
    for way in (-1, 1):
        swing = arm * way
        hands = [(cx + way * 11.5, 23 + y), (cx + way * 11.5, 29 + y - swing)]
        if way == 1 and hit == 0:
            hands = [(cx + 13, 13 + y), (cx + 14, 6 + y)]
        elif way == 1 and hit == 1:
            hands = [(cx + 9, 23 + y), (cx + 1, 29 + y)] if not back else [(cx + 11, 10 + y), (cx + 4, 3 + y)]
        elif way == -1 and hit == 1:
            hands = [(cx - 13, 18 + y), (cx - 16, 23 + y)]
        c.limb([(cx + way * 8.5, 16 + y)] + hands, 3.7, 2.5, FUR, 0.25 if way > 0 else 0)
        px, py = hands[-1]
        c.blob(px, py, 2.9, 2.5, MANE)
        if py < 14:
            c.dots([(px - 2, py - 3), (px, py - 3), (px + 2, py - 3), (px - 2, py - 4), (px, py - 4), (px + 2, py - 4)], "#fff6e0")
        else:
            claws(c, px, py + 3, way)
    hx, hy = cx, 12 + y + (1 if hit == 1 else 0)
    c.blob(hx, hy + 3, 8, 5.5, MANE, tuft=18)
    for way in (-1, 1):
        c.tri((hx + way * 2, hy - 4), (hx + way * 7, hy - 10), (hx + way * 7, hy - 1), FUR[1] if way < 0 else FUR[2])
        if not back:
            c.tri((hx + way * 4, hy - 4), (hx + way * 6, hy - 8), (hx + way * 6, hy - 3), "#c8707c")
    c.blob(hx, hy, 6.5, 5.6, FUR)
    if back:
        c.dots([(hx - 1, hy - 3), (hx, hy - 1), (hx + 1, hy + 1), (hx - 1, hy + 2)], FUR[2])
        c.limb([(cx, 28 + y), (cx + 3 + bob, 32 + y), (cx + 6 - bob, 27 + y)], 2.8, 1.4, MANE)
        return c.outline()
    c.blob(hx, hy + 3.5, 3.6, 3, BELLY)
    for way in (-1, 1):
        c.dots([(hx + way * 3, hy - 1), (hx + way * 4, hy - 1)], "#ffe14a")
        c.dot(hx + way * 3, hy, "#ff6a2a")
        c.dots([(hx + way * 2, hy - 1), (hx + way * 3, hy - 2), (hx + way * 4, hy - 2), (hx + way * 5, hy - 3)], LINE)
    c.dots([(hx - 1, hy + 1), (hx, hy + 1), (hx + 1, hy + 1), (hx, hy + 2)], LINE)
    wide = 3 if hit in (0, 1) else 1
    for row in range(wide):
        for x in range(-2, 3):
            c.dot(hx + x, hy + 4 + row, "#a02848" if row or wide == 1 else LINE)
    c.dots([(hx - 2, hy + 4), (hx + 2, hy + 4)] + ([(hx - 1, hy + 6), (hx + 1, hy + 6), (hx - 2, hy + 5), (hx + 2, hy + 5)] if wide > 1 else []), "#ffffff")
    return c.outline()


# --- Gorila, 40x40


def ape(view, col):
    c = Canvas(40)
    bob, left, right, arm = STEPS[col]
    hit = col - 6
    if view == "side":
        cx, y = 17 + (2 if hit == 1 else 0), bob
        front = {0: [(cx + 12, 10 + y), (cx + 9, 4 + y)], 1: [(cx + 14, 25), (cx + 17, 34)], 2: [(cx + 12, 27), (cx + 14, 34)]}.get(
            hit, [(cx + 10 + arm, 26 + y), (cx + 10 + arm * 1.5, 35)])
        c.limb([(cx + 6, 17 + y)] + front, 4, 3, APE, 0.45)
        c.blob(front[-1][0], front[-1][1], 3.4, 3, SKIN, 0.4)
        c.limb([(cx - 5, 28 + y), (cx - 3 + arm, 33), (cx - 3 + arm * 1.5, 36)], 4, 3, APE, 0.5)
        c.blob(cx - 5, 26 + y, 7, 7, APE)
        c.limb([(cx - 7, 29 + y), (cx - 5 - arm, 33), (cx - 7 - arm * 1.5, 36)], 4.6, 3.2, APE)
        c.blob(cx - 5 - arm * 1.5, 37, 4, 1.8, SKIN, 0.2)
        c.blob(cx, 19 + y, 11, 9, APE)
        c.blob(cx - 4, 15 + y, 7.5, 4.6, SILVER, edge=False, tuft=16)  # costas prateadas
        hx, hy = cx + 10, 11 + y + (1 if hit == 1 else 0)
        c.blob(hx - 1, hy - 3, 5.5, 5, APE)
        c.blob(hx, hy, 6, 6, APE)
        c.blob(hx + 3, hy + 1.5, 3.8, 4.2, SKIN)
        c.blob(hx + 5, hy + 3, 3, 2.4, SKIN)
        c.dots([(hx + i, hy - 2) for i in range(1, 7)], APE[3])
        c.dots([(hx + 3, hy - 1), (hx + 4, hy - 1)], "#ffcb54" if hit in (0, 1) else "#fff6e0")
        c.dot(hx + 4, hy - 1, LINE)
        c.dot(hx + 7, hy + 1, LINE)
        for i in range(4):
            c.dot(hx + 4 + i, hy + 4, LINE)
        if hit in (0, 1):
            c.dots([(hx + 4 + i, hy + 5) for i in range(3)], "#ffffff")
        c.blob(hx - 3, hy, 1.8, 2, SKIN)
        near = {0: [(cx - 3, 8 + y), (cx + 2, 2 + y)], 1: [(cx + 8, 24), (cx + 12, 34)], 2: [(cx + 4, 27), (cx + 7, 34)]}.get(
            hit, [(cx + 2 - arm, 26 + y), (cx + 3 - arm * 1.5, 35)])
        c.limb([(cx + 1, 17 + y)] + near, 5, 3.6, APE)
        c.blob(near[-1][0], near[-1][1] + (0 if hit else 0), 3.8, 3.2, SKIN)
        c.dots([(near[-1][0] - 1, near[-1][1] + 1), (near[-1][0] + 1, near[-1][1] + 1)], SKIN[3])
        return c.outline()
    back = view == "up"
    cx, y = 20, bob
    for way, lift in ((-1, left), (1, right)):
        c.limb([(cx + way * 5, 28 + y), (cx + way * 7, 33 - lift), (cx + way * 6, 36 - lift)], 4.4, 3, APE, 0.2 if way > 0 else 0)
        c.blob(cx + way * 7, 37 - lift, 3.8, 1.8, SKIN)
    c.blob(cx, 26 + y, 9, 7.5, APE)
    c.blob(cx, 18 + y, 12, 8, APE)
    if back:
        c.blob(cx, 20 + y, 7.5, 7.5, SILVER, edge=False, tuft=18)
        c.dots([(cx, 15 + y + i * 2) for i in range(6)], SILVER[2])
    else:
        c.blob(cx - 4.3, 19 + y, 4.8, 3.8, SKIN)
        c.blob(cx + 4.3, 19 + y, 4.8, 3.8, SKIN, 0.15)
        c.blob(cx, 26 + y, 6, 5, SKIN, 0.1, edge=False)
        c.dots([(cx, 23 + y + i) for i in range(6)] + [(cx - 3, 26 + y), (cx + 3, 26 + y), (cx - 2, 26 + y), (cx + 2, 26 + y)], SKIN[2])
    for way in (-1, 1):
        swing = arm * way
        hands = [(cx + way * 15, 24 + y), (cx + way * 14.5, 33 - max(0, swing))]
        if hit == 0:
            hands = [(cx + way * 15, 9 + y), (cx + way * 9, 3 + y)]
        elif hit == 1:
            hands = [(cx + way * 13, 25 + y), (cx + way * 6, 34)]
        c.limb([(cx + way * 10.5, 16 + y)] + hands, 4.8, 3.4, APE, 0.25 if way > 0 else 0)
        px, py = hands[-1]
        c.blob(px, py, 3.8, 3.2, SKIN if not back or hit == 0 else APE, 0.2 if way > 0 else 0)
        if not back:
            c.dots([(px - 1, py + 1), (px + 1, py + 1)], SKIN[3])
    hx, hy = cx, 10 + y + (2 if hit == 1 else 0)
    c.blob(hx, hy - 4, 5, 4.5, APE)
    c.blob(hx, hy, 7, 6, APE)
    if back:
        c.dots([(hx - 1, hy - 5), (hx, hy - 4), (hx + 1, hy - 3)], APE[2])
        return c.outline()
    for way in (-1, 1):
        c.blob(hx + way * 7, hy, 1.7, 2, SKIN)
    c.blob(hx, hy + 0.5, 5, 4, SKIN)
    c.blob(hx, hy + 3.5, 4.6, 3, SKIN)
    c.dots([(hx + i, hy - 2) for i in range(-5, 6)] + [(hx + i, hy - 3) for i in (-4, -3, 3, 4)], APE[3])
    for way in (-1, 1):
        c.dots([(hx + way * 2, hy - 1), (hx + way * 3, hy - 1)], "#ffcb54" if hit in (0, 1) else "#fff6e0")
        c.dot(hx + way * 2, hy - 1, LINE)
    c.dots([(hx - 1, hy + 2), (hx + 1, hy + 2)], LINE)
    c.dots([(hx + i, hy + 4) for i in range(-3, 4)], LINE)
    if hit in (0, 1):
        c.dots([(hx + i, hy + 5) for i in range(-2, 3)], "#ffffff")
        c.dots([(hx - 3, hy + 5), (hx + 3, hy + 5)] + [(hx + i, hy + 6) for i in range(-2, 3)], LINE)
    return c.outline()


# --- Sapo, 16x16


def frog(view, col):
    c = Canvas(16)
    bob, left, right, arm = STEPS[col]
    hop = -2 if col in (2, 4) else 0
    hit = col - 6
    y = hop + (1 if bob > 0 else 0)
    if view == "side":
        c.limb([(5, 11 + y), (2, 12 + y), (4 if not hop else 1, 14 + y)], 2, 1, FROG, 0.4)
        c.blob(7, 10 + y, 5, 3.8, FROG)
        c.blob(9, 11.5 + y, 3.2, 2, CREAM, edge=False)
        c.limb([(10, 11 + y), (11, 14 + y)], 1, 0.8, FROG)
        c.blob(10, 7 + y, 3.6, 2.6, FROG)
        c.blob(9.5, 4 + y, 1.6, 1.6, WHITE)
        c.dot(10, 4 + y, LINE)
        c.dots([(10, 8 + y), (11, 8 + y), (12, 8 + y), (13, 8 + y)], FROG[3])
        if hit == 1:
            c.dots([(12, 8 + y), (13, 8 + y), (14, 8 + y), (15, 8 + y)], "#e4546e")
        c.dots([(5, 8 + y), (3, 10 + y)], FROG[2])
        return c.outline()
    for way in (-1, 1):
        c.limb([(7.5 + way * 3.5, 11 + y), (7.5 + way * 5.5, 13 + y), (7.5 + way * 5, 14 + y)], 1.6, 1, FROG, 0.2)
    c.blob(7.5, 10.5 + y, 4.8, 3.6, FROG)
    if view == "down":
        c.blob(7.5, 12 + y, 3.4, 2.2, CREAM, edge=False)
    c.blob(7.5, 7.5 + y, 5.4, 2.8, FROG)
    for x in (4, 11):
        c.blob(x, 4.5 + y, 1.7, 1.7, FROG if view == "up" else WHITE)
        if view == "down":
            c.dots([(x, 5 + y), (x, 4 + y)], LINE)
    if view == "down":
        c.dots([(4 + i, 8 + y) for i in range(8)], FROG[3])
        c.dots([(3, 8 + y), (12, 8 + y)], "#f08aa8")
        if hit == 1:
            c.dots([(7, 9 + y), (8, 9 + y), (7, 10 + y), (8, 10 + y), (7, 11 + y), (8, 11 + y)], "#e4546e")
    else:
        c.dots([(6, 9 + y), (9, 10 + y), (7, 11 + y), (10, 8 + y)], FROG[2])
    return c.outline()


def flip(img):
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def body_sheet(draw, side):
    out = Image.new("RGBA", (side * 9, side * 4))
    for col in range(9):
        right = draw("side", col)
        for row, frame in enumerate([draw("down", col), draw("up", col), right, flip(right)]):
            out.paste(frame, (col * side, row * side))
    return out


# --- Corrida de quatro, 24x16: 6 colunas


def run(view, col):
    c = Canvas(24, 16)
    still = col < 2
    y = [0, 1, 0, -1, 0, 1][col]
    spread = [0, 0, 3, 1, -2, 0][col]
    if view == "side":
        c.limb([(5, 8 + y), (2, 6 + y), (1, 4 + y + (0 if still else 1))], 1.4, 0.8, COAT)
        for x, way, shade in ((6, -1, 0.6), (15, 1, 0.6), (8, -1, 0), (13, 1, 0)):
            foot = x + way * spread + (0 if shade == 0 else (0 if still else -way * 2))
            c.limb([(x, 10 + y), (foot, 14 if still or spread <= 0 else 13)], 1.5, 0.9, COAT, shade)
            c.dot(foot, 14 if still or spread <= 0 else 13, WHITE[1])
        c.blob(10, 9 + y, 6, 3.2, COAT)
        c.blob(11, 11 + y, 4, 1.4, WHITE, edge=False)
        c.limb([(14, 6 + y), (15, 10 + y)], 1.6, 1.4, SCARF)
        c.blob(17, 6 + y, 3.6, 3.4, COAT)
        c.limb([(19, 7 + y), (21, 7.5 + y)], 1.5, 1.2, WHITE)
        c.dot(22, 7 + y, LINE)
        ear = (12, 3) if not still else (14, 0)
        c.tri((14, 4 + y), (ear[0], ear[1] + y), (17, 3 + y), COAT[3])
        c.dot(18, 5 + y, LINE)
        c.dot(18, 6 + y, LINE)
        c.dot(20, 9 + y, "#e4546e")
        return c.outline()
    step = spread
    for way in (-1, 1):
        c.limb([(11.5 + way * 3.5, 11 + y), (11.5 + way * 4.5, 14 - (1 if step * way > 0 else 0))], 1.6, 1.1, COAT, 0.2)
        c.dot(11.5 + way * 4.5, 14 - (1 if step * way > 0 else 0), WHITE[1])
    c.blob(11.5, 9.5 + y, 4.8, 3.6, COAT)
    if view == "up":
        c.blob(11.5, 5.5 + y, 4.2, 3.2, COAT)
        c.limb([(11.5, 9 + y), (13 + step * 0.4, 6 + y)], 1.3, 0.8, WHITE)
    else:
        c.limb([(8, 10.5 + y), (15, 10.5 + y)], 1.2, 1.2, SCARF)
        c.blob(11.5, 6.5 + y, 4.8, 4, COAT)
        c.blob(11.5, 8.5 + y, 2.6, 1.8, WHITE, edge=False)
        c.dots([(11, 8 + y), (12, 8 + y)], LINE)
        c.dots([(8.6, 5 + y), (8.6, 6 + y), (14.6, 5 + y), (14.6, 6 + y)], LINE)
        c.dots([(11, 10 + y), (12, 10 + y)], "#e4546e")
    lift = 0 if still else 1
    c.tri((9, 2 + y), (4, 1 + y - lift), (7, 6 + y), COAT[3])
    c.tri((14, 2 + y), (19, 2 + y - lift), (16, 6 + y), COAT[3])
    return c.outline()


def run_sheet():
    out = Image.new("RGBA", (144, 64))
    for col in range(6):
        right = run("side", col)
        for row, frame in enumerate([run("down", col), run("up", col), right, flip(right)]):
            out.paste(frame, (col * 24, row * 16))
    return out


# --- Retrato e ícone


def portrait():
    c = Canvas(32)
    c.blob(16, 31, 12, 7, COAT)
    c.blob(16, 31, 6, 6, WHITE, edge=False)
    c.limb([(7, 26), (16, 28), (25, 26)], 2.6, 2.6, SCARF)
    c.blob(16, 29, 1.6, 1.6, [rgb("#fff3b0"), rgb("#ffcb54"), rgb("#c88a2c"), rgb("#8a5420")])
    c.tri((5, 13), (3, 0), (13, 6), COAT[1])
    c.tri((6, 11), (5, 3), (11, 7), "#f0a08c")
    c.dots([(3, 1), (4, 1), (4, 2), (3, 2), (3, 3), (4, 3)], COAT[3])
    c.blob(16, 15, 11, 10, COAT)
    c.limb([(22, 7), (28, 7), (29, 14)], 3.2, 2.4, [COAT[2], COAT[3], COAT[3], rgb("#5a2c20")])
    c.limb([(16, 6), (16, 14)], 1.4, 2.2, WHITE)
    c.blob(16, 19, 6.8, 5, WHITE)
    for x in (10, 22):
        for y in range(12, 16):
            for i in range(2):
                c.dot(x + i - (1 if x > 16 else 0), y, LINE)
        c.dot(x - (1 if x > 16 else 0), 12, "#ffffff")
        c.dots([(x - 1, 9), (x, 9), (x + 1, 9)], COAT[2])
    c.dots([(7, 18), (8, 18), (7, 19), (8, 19), (24, 18), (25, 18), (24, 19), (25, 19)], "#f08aa8")
    c.blob(16, 16.5, 2.4, 1.6, [rgb("#5a4a6a"), rgb(LINE), rgb(LINE), rgb(LINE)])
    c.dots([(16, 18), (16, 19), (12, 20), (13, 21), (14, 21), (15, 20), (17, 20), (18, 21), (19, 21), (20, 20)], LINE)
    c.dots([(15, 21), (16, 21), (17, 21), (15, 22), (16, 22), (17, 22), (15, 23), (16, 23), (17, 23), (16, 24)], "#e4546e")
    c.dots([(16, 22), (16, 23)], "#b83a58")
    c.dots([(14, 22), (18, 22), (14, 23), (18, 23), (15, 24), (17, 24), (16, 25)], LINE)
    return c.outline()


def icon():
    """Marca de três garras sobre uma pata."""
    c = Canvas(16)
    c.blob(7, 10.5, 4.3, 3.4, COAT)
    for x, y in ((2.5, 6.5), (6, 3.5), (10, 4)):
        c.blob(x, y, 1.6, 1.8, COAT)
    c.outline()
    for i in range(3):
        for k in range(7):
            x, y = 14 - k + i * 0 - (2 - i) * 2 + 2, 5 + k + i * 2 - 2
            c.dot(x, y, "#ffffff" if 1 <= k <= 5 else "#ff8a3c")
            c.dot(x + 1, y, "#ff8a3c")
    return c.img


# --- Efeitos: uma linha de quadros, virados para a direita


def slash():
    """Três garras que cortam o ar. 5 quadros de 72x72; o centro é o corpo."""
    out = Image.new("RGBA", (360, 72))
    for f in range(5):
        c = Canvas(72)
        for n, radius in enumerate((19, 25, 31)):
            head = [-20, 25, 60, 66, 68][f]
            tail = [-62, -62, -30, 15, 45][f]
            for a in range(tail * 4, head * 4):
                deg = a / 4 + (n - 1) * 5
                along = (deg - tail) / max(1, head - tail)
                wide = 2.7 * math.sin(math.pi * min(1, max(0, along)) * 0.9 + 0.1) * (1 if f < 3 else 0.6)
                for k in range(-3, 4):
                    if abs(k) <= wide:
                        r = radius + k * 0.7
                        color = "#ffffff" if abs(k) < 1 and along > 0.35 else ("#c9d4ff" if along > 0.3 else "#7d86d8")
                        c.dot(36 + math.cos(math.radians(deg)) * r, 36 + math.sin(math.radians(deg)) * r, color)
        out.paste(c.img, (f * 72, 0))
    return out


def quake():
    """Tremor do Gorila: rachaduras, pedras e poeira. 6 quadros de 96x64."""
    out = Image.new("RGBA", (96 * 6, 64))
    for f in range(6):
        c = Canvas(96, 64)
        grow = [0.35, 0.7, 0.95, 1.0, 1.0, 1.0][f]
        for n in range(9):
            angle = n * math.tau / 9 + 0.25
            x, y = 48.0, 32.0
            length = (30 + n * 5 % 13) * grow
            for i in range(int(length)):
                bend = math.sin(i * 0.55 + n * 2.3) * 0.75
                x += math.cos(angle + bend)
                y += math.sin(angle + bend) * 0.62
                if f == 5 and (i + n) % 2:
                    continue
                c.dot(x, y, "#ffb04a" if f < 2 and i < length * 0.7 else "#2e1d22")
                if i < length * 0.55:
                    c.dot(x, y + 1, "#ff6a2a" if f < 2 else "#4a3030")
        ring = [14, 26, 36, 42, 45, 46][f]
        if f < 5:
            for n in range(26):
                a = n * math.tau / 26 + f * 0.1
                size = [2.4, 3.4, 3.4, 2.6, 1.5][f] * (0.7 + (n * 7 % 5) / 8)
                c.blob(48 + math.cos(a) * ring, 32 + math.sin(a) * ring * 0.6 - f, size, size * 0.8,
                       [rgb("#f1e0c4"), rgb("#d2b896"), rgb("#a98a70"), rgb("#80644f")], edge=False)
            for n in range(10):
                a = n * math.tau / 10 + 0.4
                up = [5, 11, 13, 9, 2][f]
                px, py = 48 + math.cos(a) * ring * 0.62, 32 + math.sin(a) * ring * 0.36 - up
                for dx, dy, color in ((0, 0, "#b8a08a"), (1, 0, "#8c7462"), (0, 1, "#8c7462"), (1, 1, "#54403c")):
                    c.dot(px + dx, py + dy, color)
        out.paste(c.img, (f * 96, 0))
    return out


def roar():
    """Fumaça da transformação, que abre e some. 6 quadros de 48x48."""
    out = Image.new("RGBA", (288, 48))
    ramp = [rgb("#ffffff"), rgb("#f6ead6"), rgb("#dcc6aa"), rgb("#b89a84")]
    for f in range(6):
        c = Canvas(48)
        far = [4, 9, 13, 16, 18, 19][f]
        size = [8, 9, 8, 6, 4, 2][f]
        for n in range(9):
            a = n * math.tau / 9 + 0.3 * f
            c.blob(24 + math.cos(a) * far, 26 + math.sin(a) * far * 0.85 - f, size * (0.75 + n % 3 * 0.15), size * (0.75 + n % 3 * 0.15), ramp)
        if f < 2:
            c.blob(24, 25, 10, 10, ramp, edge=False)
        out.paste(c.img, (f * 48, 0))
    return out


if __name__ == "__main__":
    for name, image in {
        "lobisomem": body_sheet(wolf, 40), "gorila": body_sheet(ape, 40), "sapo": body_sheet(frog, 16), "estouro": run_sheet(),
        "peludinho_retrato": portrait(), "poder_peludinho": icon(),
        "garras": slash(), "tremor": quake(), "estouro_fumaca": roar(),
    }.items():
        place = "assets/ui" if name.startswith("poder_") else "assets/characters" if name.startswith("peludinho") \
            else "assets/effects" if name in ("garras", "tremor", "estouro_fumaca") else "assets/characters/formas"
        save_png(image, (Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / place) / (name + ".png"))
