"""Juízo Final: proposta do domínio da Mariapolus."""
import sys
from dominio_base import *

SKY0, SKY1, SKY2, SKY3 = "#2c2f6b", "#5a5fae", "#9aa6e0", "#dfe6ff"
MAR0, MAR1, MAR2, MAR3 = "#7f86b4", "#a9b0d2", "#c3c9e2", "#dde2f2"
GOLD0, GOLD1, GOLD2, GOLD3 = "#7a4418", "#c98524", "#ffcf4a", "#fff3b8"
WHITE, BLUE, CYAN, ROSE = "#ffffff", "#3f7fe0", "#8fe9ff", "#e8637c"
FEATHER = ("#a9b4e6", "#e3e9ff", "#ffffff")
STEEL = ("#8a5a1c", "#e0a432", "#ffe58a")
K = Kit("mariapolus")


def floor(i):
    p, r = Pixel(16), Random(300 + i)
    p.box(MAR1, 0, 0, 15, 15)
    p.box(MAR2, 0, 0, 14, 14)
    p.line(MAR3, (0, 14), (0, 0), (14, 0))
    if i % 3 == 0:
        x = r.randrange(3, 12)
        p.line(MAR1, (x, 1), (x - 2, 6), (x + 1, 10), (x - 1, 14))
    if i % 7 == 2:
        pts = [(0, r.randrange(4, 12)), (5, r.randrange(3, 13)), (10, r.randrange(3, 13)), (15, r.randrange(4, 12))]
        p.line(GOLD0, *pts, width=2)
        p.line(GOLD2, *pts)
        p.line(GOLD1, pts[1], (6, 15))
    if i % 10 == 4:
        p.poly(FEATHER[1], (4, 10), (9, 5), (12, 4), (10, 8), (6, 11))
        p.line(FEATHER[0], (4, 11), (11, 5))
    return p


def cloud(i):
    p, r = Pixel(16), Random(20 + i)
    p.box(SKY0, 0, 0, 15, 15)
    for n in range(6):
        x, y = r.randrange(-3, 14), r.randrange(0, 14)
        p.oval(SKY1, x, y, x + 8, y + 6)
        p.oval(SKY2, x + 1, y, x + 6, y + 3)
        if n % 2:
            p.oval(SKY3, x + 2, y, x + 4, y + 1)
    p.dot(GOLD2, (r.randrange(16), r.randrange(16)))
    return p


def wall(i, look=None):
    p = Pixel(16)
    p.box(SKY0, 0, 0, 15, 15)
    p.box(GOLD1, 0, 0, 15, 2)
    p.line(GOLD3, (0, 0), (15, 0))
    p.box(GOLD0, 0, 3, 15, 3)
    for x in (1, 9):
        p.box(MAR0, x, 4, x + 5, 13)
        p.box(MAR2, x, 4, x + 3, 13)
        p.box(MAR3, x + 1, 4, x + 1, 13)
    p.box(MAR1, 0, 13, 15, 15)
    p.line(MAR3, (0, 13), (15, 13))
    if i:
        p.box(SKY1, 9, 6, 14, 12)
        p.poly(MAR0, (9, 6), (12, 8), (14, 5), (14, 6))
    if look is not None:
        p.box(SKY0, 1, 4, 14, 12)
        h = (0, 1, 3, 3, 3, 3, 3, 1)[look]
        p.oval(GOLD1, 1, 8 - h - 1, 14, 8 + h + 1)
        p.oval(WHITE, 2, 8 - h, 13, 8 + h)
        if h > 1:
            x = (0, 0, 5, 6, 7, 8, 8, 0)[look]
            p.oval(BLUE, x, 6, x + 3, 10)
            p.box(INK, x + 1, 7, x + 2, 9)
            p.dot(WHITE, (x + 1, 7))
    return p


SEAL = (("Granizo", "#8fe9ff"), ("Fogo do céu", "#ff7a3c"), ("Água amarga", "#8bd450"), ("Escuridão", "#6b4fb0"),
        ("Gafanhotos", "#c9b23a"), ("Trovão", "#fff06a"), ("Juízo", "#ffffff"))


