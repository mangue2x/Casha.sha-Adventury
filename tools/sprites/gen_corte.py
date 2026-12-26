"""A turma do jokenpô da Corte: Rochinha e Tesourinha (16x16) e os três subchefes,
Pedregão, Tesourão e Papelão (32x32), em folhas de 7 quadros: 0 a 3 andando, 4
preparando, 5 e 6 no golpe. Também a metade solta do Tesourão e os corpos caídos.
    python tools/sprites/gen_corte.py
"""
from math import cos, radians, sin
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[2] / "assets"
K = (27, 20, 36, 255)
OURO, OURO2, CLARO = (255, 190, 58, 255), (168, 100, 28, 255), (255, 241, 166, 255)
ACO, ACO2, BRILHO = (190, 208, 226, 255), (112, 132, 160, 255), (246, 251, 255, 255)
CABO, CABO2, CABO3 = (214, 56, 78, 255), (134, 28, 54, 255), (246, 128, 138, 255)
PEDRA, PEDRA2, PEDRA3, LAVA = (134, 118, 122, 255), (86, 72, 82, 255), (178, 162, 158, 255), (255, 138, 58, 255)
PAPEL, PAPEL2, PAPEL3, PAUTA = (250, 250, 255, 255), (204, 211, 228, 255), (150, 162, 190, 255), (132, 176, 236, 255)


def tela(n):
    im = Image.new("RGBA", (n, n))
    return im, ImageDraw.Draw(im)


def contorno(im):
    out = im.copy()
    a = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if a[x, y][3] == 0 and any(0 <= x + i < im.width and 0 <= y + j < im.height and a[x + i, y + j][3] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), K)
    return out


def olho(d, x, y, n, bravo=0):
    """Olho branco com pupila; `bravo` baixa a sobrancelha para o lado de dentro."""
    if n == 16:
        d.rectangle((x, y, x + 1, y + 1), fill=BRILHO)
        d.point((x + 1, y + 1), fill=K)
        return
    d.rectangle((x, y, x + 3, y + 3), fill=BRILHO)
    d.rectangle((x + 2, y + 1, x + 3, y + 3), fill=K)
    if bravo:
        d.line((x, y - (1 if bravo < 0 else 0), x + 3, y - (0 if bravo < 0 else 1)), fill=K)


def metade(n, pivo, ang, lado, aro=None):
    """Meia tesoura: a lâmina sai do pivô em `ang` e o aro fica do outro lado, com um olho."""
    im, d = tela(n)
    e = n / 32
    ux, uy = cos(radians(ang)), sin(radians(ang))
    px, py = -uy, ux
    x, y = pivo
    lamina = 16 * e
    w = 2.6 * e if n > 16 else 1.5
    d.polygon([(x + px * w * -.9, y + py * w * -.9), (x + ux * lamina, y + uy * lamina), (x + px * w, y + py * w)], fill=ACO)
    d.line((x - px * w * .5 * lado, y - py * w * .5 * lado, x + ux * lamina * .85, y + uy * lamina * .85), fill=BRILHO)
    if n > 16:
        d.line((x + px * w * .8 * lado, y + py * w * .8 * lado, x + ux * lamina * .8, y + uy * lamina * .8), fill=ACO2)
    r = 5.6 * e if n > 16 else 2.9
    cx, cy = aro or (x - ux * 9.5 * e, y - uy * 9.5 * e)
    d.line((x, y, cx, cy), fill=CABO2, width=max(2, round(3 * e)))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=CABO)
    if n > 16:
        d.arc((cx - r, cy - r, cx + r, cy + r), 190, 300, fill=CABO3)
        d.ellipse((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), fill=(40, 26, 48, 255))
    olho(d, round(cx - (1.6 if n > 16 else .6)), round(cy - (1.6 if n > 16 else .8)), n, -lado)
    return contorno(im)


def tesoura(n):
    folha = Image.new("RGBA", (n * 7, n))
    e = n / 32
    #        abertura, altura, inclinação
    poses = [(20, 0, 0), (32, 1, 4), (20, 0, 0), (32, 1, -4), (52, -1, 0), (6, 1, 0), (44, 0, 0)]
    for i, (abre, sobe, torto) in enumerate(poses):
        im, d = tela(n)
        pivo = (n / 2 - .5, 17 * e + sobe * e)
        for lado in (1, -1):
            im.alpha_composite(metade(n, pivo, 90 + torto + abre * lado * .8, lado, (pivo[0] + lado * (6 + abre * .04) * e, pivo[1] - (9 - abre * .03) * e)))
        d = ImageDraw.Draw(im)
        x, y = round(pivo[0]), round(pivo[1])
        if n > 16:
            d.rectangle((x - 1, y - 1, x + 2, y + 2), fill=OURO, outline=K)
            for k, t in enumerate((3, 1, 3)):  # coroa entre os aros
                d.rectangle((x - 3 + k * 3, y - 18 + t, x - 2 + k * 3, y - 14), fill=OURO)
            d.line((x - 3, y - 13, x + 4, y - 13), fill=OURO2)
        else:
            d.point((x, y), fill=OURO)
        folha.paste(im, (i * n, 0))
    return folha


