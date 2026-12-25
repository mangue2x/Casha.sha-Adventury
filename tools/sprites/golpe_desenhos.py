"""Desenhos das armas corpo a corpo, em formas. Usado por gen_golpe.py.

A arma aponta para a direita e a mão segura no ponto (0, 0): x cresce para a ponta, y positivo é o
lado do fio (o golpe desce por ele). Cada unidade é um pixel do jogo; o contorno sai sozinho.
Um desenho é uma lista de (cor, pontos). `W[id]` guarda {"art", e opcionalmente "golpe"}: "golpe" é a
forma da arma durante o ataque (chicote esticado, sombrinha aberta).
"""
import math

# Tons: claro, médio, escuro.
ACO = ("f4fbff", "b4c4da", "6f7f9c")
FERRO = ("c3ccd8", "8590a6", "525c76")
ESCURO = ("8791ab", "545d7a", "343a55")
OURO = ("fff0a0", "f5bd42", "b06f27")
BRONZE = ("ffd59a", "d58d45", "8c4f2c")
COBRE = ("ffb98a", "c96f45", "7f3d2e")
MADEIRA = ("d99a5b", "a5683c", "6b3f28")
MADEIRA2 = ("b98050", "80502f", "513022")
PALHA = ("fff0b0", "e3c06a", "a87d3d")
COURO = ("c98a5a", "8f5637", "5a3425")
OSSO = ("fffbe6", "e8d9b0", "ab9469")
VERMELHO = ("ff8a7a", "d8403f", "8a2336")
ROSA = ("ffc2d8", "ee7fa8", "a54478")
AZUL = ("9fd0ff", "4a86d8", "2b4a90")
CIANO = ("dcfffa", "5fdcdc", "2589a0")
VERDE = ("c4ec86", "62a850", "2f6640")
ROXO = ("d9b0ff", "8a58d0", "4a2c80")
SOMBRA = ("a884e8", "5a3a98", "2c1c50")
PEDRA = ("cfc8bc", "968e88", "5e5863")
BRANCO = ("ffffff", "e4e6ee", "a5abc0")
LUZ = ("ffffff", "fff0a0", "ffb84a")
RAIO = ("ffffff", "ffee70", "e8a030")
FERRUGEM = ("dcb89a", "a87c6a", "6d4a48")
PRETO = ("6a6480", "3c3850", "262236")


def rect(c, x0, y0, x1, y1):
    return [(c, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])]


def poly(c, *pts):
    return [(c, list(pts))]


def ell(c, cx, cy, rx, ry=None, a0=0, a1=360):
    ry = rx if ry is None else ry
    n = 28
    pts = [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)]
    return [(c, pts)]


def line(c, w, *pts):
    out = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        d = math.hypot(bx - ax, by - ay) or 1
        nx, ny = -(by - ay) / d * w / 2, (bx - ax) / d * w / 2
        ex, ey = (bx - ax) / d * w * .2, (by - ay) / d * w * .2
        out.append((c, [(ax + nx - ex, ay + ny - ey), (bx + nx + ex, by + ny + ey), (bx - nx + ex, by - ny + ey), (ax - nx - ex, ay - ny - ey)]))
    return out


def ball(t, cx, cy, r, ry=None):
    """Bola com luz em cima."""
    ry = r if ry is None else ry
    return ell(t[2], cx, cy, r, ry) + ell(t[1], cx - r * .1, cy - ry * .18, r * .86, ry * .8) + ell(t[0], cx - r * .3, cy - ry * .42, r * .38, ry * .3)


def bar(t, x0, x1, w, y=0):
    """Cabo: metade clara, metade escura."""
    return rect(t[1], x0, y - w / 2, x1, y + w / 2) + rect(t[2], x0, y + w / 2 - max(1, w * .4), x1, y + w / 2)


def wrap(c, x0, x1, w, step=2):
    out = []
    x = x0
    while x < x1:
        out += rect(c, x, -w / 2, min(x + 1, x1), w / 2)
        x += step
    return out


def strip(c, x0, x1, ya, yb, tip, curve, lean, full):
    """Faixa de lâmina entre ya e yb, que afina nos últimos `tip` pixels em direção a `lean`."""
    top, low = [], []
    xs = sorted({x0 + (x1 - x0) * i / 10 for i in range(11)} | {x1 - tip})
    for x in xs:
        k = 1 if x <= x1 - tip or tip == 0 else (x1 - x) / tip
        bend = curve * ((x - x0) / (x1 - x0)) ** 2
        top.append((x, lean + (ya - lean) * k + bend)); low.append((x, lean + (yb - lean) * k + bend))
    return [(c, top + low[::-1])]


def blade(t, x0, x1, w, tip=3, curve=0, lean=None, rib=None):
    a, b = -w / 2, w / 2
    lean = 0 if lean is None else lean
    out = strip(t[1], x0, x1, a, b, tip, curve, lean, w) + strip(t[0], x0, x1, a, a + max(1, w * .34), tip, curve, lean, w) \
        + strip(t[2], x0, x1, b - max(1, w * .28), b, tip, curve, lean, w)
    if rib:
        out += strip(rib, x0, x1 - tip - 1, -.5, .5, 0, curve * .6, 0, w)
    return out


def hilt(grip, guard, w=2, back=3, gx=2, gh=6, gw=2, pommel=True):
    """Punho e guarda de espada; a mão fica entre o pomo e a guarda."""
    out = bar(grip, -back, gx, w)
    if pommel:
        out += rect(guard[1], -back - 1.5, -1.5, -back + .5, 1.5) + rect(guard[0], -back - 1.5, -1.5, -back + .5, -.5)
    return out + rect(guard[1], gx, -gh / 2, gx + gw, gh / 2) + rect(guard[0], gx, -gh / 2, gx + gw, -gh / 2 + 1.5) + rect(guard[2], gx, gh / 2 - 1.2, gx + gw, gh / 2)


def sword(t, L=16, w=3, grip=COURO, guard=OURO, tip=3, rib=None, curve=0, lean=None, **h):
    g = h.get("gx", 2) + h.get("gw", 2)
    return blade(t, g, g + L, w, tip, curve, lean, rib) + hilt(grip, guard, **h)


def pole(t, x0, x1, w=2, bands=None):
    out = bar(t, x0, x1, w)
    if bands:
        out += rect(bands, -2, -w / 2, -1, w / 2) + rect(bands, 1, -w / 2, 2, w / 2)
    return out


def head(t, x, w=6, L=6, neck=None):
    """Ponta de lança em folha."""
    out = poly(t[1], (x, 0), (x + L * .35, -w / 2), (x + L, 0), (x + L * .35, w / 2)) + poly(t[0], (x, 0), (x + L * .35, -w / 2), (x + L, 0)) \
        + poly(t[2], (x + L * .1, .6), (x + L * .35, w / 2), (x + L, .3))
    return out + (rect(neck, x - 1.5, -1.6, x + .5, 1.6) if neck else [])


