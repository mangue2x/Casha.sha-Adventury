"""O Bicho Vai Pegar: proposta do domínio do Cachorro Ouvido."""
import sys
from dominio_base import *

NIGHT, MOSS0, MOSS1, MOSS2, MOSS3 = "#0c1218", "#13201f", "#182926", "#20362d", "#305038"
BARK0, BARK1, BARK2, BARK3 = "#140d16", "#2a1a22", "#40262a", "#5e3a34"
RED0, RED1, RED2, RED3, RED4 = "#3a0d1c", "#751427", "#c02234", "#f04a42", "#ffa077"
GHO0, GHO1, GHO2, GHO3 = "#174a66", "#2f8fb0", "#6fd8e6", "#dcfff8"
BONE, YEL = "#efe2c0", "#ffd84a"
K = Kit("cachorro_ouvido")


def floor(i):
    p, r = Pixel(16), Random(900 + i)
    p.box(MOSS1, 0, 0, 15, 15)
    for _ in range(9):
        x, y = r.randrange(15), r.randrange(15)
        p.line(r.choice((MOSS0, MOSS0, MOSS2)), (x, y), (x + r.randrange(1, 4), y))
    if i % 4 == 0:
        x, y = r.randrange(3, 11), r.randrange(6, 13)
        p.line(MOSS3, (x, y), (x - 1, y - 3))
        p.line(MOSS2, (x + 1, y), (x + 1, y - 4))
        p.line(MOSS3, (x + 2, y), (x + 4, y - 2))
    if i % 9 == 2:
        p.line(BARK1, (0, 9), (4, 8), (8, 10), (12, 8), (15, 9), width=2)
        p.line(BARK2, (0, 8), (4, 7), (8, 9), (12, 7), (15, 8))
    if i % 11 == 5:
        for x, y in ((5, 6), (8, 5), (11, 6)):
            p.box(RED0, x, y, x + 1, y + 1)
        p.oval(RED0, 6, 8, 11, 12)
    if i % 13 == 7:
        p.box(RED1, 9, 10, 10, 10)
        p.box(BONE, 9, 11, 9, 12)
        p.dot(RED3, (8, 10))
    return p


def canopy(i):
    p, r = Pixel(16), Random(40 + i)
    p.box(NIGHT, 0, 0, 15, 15)
    for _ in range(11):
        x, y = r.randrange(-2, 14), r.randrange(-2, 14)
        p.oval(r.choice((MOSS0, MOSS1, MOSS1)), x, y, x + 6, y + 5)
        p.line(MOSS2, (x + 1, y + 1), (x + 3, y))
    p.dot(RED1, (r.randrange(16), r.randrange(16)))
    return p


def trunk(i, blink=None):
    p, r = Pixel(16), Random(70 + i)
    p.box(BARK0, 0, 0, 15, 15)
    p.box(BARK1, 1, 0, 13, 13)
    p.box(BARK2, 2, 0, 7, 12)
    p.box(BARK3, 3, 0, 4, 10)
    for y in range(1, 13, 3):
        x = r.randrange(2, 11)
        p.line(BARK0, (x, y), (x + 1, y + 2))
    p.poly(BARK1, (0, 15), (2, 10), (12, 10), (15, 15))
    p.line(BARK2, (1, 14), (3, 11))
    p.line(MOSS3, (0, 15), (3, 14), (7, 15), (11, 14), (15, 15))
    if blink is not None:
        p.oval(BARK0, 2, 3, 13, 10)
        h = (0, 1, 2, 2, 2, 2, 1, 0)[blink]
        if h:
            for x in (4, 9):
                p.poly(YEL if i else RED3, (x, 7), (x + 1, 7 - h), (x + 3, 6), (x + 2, 7))
                p.box(BARK0, x + 1, 6, x + 1, 7)
    return p