def pedra(n):
    folha = Image.new("RGBA", (n * 7, n))
    e = n / 32
    P = lambda *v: [(a * e, b * e) for a, b in v]
    for i in range(7):
        im, d = tela(n)
        s = [0, 1, 0, 1, 2, 0, 0][i]
        if i in (5, 6):  # enrolada, rolando
            giro = 0 if i == 5 else 45
            pts = [(16 + 12.5 * cos(radians(a * 45 + giro)), 18 + 12.5 * sin(radians(a * 45 + giro))) for a in range(8)]
            d.polygon(P(*pts), fill=PEDRA)
            d.polygon(P(*[(16 + 12 * cos(radians(a + giro)), 18 + 12 * sin(radians(a + giro))) for a in (0, 45, 90, 135)], (16, 18)), fill=PEDRA2)
            d.polygon(P(*[(16 + 11 * cos(radians(a + giro)), 18 + 11 * sin(radians(a + giro))) for a in (225, 270)], (16, 18)), fill=PEDRA3)
            for a in (20, 140, 260):
                d.line(P((16, 18), (16 + 9 * cos(radians(a + giro)), 18 + 9 * sin(radians(a + giro)))), fill=LAVA)
            folha.paste(contorno(im), (i * n, 0))
            continue
        pe = [(-1, 1), (0, 0), (1, -1), (0, 0), (0, 0)][i]
        for x, dy in ((8, pe[0]), (19, pe[1])):
            d.rectangle((*P((x, 26 + dy))[0], *P((x + 5, 30 + min(0, dy)))[0]), fill=PEDRA2)
        d.polygon(P((3, 21 + s), (5, 12 + s), (11, 5 + s), (20, 4 + s), (27, 11 + s), (29, 21 + s), (25, 28), (7, 28)), fill=PEDRA)
        d.polygon(P((29, 21 + s), (25, 28), (7, 28), (12, 24 + s), (23, 21 + s), (27, 11 + s)), fill=PEDRA2)
        d.polygon(P((5, 13 + s), (11, 6 + s), (19, 5 + s), (13, 10 + s), (8, 14 + s)), fill=PEDRA3)
        if n > 16:
            y = 13 + s
            olho(d, 9, y, n, 1); olho(d, 18, y, n, -1)
            d.rectangle((9, y + 7, 21, y + 9), fill=K)
            for x in (10, 13, 16, 19):
                d.rectangle((x, y + 7, x + 1, y + 7 + (1 if i != 4 else 0)), fill=PEDRA3)
            d.line((22, 7 + s, 24, 11 + s, 22, 13 + s), fill=LAVA); d.line((5, 19 + s, 8, 22 + s, 7, 25), fill=LAVA)
            for x in (0, 26):  # punhos de pedra
                yy = (18 if i != 4 else 7) + s + ((i % 2) if x else -(i % 2))
                d.rounded_rectangle((x, yy, x + 5, yy + 7), 2, fill=PEDRA3 if x == 0 else PEDRA, outline=K)
            for k, t in enumerate((2, 0, 2)):
                d.rectangle((12 + k * 3, t + s, 13 + k * 3, 5 + s), fill=OURO)
            d.line((11, 5 + s, 20, 5 + s), fill=OURO2)
        else:
            y = 7 + s // 2
            olho(d, 4, y, n); olho(d, 9, y, n)
            d.line((5, y + 4, 10, y + 4), fill=K); d.point((6 if i < 4 else 7, y + 4), fill=BRILHO)
            d.line((12, 4 + s // 2, 11, 6 + s // 2), fill=LAVA)
        folha.paste(contorno(im), (i * n, 0))
    return folha


def papel():
    n = 32
    folha = Image.new("RGBA", (n * 7, n))
    for i in range(7):
        im, d = tela(n)
        if i == 6:  # amassado numa bola
            d.polygon([(6, 20), (8, 11), (14, 7), (22, 8), (27, 15), (26, 24), (19, 29), (10, 28)], fill=PAPEL2)
            for t in ([(8, 12), (14, 7), (16, 15)], [(16, 15), (27, 15), (22, 22)], [(10, 27), (16, 15), (19, 28)]):
                d.polygon(t, fill=PAPEL)
            for r in ((8, 12, 16, 15), (16, 15, 27, 15), (16, 15, 11, 27), (22, 22, 19, 28), (22, 8, 16, 15)):
                d.line(r, fill=PAPEL3)
            d.line((9, 19, 13, 20), fill=PAUTA); d.line((21, 12, 24, 13), fill=PAUTA)
            folha.paste(contorno(im), (i * n, 0))
            continue
        b = [0, 1, 0, -1, 0, 0][i]
        s = [0, -1, 0, -1, 2, -2][i]
        # folha de caderno curvada, com a ponta dobrada
        d.polygon([(7 + b, 4 + s), (20 + b, 3 + s), (26 + b, 9 + s), (25, 26), (6, 27)], fill=PAPEL)
        d.polygon([(20 + b, 3 + s), (26 + b, 9 + s), (20 + b, 9 + s)], fill=PAPEL3)
        d.polygon([(25 + b, 10 + s), (25, 26), (21, 26), (22 + b, 11 + s)], fill=PAPEL2)
        for y in (12, 15, 18, 21, 24):
            d.line((8 + b, y + s, 21 + b, y + s), fill=PAUTA)
        d.line((9 + b, 5 + s, 8, 26), fill=(236, 120, 138, 255))
        for x, m in ((11, 1), (18, -1)):  # rosto riscado a lápis
            d.rectangle((x + b - 1, 10 + s, x + b + 4, 15 + s), fill=PAPEL3)
            olho(d, x + b, 11 + s, n, m)
        boca = 19 + s
        if i in (4, 5):
            d.ellipse((12 + b, boca - 1, 19 + b, boca + 4), fill=K); d.rectangle((14 + b, boca + 2, 17 + b, boca + 3), fill=CABO)
        else:
            d.line([(11 + b, boca + 1), (13 + b, boca), (15 + b, boca + 2), (17 + b, boca), (20 + b, boca + 1)], fill=K)
        for x, m in ((9, -1), (19, 1)):  # pés dobrados
            y = 27 - (1 if (i + (m > 0)) % 2 and i < 4 else 0)
            d.polygon([(x, y - 1), (x + 4, y - 1), (x + 4 + m, y + 3), (x + m, y + 3)], fill=PAPEL2)
        alto = -6 if i in (4, 5) else (i % 2)
        d.polygon([(6 + b, 14 + s), (1, 17 + alto), (2, 21 + alto), (6, 18 + s)], fill=PAPEL2)
        d.polygon([(25 + b, 14 + s), (30, 17 + alto), (29, 21 + alto), (25, 18 + s)], fill=PAPEL2)
        for k, t in enumerate((1, -1, 1)):
            if t + s >= -1:
                d.rectangle((10 + b + k * 3, max(0, t + s), 11 + b + k * 3, 4 + s), fill=OURO)
        folha.paste(contorno(im), (i * n, 0))
    return folha


def corpo(folha):
    """Caído de lado, em cinza, no chão do quadro."""
    n = folha.height
    f = folha.crop((0, 0, n, n))
    f = f.crop(f.getbbox()).rotate(-90, expand=True)
    f = f.resize((f.width, max(6, round(f.height * .72))), 0)
    out = Image.new("RGBA", (max(n, f.width), max(n, f.width)))
    out.paste(f, ((out.width - f.width) // 2, out.height - f.height))
    a = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, t = a[x, y]
            if t:
                v = r * .3 + g * .5 + b * .2
                v = 27 if v < 34 else min(120, v * .55 + 28)
                a[x, y] = (int(v * .98), int(v * .96), int(v * 1.06), 255)
    return out


if __name__ == "__main__":
    folhas = {"rochinha": pedra(16), "tesourinha": tesoura(16), "pedregao": pedra(32), "tesourao": tesoura(32), "papelao": papel()}
    for nome, folha in folhas.items():
        folha.save(ASSETS / f"creatures/{nome}.png")
        corpo(folha).save(ASSETS / f"creatures/mortos/{nome}.png")
    metade(48, (24, 24), 0, 1).crop((0, 8, 48, 40)).save(ASSETS / "effects/jo/meia_tesoura.png")
    print(len(folhas), "folhas")
