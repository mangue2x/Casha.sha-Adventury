"""Folhas dos domínios do Renato e do Mago dentro do jogo. Uso: gen_dominios_chefes.py (grava em assets/dominios/)."""
import sys

sys.argv = [sys.argv[0], "."]
from gen_dominio_renato import *
import gen_dominio_mago as mago


def tiles_of(board, n=4):
    """Corta um padrão em quadros de 16x16, linha por linha."""
    return [board.crop((x * 16, y * 16, x * 16 + 16, y * 16 + 16)) for y in range(n) for x in range(n)]


def flat(im, w, h):
    """Encaixa um desenho no pé de um quadro w x h."""
    out = Image.new("RGBA", (w, h))
    out.alpha_composite(im, ((w - im.width) // 2, h - im.height))
    return out


# --- Renato

def smoke_floor():
    p = P(64, 64)
    r = Random(8)
    for y in range(4):
        for x in range(-1, 3):
            x0 = x * 32 + (16 if y % 2 else 0)
            tone = r.choice(("#235a47", "#1f5140", "#27624c", "#215545"))
            for d in (0, 64, -64):
                a = x0 + d
                p.box(tone, a, y * 16, a + 31, y * 16 + 15); p.box("#2f7058", a, y * 16, a + 30, y * 16)
                p.box("#174033", a, y * 16 + 15, a + 31, y * 16 + 15); p.box("#174033", a + 31, y * 16, a + 31, y * 16 + 15)
    return p.im


def cracked(tile, n):
    q = P(16, 16); q.im.alpha_composite(tile)
    q.line("#8a2b22", (4, 11), (7, 8), (11, 9)); q.dot("#e2532d", (7, 8), (4 + n, 10))
    return q.im


def smoke_wall(front, i):
    p = P(16, 16)
    r = Random(i + (40 if front else 7))
    p.box("#271a42" if front else "#1d1433", 0, 0, 15, 15)
    for _ in range(5):
        x, y, q = r.randrange(16), r.randrange(16), r.randrange(3, 6)
        p.oval("#332253" if front else "#271a42", x - q, y - q * .6, x + q, y + q * .6)
    if front:
        p.box("#412c66", 0, 0, 15, 1); p.box("#0f1a1c", 0, 13, 15, 15)
    return p.im


def emblem():
    p = P(140, 72)
    for q, c in ((50, "#2f7058"), (47, "#1b4a3a"), (44, "#2a664f"), (42, "#215545")):
        p.oval(c, 70 - q * 1.35, 36 - q * .7, 70 + q * 1.35, 36 + q * .7)
    leaf(p, 70, 42, 34, ("#1b4a3a", "#317a5a", "#3d9068"), flat=.7)
    return p.im


def throne():
    p = P(76, 56)
    leaf(p, 38, 30, 29, ("#0f3d2c", "#2f9a4c", "#b9f57a"))
    p.box("#4b2a4a", 22, 14, 53, 44); p.box("#7a4470", 24, 12, 51, 42); p.box("#a8608e", 26, 14, 49, 16); p.box("#5a3056", 28, 18, 47, 40)
    skullface(p, 38, 10, 7, ("#b8aec8", "#f1ecf6"), "#1b1424", (EMBER[1], EMBER[3]))
    p.oval("#2b2440", 4, 38, 72, 55); p.oval("#6d6483", 4, 34, 72, 51); p.oval("#a79fb8", 7, 35, 66, 47); p.oval("#3a3350", 13, 38, 64, 48)
    for x in (18, 47):
        p.box("#efe6da", x, 40, x + 9, 43); p.box("#d9863c", x + 6, 40, x + 9, 43); p.dot("#e2532d", (x, 41))
    return p.im


def beque(i):
    """Deitado para a direita; o jogo gira."""
    p = P(136, 28)
    quad = lambda a, b, wa, wb, c, up=0: p.poly(c, (a, 14 - wa - up), (b, 14 - wb - up), (b, 14 + wb - up), (a, 14 + wa - up))
    quad(2, 130, 5, 12, INK); quad(4, 128, 4, 10.5, "#d9cba6"); quad(4, 128, 3, 8, "#f6edcf", 1); quad(4, 128, 1, 2, "#ffffff", 3)
    for a in range(30, 114, 16):
        p.line("#c9b98f", (a, 20), (a + 9, 8))
    quad(4, 26, 4, 5, "#36a853"); quad(4, 26, 2, 2, "#a6ec6e", 1)
    quad(120, 132, 10, 10.5, EMBER[1 + i % 2]); quad(123, 131, 6, 6.5, EMBER[2 + i % 2])
    return p.im


def foice(i):
    """Cabo de cigarro e lâmina de brasa, apontada para a direita; gira pelo cabo."""
    p = P(170, 80)
    for w, c in ((7, INK), (5, "#c3b6c4"), (3, "#ffffff")):
        p.line(c, (2, 40), (150, 40), width=w)
    p.line("#d9863c", (2, 40), (42, 40), width=5)
    for off, c in ((0, INK), (2, EMBER[0]), (4, EMBER[1]), (7, EMBER[2]), (10, EMBER[3])):
        out, back = [], []
        for n in range(10):
            t = -n * .1
            r, q = 152 - n * 1.6 - off * .15, 126 + off * 1.3 + n * 2.7
            out.append((2 + cos(t) * r, 40 + sin(t) * r * .62)); back.append((2 + cos(t) * min(r, q), 40 + sin(t) * min(r, q) * .62))
        p.poly(c, *out, *back[::-1])
    return p.im


def flame(i):
    p = P(40, 46)
    for k, c in enumerate(EMBER):
        for q in (-9, 0, 9):
            h = (30 if q == 0 else 20) * (1 - k * .22); w = 8 - k * 1.7; s = 2 * sin(i * tau / 4 + q)
            p.poly(c, (20 + q - w, 44), (20 + q - w * .6, 44 - h * .5), (20 + q + s, 44 - h), (20 + q + w * .7, 44 - h * .5), (20 + q + w, 44))
    return p.im


def butt(i, lit=True):
    return cig(40, 13, i, lit).transpose(Image.Transpose.FLIP_TOP_BOTTOM)


def boss_rim(name, i):
    return rim(cut(ROOT / f"assets/creatures/{name}.png", (32, 32))[i], {"renato": "#e6ffc0", "mago": "#3dffa0"}[name])


def renato():
    k = Kit("renato")
    floor = tiles_of(smoke_floor())
    k.add("piso", 32, lambda i: floor[i % 16] if i < 16 else cracked(floor[i % 16], i % 3), 8)
    k.add("parede_frente", 4, lambda i: smoke_wall(True, i)); k.add("parede_topo", 4, lambda i: smoke_wall(False, i))
    k.add("emblema", 1, lambda i: emblem()); k.add("trono", 1, lambda i: throne())
    k.add("coluna", 4, lambda i: PILLAR[i]); k.add("planta", 8, lambda i: PLANT[i]); k.add("rosto", 2, lambda i: R.faces[i])
    k.add("finado", 8, lambda i: SOUL[i]); k.add("bituca", 4, lambda i: butt(i)); k.add("bituca_fria", 1, lambda i: butt(0, False))
    k.add("ceifador", 1, lambda i: REAPER); k.add("foice", 1, foice); k.add("beque", 2, beque)
    k.add("caveira", 1, lambda i: BIGSKULL); k.add("chama", 4, flame); k.add("folha", 1, lambda i: MINI)
    k.add("chefe", 8, lambda i: boss_rim("renato", min(i, len(cut(ROOT / "assets/creatures/renato.png", (32, 32))) - 1)))
    for name in ("cinza", "verde", "roxa"):
        for r in (9, 13, 18):
            k.add(f"fumaca_{name}_{r}", 3, lambda i, n=name, q=r: PUFF[n, q, i])


# --- Mago

def shop_floor(i):
    """0 a 3: chão de código; 4 a 7: passarela."""
    if i < 4:
        p = P(16, 16)
        p.box("#0a2f28", 0, 0, 15, 15); p.box(("#0e3f35", "#104539")[i % 2], 0, 0, 14, 14)
        if i > 1:
            p.put(mago.DIG["01"[i % 2], 0], 5, 3)
        return p.im
    p = P(16, 16)
    p.box("#53628a", 0, 0, 15, 15)
    if i % 2:
        p.box("#5a6a94", 0, 0, 15, 15)
    if i > 5:
        p.box("#5f70a0", 0, 0, 15, 0); p.box("#4c5a80", 0, 15, 15, 15)
    return p.im


def shop_wall(front, i):
    p = P(16, 16)
    p.box("#041410", 0, 0, 15, 15)
    r = Random(i + (30 if front else 3))
    for x in (1, 9):
        p.put(mago.DIG[r.choice("01"), r.choice((0, 0, 1))], x, r.randrange(0, 7))
    if front:
        p.box("#12a06a", 0, 13, 15, 13); p.box("#07211c", 0, 14, 15, 15)
    return p.im


def logo():
    im = Image.new("RGBA", (92, 50))
    tone = ("#47557a", "#6b7cab", "#7c8dbc")
    im.alpha_composite(mago.number("0", 40, 48, tone, 10), (0, 0)); im.alpha_composite(mago.number("1", 36, 48, tone, 10), (50, 0))
    return im


def sign(i):
    """0: 01; 1: só o zero; 2: só o um."""
    im = Image.new("RGBA", (64, 46)); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 63, 45), fill="#08120f" if i == 0 else "#3a2606", outline="#3dffa0" if i == 0 else "#ffd84f"); d.rectangle((2, 2, 61, 43), outline="#12a06a" if i == 0 else "#c98612")
    if i == 0:
        im.alpha_composite(mago.NUM0, (4, 4)); im.alpha_composite(mago.NUM1, (33, 4))
    else:
        im.alpha_composite((mago.NUM0, mago.NUM1)[i - 1], (18, 4))
    return im


