"""Formas grotescas do Estouro da Horda: lobisomem e gorila em 48x48, sapo em 32x32.
9 quadros (parado 2, andar 4, ataque 3) por 4 direções (frente, costas, direita, esquerda).
Uso: python gen_bichos_grotescos.py PASTA_DAS_FORMAS_ATUAIS PASTA_SAIDA"""
import sys
from pathlib import Path
from math import sin, cos
from PIL import Image, ImageDraw

INK = (27, 20, 36, 255)
BONE, BONE2, BONE3 = "#f3ead2", "#c9b690", "#8f7a62"
FLESH, FLESH2, FLESH3 = "#a3283a", "#6e1630", "#d8566a"
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (1, 3, 5)) + (255,)

WOLF = {"#5f6590": "#4a3f4c", "#434468": "#352b3a", "#454770": "#352b3a", "#2e2a48": "#241a29", "#322f50": "#241a29", "#231f3a": "#19111f",
        "#8d93b8": "#75626c", "#6a6f9c": "#5a4a55", "#b3aac4": "#a3283a", "#8a7f9f": "#6e1630", "#665c7c": "#4a0f24", "#d8d3e0": "#d8566a",
        "#c8707c": "#7a2234", "#ffe14a": "#ff3b30", "#ff6a2a": "#a3121c"}
APE = {"#7c4630": "#6b6673", "#5a2f2a": "#4a4456", "#3e2026": "#2f2839", "#7e4a38": "#5b5362", "#d99a62": "#b98a92", "#a8683e": "#87828a",
       "#b06f48": "#8d5a69", "#f4c48c": "#dbb3b0", "#cdbda8": "#a3283a", "#a08d80": "#6e1630", "#f1e6d4": "#d8566a", "#74635e": "#4a0f24"}
DX, DY = 4, 8


def recolor(im, table):
    t = {hx(a): hx(b) for a, b in table.items()}
    out = Image.new("RGBA", (48, 48))
    px, q = im.load(), out.load()
    for y in range(40):
        for x in range(40):
            if px[x, y][3]:
                q[x + DX, y + DY] = t.get(px[x, y], px[x, y])
    return out


def patches(im, fur, spots):
    """Feridas em carne viva por cima do pelo, presas ao corpo."""
    p = im.load()
    fur = {hx(c) for c in fur}
    for cx, cy, rx, ry in spots:
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                if 0 <= x < 48 and 0 <= y < 48 and p[x, y] in fur:
                    k = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                    if k <= 1:
                        p[x, y] = hx(FLESH2 if k > .55 else FLESH3 if (x + y) % 5 == 0 else FLESH)


