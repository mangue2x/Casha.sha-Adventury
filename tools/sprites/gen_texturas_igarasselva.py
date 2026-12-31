"""Chão, árvores e plantas de Igarasselva, com 2 pontos por pixel do mapa, a medida dos personagens.

Uso: python tools/sprites/gen_texturas_igarasselva.py   (precisa de opencv)
Lê vila.json e trilha.json e não mexe neles: as colisões e os lugares continuam iguais.
Rode depois de gen_mapa_igarasselva.py. Peças novas em dobro entram na lista IslandMap.HD.
"""
import json
import math
import random
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageChops, ImageDraw

import gen_mapa_igarasselva as mapa

ART = mapa.ART
T = 32   # pontos por célula
INK = "#231a30"
rd = random.Random(11)
VERDES = [("#7cc653", "#3f9a4a", "#2a7345", "#1b4d3a"), ("#5fb856", "#2f8a4f", "#1f6547", "#17443a"),
          ("#a3cf55", "#5da445", "#3b7a3f", "#245238"), ("#6fc05f", "#388f4c", "#256b47", "#19483a")]
AMARELO = ("#fff09a", "#fbc93d", "#dd952c", "#a8641f")


def nova(w, h):
    im = Image.new("RGBA", (int(w), int(h)))
    return im, ImageDraw.Draw(im)


def contorno(im, cor=INK):
    a = im.getchannel("A")
    m = a.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        z = Image.new("L", a.size)
        z.paste(a, (dx, dy))
        m = ImageChops.lighter(m, z)
    o = Image.new("RGBA", im.size)
    o.paste(Image.new("RGBA", im.size, cor), (0, 0), m)
    o.alpha_composite(im)
    return o


def copa(im, x, y, rx, ry, tons, folhas=1.0):
    """Um tufo de folhas: três tons, borda recortada e marcas de folha."""
    claro, medio, escuro, risco = tons
    c, d = nova(*im.size)
    n = max(9, int(rx * 0.55))
    volta = [(math.cos(6.283 * i / n), math.sin(6.283 * i / n)) for i in range(n)]
    p = max(3.0, rx * 0.2)
    for tom, k, dx, dy in ((escuro, 1.0, 0, 0), (medio, 0.84, -rx * 0.08, -ry * 0.13), (claro, 0.45, -rx * 0.2, -ry * 0.38)):
        d.ellipse((x + dx - rx * k, y + dy - ry * k, x + dx + rx * k, y + dy + ry * k), fill=tom)
        for a, b in volta:
            q = p * (0.75 if tom == claro else 1.0)
            u, v = x + dx + a * (rx * k - q * 0.35), y + dy + b * (ry * k - q * 0.35)
            d.ellipse((u - q, v - q * 0.85, u + q, v + q * 0.85), fill=tom)
    for _ in range(int(rx * ry / 55 * folhas)):
        a, q = rd.uniform(0, 6.283), math.sqrt(rd.random()) * 0.82
        u, v = x + rx * q * math.cos(a), y + ry * q * math.sin(a)
        d.arc((u - 4, v - 3, u + 4, v + 4), 20, 160, fill=risco if v > y - ry * 0.25 else medio)
    im.alpha_composite(contorno(c))