def drop():
    k = Kit("mago")
    k.add("piso", 8, shop_floor)
    k.add("parede_frente", 4, lambda i: shop_wall(True, i)); k.add("parede_topo", 4, lambda i: shop_wall(False, i))
    k.add("logo", 1, lambda i: logo()); k.add("letreiro", 3, sign)
    k.add("arara", 2, lambda i: mago.M.racks[i]); k.add("prateleira", 2, lambda i: mago.M.shelves[i]); k.add("espelho", 8, lambda i: mago.mirror(i))
    k.add("digito", 8, lambda i: flat(mago.DIG["01"[i % 2], i // 2], 8, 12)); k.add("digito_grande", 2, lambda i: flat(mago.digit("01"[i], "#ffffff", 2), 16, 24))
    k.add("manequim", 24, lambda i: mago.MANN[i // 4][i % 4], 4)
    k.add("provador", 2, lambda i: mago.booth(i)); k.add("tenis", 1, lambda i: mago.BOOT)
    k.add("zero", 1, lambda i: mago.number("0", 92, 62, ("#7c88ac", "#e4eaf8", "#ffffff"), 18)); k.add("um", 1, lambda i: mago.number("1", 34, 50, ("#b8700c", "#ffbe3a", "#fff0b0"), 11))
    k.add("chefe", 8, lambda i: boss_rim("mago", min(i, len(cut(ROOT / "assets/creatures/mago.png", (32, 32))) - 1)))


renato()
drop()