def block(t, x0, x1, y0, y1, face=None):
    """Bloco de martelo: brilho em cima, sombra embaixo e as duas faces de bater."""
    out = rect(t[1], x0, y0, x1, y1) + rect(t[0], x0, y0, x0 + 1.3, y1) + rect(t[2], x1 - 1.6, y0, x1, y1)
    if face:
        out += rect(face[1], x0 - .7, y0, x1 + .7, y0 + 2) + rect(face[0], x0 - .7, y0, x0 + 1.5, y0 + 2) + rect(face[2], x0 - .7, y1 - 2, x1 + .7, y1)
    return out


def axe(t, x, h=7, L=6, back=0):
    """Lâmina de machado virada para o fio (y positivo). `back` faz a segunda, do outro lado."""
    def side(s, n):
        return poly(t[1], (x - L * .25, s * .8), (x + L * .25, s * .8), (x + L * .62, s * n * .72), (x + L * .3, s * n), (x - L * .3, s * n), (x - L * .62, s * n * .72)) \
            + poly(t[0], (x - L * .62, s * n * .72), (x + L * .62, s * n * .72), (x + L * .3, s * n), (x - L * .3, s * n)) \
            + poly(t[2], (x - L * .25, s * .8), (x + L * .25, s * .8), (x + L * .34, s * n * .35), (x - L * .34, s * n * .35))
    return side(1, h) + (side(-1, back) if back else [])


def scythe(t, x, R=9, w=3.4):
    """Foice: a lâmina nasce na ponta do cabo e curva para o lado do fio, de volta à mão."""
    out, inn, mid = [], [], []
    for i in range(13):
        a = math.radians(-80 + 118 * i / 12)
        k = 1 - (i / 12) ** 2
        cx, cy = x - R * .55, R * .9
        out.append((cx + math.cos(a) * R, cy + math.sin(a) * R)); inn.append((cx + math.cos(a) * (R - w * k), cy + math.sin(a) * (R - w * k)))
        mid.append((cx + math.cos(a) * (R - w * k * .45), cy + math.sin(a) * (R - w * k * .45)))
    return [(t[1], out + inn[::-1]), (t[2], out + mid[::-1]), (t[0], [((a + c) / 2, (b + d) / 2) for (a, b), (c, d) in zip(mid, inn)] + inn[::-1])]


def fist(t, cuff, r=4, knuckle=None):
    """Luva: punho, dedos e a faixa do pulso."""
    r *= .82
    out = rect(cuff[1], -3, -r * .62, 0, r * .62) + rect(cuff[0], -3, -r * .62, 0, -r * .62 + 1) + rect(cuff[2], -3, r * .62 - 1, 0, r * .62)
    out += poly(t[1], (0, -r * .8), (1, -r), (r + 1, -r), (r + 2.5, -r * .5), (r + 2.5, r * .6), (r + 1, r), (1, r), (0, r * .8))
    out += poly(t[0], (.6, -r + .1), (r + 1, -r), (r + 2, -r * .55), (.6, -r * .45)) + poly(t[2], (.6, r * .55), (r + 2.4, r * .5), (r + 1, r), (1, r))
    if knuckle:
        out += rect(knuckle[1], r + .8, -r * .75, r + 2.6, r * .75) + rect(knuckle[0], r + .8, -r * .75, r + 2.6, -r * .2)
    return out


def claws(t, x, L=6, n=3, gap=2.6):
    out = []
    for i in range(n):
        y = (i - (n - 1) / 2) * gap
        out += poly(t[1], (x, y - 1), (x + L * .6, y - .8), (x + L, y + 1), (x + L * .5, y + .9), (x, y + 1)) + poly(t[0], (x, y - 1), (x + L * .6, y - .8), (x + L, y + 1), (x + L * .5, y))
    return out


def umbrella(panels, x, r=9, h=9, shaft=MADEIRA, back=5):
    """Sombrinha aberta, vista de lado: a copa fica na ponta, com um gomo de cada cor."""
    out = pole(shaft, -back, x + 1)
    n = len(panels)
    for i, c in enumerate(panels):
        a, b = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        bow = lambda k: x + r * .75 * math.sqrt(max(0, 1 - k * k))
        rim = lambda k: x - r * .22 + r * .22 * (1 - abs(k)) * 1.2
        ks = [a + (b - a) * j / 4 for j in range(5)]
        out += [(c, [(bow(k), k * h) for k in ks] + [(rim(k), k * h) for k in ks[::-1]])]
    return out + rect(shaft[0], x + r * .75, -.8, x + r * .75 + 2, .8)


def closed(t, tip, x0=3, x1=20, w=5, shaft=MADEIRA, back=4, stripe=None):
    out = pole(shaft, -back, x1 + 2) + strip(t[1], x0, x1, -w / 2, w / 2, x1 - x0 - 3, 0, 0, w) + strip(t[0], x0, x1, -w / 2, -w / 2 + 1.6, x1 - x0 - 3, 0, 0, w) \
        + strip(t[2], x0, x1, w / 2 - 1.4, w / 2, x1 - x0 - 3, 0, 0, w)
    return out + (rect(stripe, x0 + 3, -w / 2, x0 + 4.5, w / 2) if stripe else []) + rect(tip, x1 + 1, -.8, x1 + 3, .8)


def fan(a, b, rib, x=2, r=13, spread=62, n=7):
    """Leque aberto."""
    out = []
    for i in range(n):
        p, q = math.radians(-spread + 2 * spread * i / n), math.radians(-spread + 2 * spread * (i + 1) / n)
        out += poly((a, b)[i % 2], (x, 0), (x + math.cos(p) * r, math.sin(p) * r), (x + math.cos(q) * r, math.sin(q) * r))
    out += ell(rib[1], x, 0, r * .42, r * .42, -spread, spread) + poly(rib[1], (x, 0), (x + math.cos(math.radians(spread)) * r * .42, -math.sin(math.radians(spread)) * r * .42), (x + math.cos(math.radians(spread)) * r * .42, math.sin(math.radians(spread)) * r * .42))
    return out + bar(rib, -3, 3, 3)


def pan(t, x, r, inner, handle=MADEIRA2, back=3):
    return pole(handle, -back, x - r + 1) + ell(t[2], x, 0, r) + ell(t[1], x - .3, -.4, r - .7) + ell(inner[2], x, 0, r - 2) + ell(inner[1], x + .3, .5, r - 2.7) + ell(inner[0], x - r * .28, -r * .3, r * .22)