def seal(i):
    """Sete selos, um por trombeta."""
    p = Pixel(16)
    c = SEAL[i][1]
    if i == 0:
        p.poly(c, (8, 1), (13, 6), (10, 14), (5, 13), (2, 6))
        p.poly(WHITE, (8, 1), (8, 7), (2, 6))
        p.poly("#4aa7d8", (8, 7), (13, 6), (10, 14))
    elif i == 1:
        p.poly("#c8372e", (8, 0), (13, 7), (13, 12), (9, 15), (5, 15), (2, 11), (3, 6), (6, 8))
        p.poly(c, (8, 4), (11, 9), (10, 13), (6, 13), (4, 10), (7, 10))
        p.poly(GOLD2, (8, 9), (9, 12), (6, 13))
    elif i == 2:
        p.poly("#4c8a2c", (7, 1), (12, 8), (12, 12), (9, 14), (5, 14), (2, 12), (2, 8))
        p.poly(c, (7, 3), (9, 8), (8, 12), (4, 12), (4, 8))
        p.box(INK, 5, 8, 6, 9); p.box(INK, 9, 8, 10, 9); p.box(INK, 6, 11, 9, 11)
    elif i == 3:
        p.oval(c, 1, 3, 14, 12)
        p.oval("#2a1a4c", 3, 4, 12, 11)
        p.line(SKY3, (2, 8), (5, 10), (10, 10), (13, 8))
        for x in (4, 7, 11):
            p.line(SKY3, (x, 10), (x - 1 + (x > 6), 13))
    elif i == 4:
        p.poly("#6d7a24", (1, 10), (9, 5), (14, 6), (14, 9), (8, 11))
        p.poly(c, (2, 9), (9, 5), (12, 7), (7, 9))
        p.line("#8a8f2c", (5, 10), (6, 4), (2, 13)); p.line("#8a8f2c", (9, 10), (11, 14))
        p.box(ROSE, 12, 6, 13, 7); p.line("#6d7a24", (13, 5), (11, 1))
    elif i == 5:
        p.poly(GOLD1, (9, 0), (3, 9), (7, 9), (5, 15), (13, 6), (9, 6), (12, 0))
        p.poly(c, (9, 1), (5, 8), (8, 8), (7, 12), (11, 7), (8, 7), (11, 1))
    else:
        p.box(GOLD2, 7, 1, 8, 14); p.box(GOLD3, 7, 1, 7, 13)
        p.box(GOLD1, 4, 13, 11, 14); p.line(GOLD2, (1, 4), (14, 4))
        for x in (3, 12):
            p.line(GOLD1, (x, 4), (x - 2, 9)); p.line(GOLD1, (x, 4), (x + 2, 9))
            p.poly(GOLD2, (x - 3, 9), (x + 3, 9), (x + 1, 11), (x - 1, 11))
    return p.outline()


def rose(i):
    """Rosácea do meio da sala. Uma pétala acende a cada trombeta."""
    p = Pixel(112, 80)
    p.oval(GOLD0, 0, 0, 111, 79); p.oval(GOLD2, 1, 0, 110, 77); p.oval(GOLD0, 4, 3, 107, 75)
    p.oval(MAR3, 5, 4, 106, 74)
    for n in range(7):
        a = tau * n / 7 - tau / 4
        x, y = 55.5 + 34 * cos(a), 39 + 23 * sin(a)
        on = n < i
        p.oval(GOLD1, x - 14, y - 10, x + 14, y + 10)
        p.oval(SEAL[n][1] if on else MAR1, x - 12, y - 9, x + 12, y + 9)
        if on:
            p.oval(ImageColor.getrgb(SEAL[n][1]) + (255,), x - 12, y - 9, x + 12, y + 9)
        s = K["selo"][n]
        s = s if on else tint(s, MAR0, 0.8)
        p.put(s, x - 8, y - 8)
    p.oval(GOLD1, 43, 30, 68, 48); p.oval(GOLD3 if i else MAR2, 45, 31, 66, 46)
    p.oval(BLUE, 50, 33, 61, 44); p.oval(INK, 53, 35, 58, 42); p.box(WHITE, 53, 36, 54, 37)
    return p


def wing(p, x, y, s, up, k=1.0, tones=FEATHER):
    """Asa de penas saindo de (x, y) para o lado s."""
    for n in range(5):
        a = -0.95 + n * 0.42 - up * 0.5
        r = (15 - n * 1.9) * k
        tx, ty = x + s * r * cos(a), y + r * sin(a)
        nx, ny = -sin(a) * 2.2 * k, cos(a) * 2.2 * k
        p.poly(tones[0], (x, y), (tx - s * nx, ty + ny * 0.2), (tx, ty + 1), (x + s * r * .4 * cos(a) + s * nx, y + r * .4 * sin(a) + ny))
        p.poly(tones[1], (x, y - 1), (tx - s * nx * .5, ty - 1), (x + s * r * .5 * cos(a), y + r * .5 * sin(a) + 1))
        p.line(tones[2], (x, y - 1), (tx, ty))


