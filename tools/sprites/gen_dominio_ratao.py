"""Peste Negra: sala dentro do queijo mofado, ratos, ratoeira, enxurrada e a Carroça da Peste.

python tools/sprites/gen_dominio_ratao.py
"""
from dominio_base import *

SL0, SL1, SL2, SL3 = "#1f3a1c", "#3c7a25", "#74c436", "#c9ff6b"
LAMP, GLOW, BONE, RED = "#ffb13d", "#ffe9a0", "#e8dcc0", "#d8353f"
GOLD, BLACK = "#ffcf4a", "#0a070d"
CHEESE = ("#b86f1c", "#f0b52e", "#ffe37a")
MOLD = (("#1f5a52", "#3b8f7c", "#79cfa8", "#dcffe6"), ("#3c4f8a", "#5f7fc4", "#9fc2f0", "#f0f8ff"), ("#4d7a24", "#7cb03a", "#b8e264", "#f6ffc8"))
K = Kit("ratao")


# ---- sala ---------------------------------------------------------------
def speck(p, r, colors, n, long=3):
    for _ in range(n):
        x, y = r.randrange(16), r.randrange(16)
        p.line(r.choice(colors), (x, y), (x + r.randrange(long), y))


def floor(i):
    p, r = Pixel(16), Random(i)
    p.box("#f2c04c", 0, 0, 15, 15); speck(p, r, ("#f7cd62", "#eab441"), 7, 5)
    if i % 4 == 1:
        x, y, w = r.randrange(1, 6), r.randrange(1, 6), r.randrange(5, 9)
        p.oval("#fbe08a", x, y + 1, x + w, y + w * .7 + 1); p.oval("#b97a24", x, y, x + w, y + w * .7); p.oval("#9a5f1c", x + 1, y, x + w - 1, y + w * .4)
    return p


def roof(i):
    p, r = Pixel(16), Random(i)
    p.box("#a8322c", 0, 0, 15, 15); speck(p, r, ("#b83c33", "#982a28"), 8, 6)
    if i % 2:
        p.oval("#cf5344", 3, 4, 10, 8)
    return p


def wall(i):
    p, r = Pixel(16), Random(i)
    p.box("#c8871f", 0, 0, 15, 15); p.box("#e0a233", 0, 3, 15, 13); p.box("#a8322c", 0, 0, 15, 2); p.line("#e2705a", (0, 0), (15, 0)); speck(p, r, ("#eab441",), 4)
    if i:
        p.oval("#7a4714", 3, 5, 12, 12); p.oval("#5a3210", 4, 5, 11, 9)
    p.line("#fbe08a", (0, 14), (15, 14))
    return p