def spoon(t, shaft, x=13, rx=5, ry=4, back=4, w=2):
    return pole(shaft, -back, x - rx + 1, w) + ell(t[1], x, 0, rx, ry) + ell(t[2], x + .4, .3, rx - 1.4, ry - 1.3) + ell(t[0], x - 1, -ry * .55, rx * .5, .9)


def pillow(t, trim, x=10, w=13, h=11):
    a, b = x - w / 2, x + w / 2
    H = h / 2
    out = poly(t[1], (a - 1, -H - 1), (x, -H + .7), (b + 1, -H - 1), (b - .5, 0), (b + 1, H + 1), (x, H - .7), (a - 1, H + 1), (a + .5, 0))
    out += poly(t[0], (a, -H), (x, -H + 1), (b, -H), (b - 2, -H + 3), (a + 2, -H + 3)) + poly(t[2], (a, H), (x, H - 1), (b, H), (b - 1, H - 3), (a + 1, H - 3))
    for px, py in ((a - .6, -H - .6), (b + .6, -H - .6), (a - .6, H + .6), (b + .6, H + .6)):
        out += rect(trim, px - .9, py - .9, px + .9, py + .9)
    return out


def bell(t, x=7, r=6, clap=OURO, handle=MADEIRA):
    """Sino segurado pela alça, com a boca para a frente."""
    out = pole(handle, -3, 3, 2) + ell(clap[1], x + 6, 0, 1.8)
    out += poly(t[1], (2, -2), (4, -r * .62), (9, -r * .7), (12, -r), (12, r), (9, r * .7), (4, r * .62), (2, 2)) + poly(t[0], (2, -2), (4, -r * .62), (9, -r * .7), (12, -r), (12, -r * .5), (4, -r * .25)) \
        + poly(t[2], (3, r * .4), (9, r * .45), (12, r * .6), (12, r), (9, r * .7), (4, r * .62))
    return out + rect(clap[1], 10, -r, 11.3, r)


def fish(t, belly, eye="1b1424", L=17, h=8, fin=None):
    """Peixe seguro pelo rabo."""
    fin = fin or t[2]
    out = poly(t[2], (-4, -4), (-1, -2), (1, -1), (1, 1), (-1, 2), (-4, 4), (-2.5, 0))
    out += poly(fin, (5, -h * .4), (8, -h * .85), (12, -h * .4)) + poly(fin, (7, h * .4), (9, h * .8), (11, h * .4))
    body = lambda s: [(0 + (L) * i / 12, s * h / 2 * math.sin(math.pi * (.08 + .8 * i / 12)) ** .8) for i in range(13)]
    out += [(t[1], body(-1) + body(1)[::-1]), (t[0], body(-1) + [(x, y * .45) for x, y in body(-1)][::-1]), (belly, [(x, y * .45) for x, y in body(1)] + body(1)[::-1])]
    return out + rect(eye, L - 4.6, -1.8, L - 3, -.2) + rect(t[2], L - 7, -h * .3, L - 6, h * .3)


def chain(c, d, pts, step=3.0):
    """Corrente: elos alternados ao longo da linha."""
    out = []
    n = 0
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        k = max(1, round(math.hypot(bx - ax, by - ay) / step))
        for i in range(k):
            f = (i + .5) / k
            out += ell(c if n % 2 else d, ax + (bx - ax) * f, ay + (by - ay) * f, 1.7 if n % 2 else 1.3, 1.3 if n % 2 else 1.5); n += 1
    return out


def spikes(t, cx, cy, r, n=8, size=2.4):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n + .2
        px, py = cx + math.cos(a) * r, cy + math.sin(a) * r
        out += poly(t, (px + math.cos(a) * size, py + math.sin(a) * size), (px - math.sin(a) * 1.4, py + math.cos(a) * 1.4), (px + math.sin(a) * 1.4, py - math.cos(a) * 1.4))
    return out


def prongs(t, x, h=4, L=7, barb=False):
    out = rect(t[2], x - 1, -h, x + 1.2, h) + rect(t[1], x - 1, -h, x + .4, h)
    for y, n in ((-h + 1, L - 1), (0, L + 1), (h - 1, L - 1)):
        out += poly(t[1], (x, y - 1), (x + n - 2, y - 1), (x + n, y), (x + n - 2, y + 1), (x, y + 1)) + poly(t[0], (x, y - 1), (x + n - 2, y - 1), (x + n, y), (x, y))
        if barb:
            out += poly(t[0], (x + n - 3.5, y - 2), (x + n, y), (x + n - 3.5, y + 2))
    return out


W = {}


def add(name, art, golpe=None):
    W[name] = {"art": art} if golpe is None else {"art": art, "golpe": golpe}


# --- Espadas
add("espada", sword(ACO, 16, 4, AZUL, OURO, 3, rib="8fa3c4"))
add("espada_enferrujada", sword(FERRUGEM, 15, 4, COURO, FERRO, 2) + rect("8a4632", 7, -2, 9, -1) + rect("8a4632", 12, 0, 14, 2) + rect("c96f45", 10, -1, 11, 1))
add("espada_curta", sword(ACO, 11, 4, VERDE, BRONZE, 3, rib="8fa3c4", gh=6))
add("espada_de_treinamento", sword(MADEIRA, 14, 4, PALHA, MADEIRA2, 2, gh=6) + rect(MADEIRA[2], 8, -.5, 13, .5))
add("espada_de_bronze", sword(BRONZE, 15, 4, VERMELHO, OURO, 4, rib="8c4f2c"))
add("espada_da_guarda", sword(ACO, 17, 4, AZUL, AZUL, 3, rib="4a86d8", gh=8))
add("espada_bastarda", sword(ACO, 19, 4, COURO, FERRO, 4, rib="6f7f9c", back=5, gh=8))
add("espadao_de_ferro", sword(FERRO, 20, 6, COURO, ESCURO, 4, rib="525c76", back=5, gh=10))
add("espadao_artur", sword(ACO, 21, 6, AZUL, OURO, 5, rib="f5bd42", back=5, gh=11) + ell("5fdcdc", 3, 0, 1.4))
add("lamina_da_guilda", sword(CIANO, 18, 4, VERDE, OURO, 5, rib="2589a0", back=4, gh=8) + ell("62a850", 3, 0, 1.4))
add("espada_do_sentinela", sword(ACO, 21, 5, PRETO, ROXO, 3, rib="8a58d0", back=5, gh=10) + rect("d9b0ff", 7, -.5, 8, .5) + rect("d9b0ff", 12, -.5, 13, .5))
add("lamina_do_primeiro_sol", sword(LUZ, 21, 5, VERMELHO, OURO, 5, rib="ff8a3a", back=5, gh=6) + spikes("f5bd42", 3, 0, 3.4, 8, 2) + ball(LUZ, 3, 0, 3))
add("sabre_eletrico", hilt(PRETO, FERRO, back=4, gh=5) + blade(RAIO, 4, 21, 4, 2) + rect("ffffff", 5, -.8, 19, .8))
add("regua_do_professor", bar(PALHA, -4, 20, 4) + rect(PALHA[0], -4, -2, 20, -1) + sum((rect("8a5a30", x, 0 if x % 4 else -1, x + 1, 2) for x in range(-2, 20, 2)), []))
add("pexera_de_seu_toin", bar(MADEIRA2, -4, 2, 3) + rect("ffd59a", -3, -.5, -2, .5) + rect("ffd59a", 0, -.5, 1, .5) + blade(ACO, 2, 17, 4, 7, 0, -2) + rect(BRONZE[1], 1.5, -2, 3, 2))
add("espatula_gigante", bar(PRETO, -5, 3, 3) + rect("d8403f", -4, -1.5, -3, 1.5) + bar(FERRO, 3, 9, 2) + poly(ACO[1], (8, -2), (11, -5), (20, -5), (20, 5), (11, 5), (8, 2)) + poly(ACO[0], (8, -2), (11, -5), (20, -5), (20, -3.5), (10, -2)) + rect(ACO[0], 18.6, -5, 20, 5)
    + sum((rect(FERRO[2], 11.5, y, 16.5, y + 1.2) for y in (-2.8, -.6, 1.6)), []))