def pool(i):
    """Poça onde a lua cheia aparece. Marca o meio da sala e o relógio do domínio."""
    p = Pixel(96, 56)
    p.oval(MOSS0, 0, 2, 95, 55)
    p.oval("#0a1a26", 3, 5, 92, 52)
    p.oval("#10283a", 6, 7, 89, 48)
    g = (0, 0, 1, 1, 1, 0, 0, 0)[i]
    p.oval(RED0, 22 - g, 8 - g, 73 + g, 47 + g)
    p.oval(RED1, 25, 10, 70, 45)
    p.oval(RED2, 27, 11, 67, 42)
    p.oval(RED3, 31, 13, 56, 33)
    for x, y, a, b in ((50, 18, 8, 5), (36, 28, 10, 6), (56, 32, 6, 4), (43, 15, 4, 3)):
        p.oval(RED1, x, y, x + a, y + b)
        p.oval("#a81c30", x + 1, y + 1, x + a, y + b)
    for n in range(4):
        y = 14 + ((n * 9 + i * 2) % 32)
        w = 10 + (n * 7) % 14
        x = 18 + (n * 23) % 46
        p.line("#e0635a" if 26 < x < 58 else "#1d4a5e", (x, y), (x + w, y))
    r = Random(3)
    for n in range(26):
        a = tau * n / 26
        x, y = 47 + 46 * cos(a), 28 + 25 * sin(a)
        c = r.choice((MOSS2, MOSS3, "#3b4450"))
        p.oval(c, x - 2, y - 1, x + 2, y + 2)
        p.dot("#5a6470" if c == "#3b4450" else "#4b7347", (x - 1, y - 1))
    return p


def totem(i):
    """Lobo, gorila e sapo empilhados. Os olhos acendem de cima para baixo."""
    p = Pixel(32, 48)
    on = (0, 0, 1, 1, 2, 2, 3, 3)[i]
    p.poly(BARK2, (8, 9), (9, 1), (13, 7), (19, 7), (23, 1), (24, 9), (23, 17), (9, 17))
    p.poly(BARK3, (9, 9), (10, 4), (13, 8), (16, 8), (16, 16), (10, 16))
    p.poly(BARK1, (13, 12), (19, 12), (18, 17), (14, 17))
    p.box(BONE, 14, 15, 14, 16); p.box(BONE, 17, 15, 17, 16)
    p.box(BARK2, 5, 18, 26, 30)
    p.box(BARK3, 6, 18, 15, 29)
    p.box(BARK1, 5, 28, 26, 30)
    p.box("#7d5142", 9, 20, 22, 22)
    p.box(BARK0, 11, 26, 20, 27)
    p.box(BONE, 12, 26, 13, 26); p.box(BONE, 18, 26, 19, 26)
    p.poly(MOSS2, (4, 45), (5, 34), (9, 31), (22, 31), (26, 34), (27, 45))
    p.poly(MOSS3, (5, 44), (6, 35), (10, 32), (16, 32), (16, 44))
    p.line(BARK0, (8, 41), (12, 43), (19, 43), (23, 41))
    for n, (y, xs) in enumerate(((10, (11, 19)), (23, (10, 19)), (35, (8, 21)))):
        for x in xs:
            p.box(BARK0, x, y, x + 2, y + 2)
            if on > n or i > 6:
                p.box((RED3, YEL, GHO2)[n], x, y + 1, x + 2, y + 1)
                p.dot("#ffffff", (x + 1, y + 1))
    for x, y in ((12, 5), (3, 33), (25, 19)):
        p.line(MOSS3, (x, y), (x + 1, y + 3))
    p.outline()
    return p


def mist(i):
    p = Pixel(96, 24)
    for n in range(7):
        x = (n * 17 + i * 2) % 96
        y = 9 + round(4 * sin(n * 2 + tau * i / 8))
        w = 13 + n * 5 % 11
        for q in (-96, 0):
            p.oval((120, 160, 175, 46), x + q, y, x + q + w * 2, y + 6)
    return p


def wolf(i):
    """Lobo espectral correndo, 32 por 24, com rabo de fogo-fátuo."""
    p = Pixel(32, 24)
    f = tau * i / 6
    s = round(1.5 * sin(f))
    by = 11 - (1 if s > 0 else 0)
    for dx, ph in ((9, 0), (12, 1.3), (19, 3.1), (22, 4.4)):
        k = 4 * sin(f + ph)
        p.line(GHO0 if ph in (1.3, 4.4) else GHO1, (dx, by + 3), (dx + k * 0.4, by + 7), (dx + k, by + 10), width=2)
    p.poly(GHO1, (7, by + 1), (10, by - 3), (21, by - 4), (25, by), (22, by + 5), (17, by + 4), (10, by + 5))
    p.poly(GHO2, (9, by), (11, by - 2), (21, by - 3), (23, by), (15, by + 1))
    p.poly(GHO1, (20, by - 3), (23, by - 8), (27, by - 7), (31, by - 3), (29, by - 1), (24, by + 2))
    p.poly(GHO2, (21, by - 4), (23, by - 7), (27, by - 6), (30, by - 3), (25, by - 3))
    p.poly(GHO2, (22, by - 6), (22, by - 11), (25, by - 7))
    p.poly(GHO1, (24, by - 7), (26, by - 10), (27, by - 6))
    p.line(GHO3, (11, by - 3), (15, by - 4), (20, by - 4))
    p.box(RED3, 26, by - 5, 27, by - 5)
    p.box("#ffffff", 28, by - 1, 28, by)
    p.outline("#0f2c42")
    for n in range(6):
        x = 7 - n
        y = by - n // 2 + round(1.6 * sin(f + n))
        p.box((GHO2, GHO2, GHO1, GHO1, GHO0, GHO0)[n], x - 1, y - (n < 3), x, y + (n < 4))
    p.dot(GHO2, ((i * 5) % 8, 3 + i % 4))
    return p


