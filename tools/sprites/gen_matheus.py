"""O Matheus por dentro: fundo de 304x140 e as peças, em assets/interiores/.

Uso: python3 tools/sprites/gen_matheus.py   (precisa do Pillow)
"""
import random
from pathlib import Path
from PIL import Image, ImageDraw
from jangamarelo_pecas import contorno, nova, pix

OUT = Path(__file__).resolve().parents[2] / 'assets/interiores'
INK = '#231a30'
rd = random.Random(13)
TONS = ['#f6b93a', '#d9483b', '#3f9a55', '#3f7fc4', '#ead6b0', '#f08a2e']


def placa(d, x, y, texto, w=None, fundo='#1f6b5e'):
    w = w or 10 + 8 * len(texto)
    d.rectangle((x - w // 2, y, x + w // 2, y + 13), fill=INK)
    d.rectangle((x - w // 2 + 1, y + 1, x + w // 2 - 1, y + 12), fill=fundo)
    d.line((x - w // 2 + 1, y + 1, x + w // 2 - 1, y + 1), fill='#3d9a86')
    pix(d, x, y + 2, texto, '#ffe680')


def produtos(d, x0, x1, base, so_garrafa=False):
    x = x0
    while x < x1 - 4:
        c = rd.choice(TONS if not so_garrafa else ['#f0a02e', '#4f9a4c', '#cf4a3a', '#ffe680'])
        t = 0 if so_garrafa else rd.randrange(3)
        for _ in range(rd.randrange(2, 4)):
            if x > x1 - 5:
                break
            if t == 0:
                d.rectangle((x, base - 5, x + 3, base), fill=c)
                d.rectangle((x + 1, base - 8, x + 2, base - 5), fill=c)
                d.point((x, base - 4), fill='#fff6cf')
                x += 5
            elif t == 1:
                d.rectangle((x, base - 5, x + 3, base), fill=c)
                d.line((x, base - 5, x + 3, base - 5), fill='#d5d8e4')
                x += 5
            else:
                d.rectangle((x, base - 6, x + 5, base), fill=c)
                d.rectangle((x + 1, base - 4, x + 4, base - 2), fill='#fff3cf')
                x += 7
        x += 1


def fundo():
    im, d = nova(304, 140)
    d.rectangle((0, 0, 303, 139), fill='#3a2230')
    d.rectangle((5, 5, 298, 52), fill='#f3d99c')                # parede amarela do galpão
    d.rectangle((5, 5, 298, 8), fill='#cfa867')
    for x in range(20, 298, 44):                                # tesouras do telhado
        d.rectangle((x, 5, x + 3, 12), fill='#8a5434')
        d.line((x, 5, x, 12), fill='#b97b4a')
    for x in range(5, 298, 8):                                  # barrado de azulejo
        for y in (37, 45):
            d.rectangle((x, y, min(298, x + 6), y + 6), fill='#f4f0e6')
            d.polygon([(x + 3, y + 1), (x + 5, y + 3), (x + 3, y + 5), (x + 1, y + 3)], fill='#3f7fc4')
    d.line((5, 36, 298, 36), fill='#3f7fc4')
    d.rectangle((5, 53, 298, 57), fill='#8a5434')
    d.line((5, 53, 298, 53), fill='#c98a52')
    for y in range(58, 134, 12):                                # piso de ladrilho
        for i, x in enumerate(range(5, 299, 12)):
            c = '#e2cfa8' if (i + (y - 58) // 12) % 2 else '#d3bb90'
            d.rectangle((x, y, min(298, x + 11), min(133, y + 11)), fill=c)
            d.line((x, y, min(298, x + 11), y), fill='#eddcb9' if c == '#e2cfa8' else '#dcc59c')
    d.rectangle((5, 58, 298, 61), fill='#b89c74')               # sombra da parede
    d.rectangle((135, 134, 168, 139), fill='#e2cfa8')           # porta
    for x in (132, 168):
        d.rectangle((x, 131, x + 4, 139), fill='#8a5434', outline=INK)
    placa(d, 152, 11, 'MATHEUS', 84)
    return im


def gondola(numero, garrafas=False, velas=False):
    im, d = nova(62, 40)
    d.rectangle((1, 10, 60, 38), fill=INK)
    d.rectangle((2, 11, 59, 37), fill='#7b4a31' if not garrafas else '#3b2748')
    for y in (23, 35):
        d.rectangle((4, y - 9, 57, y), fill='#4e3029' if not garrafas else '#241730')
        produtos(d, 6, 56, y - 1, garrafas)
        d.rectangle((2, y, 59, y + 1), fill='#c98a52' if not garrafas else '#7a5a96')
    placa(d, 31, 0, numero, 26 if len(numero) < 3 else None, '#a8342f' if garrafas else '#1f6b5e')
    if velas:
        for x in (7, 53):
            d.rectangle((x - 1, 5, x + 1, 10), fill='#fff3cf')
            d.point((x, 3), fill='#ffb13a')
            d.point((x, 4), fill='#ffe680')
    return contorno(im)


def caixa():
    im, d = nova(66, 34)
    d.rectangle((1, 12, 64, 32), fill=INK)
    d.rectangle((2, 13, 63, 31), fill='#d9483b')
    d.rectangle((2, 13, 63, 17), fill='#4b4a5e')                 # esteira
    for x in range(6, 40, 8):
        d.line((x, 14, x, 16), fill='#6d6a80')
    d.rectangle((2, 24, 63, 26), fill='#ffd84d')
    d.rectangle((46, 2, 60, 13), fill=INK)
    d.rectangle((47, 3, 59, 12), fill='#c9ccd8')
    d.rectangle((49, 4, 57, 8), fill='#5fd08a')
    produtos(d, 8, 30, 13)
    return contorno(im)


def ofertas():
    im, d = nova(54, 40)
    d.rectangle((4, 22, 49, 38), fill='#b97b4a', outline=INK)
    for x in range(10, 49, 8):
        d.line((x, 23, x, 37), fill='#8a5434')
    for i in range(12):
        x, y = 8 + i % 6 * 7, 15 + i // 6 * 5
        d.ellipse((x - 1, y - 1, x + 7, y + 7), fill=INK)
        d.ellipse((x, y, x + 6, y + 6), fill=rd.choice(['#f08a2e', '#d9483b', '#6cc04a', '#f6c83a']))
        d.point((x + 2, y + 1), fill='#fff6cf')
    d.polygon([(27, 0), (31, 4), (37, 2), (37, 8), (43, 10), (38, 13), (27, 14), (16, 13), (11, 10), (17, 8), (17, 2), (23, 4)], fill='#ffd84d', outline=INK)
    pix(d, 27, 3, '%', '#a8342f')
    return contorno(im)


def carrinho():
    im, d = nova(26, 26)
    d.polygon([(3, 6), (23, 6), (20, 17), (6, 17)], fill='#aab0c4', outline=INK)
    for x in range(7, 22, 4):
        d.line((x, 7, x, 16), fill='#5b5e70')
    d.line((4, 11, 22, 11), fill='#5b5e70')
    d.line((23, 6, 25, 2), fill='#d9483b', width=2)
    for x in (8, 18):
        d.ellipse((x - 2, 20, x + 2, 24), fill=INK)
    return contorno(im)


def main():
    for nome, im in {'fundo_matheus': fundo(), 'matheus_corredor_1': gondola('1'), 'matheus_corredor_7': gondola('7'),
                     'matheus_corredor_13': gondola('13', True, True), 'matheus_caixa': caixa(), 'matheus_ofertas': ofertas(),
                     'matheus_carrinho': carrinho()}.items():
        im.save(OUT / f'{nome}.png', optimize=True)


if __name__ == '__main__':
    main()