add("serra_de_energia_ficticia", bar(PRETO, -4, 3, 3) + block(FERRO, 0, 5, -3, 3) + rect("d8403f", 1.5, -1, 3.5, 1) + sum((poly("ffee70", (x, -3), (x + 1.5, -4.6), (x + 3, -3)) + poly("e8a030", (x, 3), (x + 1.5, 4.6), (x + 3, 3)) for x in range(5, 19, 3)), []) + blade(RAIO, 5, 21, 6, 2) + rect(FERRO[1], 6, -1, 18, 1) + rect(FERRO[2], 6, 0, 18, 1))
add("peixe", fish(CIANO, "ffffff", fin="ee7fa8"))
add("bacalhau_encantado", fish(OSSO, "ffd59a", L=19, h=9, fin="ab9469") + rect("5fdcdc", 5, -2, 6.4, -.6) + rect("5fdcdc", 9, 0, 10.4, 1.4))

# --- Cimitarras
add("cimitarra", sword(ACO, 16, 4, COURO, OURO, 6, curve=-4, lean=-2, gh=5))
add("katana_vento", bar(PRETO, -5, 2, 2) + wrap("5fdcdc", -4, 1, 2) + blade(("ffffff", "c8f5e6", "62b8a0"), 3, 23, 3, 4, -4, -1.5) + rect(OURO[1], 1.6, -2.5, 3.2, 2.5))
add("sabre_da_mare", sword(("e8ffff", "7fc4ff", "3a6cc0"), 19, 4, AZUL, OURO, 6, curve=-5, lean=-2, gh=5) + line("f5bd42", 1.3, (3, 3), (0, 4), (-3, 1.5)) + rect("ffffff", 9, 0, 11, 1) + rect("ffffff", 14, -2, 16, -1))

# --- Adagas
add("adaga", sword(ACO, 8, 4, COURO, OURO, 4, back=2, gh=5, gw=1.6))
add("adaga_do_aprendiz", sword(ACO, 8, 3, ROSA, FERRO, 3, back=2, gh=5, gw=1.6))
add("adaga_do_beco", sword(SOMBRA, 11, 4, PRETO, VERMELHO, 6, curve=2, back=2, gh=5, gw=1.6, rib="ff5a78"))
add("laminas_gemeas", sum(([(c, [(x, y + s) for x, y in p]) for c, p in sword(CIANO, 11, 3, AZUL, OURO, 4, back=2, gh=3, gw=1.6, pommel=False)] for s in (-3, 3)), []))


def sandal(t, sole, strap, L=16):
    out = ell(sole, 1, 0, 4, 3.4) + ell(sole, L - 5, 0, 5.4, 4.6) + rect(sole, 1, -3.2, L - 5, 3.2)
    out += ell(t[1], 1, -.3, 3, 2.5) + ell(t[1], L - 5, -.3, 4.4, 3.6) + rect(t[1], 1, -2.4, L - 5, 2.2) + ell(t[0], L - 4, -1.6, 2.4, 1.2) + rect(t[0], 0, -2.4, 7, -1.4)
    return out + line(strap, 1.7, (4, -3.2), (L - 5, 0), (4, 3.2))


add("chinelo", sandal(CIANO, "2b4a90", "d8403f"))
add("alpercata_sertao", sandal(PALHA, "6b3f28", "8f5637", 17) + line("8f5637", 1.7, (9, -4), (9, 4)) + rect("f5bd42", 8.2, -.8, 9.8, .8))

# --- Machados
add("machadinha", pole(MADEIRA, -4, 12, 2, VERMELHO[1]) + axe(ACO, 10, 6, 6) + rect(FERRO[2], 8.5, -2, 11.5, 1))
add("machado", pole(MADEIRA, -6, 17, 2) + axe(ACO, 14, 8, 8, 0) + block(FERRO, 12, 16, -3, 1))
add("machado_do_campones", pole(MADEIRA2, -6, 16, 2, "d99a5b") + axe(FERRO, 13, 8, 9) + rect(FERRO[2], 11.4, -2, 14.6, 1))
add("foice_do_agricultor", pole(MADEIRA, -8, 15, 2, "f5bd42") + scythe(FERRO, 14, 9, 3.4))
add("foice_de_ferro", pole(PRETO, -9, 17, 2, "d8403f") + scythe(ACO, 16, 10, 4))
add("foice_sombria", pole(PRETO, -9, 18, 2, "f5bd42") + scythe(ROXO, 17, 11, 4.6) + ell("ff5a78", 15, 0, 1.6))