def fear(i):
    """Marca do Cheiro de Medo: patinha sobre a cabeça."""
    p = Pixel(16)
    y = 1 if i % 4 < 2 else 0
    c = RED3 if i % 4 < 2 else RED4
    for x, q in ((4, 5), (6, 3), (9, 3), (11, 5)):
        p.box(c, x - 1, q + y, x, q + 1 + y)
    p.oval(c, 4, 7 + y, 10, 11 + y)
    p.outline()
    return p


def roar(i):
    p = Pixel(160, 112)
    r = 12 + i * 9
    for k, c in ((0, RED4), (5, RED3), (11, RED1)):
        q = r - k
        if q < 4:
            continue
        n = 30
        for j in range(n):
            if (j + i) % 5 == 0:
                continue
            a0, a1 = tau * j / n, tau * (j + 0.8) / n
            w = 2 * ((j % 2) * 2 - 1)
            p.line(c, (80 + (q + w) * cos(a0), 56 + (q + w) * 0.7 * sin(a0)),
                   (80 + (q - w) * cos(a1), 56 + (q - w) * 0.7 * sin(a1)), width=2 if k < 11 else 1)
    p.im = fade(p.im, 1.4 - i / 7)
    return p


def claws(i):
    p = Pixel(40)
    for n in range(3):
        x = 9 + n * 8
        k = min(1, (i + 1) / 3)
        e = max(0, (i - 2) / 4)
        a, b = (x + 9 * (1 - e * 0) - 18 * e * 0, 4 + 30 * e), (x + 9 - 14 * k, 4 + 31 * k)
        a = (x + 9 - 14 * e, 4 + 31 * e)
        p.line(RED2, a, b, width=4)
        p.line(RED4, a, b, width=2)
        p.line("#ffffff", a, b)
    return p


def quake(i):
    p = Pixel(96, 64)
    r = 10 + i * 6
    for j in range(18):
        a = tau * j / 18 + 0.2 * (j % 2)
        x, y = 48 + r * cos(a), 34 + r * 0.6 * sin(a)
        h = max(0, 7 - i)
        p.poly(BARK2 if j % 2 else BARK3, (x - 3, y), (x + (j % 3) - 1, y - h - 2), (x + 3, y))
        p.dot(BONE, (x, y - h - 4 - i))
    for j in range(9):
        a = tau * j / 9 + 0.3
        p.line(BARK0, (48 + r * 0.3 * cos(a), 34 + r * 0.2 * sin(a)), (48 + r * 0.6 * cos(a + 0.15), 34 + r * 0.36 * sin(a + 0.15)),
               (48 + r * 0.95 * cos(a), 34 + r * 0.56 * sin(a)))
    return p


FROG = ("#1f6b33", "#3fa744", "#8fe05c")
BELLY = ("#d3a94a", "#f2d774", "#fff3b0")


