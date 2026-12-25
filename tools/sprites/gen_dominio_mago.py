"""Proposta de domínio do Mago: Drop Infinito, a Matrix de 0 e 1 misturada com um closet. Uso: gen_dominio_mago.py PASTA [previa] [poder...]"""
from chefes_base import *

NEON = ("#0c3a2e", "#12a06a", "#3dffa0", "#e8fff2")
RED, OK, GOLD = "#ff6b7a", "#8dffbe", "#ffd84f"
CLOTH = [("#a82a4a", "#ef4668", "#ff9aa8"), ("#c47a12", "#ffbe3a", "#ffe89a"), ("#274a9c", "#4a86f0", "#a4ccff"), ("#5a2f9c", "#9a5cf0", "#d4b0ff"), ("#a8b4c8", "#eef2fa", "#ffffff"), ("#1c1c2c", "#3c3c56", "#6c6c8c")]


def digit(c, color, k=1, shade=None):
    im = Image.new("RGBA", (6 * k + 6, 12 * k))
    write(im, c, 1, 1 * k, color, k, shade)
    return im.crop(im.getbbox())


DIG = {(c, n): digit(c, col) for c in "01" for n, col in enumerate(("#0f5a40", "#14885a", "#2ee08a", "#dcffe8"))}


def number(c, w, h, tones, t=None):
    """Zero e um grandes, com volume."""
    p = P(w, h)
    dark, mid, light = tones
    t = t or max(3, w // 4)
    if c == "0":
        for col, d in ((dark, 0), (mid, 1)):
            p.d.rounded_rectangle((d, d, w - 2 - d, h - 2 - d), w // 3, fill=col)
        p.d.rounded_rectangle((2, 2, w - 5, h - 6), w // 3, outline=light, width=max(1, t // 4))
        p.d.rounded_rectangle((t, t, w - 2 - t, h - 2 - t), max(2, w // 5), fill=(0, 0, 0, 0))
        p.d.rounded_rectangle((t - 1, t - 1, w - 1 - t, h - 1 - t), max(2, w // 5), outline=dark)
    else:
        x = w // 2 - t // 2
        for col, d in ((dark, 0), (mid, 1)):
            p.poly(col, (x + d, 1 + d), (x + t - d, 1 + d), (x + t - d, h - t), (w - 3 - d, h - t + d), (w - 3 - d, h - 2 - d), (2 + d, h - 2 - d), (2 + d, h - t + d), (x + d, h - t), (x + d, t + 2), (3 + d, t + 6 + d), (3 + d, t + 1))
        p.box(light, x + 2, 3, x + 2 + max(1, t // 5), h - t - 1); p.box(light, 4, h - t + 2, x, h - t + 2 + max(0, t // 6))
    return p.outline().im


def hoodie(n, w=14, h=16, logo=True):
    d, m, l = CLOTH[n]
    p = P(w + 2, h + 2)
    p.poly(d, (1, 5), (4, 2), (w - 3, 2), (w, 5), (w, h - 3), (w - 2, h - 3), (w - 3, h), (4, h), (3, h - 3), (1, h - 3))
    p.box(m, 4, 3, w - 4, h - 1); p.box(m, 2, 5, 3, h - 5); p.box(l, 4, 4, 4, h - 2)
    p.oval(d, w / 2 - 3, 0, w / 2 + 3, 6); p.oval("#1b1424", w / 2 - 2, 2, w / 2 + 2, 6)
    if logo:
        c = INK if n in (1, 4) else "#ffffff"
        x = w // 2 - 3
        p.box(c, x, 8, x + 2, 12); p.dot(m, (x + 1, 9), (x + 1, 10), (x + 1, 11)); p.box(c, x + 5, 8, x + 5, 12); p.dot(c, (x + 4, 9))
    return p.outline().im


HOOD = [hoodie(n) for n in range(6)]


def shoe(n):
    d, m, l = CLOTH[n]
    p = P(13, 8)
    p.poly(m, (1, 1), (5, 1), (7, 3), (11, 4), (11, 5), (1, 5)); p.box(l, 2, 1, 4, 1); p.box("#ffffff", 1, 6, 11, 6); p.dot(INK, (6, 3), (8, 4)); p.box(d, 1, 3, 2, 5)
    return p.outline().im


SHOE = [shoe(n) for n in range(6)]


def rack(seed, w=58):
    p = P(w, 38)
    p.box("#6c7a94", 2, 4, w - 3, 5); p.box("#c8d4e8", 2, 4, w - 3, 4)
    for x in (2, w - 5):
        p.box("#6c7a94", x, 4, x + 2, 34); p.box("#c8d4e8", x, 4, x, 34)
        p.box("#3c4660", x - 2 if x > 2 else 0, 33, x + 4 if x > 2 else 6, 35)
    r = Random(seed)
    mix = r.sample(range(6), 6)
    for k in range((w - 12) // 9):
        n = mix[k % 6]
        p.line("#c8d4e8", (13 + k * 9, 5), (13 + k * 9, 8)); p.put(HOOD[n], 5 + k * 9, 8)
    return p.outline().im


def shelf(seed):
    p = P(36, 50)
    p.box("#1c2436", 0, 0, 35, 49); p.box("#2e3a54", 1, 1, 34, 48); p.box("#141a28", 3, 3, 32, 46)
    r = Random(seed)
    for y in (3, 14, 25, 36):
        p.box("#0f2c28", 3, y, 32, y + 9)
        for x in (4, 18):
            p.put(SHOE[r.randrange(6)], x, y + 2)
        p.box("#12a06a", 3, y + 10, 32, y + 10)
    return p.outline().im


def mannequin(n, i):
    """Manequim vestido, sem rosto, andando na passarela."""
    p = P(22, 36)
    b = (0, 1, 0, -1)[i % 4]
    p.box("#3c3c56", 7, 25, 9, 33 - max(0, b) * 2); p.box("#3c3c56", 12, 25, 14, 33 - max(0, -b) * 2)
    for x, u in ((6, max(0, b)), (12, max(0, -b))):
        p.box("#ffffff", x, 33 - u * 2, x + 4, 34 - u * 2)
    p.oval("#b8c4d8", 5, 1, 16, 12); p.oval("#f4f8ff", 5, 1, 14, 10); p.box("#8c9ab4", 8, 6, 14, 6)
    p.put(HOOD[n], 3, 10)
    return p.outline().im


def mirror(i):
    p = P(26, 44)
    p.box("#c47a12", 1, 1, 24, 42); p.box("#ffd84f", 1, 1, 22, 40); p.box("#8a5410", 3, 3, 22, 40); p.box("#0f5a4a", 4, 4, 21, 39); p.box("#17806a", 4, 4, 21, 20)
    q = i * 5 % 40
    for d in (0, 5):
        p.line("#a8ffe0", (4 + max(0, q + d - 22), min(39, 4 + q + d)), (min(21, 4 + q + d), 4 + max(0, q + d - 17)))
    return p.outline().im


NUM0, NUM1 = number("0", 28, 36, ("#8a94b4", "#e4eaf8", "#ffffff"), 8), number("1", 24, 36, ("#b8700c", "#ffbe3a", "#fff0b0"), 8)


class Drop:
    colors, accent = ("#08241c", "#3dffa0", "#e8fff2"), "#3dffa0"

    def __init__(self):
        p = P(W, H)
        p.box("#0a2f28", 0, 40, W, H)
        r = Random(5)
        for y in range(3, 12):
            for x in range(20):
                t = ("#0e3f35", "#104539")[(x + y) % 2]
                p.box(t, x * 16, y * 16 - 4, x * 16 + 14, y * 16 + 10)
                if r.random() < .5:
                    d = DIG[r.choice("01"), 0]
                    p.put(d, x * 16 + 5, y * 16)
        # passarela clara, onde a luta acontece
        p.box("#07211c", 40, 66, 279, 153); p.box("#3c4a68", 42, 66, 277, 149); p.box("#5d6d90", 42, 66, 277, 145); p.box("#53628a", 46, 70, 273, 141)
        for x in range(46, 274, 19):
            for y in range(70, 142, 18):
                if (x // 19 + y // 18) % 2:
                    p.box("#5a6a94", x, y, min(273, x + 18), min(141, y + 17))
        p.box("#3dffa0", 42, 66, 277, 66); p.box("#12a06a", 42, 145, 277, 146)
        # logo 01 no meio da passarela
        big = Image.new("RGBA", (W, H))
        big.alpha_composite(number("0", 40, 48, ("#47557a", "#6b7cab", "#7c8dbc"), 10), (115, 82)); big.alpha_composite(number("1", 36, 48, ("#47557a", "#6b7cab", "#7c8dbc"), 10), (165, 82))
        p.put(big, 0, 0)
        p.box("#041410", 0, 0, W, 45)
        self.base = p.im
        self.racks = [rack(3), rack(11)]
        self.shelves = [shelf(2), shelf(9)]
        self.mirr = [mirror(i) for i in range(8)]
        rr = Random(1)
        self.cols = [(x * 8 + 1, rr.randrange(1, 4), rr.randrange(60), [rr.choice("01") for _ in range(8)]) for x in range(40)]

    def rain(self, im, f, h, seed=0):
        for x, v, o, s in self.cols:
            head = (f * v * .5 + o) % 12
            for k in range(6):
                y = int(head) - k
                if 0 <= y < h:
                    im.alpha_composite(DIG[s[(y + seed) % 8], 3 if k == 0 else 2 if k < 3 else 1], (x, y * 9))

    def aura(self, im, f, x, y):
        for k in range(8):
            a = tau * (k / 8 + f / 36)
            center(im, DIG["01"[k % 2], 2 + k % 2], x + 17 * cos(a), y + 1 + 7 * sin(a))

    def ground(self, f):
        im = self.base.copy()
        self.rain(im, f, 5)
        for x, s in zip((30, 232), self.racks):
            im.alpha_composite(s, (x, 12))
        im.alpha_composite(self.shelves[0], (-6, 2)); im.alpha_composite(self.shelves[1], (290, 2))
        for x in (96, 200):
            im.alpha_composite(self.mirr[(f // 2 + x) % 8], (x, 4))
        d = ImageDraw.Draw(im)
        d.rectangle((130, 1, 190, 44), fill="#08120f", outline="#3dffa0" if f % 30 != 7 else "#12a06a"); d.rectangle((132, 3, 188, 42), outline="#12a06a")
        im.alpha_composite(NUM0, (133, 4)); im.alpha_composite(NUM1, (162, 4))
        # código escorrendo no chão inteiro: forte dos lados, fraquinho na passarela
        for n, (x, v, o, s) in enumerate(self.cols):
            side = x < 38 or x > 278
            for k in range(5):
                y = int(50 + (int(f * v * .5 + o) % 20 - k) * 9)
                if 48 < y < 170:
                    c = s[y // 9 % 8]
                    if side or y > 152:
                        im.alpha_composite(DIG[c, 3 if k == 0 else 2 if k < 3 else 1], (x, y))
                    elif 68 < y < 134 and n % 2:
                        im.alpha_composite(SOFT[c], (x, y))
        for n, (x, y) in enumerate(((19, 98), (301, 98), (19, 146), (301, 146))):
            shadow(im, x, y - 1, 18); center(im, MANN[(1, 3, 0, 2)[n]][0], x, y)
        return im

    def air(self, im, f):
        for k in range(12):
            y = 170 - (f * 2 + k * 23) % 120
            x = (17 + k * 83) % 316
            if x < 40 or x > 276:
                im.alpha_composite(DIG["01"[k % 2], 3], (min(x, 312), y))


SOFT = {c: fade(digit(c, '#8fe8c8'), .3) for c in '01'}
MANN = [[mannequin(n, i) for i in range(4)] for n in range(6)]
M = Drop()
GLOW = "#3dffa0"


def bits(im, x, y, t, n=12, seed=1, color=2):
    """Coisa que se desfaz em números."""
    r = Random(seed)
    for k in range(n):
        a = r.random() * tau; v = r.uniform(1.5, 4)
        center(im, fade(DIG["01"[k % 2], color + k % 2], max(0, 1 - t / 12)), x + cos(a) * v * t, y - 12 + sin(a) * v * t * .7)


def scene():
    a = Act(M, "mago-0-cenario", "Drop Infinito", 60, Boss("mago", [(0, 160, 92), (30, 160, 92), (42, 188, 106), (60, 188, 106)], GLOW, [(10, 28), (44, 60)]),
            [Man("taroba", [(0, 108, 132), (30, 108, 132), (44, 154, 122)], [(45, 60)], look=2), Man("mendigo", [(0, 214, 138), (34, 214, 138), (46, 226, 118)], [(47, 60)], look=3)])
    fr = [a.frame(f) for f in range(60)]
    op = []
    opening(op, "Mago", "Drop Infinito", M.colors, a.boss.fr[4:7], [], lambda im, f: M.rain(im, f * 2, 3) if f > 14 else None)
    wave(op, fr[0], M.colors)
    a.save(op + fr)


def choose():
    """O chão vira 0 ou 1; quem estiver no número errado apanha."""
    grid = [(r, c) for r in range(3) for c in range(6)]
    val = {(r, c): ("011001", "110101", "010110")[r][c] for r, c in grid}
    rect = lambda r, c: (46 + c * 38, 70 + r * 25, 46 + c * 38 + 36, 70 + r * 25 + 23)
    want = "1"
    good = [(r, c) for r, c in grid if val[r, c] == want]
    mid = lambda q: (rect(*q)[0] + 18, rect(*q)[1] + 19)
    g = min(good, key=lambda q: hypot(mid(q)[0] - 110, mid(q)[1] - 138)); b = min([q for q in grid if val[q] != want], key=lambda q: hypot(mid(q)[0] - 230, mid(q)[1] - 120))
    a = Act(M, "mago-1-zero-ou-um", "1. Zero ou Um", 72, Boss("mago", [(0, 160, 62)], GLOW, [(3, 14), (38, 48)]),
            [Man("taroba", [(0, 150, 128), (20, 150, 128), (32, *mid(g))], look=1), Man("mendigo", [(0, 214, 112), (24, 214, 112), (32, *mid(b))], hurt=(41,), look=1)])
    a.pop("-1 coração", mid(b)[0], mid(b)[1] - 46, RED, 41); a.pop("certo!", mid(g)[0], mid(g)[1] - 44, OK, 41); a.shake = boom(0, 41)

    def back(im, f):
        if 6 <= f < 54:
            for q in grid:
                if f < 6 + (q[0] + q[1]):
                    continue
                x0, y0, x1, y1 = rect(*q)
                v = val[q]
                on = v == want
                d = ImageDraw.Draw(im)
                if f < 41:
                    fill, edge, ink = ("#c98612", "#ffe07a", "#fff6cf") if v == "1" else ("#3e4a6c", "#dfe6f8", "#ffffff")
                    if 34 <= f and not on and f % 2:
                        fill = "#b02a4a"
                else:
                    fill, edge, ink = ("#0f7a52", "#3dffa0", "#e8fff2") if on else ("#c4284a", "#ffb0b8", "#ffffff")
                d.rectangle((x0, y0, x1, y1), fill=fill, outline=edge)
                n = digit(v, ink, 2); im.alpha_composite(n, (x0 + 18 - n.width // 2, y0 + 12 - n.height // 2))
        if 18 <= f < 54:         # o painel mostra o número da vez
            d = ImageDraw.Draw(im); d.rectangle((130, 1, 190, 44), fill="#3a2606", outline=GOLD); d.rectangle((133, 4, 187, 41), outline="#c98612"); im.alpha_composite(NUM1, (148, 4))

    def front(im, f):
        if 41 <= f < 50:
            for q in grid:
                if val[q] != want:
                    x0, y0, x1, y1 = rect(*q)
                    for k in range(3):
                        im.alpha_composite(fade(DIG[want == "1" and "0" or "1", 3], 1 - (f - 41) / 10), (x0 + 6 + k * 11, max(0, y0 + 10 - (f - 41) * (3 + k))))
    a.run(back=back, front=front)


def parade():
    rows = [(92, 1, 0), (118, -1, 5), (144, 1, 2)]
    a = Act(M, "mago-2-desfile", "2. Desfile dos Manequins", 78, Boss("mago", [(0, 160, 62)], GLOW, [(3, 16)]),
            [Man("taroba", [(0, 150, 158), (30, 150, 158), (35, 150, 132), (43, 150, 131), (48, 150, 106), (54, 150, 104), (59, 156, 84)], [(60, 78)], look=1), Man("mendigo", [(0, 214, 118), (40, 214, 118), (44, 192, 122), (50, 192, 122), (56, 236, 158)], hurt=(40,), look=1)])
    a.men[0].path = [(0, 150, 160), (78, 150, 160)]
    v, gap = 5.2, 46

    def place(row, k, f):
        y, s, o = rows[row]
        x = -30 + (f - 12) * v - k * gap - row * 9
        return (x if s > 0 else 320 - x), y
    live = lambda row, k, f: 34 < place(row, k, f)[0] < 286
    # acha a passagem de verdade: só avança quando a fila abre
    path, y, x = [(0, 150, 159)], 159, 150
    for f in range(1, 78):
        ny = y - 5
        ok = f > 33 and y > 84 and all(abs(place(r, k, f + d)[0] - x) > 17 or abs(place(r, k, f + d)[1] - ny) > 15 for r in range(3) for k in range(9) if not 3 <= k <= 3 for d in (0, 1))
        if ok:
            y = ny
        path.append((f, x, y))
    a.men[0].path = path
    a.men[0].look = 1
    arrive = next((q[0] for q in path if q[2] <= 86), 70)
    a.men[0].hits = [(arrive + 1, 78)]
    a.pop("atropelado!", 196, 74, RED, 40); a.pop("passou!", 150, 50, OK, arrive)

    def back(im, f):
        for y, s, _ in rows:
            if 4 <= f:
                zone(im, "rectangle", (43, y - 13, 276, y + 2), "#ff6bd0", .14 + (.1 if f < 14 and f // 2 % 2 else 0), "#ff9ae0")
                for k in range(8):
                    x = 56 + (k * 30 + f * 3 * s) % 210
                    ImageDraw.Draw(im).line((x - 3 * s, y - 9, x, y - 6, x - 3 * s, y - 3), fill="#ffc4ee")

    def deep(f):
        out = []
        for r in range(3):
            for k in range(8):
                if k == 3 or not live(r, k, f):
                    continue
                x, y = place(r, k, f)
                n = (k * 2 + r) % 6

                def w(im, f, x=x, y=y, n=n, r=r):
                    s = MANN[n][f // 2 % 4]
                    shadow(im, x, y - 1, 16); center(im, s, x, y)
                out.append((y, w))
        return out

    def front(im, f):
        if f > 14 and f % 7 < 2:
            for x in (48, 272):
                y = 80 + f * 13 % 60
                d = ImageDraw.Draw(im); d.line((x - 6, y, x + 6, y), fill="#ffffff"); d.line((x, y - 6, x, y + 6), fill="#ffffff")
    a.run(back=back, deep=deep, front=front)


def booth(k):
    """Provador. k: 0 fechado, 1 aberto."""
    p = P(46, 60)
    p.box("#1c2436", 1, 4, 44, 58); p.box("#0a1512", 5, 12, 40, 57); p.box("#c8d4e8", 1, 4, 3, 58); p.box("#6c7a94", 42, 4, 44, 58)
    p.box("#12a06a", 0, 0, 45, 9); p.box("#3dffa0", 0, 0, 45, 1)
    n = "01"
    write(p.im, n, 18, 0, "#ffffff", 1, None)
    w = round(35 * (1 - k * .75))
    for x in range(w):
        t = ("#7a1f44", "#c2356a", "#e85a8c", "#c2356a", "#9a2856")[x // 2 % 5]
        p.box(t, 5 + x, 11, 5 + x, 48 + (x // 5 % 2))
    p.box("#ffd84f", 4, 10, 41, 11)
    return p.im


def fitting():
    spots = [(92, 118), (160, 118), (228, 118)]
    order = [(24, 0, 1), (32, 1, 2), (40, 0, 1)]    # trocas de lugar
    pos = {0: 0, 1: 1, 2: 2}
    tr = {k: [(0, spots[k][0])] for k in range(3)}
    for t, i, j in order:
        ki, kj = [q for q in pos if pos[q] == i][0], [q for q in pos if pos[q] == j][0]
        for q, to in ((ki, j), (kj, i)):
            tr[q] += [(t, tr[q][-1][1]), (t + 7, spots[to][0])]; pos[q] = to
    tx = lambda q, f: key([(a, b, 0) for a, b in tr[q]], f)[0]
    fin = tx(1, 60); fake = tx(0, 60)
    a = Act(M, "mago-3-provador", "3. Provador", 84, None,
            [Man("taroba", [(0, 126, 150), (52, 126, 150), (60, fin + (-18 if fin > 160 else 18), 142)], [(61, 84)], look=1), Man("mendigo", [(0, 196, 152), (48, 196, 152), (56, fake + 16, 144)], [(57, 61)], hurt=(62,), look=1)])
    a.pop("vazio!", fake, 50, RED, 62); a.pop("achou!", fin, 50, OK, 65)
    a.men[0].look = a.men[1].look = None
    mg = Boss("mago", [(0, 160, 96), (6, 160, 96), (14, 160, 116)], GLOW, [(66, 84)])

    def deep(f):
        out = []
        for q in range(3):
            x = tx(q, f)
            drop = max(0, 10 - f) * 20
            op = 1 if (q == 1 and (f < 17 or f >= 64)) or (q == 0 and f >= 61) else 0

            def bt(im, f, x=x, q=q, op=op, drop=drop):
                shadow(im, x, 119, 44)
                y = 120 - drop + (0 if f < 18 or f > 48 else -abs(round(2 * sin(f))))
                center(im, booth(op), x, y)
                if q == 1 and 18 <= f < 64:      # a dica: o tênis aparece embaixo da cortina
                    s = Image.new("RGBA", (22, 7)); s.alpha_composite(BOOT, (0, 0)); s.alpha_composite(BOOT, (11, 0)); center(im, s, x, y - 2)
                if q == 0 and 61 <= f < 72:
                    bits(im, x, 112, f - 61, 20, 3)
            if not (q == 0 and f >= 63):
                out.append((118, bt))
            else:
                out.append((118, lambda im, f, x=x: bits(im, x, 112, f - 61, 20, 3)))
        if f < 17 or f >= 64:
            def bd(im, f):
                if f < 64:
                    s, x, y = mg.pose(f)
                    y = min(y, 117)
                else:
                    s, x, y = rim(mg.fr[(0, 2)[f // 4 % 2]], GLOW), fin, 119
                    if (f - 61) % 5 == 1:
                        s = tint(s, "#ffffff", .7)
                center(im, s, x, y)
                if f >= 66:
                    for k in range(3):
                        q = f / 3 + k * tau / 3
                        center(im, DIG["01"[k % 2], 3], x + 12 * cos(q), y - 30 + 4 * sin(q))
            out.append((118.5, bd))
        return out

    a.run(deep=deep)


BOOT = shoe(1).crop((1, 1, 12, 8))


def mud():
    HM = mob("moletom_de_barro")
    a = Act(M, "mago-4-moletons", "4. Moletons de Barro", 84, Boss("mago", [(0, 160, 84), (36, 160, 84), (52, 122, 116)], GLOW, [(3, 14), (24, 34)]),
            [Man("taroba", [(0, 88, 136), (56, 88, 136), (60, 102, 124)], [(20, 30), (61, 84)], look=2), Man("mendigo", [(0, 212, 134), (24, 212, 134), (30, 226, 126), (56, 226, 126), (66, 142, 122)], [(67, 84)], hurt=(23,), look=3)])
    path = [[(0, 44, 24), (12, 44, 24), (17, 64, 86), (24, 108, 132)], [(0, 246, 24), (12, 246, 24), (17, 240, 96), (23, 224, 130), (38, 236, 118), (84, 246, 112)], [(0, 262, 24), (14, 262, 24), (20, 190, 100), (84, 206, 104)]]
    a.pop("virou lama", 116, 96, OK, 30); a.pop("-1 coração", 212, 88, RED, 23); a.pop("sujou o drip!", 122, 72, GOLD, 53); a.pop("dano cheio", 122, 72, OK, 66)

    def back(im, f):
        if f >= 29:
            q = min(1, (f - 28) / 5)
            for c, d in (("#3a2010", 0), ("#7a4a22", 2), ("#a86c34", 6)):
                for x, y, r in ((122, 118, 24), (106, 122, 13), (140, 114, 14)):
                    r = (r - d) * q
                    ImageDraw.Draw(im).ellipse((x - r, y - r * .42, x + r, y + r * .42), fill=c)

    def deep(f):
        out = []
        for k, w in enumerate(path):
            if k == 0 and f >= 29:
                if f < 40:
                    out.append((130, lambda im, f: [center(im, MUD, 112 + (n - 3) * (f - 28), 128 - (f - 28) * (5 - n % 3) + (f - 28) ** 2 * .6) for n in range(7)]))
                continue
            x, y = key(w, f)

            def h(im, f, x=x, y=y, k=k):
                if f < 12:
                    return
                s = HM[(f // 2 + k) % 4].resize((32, 32), 0)
                shadow(im, x, y - 1, 20); center(im, s, x, y - (3 if f // 2 % 2 else 0))
            out.append((y, h))
        if f >= 53:
            def dirty(im, f):
                x, y = key(a.boss.path, f)
                for n, (dx, dy) in enumerate(((-6, 9), (4, 7), (0, 13), (7, 12), (-3, 5))):
                    center(im, MUD, x + dx, y - dy + 3)
                for n in range(3):
                    center(im, MUD, x + (n - 1) * 8, y - 3 + (f + n * 4) % 10)
            out.append((117, dirty))
        return out
    a.run(back=back, deep=deep)


_p = P(6, 6); _p.oval("#3a2010", 0, 0, 5, 5); _p.oval("#a86c34", 1, 1, 3, 3); MUD = _p.im


def cascade():
    """O código cai em colunas largas; a faixa vazia anda e o herói anda com ela."""
    lanes = [46 + k * 38 for k in range(6)]
    waves = [(20, 1), (38, 2), (56, 4)]
    a = Act(M, "mago-5-cascata", "5. Cascata de Código", 78, Boss("mago", [(0, 160, 62)], GLOW, [(3, 14), (22, 28), (40, 46), (58, 64)]),
            [Man("taroba", [(0, 160, 134), (8, 160, 134), (15, 102, 130), (28, 102, 130), (33, 140, 128), (46, 140, 128), (54, 216, 130)], look=0), Man("mendigo", [(0, 118, 112), (12, 118, 112), (15, 106, 106), (30, 106, 106), (45, 112, 108), (48, 134, 108), (56, 208, 110)], hurt=(39,), look=0)])
    a.pop("-1 coração", 106, 56, RED, 39)

    def back(im, f):
        for t, safe in waves:
            if t - 12 <= f < t:
                for k, x in enumerate(lanes):
                    if k != safe:
                        zone(im, "rectangle", (x + 1, 68, x + 35, 144), "#ff4a6a", .16 + .26 * (f - t + 12) / 12, "#ff9aa8" if f % 2 else "#ff4a6a")
                    else:
                        zone(im, "rectangle", (x + 1, 68, x + 35, 144), "#3dffa0", .2, "#3dffa0")

    def front(im, f):
        for t, safe in waves:
            if t <= f < t + 9:
                k9 = f - t
                for k, x in enumerate(lanes):
                    if k == safe:
                        continue
                    y1 = min(146, 60 + (k9 + 1) * 44)
                    lay = Image.new("RGBA", (36, 180)); d = ImageDraw.Draw(lay)
                    d.rectangle((1, 60, 35, y1), fill=(18, 170, 110, 200)); d.rectangle((6, 60, 30, y1), fill=(61, 255, 160, 215)); d.rectangle((13, 60, 23, y1), fill=(232, 255, 242, 235))
                    r = Random(k + f)
                    for yy in range(62, y1 - 8, 10):
                        for xx in (2, 14, 27):
                            lay.alpha_composite(DIG[r.choice("01"), 0 if xx == 14 else 3], (xx, yy))
                    if k9 > 5:
                        lay = fade(lay, 1 - (k9 - 5) / 4)
                    im.alpha_composite(lay, (x, 0))
    a.run(back=back, front=front)


def zero():
    big0 = number("0", 92, 62, ("#7c88ac", "#e4eaf8", "#ffffff"), 18)
    ones = [(76, 144), (252, 140), (238, 104)]
    big1 = number("1", 34, 50, ("#b8700c", "#ffbe3a", "#fff0b0"), 11)
    cx, cy = 130, 144
    a = Act(M, "mago-6-buraco", "6. Buraco do Zero", 82, Boss("mago", [(0, 214, 76)], GLOW, [(3, 74)], left=True),
            [Man("taroba", [(0, 184, 124), (16, 184, 124), (28, 132, 122)], look=0), Man("mendigo", [(0, 226, 136), (30, 226, 136), (38, 200, 128)], hurt=(41,), look=3)])
    a.shake = {**boom(0, 40), **boom(0, 44)}; a.pop("-3 corações", 212, 86, RED, 42); a.pop("coube!", 132, 78, OK, 44)

    def back(im, f):
        if 8 <= f < 40:
            k = (f - 8) / 32
            zone(im, "rectangle", (42, 66, 277, 146), "#ff4a6a", .12 + .4 * k, "#ff9aa8")
            center(im, fade(tint(big0, "#1b1424", .6), .45), cx, cy)
            zone(im, "ellipse", (cx - 28, cy - 46, cx + 26, cy - 16), "#3dffa0", .6, "#e8fff2")
            t = f"Apagando em {max(1, 3 - (f - 8) // 11)} s"; write(im, t, 56, 50, GOLD)
        if f >= 44 and f < 74:
            for x, y in ones:
                zone(im, "ellipse", (x - 18, y - 6, x + 18, y + 6), "#08120f", .5)

    def deep(f):
        if not 32 <= f < 74:
            return []
        dy = max(0, 40 - f) * 24
        k = 1 if f < 64 else 1 - (f - 64) / 10
        # o zero cai deitado em volta do herói: a parte de trás fica atrás dele
        top, bot = big0.crop((0, 0, big0.width, 34)), big0.crop((0, 34, big0.width, big0.height))
        out = [(cy - 60, lambda im, f: center(im, fade(top, k), cx, cy - (big0.height - 34) - dy)), (cy + 1, lambda im, f: center(im, fade(bot, k), cx, cy - dy))]
        for n, (x, y) in enumerate(ones):
            d1 = max(0, 40 + n * 2 - f) * 24
            out.append((y, lambda im, f, x=x, y=y, d1=d1: center(im, fade(big1, k), x, y - d1)))
        return out

    def front(im, f):
        if 40 <= f < 48:
            for n, c in enumerate(("#ffffff", "#3dffa0", GOLD)):
                ring(im, cx, cy - 22, 50 + (f - 40) * 22 - n * 8, c, 2)
        if f >= 64:
            for n, (x, y) in enumerate(ones + [(cx - 30, cy), (cx + 30, cy)]):
                bits(im, x, y, f - 64, 10, n)
    a.run(back=back, deep=deep, front=front)


if __name__ == "__main__":
    main(dict(cenario=scene, zero_ou_um=choose, desfile=parade, provador=fitting, moletons=mud, cascata=cascade, buraco=zero))