# --- Martelos
add("martelo", pole(MADEIRA, -5, 13, 2, VERMELHO[1]) + block(ACO, 11, 17, -6, 6, OURO) + rect("d8403f", 12.8, -1, 15.2, 1))
add("martelo_de_carpinteiro", pole(MADEIRA, -4, 12, 2, "f5bd42") + rect(FERRO[1], 10, -2, 14, 4) + rect(FERRO[0], 10, -2, 11.2, 4) + rect(FERRO[2], 9.6, 4, 14.4, 6) + line(FERRO[1], 1.8, (12, -2), (11, -4.5), (8.5, -6)))
add("martelo_de_guerra", pole(COURO, -7, 14, 2, "d58d45") + block(ESCURO, 11, 19, -7, 7, ACO) + rect("d58d45", 13, -2, 17, 2) + rect("ffd59a", 14, -1, 16, 1))
add("martelo_do_mestre_ferreiro", pole(MADEIRA2, -6, 13, 2, "f5bd42") + block(BRONZE, 11, 18, -6, 6, OURO) + poly("d8403f", (13, 2), (14.5, -2.5), (16.5, 2)) + rect("fff0a0", 14, 0, 15.2, 2))
add("martelo_obelisco", pole(MADEIRA2, -7, 13, 2, "f5bd42") + poly("7fd8d8", (11, -7), (15.5, -10), (20, -7), (20, 7), (15.5, 10), (11, 7)) + poly("dcfffa", (11, -7), (15.5, -10), (15.5, 10), (11, 7)) + poly("3a8a98", (18.4, -8), (20, -7), (20, 7), (18.4, 8)) + rect("2589a0", 13, -4, 17.5, -3) + rect("2589a0", 13, 3, 17.5, 4) + rect("f5bd42", 14, -1.2, 16.6, 1.2))
add("clava_de_madeira", poly(MADEIRA[1], (-4, -1), (4, -1.4), (13, -4), (17, -3.4), (18.5, 0), (17, 3.4), (13, 4), (4, 1.4), (-4, 1)) + poly(MADEIRA[0], (4, -1.4), (13, -4), (17, -3.4), (17, -1.6), (5, -.4)) + poly(MADEIRA[2], (-4, 0), (5, .4), (17, 1.8), (17, 3.4), (13, 4), (4, 1.4), (-4, 1)) + ell(MADEIRA[2], 12, 0, 1.4) + wrap("e4e6ee", -3, 1, 2.4))
add("maca_de_ferro", pole(COURO, -5, 11, 2, "8590a6") + spikes(ACO[1], 14, 0, 4, 8, 2.6) + ball(FERRO, 14, 0, 4.6))
add("maca_real", pole(ROXO, -5, 10, 2, "f5bd42") + sum((poly(OURO[1], (9, 0), (12, s * 5.5), (17, s * 5), (19, 0)) + poly(OURO[0 if s < 0 else 2], (11, s * 3), (12, s * 5.5), (17, s * 5), (17, s * 3)) for s in (-1, 1)), []) + ball(VERMELHO, 14.5, 0, 2.7) + rect(OURO[0], 9, -2, 10.4, 2))
add("maca_giratoria", pole(MADEIRA2, -6, 13, 2, "5fdcdc") + spikes(CIANO[1], 16, 0, 5, 10, 2.8) + ball(ACO, 16, 0, 5.4) + ell("2589a0", 16, 0, 1.6))
add("mangual_do_abismo", pole(PRETO, -6, 6, 2, "8a58d0") + chain("a884e8", "5a3a98", [(6, 0), (9, 4), (8, 9)]) + spikes("d9b0ff", 8, 12, 3.4, 7, 2.4) + ball(SOMBRA, 8, 12, 4),
    pole(PRETO, -6, 6, 2, "8a58d0") + chain("a884e8", "5a3a98", [(6, 0), (17, 0)]) + spikes("d9b0ff", 21, 0, 4, 8, 2.6) + ball(SOMBRA, 21, 0, 4.6))
add("colher", spoon(ACO, FERRO, 14, 5, 4.4, 5))
add("colher_de_pau", spoon(MADEIRA, MADEIRA, 13, 4.4, 3.8, 5))
add("colher_de_dona_zefinha", spoon(OURO, MADEIRA2, 14, 5, 4.4, 5) + rect("d8403f", -3, -1, -2, 1) + rect("d8403f", 0, -1, 1, 1))
add("rolo_de_massa", bar(MADEIRA2, -4, 20, 2) + bar(PALHA, 2, 17, 6) + rect(PALHA[0], 2, -3, 17, -1.6) + rect(PALHA[2], 2, -3, 3, 3) + rect(PALHA[2], 16, -3, 17, 3))
add("panela", pan(FERRO, 14, 6.4, ESCURO))
add("cuscuzeira_suprema", pole(MADEIRA2, -4, 6, 2) + ell("ffee70", 17, 0, 3.4, 4.6) + ell("fffbe6", 17.6, -1.4, 1.4, 1.6) + poly(ACO[1], (5, -4), (17, -5.5), (17, 5.5), (5, 4)) + poly(ACO[0], (5, -4), (17, -5.5), (17, -3.4), (5, -2.4)) + poly(ACO[2], (5, 2.6), (17, 3.6), (17, 5.5), (5, 4)) + rect("6f7f9c", 10.4, -4.8, 11.6, 4.8))
add("tamborete_de_plastico", bar(VERMELHO, 0, 3, 13) + rect(VERMELHO[0], 0, -6.5, 1.2, 6.5) + line(VERMELHO[1], 2.2, (3, -5), (15, -6.4)) + line(VERMELHO[2], 2.2, (3, 5), (15, 6.4)) + line(VERMELHO[1], 1.8, (9, -5), (9, 5)))
add("almofada_da_vovo", pillow(ROSA, "f5bd42") + ell("ffffff", 10, 0, 2.2) + ell("f5bd42", 10, 0, 1.1))
add("travesseiro_encantado", pillow(BRANCO, "9fd0ff", w=14, h=11) + ell("4a86d8", 10, 0, 2.6) + ell("e4e6ee", 11.2, -.8, 2.2))
add("mochila_do_estudante", line("2b4a90", 1.7, (0, 0), (3, -3), (6, -4)) + line("2b4a90", 1.7, (0, 0), (3, 3), (6, 4)) + rect(AZUL[1], 4, -6, 18, 6) + rect(AZUL[0], 4, -6, 18, -4.4) + rect(AZUL[2], 4, 4, 18, 6) + rect("f5bd42", 7, -6, 8.2, 6) + rect(AZUL[2], 11, -3.6, 17, 3.6) + rect("9fd0ff", 12, -2.6, 16, 2.4) + rect("f5bd42", 13.4, -.8, 14.8, .8))
add("chave_inglesa_do_mecanico", bar(FERRO, -5, 12, 3) + rect("d8403f", -5, -1.5, 3, 1.5) + rect("8a2336", -5, .4, 3, 1.5) + poly(ACO[1], (10, -2), (13, -5), (19, -5), (19, -2), (15, -1.6), (15, 1.6), (18, 2), (18, 5), (13, 5), (10, 2)) + poly(ACO[0], (10, -2), (13, -5), (19, -5), (19, -3.8), (13, -3.4)) + rect(ACO[2], 12.4, 3.4, 18, 5))