def arvore(tons, forma, flor=None):
    im, _ = nova(104, 128)
    madeira(im, [([(52, 60), (51, 95), (52, 118)], 7, 8), ([(50, 110), (45, 122), (36, 124)], 6, 1.5), ([(54, 110), (60, 122), (69, 124)], 6, 1.5),
                 ([(52, 94), (40, 80), (32, 66)], 5, 3), ([(53, 88), (64, 76), (72, 62)], 5, 3)])
    FORMAS = {"larga": [(26, 54, 22, 19), (78, 54, 22, 19), (52, 62, 24, 17), (34, 32, 22, 19), (70, 32, 22, 19), (52, 24, 23, 19), (52, 44, 22, 17)],
              "alta": [(32, 66, 20, 17), (72, 66, 20, 17), (52, 70, 20, 14), (30, 44, 19, 18), (74, 44, 19, 18), (52, 48, 23, 19), (42, 24, 19, 17), (62, 22, 19, 17)],
              "baixa": [(22, 58, 18, 16), (82, 58, 18, 16), (40, 64, 20, 15), (64, 64, 20, 15), (32, 42, 21, 18), (72, 42, 21, 18), (52, 36, 24, 20)]}
    for x, y, rx, ry in FORMAS[forma]:
        copa(im, x, y, rx, ry, tons)
    if flor:
        d = ImageDraw.Draw(im)
        for _ in range(26):
            x, y = rd.randrange(12, 92), rd.randrange(10, 74)
            if im.getpixel((x, y))[3]:
                d.rectangle((x - 1, y, x + 2, y + 1), fill=flor[0])
                d.rectangle((x, y - 1, x + 1, y + 2), fill=flor[0])
                d.point((x, y), fill=flor[1])
    return im


def folha(im, cx, cy, dx, dy, cai, larg, tras=False):
    p, d = nova(*im.size)
    n, lado = int(math.hypot(dx, dy) + cai), 1 if dx >= 0 else -1
    claro, medio, escuro, risco = VERDES[0]
    c = (escuro, risco, medio) if tras else (medio, escuro, claro)
    pts = [(cx + dx * i / n, cy + dy * i / n * (2 - i / n) + cai * (i / n) ** 2) for i in range(n + 1)]
    for i, (x, y) in enumerate(pts):
        w = larg * math.sin(math.pi * min(1, i / n * 0.86 + 0.12)) ** 0.8
        baixo, cima = w * (1 - 0.42 * (i % 6) / 6), w * 0.42 * (1 - 0.5 * ((i + 3) % 6) / 6)
        d.line((x, y, x + lado * baixo * 0.35, y + baixo), fill=c[1], width=2)
        d.line((x, y, x + lado * baixo * 0.17, y + baixo * 0.55), fill=c[0], width=2)
        d.line((x, y, x + lado * 2, y - cima), fill=c[0], width=2)
    d.line(pts, fill=c[2], width=2)
    im.alpha_composite(contorno(p))


def palmeira():
    im, _ = nova(172, 162)
    cx, cy, base = 86, 48, 156
    t, d = nova(172, 162)
    for y in range(cy, base):
        k = (y - cy) / (base - cy)
        x, w = cx - 8 * k * k, 4.5 + 2 * k
        for a, b, tom in ((-1, 1, "#a8683d"), (-1, -0.35, "#d99a5c"), (0.35, 1, "#74432f")):
            d.line((x + w * a, y, x + w * b, y), fill=tom)
        if (y - cy) % 8 == 0:
            d.line((x - w, y, x + w, y), fill="#54302a")
    im.alpha_composite(contorno(t))
    for a in ((-34, -30, 14, 11), (32, -32, 14, 11), (4, -40, 6, 10)):
        folha(im, cx, cy, *a, tras=True)
    for a in ((-66, -20, 34, 15), (66, -22, 32, 15), (-44, -4, 50, 13), (46, -4, 52, 13), (-20, -36, 8, 11), (22, -36, 10, 11)):
        folha(im, cx, cy, *a)
    c, d = nova(172, 162)
    for _ in range(26):   # cacho de açaí
        x, y = cx + rd.randint(-8, 8), cy + rd.randint(4, 18)
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill="#5b2f73")
        d.point((x - 1, y - 1), fill="#a877c2")
    im.alpha_composite(contorno(c))
    return im


def moita(flor=("#ffd35a", "#fff3c0")):
    im, _ = nova(64, 64)
    for x, y, rx, ry in ((17, 48, 12, 9), (47, 48, 12, 9), (32, 44, 14, 12)):
        copa(im, x, y, rx, ry, VERDES[0], 0.8)
    d = ImageDraw.Draw(im)
    for x, y in ((14, 45), (24, 38), (34, 45), (42, 39), (50, 47)):
        d.rectangle((x - 1, y, x + 2, y + 1), fill=flor[0])
        d.rectangle((x, y - 1, x + 1, y + 2), fill=flor[0])
        d.point((x, y), fill=flor[1])
    return im