def ophan(i):
    """Anel de olhos: dois aros girando em volta de um olho, com asas."""
    p = Pixel(64)
    up = sin(tau * i / 8)
    for s in (-1, 1):
        wing(p, 32 + s * 10, 32, s, up, 1.45)
        wing(p, 32 + s * 9, 38, s, -0.9 - up * .6, 1.05)
    p.outline("#4a4f94")
    for tilt, ph in ((0.6, 0), (-0.6, 0.5)):
        pts = []
        for n in range(33):
            a = tau * n / 32
            x, y = 21 * cos(a), 7.5 * sin(a)
            pts.append((32 + x * cos(tilt) - y * sin(tilt), 33 + x * sin(tilt) + y * cos(tilt)))
        p.line(GOLD0, *pts, width=6); p.line(GOLD1, *pts, width=4); p.line(GOLD2, *pts, width=2)
        for n in range(6):
            a = tau * ((n + ph) / 6 + i / 48)
            x, y = 21 * cos(a), 7.5 * sin(a)
            q, w = 32 + x * cos(tilt) - y * sin(tilt), 33 + x * sin(tilt) + y * cos(tilt)
            p.oval(INK, q - 3, w - 2, q + 3, w + 2); p.oval(WHITE, q - 2, w - 1, q + 2, w + 1)
            p.box(BLUE, q, w - 1, q + 1, w)
    p.oval(GOLD0, 21, 22, 43, 44); p.oval(GOLD2, 22, 22, 41, 42)
    if i == 7:
        p.oval(GOLD1, 24, 25, 40, 41); p.line(GOLD0, (24, 33), (28, 36), (36, 36), (40, 33))
    else:
        p.oval(WHITE, 24, 25, 40, 41)
        x = 32 + round(2 * cos(tau * i / 7))
        p.oval(BLUE, x - 5, 28, x + 5, 38); p.oval(CYAN, x - 4, 32, x + 3, 37); p.oval(INK, x - 2, 30, x + 2, 36)
        p.box(WHITE, x - 3, 30, x - 2, 31)
    return p


def seraph(i):
    """Serafim guerreiro, 40 por 40. 0 a 3 voa, 4 a 6 golpeia."""
    p = Pixel(40)
    up = sin(tau * i / 4) if i < 4 else 0.4
    y = round(up) if i < 4 else 0
    for s in (-1, 1):
        wing(p, 20 + s * 3, 19 + y, s, up, 1.08)
        wing(p, 20 + s * 3, 24 + y, s, -1.3 - up * .5, 0.8)
    p.poly(BLUE, (16, 22 + y), (23, 22 + y), (26, 34 + y), (21, 36 + y), (18, 36 + y), (13, 34 + y))
    p.poly("#7fb2ff", (16, 22 + y), (19, 22 + y), (18, 35 + y), (14, 33 + y))
    p.ball(STEEL, 19.5, 21 + y, 5, 4.5)
    p.box(ROSE, 19, 20 + y, 20, 23 + y); p.box(ROSE, 18, 21 + y, 21, 21 + y)
    p.ball(("#d18a5a", "#f3b98a", "#ffd9b0"), 19.5, 13 + y, 5, 4.5)
    p.poly(STEEL[1], (14, 13 + y), (14, 9 + y), (17, 7 + y), (22, 7 + y), (25, 9 + y), (25, 13 + y), (22, 11 + y), (17, 11 + y))
    p.line(STEEL[2], (15, 11 + y), (15, 9 + y), (18, 8 + y))
    p.box(ROSE, 19, 4 + y, 20, 7 + y)
    p.box(INK, 17, 13 + y, 17, 14 + y); p.box(INK, 22, 13 + y, 22, 14 + y)
    p.ball(STEEL, 12, 24 + y, 4, 5); p.box(BLUE, 11, 21 + y, 12, 27 + y); p.box(BLUE, 9, 23 + y, 14, 24 + y)
    ang = {4: -2.2, 5: -0.3, 6: 0.7}.get(i, -1.15)
    hx, hy = 27, 23 + y
    ex, ey = hx + 13 * cos(ang), hy + 13 * sin(ang)
    p.line(CYAN, (hx, hy), (ex, ey), width=3)
    p.line(WHITE, (hx, hy), (ex, ey))
    p.line(GOLD1, (hx - 3 * sin(ang), hy + 3 * cos(ang)), (hx + 3 * sin(ang), hy - 3 * cos(ang)), width=2)
    p.box("#f3b98a", hx - 1, hy - 1, hx, hy)
    p.outline("#3b3f7c")
    p.d.ellipse((14, 0 + max(0, y), 25, 3 + max(0, y)), outline=GOLD2)
    return p