# --- Lanças
add("lanca", pole(MADEIRA, -9, 17, 2, "4a86d8") + head(ACO, 17, 6, 9, "f5bd42"))
add("lanca_de_madeira", pole(MADEIRA, -9, 18, 2) + head(PEDRA, 18, 5, 7, "e3c06a"))
add("bastao_de_madeira", bar(MADEIRA, -10, 20, 2.4) + rect(BRONZE[1], 17.6, -1.6, 20, 1.6) + rect(BRONZE[1], -10, -1.6, -7.6, 1.6) + wrap("d8403f", -2, 3, 2.4))
add("cabo_de_vassoura", bar(("9fd0ff", "4a86d8", "2b4a90"), -9, 22, 2) + rect("e4e6ee", 20, -1, 22, 1) + rect("d8403f", -9, -1, -7, 1))
add("vassoura", pole(MADEIRA, -9, 15, 2) + poly(PALHA[1], (14, -2), (18, -4.6), (24, -5.6), (24, 5.6), (18, 4.6), (14, 2)) + poly(PALHA[0], (14, -2), (18, -4.6), (24, -5.6), (24, -3), (16, -1)) + sum((line(PALHA[2], 1, (17, y * .6), (24, y)) for y in (-2, 1.4, 4.2)), []) + rect("d8403f", 15.4, -3, 17, 3))
add("tridente", pole(MADEIRA, -9, 16, 2, "f5bd42") + prongs(CIANO, 16, 4, 7))
add("tridente_abissal", pole(("6fd0d8", "2589a0", "1c4a6a"), -9, 16, 2, "f5bd42") + prongs(("dcfffa", "4fd0a8", "1f7a78"), 16, 5, 8, True) + ball(("ffffff", "ff9ad0", "b0508a"), 16, 0, 2))
add("rapieira", bar(PRETO, -4, 2, 2) + blade(ACO, 3, 26, 2, 4) + ell(OURO[2], 2.4, 0, 1.8, 3.8) + ell(OURO[1], 2, -.4, 1.5, 3) + line(OURO[1], 1.2, (2, 3), (-2, 3.4), (-4, 1)))
add("pau_selfie", bar(FERRO, -6, 18, 2) + bar(PRETO, -6, 2, 3) + rect("d8403f", -1, -1, 0, 1) + rect(PRETO[1], 17, -5, 22, 5) + rect("5fdcdc", 18.2, -4, 21, 4) + rect("dcfffa", 18.2, -4, 19.4, 0) + rect("ee7fa8", 19.6, 1, 21, 3))
FREVO = ["d8403f", "f5bd42", "62a850", "4a86d8", "d8403f", "f5bd42"]
add("sombrinha_frevo", closed(("ffe27a", "f5bd42", "d8403f"), "e4e6ee", 3, 19, 6, MADEIRA, 5, "4a86d8"), umbrella(FREVO, 16, 11, 10, MADEIRA, 5))
WHIP = PRETO
add("chicote_fios_negros", bar(VERMELHO, -4, 3, 3) + wrap("f5bd42", -3, 2, 3, 3) + line(PRETO[1], 2.4, (3, 0), (8, -1), (11, 3), (8, 7), (4, 6), (4, 10), (8, 12)) + line(PRETO[0], 1, (3, -.6), (8, -1.6), (11.4, 2)),
    bar(VERMELHO, -4, 3, 3) + wrap("f5bd42", -3, 2, 3, 3) + line(PRETO[1], 2.4, (3, 0), (9, -2), (15, 1), (21, -1)) + line(PRETO[0], 1.6, (21, -1), (26, 1), (30, -1)) + line("d9b0ff", 1, (4, -.8), (9, -2.8), (15, .2)))
add("corrente_sombria", bar(PRETO, -4, 3, 3) + rect("8a58d0", -2, -1.5, -1, 1.5) + rect("8a58d0", 1, -1.5, 2, 1.5) + chain("a884e8", "5a3a98", [(4, 0), (9, 2), (9, 8), (4, 10)]) + poly("d9b0ff", (4, 8), (0, 13), (6, 12)),
    bar(PRETO, -4, 3, 3) + rect("8a58d0", -2, -1.5, -1, 1.5) + rect("8a58d0", 1, -1.5, 2, 1.5) + chain("a884e8", "5a3a98", [(4, 0), (24, 0)]) + head(ROXO, 23, 6, 7))
add("leque_de_palha", closed(PALHA, "a87d3d", 2, 15, 4, MADEIRA2, 3), fan("fff0b0", "e3c06a", MADEIRA2))
add("leque_de_bambu", closed(VERDE, "2f6640", 2, 17, 4, MADEIRA, 3), fan("c4ec86", "62a850", MADEIRA, 2, 16, 66, 9))

# --- Manoplas
add("punhos", fist(("ffffff", "e8d9c0", "b09a86"), ("ff8a7a", "d8403f", "8a2336"), 3))
add("faixas_de_treinamento", fist(BRANCO, ROXO, 3.2) + rect("a5abc0", 2, -3.2, 3, 3.2) + rect("a5abc0", 4.4, -3, 5.2, 3))
add("luvas_de_couro", fist(COURO, MADEIRA2, 3.6))
add("luvas_de_boxe", fist(VERMELHO, BRANCO, 4.6))
add("luvas_do_lutador", fist(AZUL, OURO, 4) + rect("fff0a0", 2.4, -1, 4.4, 1))
add("manopla", fist(("ff9a8a", "e04848", "8a2336"), OURO, 4.4, OURO))
add("manoplas_de_bronze", fist(BRONZE, COURO, 4, OURO))
add("punhos_de_ferro", fist(FERRO, ESCURO, 4.6, ACO))
add("manoplas_do_aprendiz", fist(PALHA, COURO, 3.8, FERRO))
add("manoplas_de_pedra", fist(PEDRA, MADEIRA2, 5) + line("5e5863", 1, (2, -2), (4, 0), (3, 3)) + rect("62a850", 1, -5, 3.4, -3.8))
add("punho_mecanico", fist(ACO, ESCURO, 5, FERRO) + rect("ff8a3a", -5, -2, -3, 2) + ell("5fdcdc", 3.4, 0, 1.5))
add("luva_magnetica", fist(ESCURO, FERRO, 4) + line("d8403f", 2.4, (6, -3.4), (10, -3.4)) + line("4a86d8", 2.4, (6, 3.4), (10, 3.4)) + rect("ffffff", 9.4, -4.6, 11.4, -2.2) + rect("ffffff", 9.4, 2.2, 11.4, 4.6) + rect(FERRO[1], 5, -4, 6.6, 4))
add("garra_de_aroeira", fist(MADEIRA, VERDE, 3.8) + claws(VERDE, 6, 6))
add("garra_de_aratu_mecanica", fist(COBRE, ESCURO, 3.8) + poly(VERMELHO[1], (5, -2), (9, -6), (15, -4), (11, -3.4), (8, -.4)) + poly(VERMELHO[2], (5, 2), (9, 6), (15, 4), (11, 3.4), (8, .4)) + poly(VERMELHO[0], (6, -2.6), (9, -6), (15, -4), (9, -4.4)) + ell("5fdcdc", 3.4, 0, 1.4))
add("pandeiro_aperreio", ell(MADEIRA[2], 5, 0, 7) + ell("d8403f", 5, 0, 6.6) + ell(OSSO[2], 5, 0, 5.4) + ell(OSSO[0], 4.7, -.4, 4.8) + ell("e8d9b0", 5.6, 1, 2.6) + sum((ell(OURO[1], 5 + math.cos(a) * 6.8, math.sin(a) * 6.8, 1.5) for a in (.6, 1.65, 2.7, 3.75, 4.8, 5.85)), []))
add("caranguejo_briga", sum((line(VERMELHO[2], 1.4, (2 + i * 2, s * 3), (0 + i * 2, s * 6)) for i in range(3) for s in (-1, 1)), []) + ball(VERMELHO, 4, 0, 4.4, 4) + sum((line(VERMELHO[1], 2, (6, s * 3), (9, s * 4.6)) + poly(VERMELHO[1], (8, s * 6.6), (12, s * 6.4), (15, s * 3.4), (11.6, s * 4), (13, s * 1.4), (8.6, s * 2.4)) + poly(VERMELHO[0], (8, s * 6.4), (12, s * 6.2), (14, s * 4), (10, s * 5)) for s in (-1, 1)), []) + rect("ffffff", 6.4, -2, 8, -.6) + rect("ffffff", 6.4, .6, 8, 2) + rect("1b1424", 7.2, -2, 8, -1) + rect("1b1424", 7.2, .6, 8, 1.6))