def toco():
    im, d = nova(42, 54)
    d.polygon([(6, 14), (35, 14), (37, 46), (30, 50), (11, 50), (4, 46)], fill="#a8683d")
    d.rectangle((7, 16, 11, 46), fill="#d99a5c")
    d.rectangle((29, 16, 35, 46), fill="#74432f")
    for x in (15, 20, 26):
        d.line((x, 22, x, 46), fill="#74432f")
    d.ellipse((5, 5, 36, 22), fill="#f0c78a")
    d.ellipse((10, 8, 31, 19), outline="#c98f55")
    d.ellipse((16, 11, 25, 16), outline="#c98f55")
    d.arc((5, 5, 36, 22), 0, 180, fill=INK)
    return contorno(im)


def ramagem(im, massas, tons, r):
    """Copa grande feita de muitos tufos do tamanho dos das outras árvores, de trás para a frente."""
    tufos = []
    for x, y, rx, ry in massas:
        n = max(4, int(rx * ry / (r * r) * 1.15))
        for i in range(n):
            a, q = i * 2.4, math.sqrt((i + 0.5) / n) * 0.86
            tufos.append((x + rx * q * math.cos(a), y + ry * q * math.sin(a), y))
    for x, y, _ in sorted(tufos, key=lambda t: -t[1] * 0.55 + t[2]):
        k = rd.uniform(0.88, 1.12)
        copa(im, x, y, r * k, r * 0.8 * k, rd.choice(tons), 0.9)