def trumpet(i):
    """Trombeta do céu, apontada para baixo. 0 a 2 desce, 3 a 7 toca."""
    p = Pixel(48, 64)
    b = 1 if i in (3, 5, 7) else 0
    p.box(GOLD0, 22, 4, 26, 34); p.box(GOLD1, 22, 4, 25, 34); p.box(GOLD3, 23, 4, 23, 34)
    p.box(GOLD2, 20, 2, 28, 4)
    p.d.ellipse((13, 12, 24, 28), outline=GOLD0, width=3); p.d.ellipse((13, 12, 23, 27), outline=GOLD2)
    p.poly(GOLD0, (21, 33), (27, 33), (38 + b, 50), (10 - b, 50))
    p.poly(GOLD1, (21, 33), (26, 33), (34, 50), (10 - b, 50))
    p.poly(GOLD2, (22, 33), (24, 33), (24, 50), (13, 50))
    p.line(GOLD3, (22, 35), (15, 49))
    p.oval(GOLD2, 9 - b, 46, 39 + b, 54); p.oval(GOLD0, 12 - b, 47, 36 + b, 53)
    p.poly(ROSE, (26, 8), (40, 11 + b * 2), (36, 15), (41, 20 - b), (26, 18))
    p.poly("#ff9bab", (26, 8), (38, 11 + b * 2), (26, 11))
    p.outline("#4a2614")
    if i > 2:
        for k in range(3):
            y = 54 + ((k * 4 + i * 2) % 10)
            w = 6 + (y - 54) * 1.6
            p.d.arc((24 - w, y - 6, 24 + w, y + 2), 20, 160, fill=(GOLD3, GOLD2, GOLD2)[k])
    return p


def column(i):
    p = Pixel(32, 40)
    p.box(MAR0, 5, 33, 26, 38); p.box(MAR2, 5, 33, 24, 36); p.line(MAR3, (5, 33), (25, 33))
    top = (10, 7) if i % 2 == 0 else (10, 7)
    p.poly(MAR0, (8, 33), (8, 12), (12, 8), (15, 13), (19, 6), (23, 11), (23, 33))
    p.poly(MAR2, (8, 33), (8, 12), (12, 8), (15, 13), (18, 9), (18, 33))
    for x in (10, 14, 18):
        p.line(MAR1, (x, 15), (x, 32)); p.line(MAR3, (x - 1, 15), (x - 1, 32))
    p.box(GOLD1, 7, 28, 24, 30); p.line(GOLD3, (7, 28), (21, 28))
    p.outline("#3b3f7c")
    y = 3 + round(1.5 * sin(tau * i / 8))
    q = Pixel(32, 40)
    q.box(MAR0, 7, y, 24, y + 5); q.box(MAR3, 7, y, 21, y + 2); q.line(GOLD2, (7, y + 5), (22, y + 5))
    q.outline("#3b3f7c")
    p.put(q, 0, 0)
    return p


def crate(i):
    """A coluna no lugar da caixa: inteira e partida."""
    p = column(0)
    if i == 1:
        p.im.paste((0, 0, 0, 0), (0, 0, 32, 20))
        p.poly(MAR0, (8, 24), (8, 18), (12, 21), (16, 17), (20, 21), (23, 19), (23, 24))
        p.poly(MAR2, (8, 24), (8, 18), (12, 21), (16, 17), (18, 20), (18, 24))
        p.outline("#3b3f7c")
    return p


def hail(i):
    p = Pixel(16, 48)
    if i < 4:
        y = 2 + i * 9
        for k in range(3):
            p.line((143, 233, 255, 90 + k * 50), (8, max(0, y - 16 + k * 5)), (8, y))
        p.put(K["selo"][0].resize((12, 12), 0), 2, y)
    else:
        q = (i - 4) * 2
        for n in range(6):
            a = tau * n / 6
            x, y = 7.5 + (3 + q) * cos(a), 42 + (1 + q * .4) * sin(a) - (3 - abs(i - 5) * 2)
            p.poly(CYAN, (x - 1, y), (x, y - 3), (x + 1, y)); p.dot(WHITE, (x, y - 2))
        p.oval((143, 233, 255, 130), 1, 41, 14, 46)
    return p