# --- Escudos
add("tampa_de_panela", ell(FERRO[2], 6, 0, 3.4, 7.4) + ell(ACO[1], 6.4, 0, 2.7, 6.6) + ell(ACO[0], 6.6, -2.6, 1.6, 2.8) + rect(PRETO[1], 8, -1.6, 11, 1.6) + rect(PRETO[0], 8, -1.6, 11, -.6) + rect(FERRO[2], 1, -1, 4, 1))
add("frigideira_da_vovo", pan(PRETO, 14, 6, ESCURO, MADEIRA) + ell("ffffff", 14.4, .4, 2.8, 2.4) + ell("f5bd42", 14.8, .4, 1.2))
add("guarda_sol_do_janga", closed(("fff0a0", "f5bd42", "d8403f"), "e4e6ee", 3, 21, 6, BRANCO, 6, "ffffff"), umbrella(["d8403f", "ffffff", "f5bd42", "ffffff", "d8403f"], 14, 12, 12, BRANCO, 6))
add("guarda_chuva", closed(("8791ab", "4a5478", "2c3350"), "c3ccd8", 3, 20, 5, PRETO, 4) + line(MADEIRA[1], 1.8, (-4, 0), (-6, 1.4), (-5, 3.6)), umbrella(["2c3350", "4a5478", "8791ab", "4a5478", "2c3350"], 15, 11, 10, PRETO, 4) + line(MADEIRA[1], 1.8, (-4, 0), (-6, 1.4), (-5, 3.6)))
add("sombrinha_dourada", closed(OURO, "ffffff", 3, 20, 6, BRANCO, 5, "ffffff"), umbrella(["b06f27", "f5bd42", "fff0a0", "f5bd42", "b06f27"], 15, 11, 10, BRANCO, 5) + ell("ffffff", 24, 0, 1.4))
add("raquete_encantada", bar(AZUL, -5, 4, 2.4) + line(MADEIRA[1], 1.4, (4, 0), (8, -3)) + line(MADEIRA[1], 1.4, (4, 0), (8, 3)) + ell(VERMELHO[1], 14, 0, 7, 5.6) + ell(VERMELHO[0], 13.6, -.6, 6.4, 4.8) + ell("dcfffa", 14, 0, 5.4, 4) + sum((rect("5fb8c8", x, -4, x + .9, 4) for x in (10.5, 13.5, 16.5)), []) + sum((rect("5fb8c8", 9, y, 19, y + .9) for y in (-2, 1)), []))
add("espelho_mistico", bar(OURO, -5, 5, 2.4) + ell(OURO[2], 12.4, 0, 7, 6) + ell(OURO[1], 12, -.4, 6.4, 5.4) + ell("4a86d8", 12.4, 0, 4.9, 4) + ell("9fd0ff", 12, -.4, 4.2, 3.2) + line("ffffff", 1.4, (10, 1), (13, -2.4)) + ell("ee7fa8", 19, 0, 1.6))

# --- Instrumentos
add("sino_de_bronze", bell(BRONZE))
add("sino_dos_espiritos", bell(("c8fff4", "58b0b8", "2c5a7a"), clap=ROXO, handle=PRETO) + rect("1b1424", 6, -2.4, 7.6, -.8) + rect("1b1424", 6, .8, 7.6, 2.4))
add("violao_desafinado", ell(BRONZE[2], 1, 0, 5.6) + ell(BRONZE[1], .8, -.4, 5) + ell(BRONZE[2], 8, 0, 4.2) + ell(BRONZE[1], 7.8, -.4, 3.6) + ell(BRONZE[0], 0, -2.4, 2.8, 1.4) + ell("3a2430", 6, 0, 1.8) + bar(MADEIRA2, 7, 19, 2) + rect(MADEIRA2[2], 18, -2, 22, 2) + rect("fff0a0", 0, -.5, 18, .4) + rect("e4e6ee", 19, -2.8, 20, -1.8) + rect("e4e6ee", 19, 1.8, 20, 2.8))
add("triangulo_do_forro", line(ACO[1], 1.9, (3, 0), (13, -6.5), (13, 6.5), (4.4, 1.6)) + line(ACO[0], 1, (3, -.6), (12.6, -6.8)) + line("d8403f", 1.4, (-1, 0), (3, 0)) + line(FERRO[1], 1.6, (7, 3), (10, -1)))
add("zabumba_de_guerra", rect(VERMELHO[1], 1, -7, 9, 7) + rect(VERMELHO[0], 1, -7, 9, -4.6) + rect(VERMELHO[2], 1, 4.4, 9, 7) + line("fff0a0", 1.2, (2, -7), (8, -3), (2, 1), (8, 5)) + rect(MADEIRA[1], 0, -7.6, 1.8, 7.6) + rect(MADEIRA[1], 8, -7.6, 9.8, 7.6) + ell(OSSO[1], 10, 0, 1.8, 6.6) + ell(OSSO[0], 10, -2, 1.2, 3.6))
add("trombone_encantado", bar(OURO, -5, 13, 2, 0) + line(OURO[2], 1.6, (-5, 0), (-7, 2), (-5, 4), (9, 4), (10, 2)) + poly(OURO[1], (11, -1), (16, -2.4), (20, -6), (21, -6), (21, 6), (20, 6), (16, 2.4), (11, 1)) + poly(OURO[0], (11, -1), (16, -2.4), (20, -6), (21, -6), (20, -2), (14, -.4)) + ell("8c4f2c", 21, 0, 1.4, 5) + ell("ff9ad0", 3, -2.4, 1.3))