def drip(i):
    """Buraco da parede com mofo borbulhando."""
    p = wall(1)
    a, b, c, d = MOLD[2]
    h = (0, 1, 2, 3, 3, 2, 1, 0)[i]
    p.oval(a, 4, 8, 11, 12); p.oval(b, 5, 8, 10, 10); p.oval(c, 5 + i % 4, 8 - h, 7 + i % 4, 10 - h)
    p.line(b, (9, 11), (9, 12 + h // 2)); p.dot(d, (6 + i % 3, 9))
    return p


def mold(i):
    """Mofo peludo, bem visível. Três cores, dois quadros cada. 64 por 44."""
    kind, f = divmod(i, 2)
    a, b, c, d = MOLD[kind]
    p, r = Pixel(64, 44), Random(kind + 3)
    blobs = [(32 + r.randrange(-18, 19), 25 + r.randrange(-8, 9), r.randrange(6, 13)) for _ in range(9)] + [(32, 25, 14)]
    for x, y, q in blobs:
        p.oval("#a86a20", x - q - 1, y - q * .6 + 2, x + q + 1, y + q * .6 + 3)
    for k, c0 in ((0, a), (2, b), (5, c)):
        for x, y, q in blobs:
            if q > k + 1:
                p.oval(c0, x - q + k, y - (q - k) * .62 - k * .3, x + q - k * 1.3, y + (q - k) * .62 - k * .5)
    for _ in range(26):
        x, y, q = r.choice(blobs)
        w, z = x + r.randrange(-q, q + 1) * .8, y + r.randrange(-q, q + 1) * .45
        h = 3 + r.randrange(5)
        s = (1 if r.random() > .5 else -1) * f
        p.line(b, (w, z), (w + s, z - h)); p.oval(d, w + s - 1, z - h - 2, w + s + 1, z - h)
    return p


def wall_mold(i):
    a, b, c, d = MOLD[i % 3]
    p, r = Pixel(48, 36), Random(i + 11)
    for n in range(8):
        x, h = 5 + n * 5, r.randrange(8, 26)
        p.oval(a, x - 5, 0, x + 6, h); p.oval(b, x - 4, 0, x + 4, h - 3); p.oval(c, x - 3, 0, x + 1, h - 8)
        p.oval(b, x - 1, h, x + 2, h + 4); p.dot(d, (x - 1, h - 9), (x, h + 1))
    return p


def wedge(i):
    """Caixa da sala: um pedaço de queijo. O segundo quadro já levou uma mordida. 32 por 32."""
    p = Pixel(32)
    a, b, c = CHEESE
    p.poly(c, (2, 14), (20, 4), (30, 13), (8, 20)); p.poly(b, (8, 20), (30, 13), (30, 25), (8, 31)); p.poly(a, (2, 14), (8, 20), (8, 31), (2, 25))
    for x, y, q in ((12, 21, 5), (21, 18, 6), (17, 26, 3), (15, 10, 4)):
        p.oval("#7a4714", x, y, x + q, y + q * .8)
    p.oval(MOLD[0][0], 3, 11, 11, 17); p.oval(MOLD[0][1], 4, 11, 10, 15); p.oval(MOLD[0][2], 5, 11, 8, 13)
    if i:
        for x, y in ((31, 10), (27, 6), (31, 19)):
            p.oval((0, 0, 0, 0), x - 5, y - 5, x + 5, y + 5)
    return p.outline("#3a2410")


# ---- ratos e peste ------------------------------------------------------
def rat(i):
    """Rato da peste, 24 por 16."""
    p = Pixel(24, 16)
    f = tau * i / 4
    b = i % 2
    p.line("#c27a86", (6, 11 - b), (3, 10), (1, 7 + 2 * sin(f)))
    for x, q in ((7, 0), (10, 2), (15, 3), (18, 5)):
        p.line("#c27a86", (x, 12), (x + 2 * sin(f + q), 14))
    p.oval("#4a4552", 5, 4 - b, 18, 13 - b); p.oval("#6c6676", 6, 4 - b, 15, 10 - b); p.oval("#8d8798", 8, 5 - b, 12, 7 - b)
    p.poly("#6c6676", (14, 6 - b), (18, 5 - b), (23, 10 - b), (18, 13 - b), (14, 12 - b))
    p.oval("#c27a86", 13, 2 - b if b == 0 else 1, 17, 6 - b); p.dot("#f0a7b0", (23, 10 - b))
    p.box(SL3, 18, 8 - b, 19, 8 - b)
    for x, y in ((9, 9), (13, 8)):
        p.oval(SL1, x, y - b, x + 2, y + 2 - b); p.dot(SL3, (x, y - b))
    return p.outline("#120d16")


def plague(i):
    """Marca da infecção: três estágios, quatro quadros cada."""
    p = Pixel(16)
    s, f = divmod(i, 4)
    c = (SL2, "#e2c53a", RED)[s]
    p.oval(c, 3, 2, 12, 10); p.box(c, 5, 10, 10, 12)
    p.oval(SL3 if s == 0 else "#ffffff" if s == 2 else GLOW, 4, 3, 7, 6)
    p.box(INK, 5, 6, 6, 7); p.box(INK, 9, 6, 10, 7); p.box(INK, 7, 9, 8, 9)
    for x in (6, 9):
        p.box(INK, x, 11, x, 12)
    p.outline()
    for n in range(s + 1):
        p.dot(c, ((1, 14, 7)[n], (12 - f * 3 + n * 4) % 14))
    return p


def burst(i):
    """Quem morre infectado estoura e passa a peste adiante."""
    p = Pixel(48, 40)
    for n in range(11):
        a = tau * n / 11 + .3
        r = 4 + i * 3.4 + n % 3 * 2
        x, y, q = 24 + r * cos(a), 22 + r * .7 * sin(a) - (5 - abs(i - 2) * 2), max(0, 4.5 - i * .7)
        if q >= 1:
            p.oval(SL0, x - q, y - q, x + q, y + q); p.oval(SL2, x - q + 1, y - q + 1, x + q - 1, y + q - 1); p.dot(SL3, (x - 1, y - 1))
    if i < 3:
        p.oval(SL3, 24 - 7 + i, 20 - 6 + i, 24 + 7 - i, 20 + 6 - i)
    return p


def poof(i):
    p = Pixel(24)
    for n in range(7):
        a, q = tau * n / 7, 3 + i * 1.6
        w = max(0, 4 - i)
        p.oval("#d8d2e0", 12 + q * cos(a) - w, 13 + q * .7 * sin(a) - w - i, 12 + q * cos(a) + w, 13 + q * .7 * sin(a) + w - i)
    return p


def surge(i):
    """Onda de ratos, 80 por 112."""
    p = Pixel(80, 112)
    for y in range(16, 108, 4):
        q = 7 * sin(y / 11 + tau * i / 8)
        p.oval("#6f8f7c", 44 + q, y - 4, 66 + q, y + 6)
    for n in range(24):
        y = 10 + (n * 37) % 88
        x = 8 + (n * 23) % 44 + 5 * sin(y / 11 + tau * i / 8)
        s = K["rato_da_peste"][(i + n) % 4]
        p.put(s, x, y - 3 * abs(sin(tau * (i + n * 3) / 8)))
    for y in range(12, 108, 7):
        q = 7 * sin(y / 11 + tau * i / 8)
        p.oval("#e4ffb0", 62 + q, y, 69 + q, y + 5); p.oval("#ffffff", 64 + q, y, 68 + q, y + 2)
    return p


# ---- rodízio ------------------------------------------------------------
def cheese(kind):
    """Relíquias do céu: cinco queijos e um maço de dinheiro."""
    p = Pixel(20)
    pal = {0: ("#6d6a2c", "#a8a83c", "#d8d36a"), 1: ("#6b4a34", "#a5784e", "#d8ac74"), 2: ("#b9b6c8", "#f1eefc", "#ffffff"),
           3: ("#120d1c", "#2e2342", "#59447c"), 4: CHEESE}.get(kind)
    if kind == 5:
        p.poly("#1d5a34", (2, 8), (12, 4), (18, 8), (18, 14), (8, 18), (2, 13)); p.poly("#4fae5c", (2, 8), (12, 4), (18, 8), (8, 13))
        p.poly("#b7f0a0", (5, 8), (12, 5), (15, 8), (8, 11)); p.line("#2f8a48", (2, 10), (8, 15), (18, 10)); p.line("#2f8a48", (2, 12), (8, 17), (18, 12))
        p.poly(LAMP, (8, 5), (11, 4), (15, 10), (15, 15), (12, 16), (12, 11)); p.oval("#2f8a48", 8, 7, 11, 9)
        return p.outline()
    if kind == 4:
        p.poly(pal[2], (6, 9), (11, 6), (14, 10), (7, 12)); p.poly(pal[1], (7, 12), (14, 10), (14, 13), (7, 15)); p.poly(pal[0], (6, 9), (7, 12), (7, 15), (6, 12))
        p.box(pal[0], 9, 13, 10, 13)
        return p.outline()
    p.poly(pal[2], (2, 8), (12, 3), (17, 9), (4, 11)); p.poly(pal[1], (4, 11), (17, 9), (17, 15), (4, 17)); p.poly(pal[0], (2, 8), (4, 11), (4, 17), (2, 13))
    for x, y in ((7, 13), (12, 12), (10, 7), (14, 14)):
        p.oval(pal[0], x, y, x + 2, y + 1)
    if kind == 0:
        p.oval((0, 0, 0, 0), 14, 2, 20, 8)
        for x, y in ((6, 10), (13, 11), (9, 14)):
            p.box(SL2, x, y, x + 1, y); p.dot(SL3, (x, y - 1))
    if kind == 1:
        for x in range(3, 17, 2):
            p.line("#e8c89a", (x, 11 - x // 5), (x - 1, 8 - x // 5))
        for x in (8, 11, 14):
            p.line("#3a1f1a", (x, 10), (x - 2, 16))
    if kind == 2:
        p.outline("#ffcf4a"); p.d.ellipse((5, 0, 15, 3), outline="#ffcf4a")
        return p
    if kind == 3:
        p.box(RED, 7, 12, 8, 13); p.box(RED, 12, 11, 13, 12); p.line("#b36bff", (3, 8), (12, 4))
        for x in (6, 11, 15):
            p.line("#59447c", (x, 6), (x + 1, 1 + x % 3))
    return p.outline()


# ---- ratoeira -----------------------------------------------------------
def bait_trap(i):
    """Ratoeira com o queijo infectado. 0 a 4: cada vez mais comido. 5 e 6: desarma. 96 por 72."""
    p = Pixel(96, 72)
    p.box("#6b3f20", 3, 46, 92, 69); p.box("#c08650", 3, 46, 89, 65); p.line("#e8b884", (3, 46), (88, 46))
    for y in (51, 56, 61):
        p.line("#a86f3e", (6, y), (86, y))
    p.box("#d8353f", 36, 67, 58, 69)
    if i < 5:
        p.d.rectangle((58, 26, 88, 61), outline="#4e5868", width=4); p.d.rectangle((58, 26, 87, 60), outline="#c8d2e0", width=2)
        cut_ = i * 8
        x1 = 56 - cut_
        c = Pixel(96, 72)
        a, b, l = "#a8791c", "#f0c23e", "#ffee9a"
        c.poly(l, (6, 32), (52, 14), (62, 32), (12, 40)); c.poly(b, (12, 40), (62, 32), (61, 56), (12, 61)); c.poly(a, (6, 32), (12, 40), (12, 61), (6, 53))
        for x, y, q in ((19, 44, 9), (36, 41, 9)):
            c.oval(INK, x, y, x + q, y + q); c.oval(SL2, x + 2, y + 3, x + 5, y + 6)
        c.poly(INK, (28, 53), (31, 50), (34, 53)); c.box(INK, 22, 56, 43, 57)
        for x in (25, 30, 35, 40):
            c.box(INK, x, 55, x, 59)
        for x, y, q in ((8, 30, 6), (44, 17, 7), (52, 46, 6), (26, 24, 5)):
            c.oval(SL0, x - 1, y - 1, x + q + 1, y + q * .7 + 1); c.oval(SL1, x, y, x + q, y + q * .7); c.oval(SL3, x + 1, y, x + q // 2, y + 2)
        if i:      # mordidas que avançam pela direita
            for y in range(8, 66, 7):
                c.d.ellipse((x1 - 5 + (y // 7 % 2) * 4, y - 6, 100, y + 6), fill=(0, 0, 0, 0))
        p.put(c.outline("#3a2410"), 0, 0)
    elif i == 5:
        p.d.rectangle((40, 4, 56, 48), outline="#4e5868", width=4); p.d.rectangle((40, 4, 55, 47), outline="#ffffff", width=2)
    else:
        p.d.rectangle((6, 42, 44, 62), outline="#4e5868", width=4); p.d.rectangle((6, 42, 43, 61), outline="#c8d2e0", width=2)
    p.box("#6c7686", 45, 44, 51, 66); p.box("#d4dce8", 45, 44, 48, 65)
    for y in range(46, 66, 4):
        p.line("#4e5868", (45, y), (51, y + 2))
    p.outline("#24140a")
    if i > 4:
        for n in range(10):
            a = tau * n / 10
            p.line("#ffffff" if n % 2 else GOLD, (26 + 14 * cos(a), 50 + 8 * sin(a)), (26 + 24 * cos(a), 50 + 17 * sin(a)))
    return p


# ---- carroça e coletor --------------------------------------------------
def collector(i):
    """Coletor da peste, 72 por 88. 0 a 3 anda, 4 ergue o gancho, 5 a 7 puxa."""
    p = Pixel(72, 88)
    s = (0, 1, 0, -1)[i % 4] if i < 4 else 0
    b = 1 if i in (1, 3) else 0
    pull = i > 4
    r = Random(2)
    hem = [(8 + n * 4, 85 - (n % 2) * 5 - r.randrange(4)) for n in range(11)]
    p.poly(BLACK, (22, 34 + b), (36, 30 + b), (46, 38 + b), (50 + s, 60), *reversed([(x + s, y) for x, y in hem]), (12, 58))
    p.poly("#1f1a2b", (23, 36 + b), (34, 33 + b), (40, 42 + b), (40, 80), (30, 76), (22, 80), (14, 76))
    for x0, x1 in ((24, 18), (30, 28), (36, 37)):
        p.line("#3a3350", (x0, 42 + b), (x1 + s, 74))
    # mochila de ossos e cinto de caveiras
    for x, y in ((18, 57), (26, 59), (34, 59), (42, 57)):
        p.oval(BONE, x, y + b, x + 6, y + 5 + b); p.box(INK, x + 1, y + 2 + b, x + 2, y + 3 + b); p.box(INK, x + 4, y + 2 + b, x + 5, y + 3 + b); p.box(BONE, x + 2, y + 6 + b, x + 4, y + 7 + b)
    # cabeça curvada e máscara comprida
    p.oval(BLACK, 18, 14 + b, 44, 40 + b); p.oval("#1f1a2b", 20, 16 + b, 38, 34 + b)
    p.poly(BONE, (27, 19 + b), (41, 18 + b), (52, 26 + b), (64, 42 + b), (66, 50 + b), (55, 43 + b), (42, 37 + b), (29, 36 + b))
    p.poly("#fff6dc", (28, 20 + b), (40, 19 + b), (51, 27 + b), (60, 38 + b), (46, 30 + b), (30, 27 + b))
    p.poly("#a08a66", (30, 36 + b), (42, 34 + b), (56, 42 + b), (66, 50 + b), (55, 45 + b), (42, 39 + b))
    p.line("#5e4a34", (42, 31 + b), (52, 36 + b), (62, 46 + b))
    for x, y in ((45, 31), (49, 33), (53, 36), (57, 40)):
        p.line("#5e4a34", (x, y - 1 + b), (x - 1, y + 4 + b))
    p.line("#5e4a34", (30, 21 + b), (33, 24 + b), (31, 27 + b))
    for x in (30, 40):
        p.oval(INK, x, 21 + b, x + 9, 30 + b); p.oval("#6e0f1c", x + 1, 22 + b, x + 8, 29 + b); p.oval("#ff3b3b", x + 2, 23 + b, x + 6, 27 + b); p.box("#fff0c0", x + 3, 24 + b, x + 4, 25 + b)
    p.line("#a01422", (36, 31 + b), (36, 40 + b)); p.dot("#ff3b3b", (36, 42 + b))
    # chapéu amassado
    p.poly(BLACK, (4, 21 + b), (16, 13 + b), (46, 11 + b), (56, 16 + b), (50, 19 + b), (22, 22 + b)); p.line("#4a4262", (8, 19 + b), (18, 14 + b), (45, 12 + b))
    p.poly(BLACK, (17, 14 + b), (15, 2 + b), (24, 4 + b), (34, 0 + b), (42, 3 + b), (43, 12 + b)); p.poly("#2c2540", (19, 13 + b), (18, 4 + b), (24, 6 + b), (30, 4 + b), (29, 12 + b))
    p.poly("#7a1424", (17, 10 + b), (43, 8 + b), (43, 12 + b), (17, 14 + b))
    # braço ossudo e gancho com lampião
    hx, hy = (56, 46 + b) if i < 4 else (54, 26) if i == 4 else (58, 34 + (i % 2) * 2)
    p.line(BLACK, (32, 44 + b), (44, 50 + b), (hx, hy), width=7); p.line("#2c2540", (32, 43 + b), (44, 49 + b), (hx, hy - 1), width=3)
    p.oval(BONE, hx - 2, hy - 2, hx + 3, hy + 3)
    for q in (-2, 1, 4):
        p.line(BONE, (hx + 1, hy), (hx + 5, hy + q))
    x0, y0, x1, y1 = (hx + 2, 86, hx + 2, 14) if i < 4 else (hx, 70, hx + 8, 2) if i == 4 else (hx - 10, 62, hx + 9, 10)
    p.line("#3c2618", (x0, y0), (x1, y1), width=3); p.line("#8a6240", (x0 - 1, y0), (x1 - 1, y1))
    p.line("#aab4c4", (x1, y1), (x1 + 3, y1 - 5), (x1 - 3, y1 - 8), (x1 - 8, y1 - 5), (x1 - 8, y1), width=3)
    g = SL3 if pull or i % 2 else SL2
    p.box("#4e5868", x1 - 11, y1 + 2, x1 - 4, y1 + 11); p.box(g, x1 - 10, y1 + 4, x1 - 5, y1 + 9); p.box("#ffffff", x1 - 8, y1 + 5, x1 - 7, y1 + 7)
    return p.outline("#2a1030")


def dread(i):
    """Carroça de costelas, 144 por 88. 0 a 3 anda, 4 a 7 recebe alguém."""
    p = Pixel(144, 88)
    f = tau * i / 8
    j = (0, 1, 0, 1, 2, 3, 1, 0)[i]
    for n, (x, y) in enumerate(((108, 62), (114, 70), (104, 68))):
        p.put(K["rato_da_peste"][(i + n) % 4], x, y)
    p.line("#6b5038", (84, 66), (116, 74), width=2); p.line("#6b5038", (84, 62), (112, 68), width=2)
    p.oval("#24400f", 14, 20 - j, 82, 60); p.oval(SL1, 20, 25 - j, 76, 56); p.oval(SL3 if i > 3 else SL2, 28, 30 - j, 68, 50)
    r = Random(6)
    for n in range(12):
        x, y = 16 + n * 5.4, 36 - j + r.randrange(-4, 7)
        p.ball(("#7d6f58", BONE, "#fffbe8"), x, y, 5, 4.6)
        p.box(INK, x - 3, y, x - 1, y + 2); p.box(INK, x + 1, y, x + 3, y + 2); p.box(INK, x - 1, y + 4, x + 1, y + 4)
    for x, d in ((24, -1), (46, 1), (68, 1)):          # mãos pedindo socorro
        h = 4 + (i + x) % 3
        p.line("#8fae7a", (x, 34), (x + d * 3, 22 - h), width=3)
        for q in (-3, 0, 3):
            p.line("#c2dca4", (x + d * 3, 22 - h), (x + d * 3 + q, 17 - h))
    p.poly(BLACK, (4, 40), (90, 40), (82, 68), (12, 68)); p.poly("#3a2420", (6, 41), (87, 41), (80, 65), (13, 65))
    for y in (47, 54, 61):
        p.line("#5e3a2c", (9, y - 3), (85, y - 3)); p.line("#1c100e", (10, y), (84, y))
    for x in (12, 30, 48, 66, 82):                       # costelas
        k = 1 if x < 48 else -1
        p.line("#a08a66", (x, 64), (x - k * 5, 44), (x - k * 2, 18 - j), (x + k * 10, 8 - j), width=5); p.line(BONE, (x, 63), (x - k * 5, 44), (x - k * 2, 18 - j), (x + k * 10, 8 - j), width=3)
    p.ball(("#7d6f58", BONE, "#fffbe8"), 91, 44, 9, 9)
    p.box(INK, 86, 41, 90, 46); p.box(INK, 93, 41, 97, 46); p.box("#ff3b3b", 88, 43, 89, 44); p.box("#ff3b3b", 95, 43, 96, 44); p.box(INK, 91, 48, 92, 50); p.box(BONE, 86, 52, 96, 57)
    for x in (87, 90, 93, 96):
        p.box(INK, x, 53, x, 57)
    for x in (26, 68):
        p.oval(BLACK, x - 15, 54, x + 15, 86); p.oval("#5e3a2c", x - 13, 56, x + 13, 84); p.oval(BLACK, x - 9, 60, x + 9, 80)
        for q in range(6):
            a = f + tau * q / 6
            p.line(BONE, (x, 70), (x + 11 * cos(a), 70 + 12 * sin(a)), width=2)
        p.oval("#7a1424", x - 4, 66, x + 4, 74); p.box("#ff3b3b", x - 1, 69, x, 70)
    p.line("#3c2618", (4, 42), (0, 2), width=3); p.poly("#7a1424", (2, 4), (20, 8), (15, 13), (22, 19), (3, 17)); p.oval(BONE, 6, 8, 12, 13); p.box(INK, 7, 10, 8, 11); p.box(INK, 10, 10, 11, 11)
    return p.outline("#2a1030")


K.add("piso", 56, floor, 8)
K.add("parede_topo", 1, roof); K.add("parede_topo_2", 1, lambda i: roof(1))
K.add("parede_frente", 1, wall); K.add("parede_frente_2", 1, lambda i: wall(1))
for name, draw, count in (("parede_olhos", drip, 8), ("mofo", mold, 6), ("mofo_parede", wall_mold, 3), ("caixa_queijo", wedge, 2),
                          ("rato_da_peste", rat, 4), ("infeccao", plague, 12), ("contagio", burst, 6), ("rato_some", poof, 5),
                          ("onda_de_ratos", surge, 8), ("reliquias", cheese, 6), ("ratoeira_isca", bait_trap, 7),
                          ("coletor", collector, 8), ("carroca_de_ossos", dread, 8)):
    K.add(name, count, draw)