def fire(i):
    """Coluna de fogo que cai do céu."""
    p = Pixel(32, 96)
    k = (0.4, 0.8, 1, 1, 1, 0.8, 0.5, 0.2)[i]
    w = 11 * k
    for c, q in (("#8c1f2a", 1), ("#e0452e", .75), ("#ff8f3c", .5), (GOLD2, .28), (WHITE, .1)):
        pts = [(16 - w * q + 2 * sin(y / 7 + i * 1.7), y) for y in range(0, 90, 6)]
        pts += [(16 + w * q + 2 * sin(y / 6 + i * 2.1), y) for y in range(84, -1, -6)]
        p.poly(c, *pts)
    for c, q in (("#e0452e", 1.35), ("#ff8f3c", 1), (GOLD2, .6)):
        p.oval(c, 16 - w * q, 88 - 5 * q, 16 + w * q, 88 + 5 * q)
    for n in range(5):
        p.box(GOLD2, 3 + (n * 7 + i * 3) % 26, 80 - (n * 13 + i * 6) % 40, 3 + (n * 7 + i * 3) % 26, 81 - (n * 13 + i * 6) % 40)
    return p


def bitter(i):
    p = Pixel(48, 24)
    r = min(1, (i + 2) / 5)
    p.oval("#2f5a24", 24 - 23 * r, 13 - 10 * r, 24 + 23 * r, 13 + 10 * r)
    p.oval("#5aa038", 24 - 21 * r, 12 - 9 * r, 24 + 20 * r, 12 + 8 * r)
    p.oval("#8bd450", 24 - 14 * r, 12 - 7 * r, 24 + 6 * r, 12)
    for n in range(4):
        x, k = 10 + n * 9, (i + n * 3) % 8
        p.oval("#d6ff8a", x, 14 - k, x + 2, 16 - k)
        p.dot("#2f5a24", (x + 1, 15 - k))
    return p


def dark(i):
    """Nuvem que tapa os olhos do alvo."""
    p = Pixel(24, 16)
    for n in range(6):
        a = tau * (n / 6 + i / 24)
        x, y = 12 + 7 * cos(a), 8 + 3 * sin(a)
        p.oval("#2a1a4c", x - 4, y - 3, x + 4, y + 3)
    p.oval("#4a3486", 5, 3, 17, 10)
    p.line("#b9a4ff", (6, 8), (8, 9), (10, 8)); p.line("#b9a4ff", (13, 8), (15, 9), (17, 8))
    return p


def locust(i):
    p = Pixel(48, 32)
    for n in range(16):
        x = 24 + 19 * cos(n * 2.4 + i * 0.8) * (0.4 + (n % 4) / 5)
        y = 16 + 12 * sin(n * 1.7 + i * 0.8) * (0.4 + (n % 3) / 4)
        p.box("#5a641c", x - 1, y, x + 2, y + 1); p.box("#c9b23a", x - 1, y, x + 1, y)
        p.dot(ROSE, (x + 2, y)); p.dot("#fbf6cf", (x, y - 1 - (i + n) % 2), (x + 1, y - 2 + (i + n) % 2))
    return p


