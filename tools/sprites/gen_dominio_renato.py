"""Proposta de domínio do Renato: Reino da Fumaça. Uso: gen_dominio_renato.py PASTA [previa] [poder...]"""
from chefes_base import *

EMBER = ("#8a2b22", "#e2532d", "#ff9a3c", "#fff1a6")


def leaf(p, cx, cy, r, tones, turn=0.0, flat=1.0):
    """Folha de sete pontas."""
    dark, mid, light = tones
    for a, k in ((-2.25, .45), (2.25, .45), (-1.5, .72), (1.5, .72), (-.78, .92), (.78, .92), (0, 1.08)):
        t = a + turn
        ux, uy = sin(t), -cos(t)
        n, q = r * k, max(1.0, r * .15)
        pt = lambda d, s: (cx + ux * d - uy * s, cy + (uy * d + ux * s) * flat)
        p.poly(dark, (cx, cy), pt(n * .45, q + .6), pt(n, 0), pt(n * .45, -q - .6))
        p.poly(mid, (cx, cy), pt(n * .45, q * .7), pt(n * .92, 0), pt(n * .45, -q * .5))
        p.line(light, (cx, cy), pt(n * .7, 0))
    p.line(dark, (cx, cy), (cx - sin(turn) * r * .5, cy + cos(turn) * r * .5 * flat), width=max(1, r // 9))


LEAF = ("#17593a", "#36a853", "#a6ec6e")


def plant(i, big=False):
    p = P(40, 50)
    s = sin(tau * i / 8) * 1.4
    p.line("#17593a", (20, 44), (20 + s * .5, 14), width=2)
    for x, y, r, t in ((9, 33, 11, -.7), (31, 33, 11, .7), (12, 23, 10, -.45), (28, 23, 10, .45), (20, 14, 12, 0)):
        k = (46 - y) / 32
        leaf(p, x + s * k, y, r, LEAF, t + s * .04)
    p.poly("#3a2230", (9, 40), (31, 40), (28, 49), (12, 49)); p.box("#7a4a5e", 8, 39, 32, 42); p.box("#a8708a", 8, 39, 32, 39); p.box("#5a3548", 13, 43, 16, 48)
    return p.outline().im


def cig(h, w=14, i=0, lit=True):
    """Cigarro em pé: filtro embaixo, brasa em cima."""
    p = P(w + 6, h + 4)
    x0, x1 = 3, w + 2
    p.box("#efe6da", x0, 8, x1, h); p.box("#ffffff", x0 + 2, 8, x0 + 4, h); p.box("#c3b6c4", x1 - 2, 8, x1, h)
    ft = h - max(9, h // 3)
    p.box("#d9863c", x0, ft, x1, h); p.box("#f6b35c", x0 + 2, ft, x0 + 4, h); p.box("#a85a2a", x1 - 2, ft, x1, h); p.box("#ffd27a", x0, ft - 2, x1, ft - 1)
    r = Random(3)
    for _ in range(h // 4):
        p.dot("#a85a2a", (r.randrange(x0 + 1, x1), r.randrange(ft + 2, h)))
    p.box("#6d6483", x0 + 1, 2, x1 - 1, 5); p.box("#a79fb8", x0 + 2, 2, x0 + 5, 4)
    a, b = (EMBER[1], EMBER[2]) if i % 4 < 2 else (EMBER[2], EMBER[3])
    p.box(a if lit else "#4b4460", x0, 5, x1, 9); p.box(b if lit else "#6d6483", x0 + 2, 6, x1 - 3, 7)
    return p.outline().im


def skullface(p, cx, cy, r, bone, dark, eye):
    p.oval(bone[0], cx - r, cy - r, cx + r, cy + r * .75); p.oval(bone[1], cx - r + 1, cy - r, cx + r * .7, cy + r * .5)
    p.box(bone[0], cx - r * .55, cy + r * .4, cx + r * .55, cy + r * 1.15); p.box(bone[1], cx - r * .5, cy + r * .4, cx + r * .3, cy + r * .95)
    q = r * .34
    for s in (-1, 1):
        p.oval(dark, cx + s * r * .43 - q, cy - q * .7, cx + s * r * .43 + q, cy + q * 1.2)
        e = max(1, r // 7)
        (p.oval if e > 2 else p.box)(eye[0], cx + s * r * .43 - e, cy - e + 1, cx + s * r * .43 + e, cy + e + 1)
        if e > 2:
            p.oval(eye[1], cx + s * r * .43 - e // 2, cy - e // 2 + 1, cx + s * r * .43 + e // 2, cy + e // 2 + 1)
        p.dot(eye[1], (cx + s * r * .43, cy + 1))
    p.poly(dark, (cx, cy + r * .28), (cx - r * .14, cy + r * .55), (cx + r * .14, cy + r * .55))
    for k in range(-2, 3):
        p.line(dark, (cx + k * r * .22, cy + r * .75), (cx + k * r * .22, cy + r * 1.1))


def soul(i, r=8, w=34, h=44):
    """Finado: caveira de fumaça com véu esfiapado e braços compridos."""
    p = P(w, h)
    cx = w // 2
    q = sin(tau * i / 8)
    for c, k in (("#3a2a58", 0), ("#6d5a94", 2), ("#a392c4", 5)):
        pts = [(cx - r - 1 + k, 13)]
        for n in range(7):
            x = cx - r - 3 + k + n * (2 * r + 6 - 2 * k) / 6
            pts.append((x + 2 * sin(tau * i / 8 + n), h - 4 - k * 1.5 - (6 if n % 2 else 0)))
        pts.append((cx + r + 1 - k, 13))
        p.poly(c, *pts)
    for s in (-1, 1):
        y = 22 + q * 2 * s
        p.line("#3a2a58", (cx + s * 6, 19), (cx + s * 12, y), (cx + s * 14, y + 7), width=3); p.line("#a392c4", (cx + s * 6, 19), (cx + s * 12, y), (cx + s * 14, y + 6))
        for d in (-1, 1):
            p.dot("#e4deec", (cx + s * 14 + d, y + 8))
    p.oval("#3a2a58", cx - r - 2, 1, cx + r + 2, 20)
    skullface(p, cx, 10, r - 1, ("#b8aec8", "#f1ecf6"), "#1b1424", (EMBER[1], EMBER[3]))
    return p.outline().im


SOUL = [soul(i) for i in range(8)]
PLANT = [plant(i) for i in range(8)]
PILLAR = [cig(58, 15, i) for i in range(4)]
BUTT = [cig(40, 13, i) for i in range(4)]


class Smoke:
    colors, accent = ("#12291f", "#7fd65a", "#e6ffc0"), "#8fe06a"

    def __init__(self):
        p = P(W, H)
        r = Random(8)
        p.box("#1f5140", 0, 40, W, H)
        for y in range(3, 12):
            for x in range(-1, 20):
                x0 = x * 24 + (12 if y % 2 else 0)
                t = ("#235a47", "#1f5140", "#27624c", "#215545")[r.randrange(4)]
                p.box(t, x0, y * 16 - 4, x0 + 22, y * 16 + 10); p.box("#2f7058", x0, y * 16 - 4, x0 + 22, y * 16 - 4); p.box("#174033", x0, y * 16 + 11, x0 + 23, y * 16 + 11); p.box("#174033", x0 + 23, y * 16 - 4, x0 + 23, y * 16 + 11)
                if r.random() < .1:
                    p.line("#e2532d", (x0 + 5, y * 16 + 6), (x0 + 9, y * 16 + 2), (x0 + 13, y * 16 + 4)); p.dot("#ff9a3c", (x0 + 9, y * 16 + 2))
        # emblema do reino, no meio do chão
        for q, c in ((50, "#2f7058"), (47, "#1b4a3a"), (44, "#2a664f"), (42, "#215545")):
            p.oval(c, 160 - q * 1.35, 112 - q * .62, 160 + q * 1.35, 112 + q * .62)
        leaf(p, 160, 118, 34, ("#1b4a3a", "#317a5a", "#3d9068"), flat=.7)
        # parede de fumaça
        for y in range(46):
            c = ("#160f26", "#1d1433", "#271a42", "#332253", "#412c66")[min(4, y // 9)]
            p.line(c, (0, y), (W, y))
        p.box("#0f1a1c", 0, 44, W, 47)
        # trono: cinzeiro com espaldar de folha
        leaf(p, 160, 30, 30, ("#0f3d2c", "#2f9a4c", "#b9f57a"))
        p.box("#4b2a4a", 144, 14, 175, 44); p.box("#7a4470", 146, 12, 173, 42); p.box("#a8608e", 148, 14, 171, 16); p.box("#5a3056", 150, 18, 169, 40)
        skullface(p, 160, 10, 7, ("#b8aec8", "#f1ecf6"), "#1b1424", (EMBER[1], EMBER[3]))
        p.oval("#2b2440", 126, 36, 194, 54); p.oval("#6d6483", 126, 32, 194, 49); p.oval("#a79fb8", 129, 33, 188, 45); p.oval("#3a3350", 135, 36, 186, 46)
        for x in (133, 158, 182):
            p.box("#a79fb8", x, 43, x + 6, 48)
        for x, y in ((141, 38), (170, 38)):
            p.box("#efe6da", x, y, x + 9, y + 3); p.box("#d9863c", x + 6, y, x + 9, y + 3); p.dot("#e2532d", (x, y + 1))
        self.base = p.im
        # rostos de fumaça ao fundo
        self.faces = []
        for q in (15, 12):
            g = P(70, 44)
            for k in range(8):
                a = tau * k / 8
                x, y = 35 + 19 * cos(a), 22 + 9 * sin(a)
                g.oval("#4a3672", x - 11, y - 9, x + 11, y + 9)
            skullface(g, 35, 20, q, ("#5b4684", "#7a64a6"), "#160f26", (EMBER[1], EMBER[2]))
            self.faces.append(g.im)

    def aura(self, im, f, x, y):
        for k in range(5):
            a = tau * (k / 5 + f / 40)
            smoke(im, "roxa", x + 13 * cos(a), y - 5 + 5 * sin(a), 6, k, .75)

    def ground(self, f):
        im = Image.new("RGBA", (W, H))
        im.alpha_composite(self.base)
        for k, x in enumerate((44, 226, 276)):
            face = self.faces[k % 2]
            a = Image.new("RGBA", (70, 44)); a.alpha_composite(face)
            im.alpha_composite(a, (round(x - 24 + 7 * sin(tau * (f / 72 + k / 3))), round(2 + 2 * cos(tau * f / 36 + k))))
        for k, x in enumerate((8, 92, 212, 296)):
            pic = PILLAR[(f // 2 + k) % 4]
            im.alpha_composite(pic, (x - 2, -4))
            for n in range(3):
                t = ((f / 24 + n / 3 + k * .2) % 1)
                if t < .5:
                    smoke(im, "cinza", x + 8 + 5 * sin(f / 5 + n * 2 + k), 4 - t * 16, 6, n, .8)
        for k, (x, y) in enumerate(((20, 88), (300, 88), (20, 132), (300, 132))):
            shadow(im, x, y - 2, 26); center(im, PLANT[(f // 2 + k * 2) % 8], x, y)
        return im

    def air(self, im, f):
        for k in range(16):       # névoa rasteira só na borda de baixo e dos lados
            x = (k * 24 + f * 5 * (1 if k % 2 else -1)) % 384 - 32
            smoke(im, "cinza" if k % 3 else "verde", x, 177 + 3 * sin(k + tau * f / 36), 13, k, .55)
        d = ImageDraw.Draw(im)
        r = Random(4)
        for k in range(16):
            x, o = r.randrange(6, 314), r.randrange(120)
            d.point((round(x + 4 * sin((f + o) / 5)), 165 - (o + f * 3) % 120), fill=EMBER[2 + k % 2])


R = Smoke()
GLOW = "#e6ffc0"
RED, OK, GOLD = "#ff6b5a", "#b9f57a", "#ffd27a"


def scene():
    a = Act(R, "renato-0-cenario", "Reino da Fumaça", 60, Boss("renato", [(0, 160, 88), (30, 160, 88), (42, 186, 104), (60, 186, 104)], GLOW, [(10, 28), (44, 60)]),
            [Man("taroba", [(0, 112, 134), (30, 112, 134), (44, 150, 122)], [(45, 60)], look=2), Man("mendigo", [(0, 208, 140), (34, 208, 140), (46, 222, 116)], [(47, 60)], look=3)])
    fr = [a.frame(f) for f in range(60)]
    op = []
    pose = [b for b in a.boss.fr[4:7]]
    opening(op, "Renato", "Reino da Fumaça", R.colors, pose, [])
    wave(op, fr[0], R.colors)
    a.save(op + fr)


def souls():
    a = Act(R, "renato-1-finados", "1. Os Finados", 74, Boss("renato", [(0, 160, 84)], GLOW, [(2, 14), (40, 46)]),
            [Man("taroba", [(0, 110, 122), (18, 110, 122), (24, 100, 124)], [(25, 32), (50, 56)], look=3), Man("mendigo", [(0, 206, 134), (34, 206, 134), (50, 214, 138)], hurt=(44, 49, 54), look=2)])
    a.pop("sumiu!", 76, 92, OK, 30); a.pop("sem ar!", 214, 104, RED, 44); a.pop("sumiu!", 190, 108, OK, 62)
    way = [([(0, 52, 100), (12, 52, 100), (30, 78, 126)], 30), ([(0, 262, 96), (12, 262, 96), (40, 226, 134), (74, 224, 136)], 99), ([(0, 100, 160), (14, 100, 160), (56, 186, 140)], 62)]
    a.men[0].path += [(50, 100, 124), (58, 160, 138)]; a.men[0].hits = [(25, 32), (58, 66)]; a.men[0].look = None

    def deep(f):
        out = []
        for k, (w, end) in enumerate(way):
            x, y = key(w, f)
            if f < 12:
                def rise(im, f, x=x, y=y, k=k):
                    shadow(im, x, y, 30)
                    s = SOUL[(f + k) % 8]
                    h = round(s.height * f / 12)
                    if h > 2:
                        center(im, s.crop((0, 0, s.width, h)), x, y)
                    for n in range(4):
                        smoke(im, "roxa", x + (n - 1.5) * 9, y - 2 + n % 2 * 3, 9, n + f // 3)
                out.append((y, rise))
            elif f < end:
                def go(im, f, x=x, y=y, k=k):
                    shadow(im, x, y, 22); s = SOUL[(f + k) % 8]; center(im, s if x < 160 else s.transpose(FL), x, y - 3 + 2 * sin(f / 3 + k))
                out.append((y + (6 if k == 1 else 0), go))
            elif f < end + 8:
                out.append((y, lambda im, f, x=x, y=y, e=end: [smoke(im, "roxa", x + (f - e) * 3 * cos(q), y - 16 + (f - e) * 2 * sin(q), 9, n, 1 - (f - e) / 9) for n, q in enumerate((0, 1.2, 2.5, 3.8, 5))]))
        return out
    a.run(deep=deep)


def reaper():
    p = P(150, 120)
    # véu de fumaça
    for c, k in (("#1f1636", 0), ("#3a2a58", 6), ("#5b4684", 16)):
        pts = [(46 + k, 34)]
        for n in range(11):
            pts.append((20 + k * 1.3 + n * (110 - k * 2.6) / 10, 112 - k * .7 - (11 if n % 2 else 0)))
        p.poly(c, *pts, (104 - k, 34))
    p.oval("#1f1636", 46, 4, 104, 62); p.oval("#3a2a58", 49, 5, 98, 54); p.oval("#160f26", 55, 14, 95, 60)
    skullface(p, 75, 34, 17, ("#b8aec8", "#f4eff8"), "#1b1424", (EMBER[1], EMBER[3]))
    for s in (-1, 1):
        p.line("#1f1636", (75 + s * 26, 58), (75 + s * 44, 74), (75 + s * 34, 88), width=11); p.line("#5b4684", (75 + s * 26, 57), (75 + s * 43, 73), (75 + s * 34, 87), width=6)
        for n in range(3):
            p.line("#f1ecf6", (75 + s * 34, 87), (75 + s * (30 + n * 4), 96), width=2)
    for x in range(58, 95, 7):
        p.box("#e4deec", x, 60, x + 3, 63)
    leaf(p, 75, 74, 9, LEAF)
    return p.outline().im


REAPER = reaper()


def scythe(im, ang, k=1):
    """Foice de cinza: cabo de cigarro e lâmina de brasa."""
    lay = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(lay)
    ox, oy = 160, 74
    ux, uy = cos(ang), sin(ang) * .72
    L = 122
    for w, c in ((7, INK), (5, "#c3b6c4"), (3, "#ffffff")):
        d.line((ox, oy, ox + ux * L, oy + uy * L), fill=c, width=w)
    d.line((ox, oy, ox + ux * 36, oy + uy * 36), fill="#d9863c", width=5)
    hx, hy = ox + ux * L, oy + uy * L
    for off, c in ((0, INK), (2, EMBER[0]), (4, EMBER[1]), (7, EMBER[2]), (10, EMBER[3])):
        pts = []
        for n in range(9):
            t = ang - n * .085; r = L + 2 - n * 1.5
            pts.append((ox + cos(t) * r, oy + sin(t) * .72 * r))
        for n in range(8, -1, -1):
            t = ang - n * .085; r = L - 24 + off * 1.2 + n * 2.4
            pts.append((ox + cos(t) * min(r, L + 2 - n * 1.5), oy + sin(t) * .72 * min(r, L + 2 - n * 1.5)))
        d.polygon([(round(x), round(y)) for x, y in pts], fill=c)
    im.alpha_composite(lay)


def scy():
    a = Act(R, "renato-2-foice", "2. Foice do Compadre", 70, Boss("renato", [(0, 160, 94)], GLOW, [(4, 40)]),
            [Man("taroba", [(0, 214, 132), (14, 214, 132), (30, 104, 136)], [(52, 66)]), Man("mendigo", [(0, 236, 112), (24, 236, 112), (36, 220, 122)], hurt=(41,))])
    a.men[0].path += [(44, 104, 136), (52, 136, 108)]
    a.shake = boom(0, 41); a.pop("-2 corações", 226, 88, RED, 41); a.pop("escapou!", 104, 98, OK, 40)

    def back(im, f):
        if 10 <= f < 41:
            lay = Image.new("RGBA", (W, H))
            ImageDraw.Draw(lay).pieslice((160 - 124, 74 - 92, 160 + 124, 74 + 92), 0, 88, fill=(226, 83, 45, 70 + (40 if f // 2 % 2 else 0) + (f - 10) * 2), outline="#ffd27a", width=1)
            im.alpha_composite(lay)

    def deep(f):
        k = min(1, max(0, (f - 3) / 8)) * min(1, max(0, (58 - f) / 8))

        def fig(im, f):
            if k > 0:
                center(im, fade(REAPER, .94 * k), 160, 112 + 2 * sin(f / 4))
                for n in range(9):
                    smoke(im, "roxa", 160 + (n - 4) * 13, 108 + 3 * sin(f / 3 + n), 13, n, k * .95)
        return [(60, fig)]

    def front(im, f):
        if 12 <= f < 54:
            ang = -.35 if f < 37 else -.35 + min(1, (f - 36) / 7) * 2.2
            if 37 <= f < 46:
                lay = Image.new("RGBA", (W, H)); ImageDraw.Draw(lay).pieslice((160 - 122, 74 - 88, 160 + 122, 74 + 88), -20, max(-19, ang * 57), fill=(255, 210, 122, 110))
                ImageDraw.Draw(lay).ellipse((160 - 84, 74 - 60, 160 + 84, 74 + 60), fill=(0, 0, 0, 0)); im.alpha_composite(lay)
            scythe(im, ang + (.04 * sin(f) if f < 37 else 0))
    a.run(back=back, deep=deep, front=front)


def joint(im, ang, f, x=160, y=108, L=118):
    """Beque deitado, girando. Vai engrossando até a brasa."""
    lay = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(lay)
    ux, uy = cos(ang), sin(ang) * .62
    n = hypot(ux, uy); px, py = -uy / n, ux / n
    def quad(a, b, wa, wb, c, up=0):
        d.polygon([(round(x + ux * a + px * wa), round(y - up + uy * a + py * wa)), (round(x + ux * b + px * wb), round(y - up + uy * b + py * wb)),
                   (round(x + ux * b - px * wb), round(y - up + uy * b - py * wb)), (round(x + ux * a - px * wa), round(y - up + uy * a - py * wa))], fill=c)
    quad(4, L + 6, 5, 11, (10, 6, 16, 110), -6)
    quad(2, L + 2, 5, 11, INK, 4); quad(4, L, 4, 9.5, "#d9cba6", 4); quad(4, L, 3, 7, "#f6edcf", 5); quad(4, L, 1, 2, "#ffffff", 7)
    for k in range(5):
        a = 30 + k * 16
        d.line((x + ux * a + px * 6, y - 4 + uy * a + py * 6, x + ux * (a + 9) - px * 6, y - 4 + uy * (a + 9) - py * 6), fill="#c9b98f")
    quad(4, 24, 4, 5, "#36a853", 4); quad(4, 24, 2, 2, "#a6ec6e", 6)
    b = f // 2 % 2
    quad(L - 7, L + 3, 9, 9.5, EMBER[1 + b], 4); quad(L - 5, L + 2, 5, 5.5, EMBER[2 + b], 5)
    im.alpha_composite(lay)
    return x + ux * L, y + uy * L - 4


def spin():
    # o herói anda no compasso do beque; o outro fica parado e apanha
    path = [(0, 160 + 66 * cos(1.9), 112 + 40 * sin(1.9))]
    for f in range(14, 73, 2):
        t = 1.9 + (f - 14) * .083
        path.append((f, 160 + 76 * cos(t), 112 + 42 * sin(t)))
    a = Act(R, "renato-3-roda", "3. Roda do Beque", 72, Boss("renato", [(0, 160, 114)], GLOW, [(4, 72)]),
            [Man("taroba", path), Man("mendigo", [(0, 92, 90), (46, 92, 90), (50, 80, 82)], hurt=(46,), look=2)])
    a.pop("-1 coração", 92, 56, RED, 46); a.pop("no compasso", 214, 72, OK, 58)
    ang = lambda f: 0.75 if f < 14 else .75 + (f - 14) * .083
    heads = []

    def back(im, f):
        ring(im, 160, 110, 118, "#8fe06a", 1, .62)
        for k in range(14):
            t = ang(f) - k * .13
            if f >= 14 and t > .7:
                smoke(im, "verde", 160 + 112 * cos(t), 108 + 112 * .62 * sin(t), 13 if k < 7 else 9, k, .8 - k * .05)

    def front(im, f):
        x, y = joint(im, ang(f), f)
        for k in range(3):
            smoke(im, "cinza", x + 3 * sin(f / 2 + k), y - 8 - k * 6, 6, k, .9 - k * .2)
        s, bx, by = a.boss.pose(f)
        if sin(ang(f)) < .35:
            center(im, s, bx, by + 1)
    a.run(back=back, front=front)


def rain():
    fall = [(16, 98, 104), (22, 224, 142), (28, 150, 146)]
    a = Act(R, "renato-4-bitucas", "4. Chuva de Bitucas", 80, Boss("renato", [(0, 212, 92), (34, 212, 92), (52, 134, 108), (54, 116, 108)], GLOW, [(3, 26)]),
            [Man("taroba", [(0, 100, 106), (10, 100, 106), (17, 72, 116), (56, 72, 116), (62, 92, 114)], [(63, 80)]), Man("mendigo", [(0, 214, 132), (17, 214, 132), (22, 196, 128), (52, 196, 128), (62, 142, 116)], [(63, 80)], hurt=(23,), look=2)])
    a.pop("-1 coração", 200, 98, RED, 23); a.pop("pegou fogo!", 118, 66, GOLD, 54); a.pop("dano cheio", 118, 66, OK, 67); a.shake = {**boom(0, 16), **boom(0, 22), **boom(0, 28)}

    def back(im, f):
        for t, x, y in fall:
            if t - 13 <= f < t:
                k = (f - t + 13) / 13
                zone(im, "ellipse", (x - 20, y - 10, x + 20, y + 8), "#e2532d", .25 + .3 * k, "#ffd27a" if f % 2 else "#e2532d")
            elif f >= t:
                zone(im, "ellipse", (x - 24, y - 11, x + 24, y + 9), "#ff9a3c", .22 + .08 * (f // 2 % 2), "#e2532d")

    def deep(f):
        out = []
        for n, (t, x, y) in enumerate(fall):
            if f >= t - 6:
                def bt(im, f, t=t, x=x, y=y, n=n):
                    dy = max(0, t - f) * 26
                    s = BUTT[(f // 2 + n) % 4].transpose(Image.Transpose.FLIP_TOP_BOTTOM)
                    center(im, s, x, y + 2 - dy)
                    if f >= t:
                        for q in range(4):
                            p2 = ((f + q * 3) % 12) / 12
                            smoke(im, "cinza", x + (q - 1.5) * 8, y - p2 * 22, 6, q, .8 - p2 * .6)
                        if f < t + 6:
                            ring(im, x, y, 10 + (f - t) * 7, EMBER[3], 2)
                out.append((y, bt))
        if f >= 54:
            def burn(im, f):
                x, y = key(a.boss.path, f)
                p = P(40, 46)
                for k, c in enumerate(EMBER):
                    for q in (-9, 0, 9):
                        h = (30 if q == 0 else 20) * (1 - k * .22); w = 8 - k * 1.7; s = 2 * sin(f * 1.3 + q)
                        p.poly(c, (20 + q - w, 44), (20 + q - w * .6, 44 - h * .5), (20 + q + s, 44 - h), (20 + q + w * .7, 44 - h * .5), (20 + q + w, 44))
                center(im, fade(p.im, .8), x, y + 3)
            out.append((109, burn))
        return out
    a.run(back=back, deep=deep)


def high():
    spots = [(92, 98), (160, 90), (232, 98)]
    a = Act(R, "renato-5-brisa", "5. Brisa Pesada", 82, None,
            [Man("taroba", [(0, 118, 140), (34, 118, 140), (50, 206, 108)], [(51, 82)]), Man("mendigo", [(0, 196, 146), (30, 196, 146), (50, 114, 108)], [(51, 58)], hurt=(58,), look=1)])
    a.men[0].look = None
    real = Boss("renato", [(0, 160, 90)], GLOW)
    a.pop("era falso!", 94, 60, RED, 56); a.pop("tem sombra!", 232, 60, OK, 52)
    cur = lambda f: spots if f >= 14 else [(160, 90)]

    def back(im, f):
        if f >= 6:
            k = min(1, (f - 6) / 10)
            for n in range(12):
                q = tau * n / 12 + f * .03
                smoke(im, "verde", 160 + (70 + 50 * (n % 2)) * cos(q) * k, 120 + 34 * sin(q) * k, 18, n, .5)

    def deep(f):
        out = []
        for k, (x, y) in enumerate(cur(f)):
            if f < 14:
                x, y = 160, 90
            elif f < 20:
                x, y = 160 + (x - 160) * (f - 14) / 6, 90 + (y - 90) * (f - 14) / 6
            if k == 0 and f >= 57 and len(cur(f)) == 3:
                if f < 66:
                    out.append((y, lambda im, f, x=x, y=y: [smoke(im, "verde", x + (f - 57) * 3 * cos(q), y - 14 + (f - 57) * 2 * sin(q), 13, n, 1 - (f - 57) / 10) for n, q in enumerate((0, 1, 2, 3, 4, 5))]))
                continue

            def bd(im, f, x=x, y=y, k=k):
                s = real.fr[5 if f < 20 or f % 12 < 3 else (0, 2)[f // 5 % 2]]
                s = s.transpose(FL) if x > 150 else s
                true = f < 14 or k == 2
                if true:
                    sh = Image.new("RGBA", (34, 10)); ImageDraw.Draw(sh).ellipse((0, 0, 33, 9), fill=(6, 10, 16, 215)); center(im, sh, x, y + 4)
                if not true:
                    s = fade(tint(s, "#8fe06a", .22), .86)
                if true and f >= 53 and (f - 53) % 5 == 1:
                    s = tint(s, "#ffffff", .7)
                center(im, rim(s, GLOW), x, y + 1 - (0 if true else 3 + round(sin(f / 3 + k))))
            out.append((y, bd))
        return out

    def front(im, f):
        for m in a.men:       # quem respirou fica tonto
            if 16 <= f < 62:
                x, y = m.at(f)
                for n in range(3):
                    q = f / 4 + n * tau / 3
                    center(im, MINI, x + 10 * cos(q), y - 30 + 3 * sin(q))
    a.run(back=back, deep=deep, front=front)


_m = P(9, 9); leaf(_m, 4, 6, 4, LEAF); MINI = _m.outline().im


def skullsmoke():
    p = P(190, 130)
    r = Random(2)
    for c, d in (("#3a2a58", 0), ("#6d6483", 4), ("#a79fb8", 9)):
        r = Random(2)
        for k in range(18):
            a = tau * k / 18
            q = 24 + r.randrange(9) - d
            x, y = 95 + 62 * cos(a), 62 + 34 * sin(a)
            p.oval(c, x - q, y - q * .8, x + q - d * .4, y + q * .8 - d * .4)
    skullface(p, 95, 54, 42, ("#a79fb8", "#f1ecf6"), "#1b1424", (EMBER[1], EMBER[3]))
    return p.im


BIGSKULL = skullsmoke()


def last():
    but = [(98, 128), (232, 130)]
    a = Act(R, "renato-6-tragada", "6. Última Tragada", 82, Boss("renato", [(0, 160, 82)], GLOW, [(4, 78)]),
            [Man("taroba", [(0, 126, 116), (10, 126, 116), (24, 96, 142), (82, 96, 142)], look=1), Man("mendigo", [(0, 196, 126), (8, 196, 126), (20, 206, 136), (42, 176, 108), (48, 174, 116), (54, 188, 148)], hurt=(50,), look=1)])
    a.shake = {**boom(0, 48), **boom(0, 52)}; a.pop("-3 corações", 192, 112, RED, 50); a.pop("protegido!", 84, 84, OK, 52)

    def back(im, f):
        if 8 <= f < 44:
            for k in range(26):
                r = Random(k)
                q = r.random() * tau
                d = 150 * (1 - ((f / 14 + r.random()) % 1))
                x, y = 160 + d * cos(q), 78 + d * .8 * abs(sin(q))
                smoke(im, ("cinza", "verde", "roxa")[k % 3], x, y, 6 + 5 * (d > 60), k, .8)
            for k in range(3):
                ring(im, 160, 80, 150 - (f * 9 + k * 50) % 150, "#e4deec", 1, .8)

    def deep(f):
        def b(im, f, x=0, y=0, n=0):
            zone(im, "ellipse", (x - 18, y - 8, x + 18, y + 8), "#ff9a3c", .2, "#e2532d")
            center(im, BUTT[(f // 2 + n) % 4].transpose(Image.Transpose.FLIP_TOP_BOTTOM), x, y + 2)
        return [(y, lambda im, f, x=x, y=y, n=n: b(im, f, x, y, n)) for n, (x, y) in enumerate(but)]

    def front(im, f):
        if 44 <= f < 66:
            k = min(1, (f - 43) / 6); z = .25 + .75 * k
            s = BIGSKULL.resize((round(190 * z), round(130 * z)), 0)
            center(im, fade(s, .9 if f < 56 else .9 * (66 - f) / 10), 160, 84 + 72 * k)
        if 8 <= f < 44:
            t = f"Tragando {max(1, 3 - (f - 8) // 12)} s"; write(im, t, 160 - text_width(t) // 2, 34, GOLD)
    a.run(back=back, deep=deep, front=front)


if __name__ == "__main__":
    main(dict(cenario=scene, finados=souls, foice=scy, roda=spin, bitucas=rain, brisa=high, tragada=last))