# --- Katanas das bebidas: a lâmina tem a cor do rótulo, e a guarda, o desenho dele.
TAMPA = ("ff6a5e", "d8202c", "8c1024")  # a tampinha vermelha das Slovas


def katana(t, grip, tie, guard, L=21, w=3.6, back=6):
    """Lâmina curva de um fio só, cabo comprido trançado. A guarda é desenhada por cima."""
    return blade(t, 3, 3 + L, w, 5, -4, -w / 2) + bar(grip, -back, 2, 2.4) + wrap(tie, -back + 1, 1.5, 2.4) + guard


def slova(t, guard, label="ffffff"):
    """Cabo de tampa vermelha e a faixa do rótulo no pé da lâmina."""
    band = poly(TAMPA[1], (6, -2), (10, -2.2), (10, 1.7), (6, 1.9)) + rect(label, 7, -.6, 9, .5)
    return katana(t, TAMPA, TAMPA[2], band + rect(TAMPA[0], -7.4, -1.8, -5.4, 0) + rect(TAMPA[2], -7.4, 0, -5.4, 1.8) + guard)


def fruit(skin, rim, flesh, seed=None, x=3, r=3.4):
    """Rodela de fruta como guarda."""
    out = ell(skin, x, 0, r * .78, r) + ell(rim, x, 0, r * .62, r * .8) + ell(flesh, x - .1, -.2, r * .46, r * .6)
    return out + (sum((rect(seed, x + a - .5, b - .5, x + a + .5, b + .5) for a, b in ((-1, -1), (.7, 1), (.6, -1.1), (-.9, 1.1))), []) if seed else [])


add("katana_pitu", katana(("ff6a52", "3a3444", "1f1a2a"), PRETO, "f5bd42", rect("f5bd42", 2, -3.4, 4, 3.4) + rect("fff0a0", 2, -3.4, 4, -1.8)
    + poly("d8202c", (4, -3.6), (7.5, -5), (9.5, -3.6), (8, -2.2), (5, -1.6)) + rect("ff8a7a", 6, -4.4, 8, -3.4) + line("ff6a52", 1.1, (8.6, -4), (12, -6.4))))
add("katana_itaipava", katana(("ffffff", "dfe3ec", "9aa2b8"), VERMELHO, "ffffff", poly(OURO[1], (2, -4.6), (4.6, -3.2), (3.6, -1.8), (5.6, 0), (3.6, 1.8), (4.6, 3.2), (2, 4.6))
    + rect(OURO[2], 1.4, -3.4, 2.8, 3.4) + rect(OURO[0], 2.8, -.8, 4, .8) + line("d8403f", 1.2, (8, .8), (14, -.2))))
add("katana_jureminha", katana(("ffd08a", "f58a1e", "b8500f"), PALHA, "8c4f2c", poly("62a850", (3, -2), (7, -5.4), (6.6, -1.8)) + ell("b8500f", 2.6, -2.2, 2.4) + ell("ffb04a", 2.3, -2.6, 1.7)
    + ell("b8500f", 2.6, 2.2, 2.4) + ell("ff9a2e", 2.3, 1.8, 1.7)))
add("katana_famosinha", katana(("ffe2ee", "f57aa8", "b03a72"), ROSA, "ffffff", sum((ell("d8407f", 3 + math.cos(a) * 2.5, math.sin(a) * 2.7, 1.8) for a in (0, 1.257, 2.513, 3.77, 5.027)), [])
    + sum((ell("ff9ac4", 3 + math.cos(a) * 2.3, math.sin(a) * 2.5, 1.1) for a in (0, 1.257, 2.513, 3.77, 5.027)), []) + ell("fff0a0", 3, 0, 1.3)))
add("katana_matuta", poly("8a2336", (-6, -1), (-11, 1), (-9.6, 2.6), (-12, 5.4), (-7.4, 3.6), (-5, 1.4)) + poly("d8403f", (-6, -1), (-10.4, .6), (-8.6, 2), (-9.8, 4), (-6, 2))
    + katana(("ffffff", "d4d0dc", "8c86a0"), MADEIRA, "6b3f28", rect("8a2336", 2, -3.8, 4.4, 3.8) + rect("d8403f", 2, -3.8, 4.4, 2) + rect("ffffff", 2.8, -2.6, 3.8, -1.6) + rect("ffffff", 2.8, .2, 3.8, 1.2)
    + rect("d8403f", 8, -1.8, 9.2, 1.7) + rect("d8403f", 11, -2, 12.2, 1.4), w=4.2))
add("katana_slova_tradicional", slova(("ffffff", "cfd8ea", "8494b8"), rect(ACO[2], 2, -3.8, 4, 3.8) + rect(ACO[0], 2, -3.8, 4, -1)))
add("katana_slova_kiwi", slova(("d8f58a", "7cc62e", "3f7a22"), fruit("7a4a28", "8fd63a", "f4ffd0", "2c3a1c")))
add("katana_slova_maracuja", slova(("fff2a0", "f8c81e", "b8780f"), fruit("5a2a68", "fff0c8", "f8b41e", "3a2430")))
add("katana_slova_frutas", slova(("ff9a92", "e02c3c", "8a1230"), ell("8a1230", 3, -2, 2.6) + ell("ff5a5a", 2.8, -2.3, 1.9) + rect("fff0a0", 2.2, -3, 3.2, -2) + ell("2b3a80", 3.2, 2.2, 2.2) + ell("5a78d8", 2.9, 1.9, 1.3)
    + poly("62a850", (3, -4), (6.4, -5.6), (5.4, -3))))
add("katana_slova_limao", slova(("f8ffd0", "cfe86a", "7ea02c"), fruit("4a9a2c", "f4ffd8", "a4dc3c") + line("f4ffd8", .9, (1.6, -1.6), (4.4, 1.6)) + line("f4ffd8", .9, (1.6, 1.6), (4.4, -1.6))))
add("katana_slova_blueberry", slova(("a8d4ff", "2e7ee8", "1c3f9a"), sum((ell("1c2a6a", x, y, 2) + ell("4a68d0", x - .3, y - .4, 1.3) for x, y in ((3, -2.6), (3, 2.6), (4.6, 0))), []) + poly("62a850", (2, -4), (5, -6.4), (5.2, -3.8))))

# As foices aparecem inteiras no ícone, mesmo menores.
for _name in ("foice_do_agricultor", "foice_de_ferro", "foice_sombria"):
    W[_name]["zoom"] = .5

# As katanas das bebidas mostram o cabo e a guarda no ícone: é por eles que se conhece a bebida.
for _name in W:
    if _name.startswith("katana_") and _name != "katana_vento":
        W[_name]["zoom"] = .56