def ribs(im, colors, step=3, phase=0):
    """Costelas à mostra onde o peito era claro."""
    p = im.load()
    keep = {hx(c) for c in colors}
    pts = [(x, y) for y in range(17, 41) for x in range(48) if p[x, y] in keep]
    for x, y in pts:
        if (y + abs(x - 24) // 4 + phase) % step == 0:
            p[x, y] = hx(BONE if (x % 5) else BONE2)


def spike(d, x, y, dx, dy, n=6):
    """Osso que fura a pele: base larga, ponta clara."""
    ex, ey = x + dx * n, y + dy * n
    nx, ny = -dy, dx
    d.polygon([(x + nx * 2.4, y + ny * 2.4), (x - nx * 2.4, y - ny * 2.4), (ex, ey)], fill=INK)
    d.line((x, y, x + dx * (n - 1.2), y + dy * (n - 1.2)), fill=BONE2, width=2)
    d.line((x, y, x + dx * (n - 1), y + dy * (n - 1)), fill=BONE)


def edge(im, y, left=True):
    a = im.getchannel("A").load()
    r = range(48) if left else range(47, -1, -1)
    return next((x for x in r if a[x, y]), None)


def top(im, x):
    a = im.getchannel("A").load()
    return next((y for y in range(48) if a[x, y]), None)


def eye(d, x, y, r=0, color="#ff3b30"):
    if r == 0:
        d.point((x, y), fill=color)
    else:
        d.ellipse((x - r - 1, y - r - 1, x + r + 1, y + r + 1), fill=INK)
        d.ellipse((x - r, y - r, x + r, y + r), fill="#f6e6a0" if color != "#ff3b30" else "#ffe9e0")
        d.rectangle((x, y - (r > 1), x, y + (r > 1)), fill="#8a1020")


def maw(d, x0, y0, x1, y1, teeth=2):
    """Boca aberta com dentes tortos em cima e embaixo."""
    d.ellipse((x0 - 1, y0 - 1, x1 + 1, y1 + 1), fill=INK)
    d.ellipse((x0, y0, x1, y1), fill="#4a0818")
    d.ellipse((x0 + 2, y0 + (y1 - y0) * .5, x1 - 2, y1), fill=FLESH)
    m = (x0 + x1) / 2
    for k, x in enumerate(range(round(x0) + 1, round(x1), 2)):
        cut = 1 - ((x - m) / max(1, (x1 - x0) / 2)) ** 2
        ya, yb = y0 + (1 - cut) * (y1 - y0) / 2, y1 - (1 - cut) * (y1 - y0) / 2
        n = teeth + (k * 7 % 3 == 0)
        d.line((x, ya, x, min(ya + n, (y0 + y1) / 2)), fill=BONE)
        if k % 2:
            d.line((x, yb, x, max(yb - n + 1, (y0 + y1) / 2)), fill=BONE2)


def drool(d, x, y, n, f):
    for k in range(n):
        d.point((x, y + k), fill="#c8e08a" if k < n - 1 else "#eaf7b8")
    d.point((x, y + n + f % 3), fill="#c8e08a")


def claws(im):
    """Garras mais compridas: cada ponta branca do pé e da mão cresce para baixo."""
    p = im.load()
    c = hx("#fff6e0")
    pts = [(x, y) for y in range(12, 47) for x in range(48) if p[x, y] == c and p[x, min(47, y + 1)] != c]
    for x, y in pts:
        for k in range(1, 3):
            if y + k < 48 and (p[x, y + k][3] == 0 or p[x, y + k] == INK):
                p[x, y + k] = hx(BONE if k == 1 else BONE2)


def wolf(s, row, f):
    im = recolor(s, WOLF)
    d = ImageDraw.Draw(im)
    fur = ("#4a3f4c", "#352b3a", "#75626c", "#5a4a55")
    a = s.load()
    ys = [(x, y) for y in range(24) for x in range(40) if a[x, y] == hx("#ffe14a")]
    claws(im)
    if row == 0:
        ex, ey = 20 + DX, min(y for _, y in ys) + DY
        ribs(im, (FLESH, FLESH2, FLESH3), 3, ey)
        patches(im, fur, ((ex - 12, ey + 12, 3, 4), (ex + 13, ey + 15, 3, 4), (ex - 7, ey + 24, 3, 3), (ex + 8, ey - 3, 2, 3)))
        big = f in (6, 7)
        maw(d, ex - 5, ey + 3, ex + 4, ey + (13 if big else 10))
        d.rectangle((ex - 2, ey + 2, ex + 1, ey + 3), fill=INK)
        for x, y in ((-6, -3), (5, -4), (-3, -5), (1, -3)):
            eye(d, ex + x, ey + y, 0, "#ff3b30"); eye(d, ex + x + 1, ey + y, 0, "#ffb0a0")
        drool(d, ex - 3, ey + (13 if big else 10), 4 + f % 2, f); drool(d, ex + 2, ey + (13 if big else 11), 2, f + 1)
        for x, dx in ((7, -.6), (13, -.3), (36, .3), (41, .6)):
            y = top(im, x)
            if y is not None and 14 < y < 26:
                spike(d, x, y + 2, dx, -.9, 7)
    elif row == 1:
        t = min(v for v in (top(im, x) for x in range(20, 28)) if v is not None)
        patches(im, fur, ((13, t + 15, 4, 4), (34, t + 19, 3, 4), (28, t + 29, 3, 3)))
        for k in range(6):                       # coluna para fora
            y = t + 9 + k * 4
            d.rectangle((21, y - 1, 27, y + 1), fill=INK); d.rectangle((22, y - 1, 26, y), fill=BONE); d.line((22, y + 1, 26, y + 1), fill=BONE2)
        for x, dx in ((7, -.6), (14, -.3), (34, .3), (41, .6)):
            y = top(im, x)
            if y is not None and 14 < y < 26:
                spike(d, x, y + 2, dx, -.9, 7)
    else:
        ex, ey = min(x for x, _ in ys) + DX, min(y for _, y in ys) + DY
        ribs(im, (FLESH, FLESH2, FLESH3), 3, ey)
        patches(im, fur, ((ex - 12, ey + 8, 3, 4), (ex - 11, ey + 21, 4, 3), (ex - 19, ey + 14, 2, 3)))
        w = 3 if f in (6, 7) else 1              # mandíbula rasgada até a orelha
        d.polygon([(ex - 2, ey + 5), (ex + 9, ey + 4), (ex + 9, ey + 6 + w), (ex + 6, ey + 9 + w), (ex - 1, ey + 7)], fill=INK)
        d.polygon([(ex - 1, ey + 5), (ex + 8, ey + 5), (ex + 6, ey + 7 + w), (ex, ey + 6)], fill="#4a0818")
        for k in range(5):
            d.line((ex + 1 + k * 2, ey + 4, ex + 1 + k * 2, ey + 5 + (k % 2) + (w > 1)), fill=BONE)
        d.line((ex + 1, ey + 8 + w, ex + 6, ey + 9 + w), fill="#75626c")
        for k in range(3):
            d.point((ex + 3 + k * 2, ey + 7 + w), fill=BONE2)
        for x, y in ((-3, -2), (3, -2), (-4, 1)):
            eye(d, ex + x, ey + y, 0); eye(d, ex + x + 1, ey + y, 0, "#ffb0a0")
        drool(d, ex + 7, ey + 10 + w, 3 + f % 2, f)
        for y in (ey + 3, ey + 8, ey + 13):
            x = edge(im, min(y, 47))
            if x is not None and x > 3:
                xx = next((q for q in range(48) if im.getpixel((q, y))[3] and q > 8), x)
                spike(d, xx + 1, y, -.85, -.55, 7)
    return im


def ape(s, row, f):
    im = recolor(s, APE)
    d = ImageDraw.Draw(im)
    fur = ("#6b6673", "#4a4456", "#87828a", "#5b5362")
    t = min(y for y in range(40) for x in range(15, 26) if s.getpixel((x, y))[3]) if row != 2 else min(y for y in range(40) for x in range(24, 34) if s.getpixel((x, y))[3])
    if row == 0:
        ex, ey = 24, {6: 16, 7: 21}.get(f, t + 16)
        patches(im, fur, ((ex - 15, ey + 9, 3, 5), (ex + 15, ey + 13, 3, 4), (ex - 7, ey + 25, 3, 2)))
        eye(d, ex - 4, ey + 1, 2, "#ff3b30")                      # um olho enorme, o outro miúdo
        d.rectangle((ex + 2, ey, ex + 5, ey + 2), fill=INK); eye(d, ex + 3, ey + 1, 0)
        eye(d, ex + 1, ey - 4, 1, "#ff3b30")
        for x in range(-5, 5):                                   # sorriso costurado
            d.point((ex + x, ey + 6 + (abs(x) < 4)), fill=INK)
        for x in range(-4, 5, 2):
            d.line((ex + x, ey + 5, ex + x, ey + 8), fill=BONE)
        k = 2 if f in (6, 7) else f % 2
        maw(d, ex - 8, ey + 12 - k, ex + 7, ey + 22 + k, 3)      # a boca de verdade fica na barriga
        drool(d, ex - 4, ey + 23 + k, 4, f); drool(d, ex + 3, ey + 23 + k, 2, f + 1)
        for x, y in ((-13, 5), (-11, 14), (13, 6), (15, 19), (12, 24)):
            px, py = ex + x, ey + y
            if 0 < py < 46 and im.getpixel((px, py))[3]:
                d.ellipse((px - 1, py - 1, px + 1, py + 1), fill="#b9c24a", outline="#5a5a20"); d.point((px, py), fill="#f2f2a0")
        for x, dx in ((8, -.6), (13, -.35), (35, .35), (40, .6)):
            y = top(im, x)
            if y is not None and y > 9:
                spike(d, x, y + 2, dx, -.9, 7)
    elif row == 1:
        ribs(im, (FLESH, FLESH2, FLESH3), 3, t)
        for k in range(5):
            y = t + DY + 13 + k * 4
            if y < 44:
                d.rectangle((21, y - 1, 27, y + 1), fill=INK); d.rectangle((22, y - 1, 26, y), fill=BONE); d.line((22, y + 1, 26, y + 1), fill=BONE2)
        patches(im, fur, ((11, 24, 3, 5), (37, 27, 3, 4)))
        for x, dx in ((8, -.6), (14, -.3), (34, .3), (40, .6)):
            y = top(im, x)
            if y is not None and y > 9:
                spike(d, x, y + 2, dx, -.9, 7)
    else:
        ex, ey = {6: (34, 17), 7: (36, 20)}.get(f, (34, t + 16))
        ribs(im, (FLESH, FLESH2, FLESH3), 3, ey)
        patches(im, fur, ((ex - 12, ey + 14, 3, 5), (ex - 18, ey + 23, 3, 3)))
        eye(d, ex, ey, 2, "#ff3b30"); eye(d, ex - 5, ey - 4, 1, "#ff3b30")
        w = 2 if f in (6, 7) else 0
        d.polygon([(ex - 4, ey + 6), (ex + 5, ey + 4), (ex + 5, ey + 8 + w), (ex - 1, ey + 10 + w)], fill=INK)
        d.polygon([(ex - 3, ey + 6), (ex + 4, ey + 5), (ex + 4, ey + 7 + w), (ex - 1, ey + 9 + w)], fill="#4a0818")
        for k in range(4):
            d.line((ex - 2 + k * 2, ey + 5, ex - 2 + k * 2, ey + 6 + k % 2 + w // 2), fill=BONE)
        drool(d, ex + 3, ey + 9 + w, 3, f)
        for x, y in ((-9, 8), (-14, 18), (-6, 19)):
            px, py = ex + x, ey + y
            if im.getpixel((px, py))[3]:
                d.ellipse((px - 1, py - 1, px + 1, py + 1), fill="#b9c24a", outline="#5a5a20"); d.point((px, py), fill="#f2f2a0")
        for y in (ey + 3, ey + 7, ey + 12, ey + 17):
            x = edge(im, y)
            if x is not None and x > 4:
                spike(d, x + 1, y, -.8, -.6, 7)
    return im


SKIN = ("#2a2f22", "#46502f", "#6b7440", "#98a05c")


def frog(row, f):
    """Bola inchada de olhos e pústulas. Continua pequeno."""
    im = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(im)
    hop = (0, 0, 3, 5, 3, 0, 0, 0, 0)[f]
    q = (0, 1, 0, 0, 0, 1, 2, -1, 0)[f]           # incha e murcha
    b = 30 - hop
    cx = 16
    for s in (-1, 1):                               # patas compridas demais, dobradas
        k = 2 if hop else 0
        d.line([(cx + s * 7, b - 5), (cx + s * 13, b - 9 + k), (cx + s * 11, b + k // 2)], fill=INK, width=4)
        d.line([(cx + s * 7, b - 5), (cx + s * 13, b - 9 + k), (cx + s * 11, b + k // 2)], fill=SKIN[1], width=2)
        for t in (-2, 0, 2):
            d.line((cx + s * 11, b + k // 2, cx + s * 11 + t, min(31, b + 1 + k // 2)), fill=BONE)
    w, h = 10 + q, 8 + q // 2
    y = b - h - 1
    d.ellipse((cx - w - 1, y - h - 1, cx + w + 1, y + h + 2), fill=INK)
    d.ellipse((cx - w, y - h, cx + w, y + h + 1), fill=SKIN[0]); d.ellipse((cx - w, y - h, cx + w - 1, y + h - 1), fill=SKIN[1])
    d.ellipse((cx - w + 1, y - h, cx + w - 4, y + h - 5), fill=SKIN[2]); d.ellipse((cx - w + 3, y - h + 1, cx + 1, y - 2), fill=SKIN[3])
    shift = 0 if row != 2 else 5
    if row == 1:
        for x, yy, r in ((-5, -3, 2), (3, -5, 1), (5, 1, 2), (-1, 2, 1), (-7, 3, 1), (1, -1, 0)):
            if r:
                d.ellipse((cx + x - r, y + yy - r, cx + x + r, y + yy + r), fill="#c9c24a", outline="#5a5a20"); d.point((cx + x, y + yy), fill="#f6f6b0")
        eye(d, cx - 6, y - h, 1, "#ff3b30"); eye(d, cx + 6, y - h, 1, "#ff3b30")
        return im
    o = 2 if f in (6, 7) else 0
    maw(d, cx - 8 + shift, y + 1 - o // 2, cx + (7 if row == 0 else 9), y + 6 + o, 2)
    for x, yy, r in ((-6, -h + 1, 2), (5, -h, 2), (0, -h - 1, 1), (-2, -3, 1), (3, -3, 0), (8, -2, 0)) if row == 0 else ((3, -h, 2), (8, -4, 1), (-1, -h + 1, 1), (4, -3, 0), (-3, -4, 0)):
        eye(d, cx + x, y + yy, r, "#ff3b30")
    for x, yy in ((-8, 0), (8, 3)) if row == 0 else ((-6, -1), (-4, 4), (-8, 3)):
        d.ellipse((cx + x - 1, y + yy - 1, cx + x + 1, y + yy + 1), fill="#c9c24a", outline="#5a5a20"); d.point((cx + x, y + yy), fill="#f6f6b0")
    drool(d, cx + shift - 3, min(29, y + 8 + o), 2, f)
    return im


def build(src, out):
    src, out = Path(src), Path(out)
    out.mkdir(parents=True, exist_ok=True)
    for name, fn, w in (("lobisomem", wolf, 48), ("gorila", ape, 48), ("sapo", None, 32)):
        sheet = Image.new("RGBA", (w * 9, w * 4))
        s = None if fn is None else Image.open(src / f"{name}.png").convert("RGBA")
        for row in range(4):
            for f in range(9):
                r = 2 if row == 3 else row
                im = frog(r, f) if fn is None else fn(s.crop((f * 40, r * 40, f * 40 + 40, r * 40 + 40)), r, f)
                if row == 3:
                    im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                sheet.paste(im, (f * w, row * w))
        sheet.save(out / f"{name}.png")


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2])