def frog(i, back=False):
    """Sapo Musculoso, 40 por 40. 0 a 3 parado, 4 e 5 bíceps, 6 e 7 língua."""
    p = Pixel(40)
    b = (0, 1, 1, 0, 0, 0, 1, 1)[i]
    flex, lick = i in (4, 5), i in (6, 7)
    for x in (13, 26):
        p.ball(FROG, x, 33, 5, 4)
        p.box(FROG[1], x - 5 if x < 20 else x - 1, 36, x + 1 if x < 20 else x + 5, 37)
        p.dot(FROG[2], (x - 5 if x < 20 else x, 36), (x - 3 if x < 20 else x + 2, 36))
    p.poly(FROG[0], (9, 17 + b), (30, 17 + b), (26, 33), (13, 33))
    p.poly(FROG[1], (9, 17 + b), (26, 17 + b), (23, 32), (13, 32))
    if back:
        p.line(FROG[0], (19, 20 + b), (19, 31), width=2)
        p.oval(FROG[2], 12, 19 + b, 16, 22 + b)
        p.oval(FROG[0], 23, 20 + b, 27, 26 + b)
    else:
        p.ball(BELLY, 15.5, 21 + b, 4.5, 3.5)
        p.ball(BELLY, 23.5, 21 + b, 4.5, 3.5)
        p.box(BELLY[0], 16, 25 + b, 23, 32)
        for y in (25, 28, 31):
            p.box(BELLY[1], 16, y + b, 18, y + 1 + b)
            p.box(BELLY[1], 21, y + b, 23, y + 1 + b)
    for s in (-1, 1):
        x = 19.5 + s * 12
        p.ball(FROG, x, 18 + b, 5, 5)
        if flex:
            p.ball(FROG, x + s * 3, 13, 4.5, 4.5)
            p.ball(FROG, x + s * 1, 6 + i % 2, 3, 3)
        elif lick:
            p.ball(FROG, x + s * 1, 24 + b, 4, 4)
            p.ball(FROG, x - s * 1, 29 + b, 3, 3)
        else:
            p.ball(FROG, x + s * 2, 24 + b, 4.5, 5)
            p.ball(FROG, x + s * 1, 31 + b, 3.4, 3)
    p.oval(FROG[0], 10, 5 + b, 29, 17 + b)
    p.oval(FROG[1], 10, 5 + b, 27, 15 + b)
    p.oval(FROG[2], 12, 6 + b, 21, 10 + b)
    for x in (13, 26):
        p.ball(FROG, x, 5 + b, 3.5, 3.5)
        if back:
            continue
        p.box("#fffbeb", x - 2, 4 + b, x + 1, 6 + b)
        p.box(INK, x - 1, 5 + b, x, 6 + b)
        p.line(FROG[0], (x - 3, 3 + b if x < 20 else 5 + b), (x + 2, 5 + b if x < 20 else 3 + b))
    if back:
        pass
    elif lick:
        p.box(INK, 15, 11 + b, 24, 15 + b)
        p.box("#f0607c", 17, 13 + b, 22, 15 + b)
    else:
        p.line(INK, (13, 12 + b), (16, 14 + b), (23, 14 + b), (26, 12 + b))
        p.box("#ffffff", 17, 14 + b, 18, 14 + b)
    p.outline()
    if flex:
        for x, y in ((3, 3), (36, 3), (5, 12), (34, 12)):
            p.dot(YEL, (x, y - i % 2), (x + 1, y - i % 2), (x, y + 1 - i % 2))
    return p


def crate(i):
    """O totem no lugar da caixa: inteiro, com os olhos acesos, e rachado."""
    if i == 0:
        return totem(7)
    p = totem(0)
    for line in (((17, 3), (14, 9), (18, 15), (13, 21)), ((22, 19), (18, 25), (23, 30)), ((9, 32), (13, 37), (10, 44))):
        p.line(BARK0, *line, width=2)
    return p


def frog_sheet():
    """A folha de forma do jogador: baixo, cima, esquerda e direita; parado, andando e batendo."""
    im = Image.new("RGBA", (360, 160))
    for row in range(4):
        for col, i in enumerate((0, 1, 2, 1, 3, 1, 4, 6, 5)):
            im.paste(frog(i, row == 1).im, (col * 40, row * 40))
    im.save(ROOT / "assets/characters/formas/sapo_musculoso.png")