def madeira(im, membros, corpo=None, tons=("#d99a5c", "#a8683d", "#74432f", "#54302a")):
    """Tronco e raízes numa peça só: um contorno, com luz e sulcos seguindo cada raiz."""
    c, d = nova(*im.size)
    curvas = []
    for pontos, r0, r1 in membros:
        curva = []
        for i in range(201):
            t = i / 200
            q = list(pontos)
            while len(q) > 1:
                q = [(u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t) for u, v in zip(q, q[1:])]
            curva.append((*q[0], r0 + (r1 - r0) * t ** 0.8))
        curvas.append(curva)
    if corpo:
        d.polygon(corpo, fill=tons[1])
    for curva in curvas:
        for x, y, r in curva:
            d.ellipse((x - r, y - r, x + r, y + r), fill=tons[1])
    for curva in curvas:
        # a luz vem da esquerda, de cima: o lado claro é escolhido uma vez por raiz
        nx, ny = curva[90][1] - curva[110][1], curva[110][0] - curva[90][0]
        vira = 1 if nx + ny * 0.6 > 0 else -1
        for lado, larg, tom in ((0.72, 0.28, tons[2]), (-0.62, 0.24, tons[0]), (0.99, 0.0, tons[3]), (0.2, 0.0, tons[2]), (-0.2, 0.0, tons[2])):
            antes = None
            for i in range(24, 196, 2):
                x, y, r = curva[i]
                u, v, _ = curva[i + 2]
                nx, ny = -(v - y), u - x
                m = math.hypot(nx, ny) or 1
                nx, ny = nx * vira, ny * vira
                x, y = x + nx / m * r * lado, y + ny / m * r * lado
                if larg:
                    e = r * larg * min(1, (i - 20) / 60)
                    d.ellipse((x - e, y - e, x + e, y + e), fill=tom)
                elif antes and (abs(lado) > 0.5 or i // 14 % 3):
                    d.line((*antes, x, y), fill=tom, width=2 if lado > 0.9 else 1)
                antes = (x, y)
    im.alpha_composite(contorno(c))


def cogumelo():
    im, d = nova(82, 74)
    d.polygon([(32, 34), (50, 34), (52, 66), (47, 71), (34, 71), (29, 66)], fill="#f4e6d2")
    d.polygon([(43, 34), (50, 34), (52, 66), (47, 71), (42, 71)], fill="#cdb0b8")
    d.ellipse((8, 26, 73, 46), fill="#8b2f86")
    d.ellipse((14, 33, 67, 45), fill="#e8b7d6")
    d.pieslice((6, 4, 75, 68), 180, 360, fill="#c23fb4")
    d.pieslice((6, 4, 66, 62), 180, 300, fill="#e362d2")
    d.ellipse((6, 30, 75, 42), fill="#c23fb4")
    d.ellipse((8, 29, 58, 38), fill="#e362d2")
    for x, y, r in ((26, 18, 5), (46, 13, 4), (60, 27, 4), (38, 30, 4), (17, 32, 3)):
        d.ellipse((x - r, y - r * 0.8, x + r, y + r * 0.8), fill="#ffe3f6")
    for x in (24, 32, 50, 58):
        d.line((x, 38, 41 + (x - 41) * 0.6, 43), fill="#b56aa6")
    return contorno(im)


def ipe():
    im, _ = nova(258, 202)
    madeira(im, [([(136, 80), (126, 140), (133, 190)], 9, 13), ([(131, 176), (116, 192), (98, 196)], 9, 2), ([(134, 176), (152, 192), (170, 196)], 9, 2),
                 ([(130, 140), (100, 118), (66, 92)], 9, 4), ([(132, 130), (164, 114), (198, 90)], 9, 4)])
    ramagem(im, [(46, 82, 34, 20), (212, 84, 34, 20), (76, 56, 40, 24), (184, 56, 40, 24), (130, 72, 46, 22), (104, 34, 42, 20), (156, 34, 42, 20)], [AMARELO, AMARELO, ("#ffe57a", "#f3b533", "#cf8428", "#9a581d")], 19)
    return im


def ancestral():
    """O oco fica no lugar de sempre: a boca bate com as células abertas do mapa."""
    im, _ = nova(794, 660)
    ramagem(im, [(150, 236, 90, 40), (640, 226, 90, 40), (300, 236, 90, 34), (500, 236, 90, 34)], [VERDES[1]], 30)
    madeira(im, [([(420, 330), (300, 290), (120, 236)], 34, 9), ([(470, 330), (590, 290), (690, 226)], 34, 9),
                 ([(430, 320), (350, 230), (290, 150)], 34, 12), ([(460, 320), (520, 230), (560, 140)], 34, 12), ([(448, 340), (446, 250), (430, 160)], 40, 14)])
    madeira(im, [([(420, 330), (330, 500), (98, 590)], 44, 5), ([(480, 330), (580, 500), (786, 612)], 44, 5),
                 ([(420, 350), (340, 560), (190, 612)], 40, 6), ([(480, 350), (580, 570), (702, 630)], 40, 6),
                 ([(410, 340), (366, 560), (296, 636)], 36, 7), ([(490, 340), (560, 560), (604, 640)], 36, 7),
                 ([(404, 380), (372, 520), (374, 648)], 30, 9), ([(500, 380), (540, 520), (544, 636)], 30, 9)],
            [(392, 250), (500, 250), (530, 400), (560, 606), (352, 606), (376, 400)])
    d = ImageDraw.Draw(im)
    for k in range(40):   # casca do tronco
        x, y = rd.uniform(398, 506), rd.uniform(262, 420)
        u = x + (x - 446) * 0.14
        if x < 412:
            d.line((x, y, u, y + 30), fill="#d99a5c", width=3)
        else:
            d.line((x, y, u, y + rd.uniform(14, 34)), fill="#74432f" if k % 3 else "#c78650", width=2)
    o, d = nova(794, 660)
    boca = lambda f, tom: (d.pieslice((388 + f, 440 + f, 524 - f, 576 - f), 180, 360, fill=tom), d.rectangle((388 + f, 508, 524 - f, 606), fill=tom))
    boca(0, "#d99a5c"), boca(4, "#74432f"), boca(10, "#1d1430"), boca(22, "#33204d")
    d.rectangle((398, 594, 514, 606), fill="#4a3050")
    for _ in range(12):
        x, y = rd.randint(414, 496), rd.randint(496, 580)
        d.rectangle((x, y, x + 1, y + 1), fill="#d38bff")
    im.alpha_composite(contorno(o))
    d = ImageDraw.Draw(im)
    for x0, y0, x1, y1, w in ((392, 330, 340, 500, 10), (508, 340, 566, 500, 10), (440, 300, 446, 430, 9), (590, 520, 660, 575, 8), (250, 540, 190, 575, 8)):   # musgo
        for k in range(60):
            t = rd.random()
            x, y = x0 + (x1 - x0) * t + rd.gauss(0, w * 0.5), y0 + (y1 - y0) * t
            if im.getpixel((int(x), int(y)))[3]:
                d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=VERDES[0][2])
                d.ellipse((x - 3, y - 3, x + 2, y + 1), fill=VERDES[0][rd.randint(0, 1)])
    ramagem(im, [(74, 226, 66, 34), (720, 212, 66, 34), (170, 178, 92, 50), (626, 168, 92, 50), (286, 216, 84, 30), (510, 216, 84, 30),
                 (264, 112, 96, 56), (544, 108, 96, 56), (400, 168, 104, 56), (340, 58, 90, 40), (470, 56, 90, 40), (404, 100, 96, 54), (446, 236, 100, 32)],
            [VERDES[0], VERDES[0], VERDES[3], VERDES[2]], 31)
    d = ImageDraw.Draw(im)
    for x, y, n in ((120, 268, 60), (212, 252, 96), (268, 252, 60), (574, 252, 84), (640, 250, 90), (700, 246, 50)):   # cipós
        d.line((x, y, x, y + n), fill="#1b4d3a", width=2)
        for k in range(0, n, 7):
            s = 4 if (k // 7) % 2 else -4
            d.ellipse((x + s - 5, y + k - 3, x + s + 5, y + k + 4), fill="#1b4d3a")
            d.ellipse((x + s - 4, y + k - 2, x + s + 3, y + k + 2), fill=VERDES[0][k // 7 % 2])
    return im


# ---------------------------------------------------------------- chão
def ruido(h, w, passo, seed):
    n = np.random.default_rng(seed).normal(0, 1, (h // passo + 3, w // passo + 3)).astype(np.float32)
    return cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)


def cor(texto):
    return tuple(int(texto[i:i + 2], 16) for i in (1, 3, 5))


def suave(m, s):
    return cv2.GaussianBlur(m.astype(np.float32), (0, 0), s)


def anel(m, n):
    """A faixa de n pontos logo fora de m."""
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * n + 1, 2 * n + 1))
    return (cv2.dilate(m.astype(np.uint8), k) > 0) & ~m


def chao(caminho, agua, mata):
    h, w = caminho.shape
    img = np.zeros((h, w, 3), np.uint8)
    img[:] = cor("#5aa64c")
    img[ruido(h, w, 150, 1) > 0.75] = cor("#62ae50")
    img[ruido(h, w, 130, 2) > 0.95] = cor("#529c49")
    piso = suave(mata, 13) + ruido(h, w, 40, 5) * 0.05 > 0.5
    img[piso] = cor("#3a7d46")
    img[piso & (ruido(h, w, 60, 6) > 0.5)] = cor("#347341")
    sombra = np.roll(piso, 5, 0) & ~piso
    img[sombra] = cor("#4b9147")
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    seco = ~(caminho | agua)
    for _ in range(h * w // 1500):   # tufos
        x, y = rd.randrange(4, w - 8), rd.randrange(6, h - 6)
        if not seco[y, x]:
            continue
        a, b = (("#2d683c", "#4a8f4d") if piso[y, x] else ("#458c43", "#7cc25c"))
        d.line((x, y, x - 2, y - 4), fill=a)
        d.line((x + 1, y, x + 1, y - 5), fill=b)
        d.line((x + 2, y, x + 5, y - 4), fill=a)
    for _ in range(h * w // 26000):   # flores
        x, y = rd.randrange(6, w - 12), rd.randrange(6, h - 12)
        if seco[y, x] and not piso[y, x]:
            c = rd.choice(("#fff3cf", "#ffd35a", "#f39ac0"))
            for dx, dy in ((0, 0), (7, 4), (2, 8)):
                d.rectangle((x + dx - 1, y + dy, x + dx + 1, y + dy), fill=c)
                d.rectangle((x + dx, y + dy - 1, x + dx, y + dy + 1), fill=c)
                d.point((x + dx, y + dy), fill="#d98a2b")
    img = np.array(im)
    # terra batida: miolo claro, borda gasta e pedrinhas
    img[anel(caminho, 2) & ~agua] = cor("#3f7f3f")
    img[caminho] = cor("#b98553")
    dentro = cv2.distanceTransform(caminho.astype(np.uint8), cv2.DIST_L2, 5) + ruido(h, w, 14, 8) * 1.6
    img[caminho & (dentro > 5)] = cor("#cf9b64")
    img[caminho & (dentro > 13)] = cor("#d8a86f")
    img[caminho & (dentro > 13) & (ruido(h, w, 46, 9) > 0.9)] = cor("#dfb47c")
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    for _ in range(h * w // 700):
        x, y = rd.randrange(3, w - 8), rd.randrange(3, h - 6)
        if not caminho[y, x] or dentro[y, x] < 4:
            continue
        s = rd.random()
        if s < 0.62:
            d.line((x, y, x + rd.randint(1, 4), y), fill="#c08d59")
        elif s < 0.86:
            d.rectangle((x, y, x + 2, y + 1), fill="#e9c796")
            d.line((x, y + 2, x + 2, y + 2), fill="#a87648")
        elif dentro[y, x] < 12:   # capim avançando
            d.line((x, y, x - 2, y - 4), fill="#458c43")
            d.line((x + 1, y, x + 2, y - 5), fill="#62ae50")
        else:
            d.ellipse((x, y, x + 5, y + 4), fill="#a39a8c", outline="#7a6a5c")
            d.line((x + 1, y + 1, x + 3, y + 1), fill="#cfc6b4")
    img = np.array(im)
    # água: margem de barro, raso, espuma e ondas curtas
    img[anel(agua, 7)] = cor("#8d6a48")
    img[anel(agua, 4)] = cor("#6b4f3c")
    img[agua] = cor("#2f8fa6")
    fundo = cv2.distanceTransform(agua.astype(np.uint8), cv2.DIST_L2, 5) + ruido(h, w, 30, 10) * 3
    img[agua & (fundo > 46)] = cor("#2a8099")
    img[agua & (fundo < 12)] = cor("#4fb0b4")
    img[agua & (cv2.erode(agua.astype(np.uint8), np.ones((5, 5), np.uint8)) == 0)] = cor("#bfeae0")
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    for _ in range(h * w // 1100):
        x, y = rd.randrange(4, w - 18), rd.randrange(4, h - 6)
        if agua[y, x] and fundo[y, x] > 14 and agua[y, x + 14]:
            n = rd.randint(5, 12)
            d.line((x, y, x + n, y), fill="#5fbcc4")
            d.line((x + 2, y + 1, x + n - 2, y + 1), fill="#24748c")
    return im, piso


def mapa_vila():
    dados = json.loads((ART / "vila.json").read_text(encoding="utf-8"))
    g = np.array([[int(c) for c in r] for r in dados["tiles"]])
    H, W = g.shape
    x0, y0 = mapa.OFF
    dobro = lambda m: cv2.resize(m.astype(np.float32), (W * T, H * T), interpolation=cv2.INTER_LINEAR)
    nucleo = np.zeros((H, W), bool)
    nucleo[y0:y0 + 20, x0:x0 + 32] = True
    linhas = json.loads((mapa.CORE / "nucleo.json").read_text(encoding="utf-8"))["tiles"]
    antigo = np.zeros((H, W), int)
    antigo[y0:y0 + 20, x0:x0 + 32] = [[int(c) for c in r] for r in linhas]
    agua_px = mapa.rough(mapa.blobs(mapa.WATER), 0.05, 1) & ~mapa.rough(mapa.blobs(mapa.ISLETS), 0.02, 2)
    agua_px &= ~np.kron(nucleo, np.ones((16, 16), bool)).astype(bool)
    agua_px |= np.kron(np.isin(antigo, (3, 4)), np.ones((16, 16), bool)).astype(bool)
    terra_px = mapa.rough(mapa.strokes(mapa.TRAILS), 0.07, 3) & ~np.kron(nucleo, np.ones((16, 16), bool)).astype(bool)
    ruas = nucleo & (g == mapa.EARTH) & ~np.isin(antigo, (3, 4))
    terra_px |= np.kron(ruas, np.ones((16, 16), bool)).astype(bool)
    agua = suave(dobro(agua_px), 7) > 0.5
    # As ruas retas do centro ganham canto redondo e a mesma borda das trilhas.
    caminho = (suave(dobro(terra_px), 9) + ruido(H * T, W * T, 36, 3) * 0.055 > 0.47) & ~agua
    mata = np.kron((g == mapa.WOODS), np.ones((T, T), bool)).astype(bool)
    im, piso = chao(caminho, agua, mata)
    im = im.convert("RGBA")

    pintadas = []
    for nome, x, y in mapa.BAKED:
        p = Image.open(ART / f"{nome}.png").convert("RGBA")
        if nome not in HD:   # os marcos antigos têm um ponto por pixel
            p = p.resize((p.width * 2, p.height * 2), Image.NEAREST)
        pintadas.append((p, x * 2, y * 2))
    pedra = Image.open(ART / "pedra_rio.png").convert("RGBA")
    pedra = pedra.resize((62, 38), Image.NEAREST)
    pintadas += [(pedra, int(x * 16) * 2 - 32, int(y * 16) * 2 - 18) for x, y in mapa.STONES]

    para = np.kron(g != mapa.WOODS, np.ones((T, T), bool)).astype(bool)
    para |= caminho | agua
    fixas = [(p, x, y) for p, x, y in pintadas]
    for nome, x, y, quadros in mapa.FLAT_MASK:
        p = Image.open(ART / f"{nome}.png").convert("RGBA")
        p = p.crop((0, 0, p.width // quadros, p.height))
        fixas.append((p.resize((p.width * 2, p.height * 2), Image.NEAREST), x * 2, y * 2))
    for p, x, y in fixas:
        a = np.array(p)[..., 3] > 0
        hh, ww = min(a.shape[0], H * T - y), min(a.shape[1], W * T - x)
        para[y:y + hh, x:x + ww] |= a[:hh, :ww]
    plantar(im, para, mata, dados["pieces"])
    for p, x, y in pintadas:
        im.alpha_composite(p.crop((0, 0, min(p.width, W * T - x), min(p.height, H * T - y))), (x, y))
    im.convert("RGB").quantize(220, dither=0).save(ART / "chao.png", optimize=True)


def plantar(im, para, mata, pecas):
    """A mata pintada. Árvore nenhuma cobre lugar de andar; a fileira da frente mostra o tronco."""
    h, w = para.shape
    fotos = [Image.open(ART / f"arvore{i}.png").convert("RGBA") for i in range(6)]
    pesos = [5, 5, 4, 5, 4, 1]
    palma, arbusto = Image.open(ART / "palmeira.png").convert("RGBA"), Image.open(ART / "moita.png").convert("RGBA")
    de_pe = np.zeros((h, w), bool)
    for nome, x, y in pecas:
        if nome.startswith("arvore"):
            de_pe[max(0, int(y) * 2 + 20):int(y) * 2 + 120, max(0, int(x) * 2 + 20):int(x) * 2 + 84] = True
    lugares = []
    for k, y in enumerate(range(-70, h - 60, 40)):
        for x in range(-60 + (k % 2) * 34, w - 20, 68):
            lugares.append((x + rd.randint(-12, 12), y + rd.randint(-9, 9)))
    lugares.sort(key=lambda p: p[1])
    bosque = Image.new("RGBA", im.size)

    def cabe(p, x, y):
        a = np.array(p)[..., 3] > 0
        ax, ay, bx, by = max(0, x), max(0, y), min(w, x + p.width), min(h, y + p.height)
        a = a[ay - y:by - y, ax - x:bx - x]
        return a.size and not (para[ay:by, ax:bx] & a).any() and de_pe[ay:by, ax:bx][a].mean() < 0.35

    def por(p, x, y, pe):
        # sombra no pé
        s = Image.new("RGBA", (pe * 2 + 1, 13))
        ImageDraw.Draw(s).ellipse((0, 0, pe * 2, 12), fill=(20, 44, 40, 110))
        for foto, u, v in ((s, x + p.width // 2 - pe, y + p.height - 13), (p, x, y)):
            ax, ay, bx, by = max(0, u), max(0, v), min(w, u + foto.width), min(h, v + foto.height)
            if ax < bx and ay < by:
                bosque.alpha_composite(foto.crop((ax - u, ay - v, bx - u, by - v)), (ax, ay))

    for x, y in lugares:
        p = palma if rd.random() < 0.05 else rd.choices(fotos, pesos)[0]
        for dx, dy in ((0, 0), (14, 0), (-14, 0), (0, 14), (0, -14)):
            if cabe(p, x + dx, y + dy):
                por(p, x + dx, y + dy, 26)
                break
    cheio = np.array(bosque)[..., 3] > 0
    a = np.array(arbusto)[..., 3] > 0
    for y in range(0, h - 64, 26):
        for x in range(0, w - 64, 44):
            u, v = min(w - 64, x + rd.randint(0, 10)), y + rd.randint(0, 8)
            if v + 64 <= h and not (para[v:v + 64, u:u + 64] & a).any() and cheio[v:v + 64, u:u + 64][a].mean() < 0.25 and rd.random() < 0.6:
                por(arbusto, u, v, 24)
    im.alpha_composite(bosque)


def mapa_trilha():
    dados = json.loads((ART / "trilha.json").read_text(encoding="utf-8"))
    g = np.array([[int(c) for c in r] for r in dados["tiles"]])
    grande = lambda m: np.kron(m, np.ones((T, T), np.float32))
    h, w = g.shape[0] * T, g.shape[1] * T
    borda = lambda m: suave(cv2.copyMakeBorder(m, 40, 40, 40, 40, cv2.BORDER_REPLICATE), 8)[40:-40, 40:-40]
    agua = borda(grande(np.isin(g, (3, 4)))) + ruido(h, w, 60, 4) * 0.03 > 0.5
    caminho = (borda(grande(g == 2)) + ruido(h, w, 36, 3) * 0.055 > 0.47) & ~agua
    im, _ = chao(caminho, agua, np.zeros((h, w), np.float32))
    im.quantize(120, dither=0).save(ART / "trilha_chao.png", optimize=True)


HD = {"arvore_ancestral": ancestral, "ipe": ipe, "palmeira": palmeira, "moita": moita, "toco": toco, "cogumelo": cogumelo,
      "arvore0": lambda: arvore(VERDES[0], "larga"), "arvore1": lambda: arvore(VERDES[1], "alta"),
      "arvore2": lambda: arvore(VERDES[2], "baixa"), "arvore3": lambda: arvore(VERDES[3], "baixa"),
      "arvore4": lambda: arvore(VERDES[1], "larga"), "arvore5": lambda: arvore(VERDES[3], "larga", ("#f39ac0", "#ffe0ec"))}

if __name__ == "__main__":
    for nome, desenho in HD.items():
        desenho().save(ART / f"{nome}.png", optimize=True)
    mapa_vila()
    mapa_trilha()