def thunder(i):
    p = Pixel(48, 112)
    if i > 5:
        p.oval((255, 240, 106, 120), 10, 102, 38, 110)
        return p
    r = Random(8 + i // 2)
    pts, x = [], 24
    for y in range(0, 106, 9):
        pts.append((x, y)); x = 24 + r.randrange(-9, 10)
    pts.append((24, 105))
    p.line("#5b6fe8", *pts, width=6); p.line(GOLD2, *pts, width=4); p.line(WHITE, *pts, width=2)
    p.line(GOLD2, pts[5], (pts[5][0] + 13, pts[5][1] + 14), (pts[5][0] + 11, pts[5][1] + 24))
    for n in range(8):
        a = tau * n / 8
        p.line(GOLD3, (24 + 5 * cos(a), 105 + 2 * sin(a)), (24 + (9 + i) * cos(a), 105 + (4 + i / 3) * sin(a)))
    return p


def light(i):
    """Coluna do Juízo: uma por inimigo."""
    p = Pixel(48, 144)
    w = (2, 5, 9, 14, 17, 17, 15, 9, 4, 1)[i]
    for c, q in (((255, 207, 74, 90), 1.35), (GOLD2, 1), (GOLD3, .75), (WHITE, .45)):
        p.box(c, 24 - w * q, 0, 23 + w * q, 134)
        p.oval(c, 24 - w * q * 1.2, 130 - w * q * .4, 23 + w * q * 1.2, 134 + w * q * .4)
    for n in range(8):
        p.box(WHITE, 4 + (n * 11) % 40, (130 - n * 19 - i * 9) % 140, 4 + (n * 11) % 40, (130 - n * 19 - i * 9) % 140 + 3)
    return p


def shield(i):
    """Fé Que Protege: a cura que sobra vira escudo dourado."""
    p = Pixel(32)
    p.d.ellipse((4, 3, 27, 28), outline=GOLD1, width=2); p.d.ellipse((4, 3, 26, 27), outline=GOLD3)
    a = tau * i / 8
    for q in (0, 2.1, 4.2):
        x, y = 15.5 + 12 * cos(a + q), 15.5 + 12 * sin(a + q)
        p.box(WHITE, x - 1, y, x + 1, y); p.box(WHITE, x, y - 1, x, y + 1)
    return p


def feather(i):
    p = Pixel(16)
    x = 8 + 3 * sin(tau * i / 8)
    p.poly(FEATHER[1], (x - 3, 11), (x + 1, 4), (x + 4, 3), (x + 2, 8), (x - 1, 12)); p.line(FEATHER[0], (x - 3, 12), (x + 3, 4))
    return p


def pose(i):
    p = Pixel(32)
    b = (0, 0, 1, 2, 3, 3, 3, 2)[i]
    if b:
        for s in (-1, 1):
            wing(p, 16 + s * 2, 21 - b, s, (i % 2) * .5 - .1, 0.3 + b * .24)
    p.put(MARIA[0][(0, 1, 7, 7, 7, 7, 7, 0)[i]], 8, 15 - b)
    if b > 1:
        p.d.ellipse((10, 9 - b, 21, 12 - b), outline=GOLD2)
    return p


def icon(i):
    p = Pixel(16)
    p.box(INK, 0, 0, 15, 15); p.box(SKY1, 1, 1, 14, 14); p.box(SKY2, 1, 9, 14, 14)
    p.d.ellipse((2, 4, 13, 11), outline=GOLD2, width=2)
    p.oval(WHITE, 5, 5, 10, 10)
    x = 6 + (i // 2 % 4 in (1, 2))
    p.box(BLUE if i != 7 else GOLD1, x, 6, x + 1, 9); p.dot(WHITE, (x, 6))
    p.line(GOLD3, (8, 1), (8, 3)); p.line(GOLD3, (8, 12), (8, 14))
    return p


MARIA = [cut(ROOT / "assets/characters/mariapolus.png", (16, 16), r) for r in range(4)]
K.add("piso", 56, floor, 8)
K.add("parede_topo", 1, cloud); K.add("parede_topo_2", 1, lambda i: cloud(7))
K.add("parede_frente", 1, wall); K.add("parede_frente_2", 1, lambda i: wall(1))
K.add("parede_olhos", 8, lambda i: wall(0, i))
K.add("selo", 7, seal)
for n, d, q in (("rosacea", rose, 8), ("anel_de_olhos", ophan, 8), ("serafim", seraph, 7), ("trombeta", trumpet, 8),
                ("coluna", column, 8), ("granizo", hail, 7), ("fogo_do_ceu", fire, 8), ("agua_amarga", bitter, 8),
                ("escuridao", dark, 8), ("gafanhotos", locust, 8), ("trovao", thunder, 7), ("juizo", light, 10),
                ("escudo_de_fe", shield, 8), ("pena", feather, 8), ("pose_entrada", pose, 8), ("icone_dominio", icon, 8),
                ("caixa_coluna", crate, 2)):
    K.add(n, q, d)

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
K.board(OUT / "mariapolus-sprites.png", (
    ("anel_de_olhos", "Anel de olhos", (0, 2, 7)), ("serafim", "Serafim guerreiro", (0, 1, 4, 5)),
    ("rosacea", "Rosácea das 7 trombetas", (0, 7)), ("trombeta", "Trombeta", (0, 5)), ("coluna", "Coluna", (0, 3)),
    ("selo", "Os sete selos", range(7)), ("granizo", "Granizo", (2, 5)), ("agua_amarga", "Água amarga", (5,)),
    ("gafanhotos", "Gafanhotos", (0,)), ("escuridao", "Escuridão", (0,)), ("fogo_do_ceu", "Fogo do céu", (3,)),
    ("trovao", "Trovão", (0,)), ("juizo", "Juízo", (4,)), ("escudo_de_fe", "Escudo de fé", (0, 3)),
    ("pose_entrada", "Entrada", (0, 3, 4)), ("icone_dominio", "Ícone", (0, 2)), ("parede_olhos", "Parede", (0, 2, 5)),
    ("pena", "Pena", (0, 2))))

# ---- cena animada -------------------------------------------------------
COLORS = ("#28306e", GOLD2, GOLD3)
R = Random(12)
foes = [Foe("slime", 64, 84), Foe("rato", 84, 146), Foe("golem", 258, 104), Foe("slime", 236, 154),
        Foe("morcego", 214, 72), Foe("rato", 104, 70), Foe("corvo_nebuloso", 268, 76), Foe("lobo", 58, 126)]
frames = []
opening(frames, "Mariapolus", "Juízo Final", COLORS, K["pose_entrada"], foes)
COLUMNS = ((46, 74), (274, 74), (46, 164), (274, 164))
FRIEND = cut(ROOT / "assets/characters/mendigo.png", (16, 16))
VEIL = Image.new("RGBA", (80, 45))
for yy in range(45):
    for xx in range(80):
        ray = max(0, 1 - abs((xx - 40) - (yy - 20) * 0.5) / 16)
        VEIL.putpixel((xx, yy), (255, 226, 130, int(46 * ray * (1 - yy / 60))))
VEIL = VEIL.resize((W, H), Image.Resampling.BILINEAR)


def ground(f, lit):
    im = room(K["piso"], K["parede_topo"][0], K["parede_frente"][0], K["parede_topo_2"][0],
              K["parede_frente_2"][0], K["parede_olhos"], f // 2)
    im.alpha_composite(K["rosacea"][lit], (104, 68))
    return im


wave(frames, ground(0, 0), COLORS)
STEP = 15
TEXT = (("Trombeta 1: Granizo", "Gela e deixa lento"), ("Trombeta 2: Fogo do céu", "Queima quem estiver embaixo"),
        ("Trombeta 3: Água amarga", "Envenena e corta a cura do inimigo"), ("Trombeta 4: Escuridão", "Inimigo cego erra metade dos golpes"),
        ("Trombeta 5: Gafanhotos", "Comem a defesa"), ("Trombeta 6: Trovão", "Atordoa a sala"),
        ("Trombeta 7: Juízo", "Uma coluna de luz para cada inimigo"))
angels = [dict(x=160 + 40 * (n - 1), y=96 - 12 * (n == 1), cut=-9, l=n > 1) for n in range(3)]
LAST = STEP * 7 + 12
for f in range(LAST):
    k = min(6, f // STEP)
    g = f - k * STEP
    im = ground(f, min(7, k + (g > 4)))
    alive = [e for e in foes if not e.dead]
    back, front = [], []
    if k == 2 and g > 4:
        for n, e in enumerate(foes[:6]):
            back.append(("agua_amarga", min(7, g - 5), e.ox, e.oy + 8))
    for e in foes:
        slow = 0.3 if k == 0 and g > 6 else 0 if (k == 5 and g > 5) or k == 6 else 0.6 if k == 3 else 1
        if not e.dead and slow:
            if k == 3 and g > 5:
                e.walk(e.x + R.randrange(-30, 31), e.y + R.randrange(-30, 31), 2)
            else:
                e.walk(160 + (e.ox - 160) * 0.45, 112 + (e.oy - 112) * 0.45, (0.6 if e.kind == "golem" else 1.2) * slow) if k < 2 or k == 4 \
                    else e.walk(e.ox, e.oy, 1.3 * slow)
        if g == 8 and k < 6:
            e.hit(0.11 if e.kind != "golem" else 0.07)
        if k == 6 and g == 11:
            e.hit(1)
        e.tick()
    for n, e in enumerate(foes):
        if e.dead > 3 or g < 4:
            continue
        if k == 0 and g - 4 - n % 3 in range(7):
            front.append(("granizo", g - 4 - n % 3, e.x, e.y + 4))
        elif k == 1 and g - 5 in range(8) and n % 2 == 0:
            front.append(("fogo_do_ceu", g - 5, e.x, e.y + 6))
        elif k == 3:
            front.append(("escuridao", f % 8, e.x, e.y - e_h + 9 if (e_h := (30 if e.kind == "golem" else 16)) else 0))
        elif k == 4:
            front.append(("gafanhotos", f % 8, e.x, e.y + 6))
        elif k == 5 and g - 5 - n % 2 in range(7):
            front.append(("trovao", g - 5 - n % 2, e.x, e.y + 4))
        elif k == 6 and g - 7 in range(10):
            front.append(("juizo", g - 7, e.x, e.y + 8))
    for name, i, x, y in back:
        center(im, K[name][i], x, y)
    for n, w in enumerate(angels):
        t = alive[(n + k) % len(alive)] if alive and k < 6 else None
        tx, ty = (t.x + (18 if n % 2 else -18), t.y + 4) if t else (160 + 56 * (n - 1), 100)
        q = hypot(tx - w["x"], ty - w["y"]) or 1
        if q > 6:
            w["x"] += (tx - w["x"]) / q * min(q, 7); w["y"] += (ty - w["y"]) / q * min(q, 7)
        if t:
            w["l"] = t.x < w["x"]
            if q <= 8 and f - w["cut"] > 6:
                w["cut"] = f
                if t.hp > 0.25:
                    t.hit(0.08)
    fallen = f < STEP * 2 + 8
    items = [(y, "c", (x, y)) for x, y in COLUMNS] + [(e.y, "e", e) for e in foes] + \
            [(w["y"], "a", (n, w)) for n, w in enumerate(angels)] + [(116, "h", None), (134, "f", None)]
    for _, kind, v in sorted(items, key=lambda i: i[0]):
        if kind == "c":
            shadow(im, v[0], v[1] - 3, 26); center(im, K["coluna"][(f // 2 + v[0]) % 8], *v)
        elif kind == "e":
            q = CREATURES[v.kind]
            v.draw(im, f if not (k == 5 and g > 5) else 0)
        elif kind == "a":
            i = f - v[1]["cut"]
            s = K["serafim"][4 + i if i < 3 else (f // 2 + v[0]) % 4]
            s = s.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if v[1]["l"] else s
            shadow(im, v[1]["x"], v[1]["y"] + 2, 18)
            center(im, s, v[1]["x"], v[1]["y"] - 3)
        elif kind == "h":
            shadow(im, 160, 115, 12)
            pose_i = 4 + f // 2 % 2
            center(im, K["pose_entrada"][pose_i], 160, 117)
            if f > STEP * 2 + 8:
                center(im, K["escudo_de_fe"][f % 8], 160, 122)
        else:
            shadow(im, 190, 133, 12)
            center(im, FRIEND[12] if fallen else FRIEND[f // 4 % 2], 190, 134)
            if STEP * 2 + 2 <= f < STEP * 2 + 12:
                center(im, fade(K["juizo"][f - STEP * 2 - 2], .8).crop((8, 60, 40, 144)), 190, 140)
                write(im, "+1", 200, 112 - (f - STEP * 2) // 2, "#ff8fa3")
    for name, i, x, y in front:
        center(im, K[name][i], x, y)
    if k == 3 and 3 < g:
        im = Image.blend(im, Image.new("RGBA", im.size, "#150c30"), 0.42 if g < 13 else 0.2)
        for w in angels:
            center(im, K["serafim"][f // 2 % 4], w["x"], w["y"] - 3)
    im.alpha_composite(VEIL)
    for x, y, d in ((70, 62, 0), (250, 62, 3)):
        center(im, K["anel_de_olhos"][(f // 2 + d) % 8], x, y + round(2 * sin(f / 5 + d)))
    for n in range(7):
        center(im, K["pena"][(f + n) % 8], (n * 53 + f) % 320, (n * 37 + f * 2) % 190)
    if g < 14:
        drop = min(0, -40 + g * 12)
        tr = K["trombeta"][g % 3 if g < 4 else 3 + g % 5]
        center(im, tr, 160, 62 + drop)
    if k == 6 and g == 11:
        im = Image.blend(im, Image.new("RGBA", im.size, WHITE), .8)
    if k == 5 and g == 5:
        im = Image.blend(im, Image.new("RGBA", im.size, GOLD3), .45)
    caption(im, *TEXT[k], GOLD2)
    clock(im, 60 - (k + 1) * 8, GOLD2, K["icone_dominio"][f % 8])
    frames.append(im)
ending(frames, foes, MARIA[0][0], COLORS)
save_gif(frames, OUT / "mariapolus-juizo-final.gif")
for n in (18, 30, 43, 57, 72, 74, 86, 101, 113, 130, 134, 140):
    frames[n].convert("RGB").save(f"/tmp/w/f{n:03}.png")