def giant(i):
    """Cabeça do lobo da lua. 0 e 1 fechada, 2 e 3 uivo, 4 e 5 mordida."""
    p = Pixel(128, 112)
    jaw = (0, 2, 12, 15, 20, 1)[i]
    a, b, c, e = GHO0, GHO1, GHO2, GHO3
    p.poly(a, (30, 40), (22, 4), (48, 24), (80, 24), (106, 4), (98, 40), (112, 66), (100, 78), (106, 92),
           (88, 92), (84, 111), (44, 111), (40, 92), (22, 92), (28, 78), (16, 66))
    p.poly(b, (33, 41), (27, 13), (48, 29), (80, 29), (101, 13), (95, 41), (104, 64), (92, 74), (94, 86), (80, 84),
           (64, 104), (48, 84), (34, 86), (36, 74), (24, 64))
    p.poly(c, (40, 40), (52, 31), (64, 34), (76, 31), (88, 40), (76, 50), (72, 66), (56, 66), (52, 50))
    p.poly(RED0, (33, 32), (29, 16), (43, 28))
    p.poly(RED0, (95, 32), (99, 16), (85, 28))
    # boca
    m = 72
    p.poly("#0b1a2b", (46, m), (82, m), (78, m + 10 + jaw), (64, m + 16 + jaw), (50, m + 10 + jaw))
    if jaw > 5:
        p.oval(RED2, 54, m + 6 + jaw // 2, 74, m + 12 + jaw)
        p.oval(RED3, 57, m + 7 + jaw // 2, 69, m + 9 + jaw)
    p.poly(b, (46, m + 7 + jaw), (52, m + 14 + jaw), (64, m + 18 + jaw), (76, m + 14 + jaw), (82, m + 7 + jaw),
           (80, m + 18 + jaw), (64, min(111, m + 25 + jaw)), (48, m + 18 + jaw))
    # focinho
    p.poly(c, (54, 52), (74, 52), (84, m), (78, m + 4), (50, m + 4), (44, m))
    p.poly(e, (57, 52), (68, 52), (72, m - 4), (54, m - 4))
    p.poly(INK, (57, 58), (71, 58), (68, 64), (64, 67), (60, 64))
    p.box("#6d7f94", 60, 59, 63, 59)
    for x, h in ((48, 9), (56, 5), (71, 5), (78, 9)):
        p.poly("#ffffff", (x, m + 4), (x + 4, m + 4), (x + 2, m + 4 + h))
        if jaw > 5:
            y = m + 11 + jaw
            p.poly("#ffffff", (x + (2 if x < 64 else -2), y), (x + (5 if x < 64 else 1), y), (x + (4 if x < 64 else 0), y - h + 1))
    for s in (-1, 1):
        x = 64 + s * 22
        p.poly(INK, (x - s * 11, 53), (x - s * 3, 45), (x + s * 11, 40), (x + s * 8, 50), (x, 55))
        p.poly(RED3, (x - s * 8, 52), (x - s * 2, 47), (x + s * 8, 43), (x + s * 5, 49), (x, 53))
        p.poly(YEL, (x - s * 3, 51), (x, 47), (x + s * 3, 46), (x + s * 1, 51))
        p.box("#ffffff", x, 48, x, 49)
    for x0, y0, x1, y1 in ((36, 60, 30, 66), (92, 60, 98, 66), (40, 70, 34, 78), (88, 70, 94, 78), (60, 36, 58, 44), (68, 36, 70, 44)):
        p.line(e if y0 < 50 else c, (x0, y0), (x1, y1))
    p.outline("#0f2c42")
    p.im = fade(p.im, 0.92)
    return p


def pose(i):
    """O próprio bichinho uivando para a lua."""
    p = Pixel(32)
    dog = DOG[0][(0, 0, 9, 9, 7, 7, 1, 0)[i]]
    if i in (4, 5, 6):
        for k in range(3):
            r = 4 + k * 4 + (i - 4) * 2
            p.d.arc((16 - r, 8 - r, 16 + r, 8 + r), 200, 340, fill=(RED4, RED3, RED1)[k])
    p.put(dog, 8, 15 - (1 if i in (4, 5) else 0))
    return p


def icon(i):
    p = Pixel(16)
    p.box(INK, 0, 0, 15, 15)
    p.box(MOSS1, 1, 1, 14, 14)
    p.oval(RED2 if i % 8 < 5 else RED3, 3, 2, 13, 12)
    p.poly(INK, (4, 14), (4, 7), (6, 9), (9, 9), (11, 7), (11, 14))
    p.box(YEL if i != 6 else INK, 5, 11, 6, 11)
    p.box(YEL if i != 6 else INK, 9, 11, 10, 11)
    return p


def aura(i):
    p = Pixel(24)
    for j in range(8):
        a = tau * (j / 8 + i / 32)
        y = 18 + 4 * sin(a)
        h = 3 + (j * 3 + i) % 6
        p.line(RED2 if j % 2 else GHO1, (12 + 10 * cos(a), y), (12 + 10 * cos(a), y - h))
        p.dot(RED4 if j % 2 else GHO3, (12 + 10 * cos(a), y - h))
    return p


DOG = [cut(ROOT / "assets/characters/peludinho.png", (16, 16), r) for r in range(4)]
if len(sys.argv) > 2:
    DOG = [cut(Path(sys.argv[2]) / "peludinho.png", (16, 16), r) for r in range(4)]
FORMS = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "assets/characters/formas"

K.add("piso", 56, floor, 8)
K.add("parede_topo", 1, canopy); K.add("parede_topo_2", 1, lambda i: canopy(9))
K.add("parede_frente", 1, trunk); K.add("parede_frente_2", 1, lambda i: trunk(5))
K.add("parede_olhos", 8, lambda i: trunk(0, i))
for n, d, q in (("poca_lua", pool, 8), ("totem", totem, 8), ("nevoa", mist, 8), ("lobo_espectral", wolf, 6),
                ("marca_medo", fear, 8), ("rugido", roar, 8), ("garras", claws, 6), ("tremor", quake, 8),
                ("sapo_musculoso", frog, 8), ("lobo_da_lua", giant, 6), ("pose_entrada", pose, 8),
                ("icone_dominio", icon, 8), ("aura", aura, 8), ("caixa_totem", crate, 2)):
    K.add(n, q, d)
frog_sheet()

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
K.board(OUT / "cachorro-ouvido-sprites.png", (
    ("lobo_da_lua", "Lobo da Lua", (0, 3, 4)), ("sapo_musculoso", "Sapo Musculoso", (0, 4, 5, 6)),
    ("totem", "Totem", (0, 4, 7)), ("poca_lua", "Poça da lua", (0,)),
    ("lobo_espectral", "Lobos espectrais", (0, 1, 2, 3)), ("marca_medo", "Medo", (0, 2)),
    ("rugido", "Rugido", (3,)), ("tremor", "Tremor", (2, 5)), ("garras", "Garras", (1, 3)),
    ("pose_entrada", "Entrada", (0, 2, 4)), ("aura", "Aura", (0, 4)), ("icone_dominio", "Ícone", (0, 6)),
    ("parede_olhos", "Olhos na mata", (0, 2, 4)), ("nevoa", "Névoa", (0,))))

# ---- cena animada -------------------------------------------------------
COLORS = (RED0, RED3, RED4)
FORM = {n: [cut(FORMS / f"{n}.png", (40, 40), r) for r in range(4)] for n in ("lobisomem", "gorila")}
R = Random(5)
foes = [Foe("slime", 70, 80), Foe("rato", 90, 140), Foe("golem", 250, 100), Foe("slime", 238, 150),
        Foe("morcego", 200, 66), Foe("rato", 118, 66), Foe("corvo_nebuloso", 270, 70), Foe("morcego", 60, 120)]
for e in foes:
    e.hp = 1.0
frames = []
opening(frames, "Cachorro Ouvido", "O Bicho Vai Pegar", COLORS, K["pose_entrada"], foes)

TOTEMS = ((48, 76), (272, 76), (48, 160), (272, 160))
wolves = [dict(x=160 + 14 * cos(tau * n / 5), y=108 + 8 * sin(tau * n / 5), l=n > 2, bite=0) for n in range(5)]


def ground(f):
    im = room(K["piso"], K["parede_topo"][0], K["parede_frente"][0], K["parede_topo_2"][0],
              K["parede_frente_2"][0], K["parede_olhos"], f)
    im.alpha_composite(K["poca_lua"][f // 2 % 8], (112, 76))
    return im


def night(im, f):
    """Luar vermelho no meio, mata fechada nas bordas e névoa rasteira."""
    for n in range(4):
        x = (n * 97 + f) % 400 - 90
        layer = Image.new("RGBA", (W, H))
        layer.paste(K["nevoa"][f // 2 % 8], (x, 40 + n * 34))
        im.alpha_composite(layer)
    im.alpha_composite(VEIL)


VEIL = Image.new("RGBA", (80, 45))
for yy in range(45):
    for xx in range(80):
        q = min(1, hypot((xx - 40) / 40, (yy - 25) / 25))
        VEIL.putpixel((xx, yy), (160, 20, 40, int(34 * (1 - q))) if q < 0.6 else (4, 6, 14, int(150 * (q - 0.6) / 0.4)))
VEIL = VEIL.resize((W, H), Image.Resampling.BILINEAR)

wave(frames, ground(0), COLORS)
hx, hy, hl = 160.0, 104.0, False
fx = []            # nome, x, y, começo, passo
STEPS = ((0, 34, "lobisomem"), (34, 62, "gorila"), (62, 92, "sapo"), (92, 126, "fim"))
TEXT = {"lobisomem": ("Lobisomem", "Rugido: quem foge fica marcado"),
        "gorila": ("Gorila", "Tremor: a pancada alcança em volta"),
        "sapo": ("Sapo Musculoso", "Linguada: puxa o marcado e soca"),
        "fim": ("Lobo da Lua", "Aos 60 s ele morde a sala inteira")}
SECONDS = {"lobisomem": 52, "gorila": 42, "sapo": 32, "fim": 3}
tongue = None
for f in range(126):
    a, b, form = next(s for s in STEPS if s[0] <= f < s[1])
    g = f - a
    im = ground(f)
    alive = [e for e in foes if not e.dead]
    flee = form == "lobisomem" and 6 < f < 24 or 34 <= f < 44
    if f == 6:
        fx.append(("rugido", hx, hy + 44, f, 1))
        for e in foes:
            e.fx["medo"] = 90
    sprite = None
    if form in FORM:
        t = min(alive, key=lambda e: hypot(e.x - hx, e.y - hy) - (30 if e.kind == "golem" and form == "gorila" else 0), default=None)
        hit = False
        if t and g > 8:
            dx, dy = t.x - hx, t.y - hy
            n = hypot(dx, dy) or 1
            hl = dx < 0
            if n > 24:
                hx += dx / n * 7
                hy += dy / n * 7
            elif (g % 6) == 0:
                hit = True
        hx, hy = min(max(hx, 74), 246), min(max(hy, 88), 158)
        c = 6 if g < 4 or (g % 6 == 5) else 7 if hit or g % 6 == 1 and g > 9 else (f // 2) % 4 + 2
        row = 0 if g < 9 else (3 if hl else 2)
        sprite = FORM[form][row][c]
        if hit:
            if form == "lobisomem":
                fx.append(("garras", t.x, t.y + 8, f, 1))
                t.hit(0.5 if t.kind != "golem" else 0.2)
            else:
                fx.append(("tremor", hx, hy + 24, f, 1))
                for e in alive:
                    if hypot(e.x - hx, e.y - hy) < 58:
                        e.hit(0.35 if e.kind != "golem" else 0.2)
                        e.walk(e.x * 2 - hx, e.y * 2 - hy, 9)
    elif form == "sapo":
        cyc = g % 10
        if cyc == 3 and g > 8:
            far = [e for e in alive if hypot(e.x - hx, e.y - hy) > 20]
            tongue = max(far, key=lambda e: hypot(e.x - hx, e.y - hy), default=None)
        if tongue and 4 <= cyc <= 7:
            tongue.walk(hx + (14 if tongue.x > hx else -14), hy, 34)
        if tongue and cyc == 8:
            tongue.hit(0.6 if tongue.kind != "golem" else 0.2)
            fx.append(("tremor", tongue.x, tongue.y + 14, f, 2))
            tongue = None
        sprite = K["sapo_musculoso"][4 + g // 2 % 2 if g < 9 else 6 if 3 <= cyc <= 7 else 4 if cyc in (8, 9) else g // 2 % 4]
    else:
        tongue = None
        if g > 5:
            hx += (160 - hx) * 0.3
            hy += (150 - hy) * 0.3
        sprite = K["pose_entrada"][5 if g > 6 else 0]
    for e in foes:
        if e.dead or e is tongue:
            e.tick()
            continue
        if flee:
            e.walk(e.x * 2 - hx + R.randrange(-20, 21), e.y * 2 - hy + R.randrange(-20, 21), 4)
        elif form == "fim":
            e.walk(e.ox, e.oy, 2)
        else:
            e.walk(hx, hy, 0.9 if e.kind == "golem" else 1.7)
        e.tick()
    for n, w in enumerate(wolves):
        t = alive[n % len(alive)] if alive and f > 8 else None
        tx, ty = (t.x, t.y + 2) if t else (160 + 60 * cos(f / 6 + n * 1.25), 108 + 34 * sin(f / 6 + n * 1.25))
        if form == "fim":
            tx, ty = 160 + 100 * cos(f / 9 + n * 1.25), 112 + 48 * sin(f / 9 + n * 1.25)
        dx, dy = tx - w["x"], ty - w["y"]
        q = hypot(dx, dy) or 1
        if q > 8:
            w["x"] += dx / q * min(q, 8)
            w["y"] += dy / q * min(q, 8)
            w["l"] = dx < 0
        elif t and f - w["bite"] > 7 and form != "fim":
            w["bite"] = f
            if t.kind != "golem" and t.hp > 0.25:
                t.hit(0.12)
    if form == "fim" and g == 22:
        for e in foes:
            e.hit(1 if e.kind != "golem" else 1)
    # desenho por altura
    items = [(y, "t", (x, y)) for x, y in TOTEMS] + [(e.y, "e", e) for e in foes] + \
            [(w["y"], "w", (n, w)) for n, w in enumerate(wolves)] + [(hy, "h", None)]
    for name, x, y, t0, step in fx:
        if name == "tremor" and (f - t0) // step < 8:
            center(im, K[name][(f - t0) // step], x, y)
    for _, kind, v in sorted(items, key=lambda i: i[0]):
        if kind == "t":
            shadow(im, v[0], v[1] - 2, 28)
            center(im, K["totem"][min(7, f // 14)], *v)
        elif kind == "e":
            v.draw(im, f)
            if v.fx.get("medo", 0) > f and not v.dead and f > 7:
                center(im, K["marca_medo"][f % 8], v.x, v.y - (36 if v.kind == "golem" else 20))
        elif kind == "w":
            s = K["lobo_espectral"][(f + v[0]) % 6]
            s = s.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if v[1]["l"] else s
            center(im, fade(s, 0.9), v[1]["x"], v[1]["y"] + 2)
        else:
            shadow(im, hx, hy - 1, 26 if form != "fim" else 12)
            center(im, K["aura"][f % 8], hx, hy + 2)
            if tongue and 3 <= g % 10 <= 7:
                d = ImageDraw.Draw(im)
                p0, p1 = (round(hx), round(hy - 26)), (round(tongue.x), round(tongue.y - 7))
                d.line((p0, p1), fill=INK, width=5)
                d.line((p0, p1), fill="#f0607c", width=3)
                d.ellipse((p1[0] - 3, p1[1] - 3, p1[0] + 3, p1[1] + 3), fill="#ff9ab0", outline=INK)
            if g < 3 and form != "fim":
                sprite = tint(sprite, "#ffffff", 0.9 - g * 0.3)
            center(im, sprite, hx, hy)
    for name, x, y, t0, step in fx:
        if name != "tremor" and (f - t0) // step < len(K[name]):
            center(im, K[name][(f - t0) // step], x, y + (12 if name == "rugido" else 0))
    night(im, f)
    if form == "fim" and g > 6:
        i = 0 if g < 11 else 3 if g < 15 else 4 if g < 20 else 5
        rise = min(1, (g - 6) / 5)
        big = K["lobo_da_lua"][i]
        if g < 20:
            s = 1
        else:
            s = 2 if g < 23 else 0
        if g < 14:
            vis = big.crop((0, 0, 128, max(1, round(112 * rise))))
            center(im, vis, 160, 122)
        elif s == 1:
            k = 1 + (g - 13) * 0.12
            w2 = (round(128 * k), round(112 * k))
            center(im, big.resize(w2, 0), 160, 122 + (g - 13) * 7)
        elif s == 2:
            im = Image.blend(im, Image.new("RGBA", im.size, "#ffffff" if g == 20 else RED3), 0.85 if g == 20 else 0.45)
            d = ImageDraw.Draw(im)
            q = 78 - (g - 20) * 4
            for n in range(9):
                x = n * 40 - 8
                d.polygon((x, 0, x + 38, 0, x + 19, q + (n % 2) * 14), fill="#ffffff", outline=GHO0)
                d.polygon((x - 20, 180, x + 18, 180, x - 1, 180 - q - (n % 2) * 14), fill="#ffffff", outline=GHO0)
    if not (form == "fim" and 19 < g < 24):
        if g < 24:
            caption(im, *TEXT[form], RED4)
        clock(im, max(0, SECONDS[form] - g // (10 if form != "fim" else 7)), RED3, K["icone_dominio"][f % 8])
    if form == "lobisomem" and f in (6, 8):
        im = ImageChops.offset(im, 2 if f == 6 else -2, 1)
    frames.append(im)
ending(frames, foes, DOG[0][0], COLORS)
save_gif(frames, OUT / "cachorro-ouvido-o-bicho-vai-pegar.gif")
for n in (18, 30, 41, 52, 74, 84, 104, 112, 138, 147, 153, 156):
    frames[n].convert("RGB").save(f"/tmp/w/f{n:03}.png")
