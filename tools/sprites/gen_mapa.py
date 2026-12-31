"""Desenha o mapa-múndi: pergaminho, ilhas, nuvens e o ônibus pequeno, em assets/mapa/.

Uso: python tools/sprites/gen_mapa.py   (precisa do Pillow)
"""
import json
import math
import random
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets' / 'mapa'
INK = (58, 38, 30, 255)
CLEAR = (0, 0, 0, 0)


def rgb(h, a=255):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def shade(c, k):
    return tuple(max(0, min(255, round(v * k))) for v in c[:3]) + (255,)


# --- Peças: cada uma recebe o desenho e o meio da base dela

def tree(d, x, y, c='3f8f4a', s=1):
    c = rgb(c)
    d.rectangle((x, y - 2, x + s - 1, y), fill=rgb('5a3a24'))
    d.ellipse((x - 2 * s, y - 3 - 4 * s, x + 3 * s - 1, y - 2), fill=INK)
    d.ellipse((x - 2 * s + 1, y - 2 - 4 * s, x + 3 * s - 2, y - 3), fill=c)
    d.point([(x - s + 1, y - 1 - 3 * s), (x, y - 1 - 3 * s)], fill=shade(c, 1.35))


def pine(d, x, y, c='2f7355'):
    d.point((x, y), fill=rgb('5a3a24'))
    for i in range(6):
        w = i // 2
        d.line((x - w - 1, y - 7 + i, x + w + 1, y - 7 + i), fill=INK)
        d.line((x - w, y - 7 + i, x + w, y - 7 + i), fill=shade(rgb(c), 1.25 if i < 3 else 1))


def palm(d, x, y):
    d.line((x, y, x + 1, y - 6), fill=rgb('7a5230'))
    for dx, dy in [(-4, -5), (-3, -8), (0, -9), (4, -8), (5, -5)]:
        d.line((x + 1, y - 7, x + 1 + dx, y + dy), fill=rgb('2f8a4a'))
    d.point([(x + 1, y - 8), (x + 2, y - 8)], fill=rgb('63c46a'))


def house(d, x, y, roof='c8553a', wall='ead9b0', w=7, h=4):
    l = x - w // 2
    d.rectangle((l - 1, y - h - 4, l + w, y), fill=INK)
    d.rectangle((l, y - h, l + w - 1, y - 1), fill=rgb(wall))
    d.rectangle((l, y - h - 3, l + w - 1, y - h - 1), fill=rgb(roof))
    d.line((l, y - h - 3, l + w - 1, y - h - 3), fill=shade(rgb(roof), 1.3))
    d.rectangle((x, y - 2, x, y - 1), fill=INK)
    d.point((l + 1, y - h + 1), fill=rgb('ffd766'))


def tower(d, x, y, body, top, h=14, w=5, light='ffd766'):
    l = x - w // 2
    d.rectangle((l - 1, y - h - 1, l + w, y), fill=INK)
    d.rectangle((l, y - h, l + w - 1, y - 1), fill=rgb(body))
    d.line((l, y - h, l, y - 1), fill=shade(rgb(body), 1.25))
    for i in range(w // 2 + 2):
        d.line((l - 1 + i, y - h - 1 - i, l + w - i, y - h - 1 - i), fill=rgb(top))
    for yy in range(y - h + 2, y - 2, 4):
        d.point((x, yy), fill=rgb(light))


def rock(d, x, y, c='8d8798'):
    d.polygon([(x - 3, y), (x - 2, y - 3), (x + 1, y - 4), (x + 3, y)], fill=rgb(c), outline=INK)


def volcano(d, x, y, r=11, h=15):
    d.polygon([(x - r, y), (x - 3, y - h), (x + 3, y - h), (x + r, y)], fill=rgb('6b4a4a'), outline=INK)
    d.polygon([(x - 3, y - h + 1), (x + 3, y - h + 1), (x + 1, y - h + 7), (x, y - h + 4), (x - 2, y - h + 9)], fill=rgb('ff7a33'))
    d.line((x - 2, y - h, x + 2, y - h), fill=rgb('ffd766'))
    d.line((x - r + 3, y - 2, x - 5, y - h + 5), fill=rgb('8a6460'))


def obelisk(d, x, y):
    d.rectangle((x - 2, y - 9, x + 2, y), fill=INK)
    d.rectangle((x - 1, y - 9, x + 1, y - 1), fill=rgb('a7a0b4'))
    d.point((x, y - 10), fill=INK)
    d.point((x, y - 6), fill=rgb('7ff0e0'))


def arch(d, x, y):
    d.pieslice((x - 6, y - 13, x + 6, y + 9), 180, 360, fill=INK)
    d.rectangle((x - 6, y - 3, x + 6, y), fill=INK)
    d.arc((x - 5, y - 12, x + 5, y + 8), 180, 360, fill=rgb('9a94a8'), width=2)
    d.line((x - 5, y - 2, x - 5, y), fill=rgb('9a94a8'))
    d.line((x + 5, y - 2, x + 5, y), fill=rgb('9a94a8'))
    d.point([(x - 2, y - 5), (x, y - 7), (x + 2, y - 4), (x, y - 3)], fill=rgb('6ff5e2'))


def giant_tree(d, x, y):
    d.polygon([(x - 6, y), (x - 2, y - 8), (x - 2, y - 14), (x + 3, y - 14), (x + 3, y - 8), (x + 7, y)], fill=rgb('6d4a2c'), outline=INK)
    for ox, oy, r in [(-8, -15, 7), (8, -15, 7), (0, -20, 9)]:
        d.ellipse((x + ox - r, y + oy - r + 2, x + ox + r, y + oy + r - 3), fill=INK)
    for ox, oy, r in [(-8, -15, 6), (8, -15, 6), (0, -20, 8)]:
        d.ellipse((x + ox - r, y + oy - r + 2, x + ox + r, y + oy + r - 3), fill=rgb('2f7d48'))
    d.point([(x - 9, y - 18), (x + 2, y - 25), (x - 3, y - 23), (x + 7, y - 18)], fill=rgb('7fd06a'))


def ship(d, x, y):
    d.polygon([(x - 7, y - 3), (x + 8, y - 3), (x + 5, y), (x - 5, y)], fill=rgb('8a5a34'), outline=INK)
    d.line((x, y - 14, x, y - 4), fill=INK)
    d.polygon([(x + 1, y - 13), (x + 7, y - 6), (x + 1, y - 5)], fill=rgb('f4e7c9'), outline=INK)
    d.polygon([(x - 1, y - 11), (x - 6, y - 6), (x - 1, y - 5)], fill=rgb('e0645a'), outline=INK)


def umbrella(d, x, y):
    d.line((x, y - 12, x, y), fill=INK)
    d.pieslice((x - 9, y - 20, x + 9, y - 4), 180, 360, fill=INK)
    for i, c in enumerate(['e8443c', 'ffcb54', '3f9be0', '53b85a']):
        d.pieslice((x - 8, y - 19, x + 8, y - 4), 180 + i * 45, 225 + i * 45, fill=rgb(c))


def fortress(d, x, y):
    for ox in (-10, 10):
        tower(d, x + ox, y, '5a5468', '3a3348', 13, 5, 'ff5a4d')
    d.rectangle((x - 8, y - 11, x + 8, y), fill=INK)
    d.rectangle((x - 7, y - 10, x + 7, y - 1), fill=rgb('4a4458'))
    d.pieslice((x - 4, y - 9, x + 4, y + 5), 180, 360, fill=rgb('140d1a'))
    for i in (-2, 0, 2):
        d.line((x + i, y - 6, x + i, y - 2), fill=rgb('8d8798'))


def temple(d, x, y):
    d.rectangle((x - 11, y - 2, x + 11, y), fill=rgb('d8cfe0'), outline=INK)
    d.rectangle((x - 9, y - 10, x + 9, y - 2), fill=rgb('8a7fa0'), outline=INK)
    for i in range(-8, 9, 4):
        d.line((x + i, y - 9, x + i, y - 3), fill=rgb('fbf5ff'))
    d.polygon([(x - 11, y - 10), (x, y - 18), (x + 11, y - 10)], fill=rgb('f3ecf7'), outline=INK)
    d.ellipse((x - 2, y - 15, x + 2, y - 11), fill=rgb('ffcb54'))


def circus(d, x, y):
    tower(d, x - 4, y, '7a4f34', 'c8553a', 17, 7)
    house(d, x + 5, y, '9c5a34', 'c99a62', 9, 6)


# id: chão, areia, árvore, peças de casa, marco, quantidades
ISLES = {
    'vila_inicial': dict(ground='6fae52', sand='e3cc8c', roofs=['c8553a', '4d86c4', '4f9e58'], trees=['3f8f4a', '4fa04a'], n=(6, 9)),
    'igarasselva': dict(ground='4f9a4a', sand='d9a562', roofs=['7a4fa0', '2f7d8c'], trees=['24704a', '2f8a4f', '1f5f45'], n=(3, 20)),
    'jangamarelo': dict(ground='7fb85a', sand='f3dca0', roofs=['d9683f', 'd9683f', '3f8fd6'], trees=['palm', 'palm', '4fa04a'], n=(6, 8)),
    'woodlist_old_town': dict(ground='8fae5a', sand='dcc28a', roofs=['9c5a34', '7a4a30', 'b8763e'], trees=['5d8f3f'], n=(11, 5)),
    'tarabajira': dict(ground='6a6078', sand='9a8c92', roofs=['4a3a66', '3a3050', '6a4a78'], trees=['4a5a50'], n=(12, 2)),
    'ingaratus': dict(ground='3f8048', sand='a99a62', roofs=[], trees=['1f5a3a', '2a6a40', '357a48'], n=(0, 20)),
    'consetion': dict(ground='e6d295', sand='f3e6b8', roofs=['3f9be0', 'f08a5a'], trees=['palm'], n=(4, 9)),
    'ohbela_city': dict(ground='7fb85a', sand='ecd08a', roofs=['e8443c', 'ffcb54', '3f9be0', 'd45aa8', '53b85a'], trees=['4fa04a'], n=(11, 4)),
    'hellcity': dict(ground='4a6a5a', sand='6a6a52', roofs=['2a3a4a', '34304a'], trees=['3a5a3a', '4a6a3a'], n=(4, 9)),
    'jangateros': dict(ground='6e6266', sand='8f8078', roofs=[], trees=['rock', 'rock', '4a4048'], n=(0, 9)),
    'itaseaca': dict(ground='8fd07a', sand='fff0c8', roofs=[], trees=['palm', '5ab86a'], n=(0, 10)),
}


def landmark(name, d, x, y, w, h):
    if name == 'vila_inicial':
        volcano(d, x - round(w * .22), y - round(h * .04))
        obelisk(d, x + 2, y + 2)
        d.line((x + round(w * .3), y + 5, x + round(w * .43), y + 5), fill=rgb('8a5a34'), width=2)
        house(d, x + round(w * .22), y + 7, '4d86c4')
    elif name == 'igarasselva':
        arch(d, x + 1, y - 4)
    elif name == 'jangamarelo':
        chapel(d, x, y + 3)
        ship(d, x + round(w * .33), y + round(h * .32))
    elif name == 'woodlist_old_town':
        circus(d, x, y + 2)
    elif name == 'tarabajira':
        tower(d, x, y + 1, '5a4a70', '2f2540', 15, 5, 'c78bff')
    elif name == 'ingaratus':
        giant_tree(d, x, y + 6)
    elif name == 'consetion':
        ship(d, x + round(w * .28), y + round(h * .34))
        palm(d, x, y)
    elif name == 'ohbela_city':
        umbrella(d, x, y + 3)
    elif name == 'hellcity':
        for ox, hh, c in [(-7, 13, '6ff5e2'), (0, 19, 'ff5ac0'), (7, 11, 'ffe04d')]:
            tower(d, x + ox, y + 3, '2c3444', '1c2230', hh, 5, c)
    elif name == 'jangateros':
        fortress(d, x, y + 4)
    elif name == 'itaseaca':
        temple(d, x, y + 3)


def chapel(d, x, y):
    """Igreja branca de duas torres azuis."""
    d.rectangle((x - 5, y - 10, x + 5, y), fill=INK)
    d.rectangle((x - 4, y - 9, x + 4, y - 1), fill=rgb('f8f4ec'))
    d.rectangle((x - 1, y - 4, x + 1, y - 1), fill=rgb('8a5a34'))
    d.point((x, y - 7), fill=rgb('ffcb54'))
    for ox in (-7, 7):
        tower(d, x + ox, y, 'f8f4ec', '3a66c2', 11, 5)


def ruin(d, x, y, look):
    """Entrada de masmorra; look: pedra, brilho."""
    d.rectangle((x - 9, y - 12, x + 9, y), fill=INK)
    d.rectangle((x - 8, y - 11, x + 8, y - 1), fill=rgb(look[0]))
    for i in range(-8, 9, 4):
        d.rectangle((x + i - 1, y - 14, x + i + 1, y - 11), fill=INK)
        d.point((x + i, y - 13), fill=shade(rgb(look[0]), 1.3))
    d.line((x - 8, y - 11, x + 8, y - 11), fill=shade(rgb(look[0]), 1.3))
    d.pieslice((x - 5, y - 10, x + 5, y + 8), 180, 360, fill=INK)
    d.pieslice((x - 3, y - 8, x + 3, y + 6), 180, 360, fill=rgb(look[1]))
    d.rectangle((x - 9, y, x + 9, y), fill=INK)


RUINS = {'ruinas_antigas': ('a7a0b4', '3a3050'), 'ruinas_fumaca': ('5c5660', 'ff8a3a'), 'masmorra_fios': ('6a5a86', 'ff5ac0'),
         'templo_gosma': ('5f8a5a', '8ff06a'), 'masmorra_mago': ('7f8a94', '6ff5e2')}


def isle(name, w, h, crowd=1.0, areas=()):
    cfg = ISLES[name]
    rnd = random.Random({'igarasselva': 'igarape'}.get(name, name))
    ph = [rnd.random() * 6.28 for _ in range(4)]
    cx, cy = w / 2, h / 2 + h * .02
    rx, ry = w * .40, h * .34

    def depth(x, y):  # 1 no meio, 0 na costa
        dx, dy = (x - cx) / rx, (y - cy) / ry
        a = math.atan2(dy, dx)
        edge = 1 + .10 * math.sin(3 * a + ph[0]) + .07 * math.sin(5 * a + ph[1]) + .05 * math.sin(9 * a + ph[2])
        return 1 - math.hypot(dx, dy) / edge

    im = Image.new('RGBA', (w, h), CLEAR)
    px = im.load()
    land = [[depth(x, y) > 0 for x in range(w)] for y in range(h)]
    wall = max(3, h // 16)
    ground, sand = rgb(cfg['ground']), rgb(cfg['sand'])
    for y in range(h):
        for x in range(w):
            k = depth(x, y)
            if k > 0:
                px[x, y] = ground if k > .16 else sand
                if k > .16 and rnd.random() < .06:
                    px[x, y] = shade(ground, 1.13)
                elif k > .16 and depth(x + 1, y + 2) <= .16:
                    px[x, y] = shade(ground, .85)
            elif any(0 <= y - i < h and land[y - i][x] for i in range(1, wall + 1)):
                px[x, y] = shade(sand, .62 if (x + y) % 5 else .52)
    solid = [[px[x, y][3] > 0 for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if solid[y][x]:
                continue
            near = [(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]
            if any(0 <= a < w and 0 <= b < h and solid[b][a] for a, b in near):
                px[x, y] = INK
            elif any(0 <= x + i < w and 0 <= y + j < h and solid[y + j][x + i] for i in range(-3, 4) for j in range(-2, 4)):
                px[x, y] = rgb('f6ecd0', 150)
    d = ImageDraw.Draw(im)
    if name == 'igarasselva':  # igarapé
        last = None
        for i in range(24):
            x = cx - rx * .75 + i / 23 * rx * 1.5
            y = cy + ry * (.38 + .16 * math.sin(i * .55))
            if depth(x, y) > .06:
                if last:
                    d.line((*last, x, y), fill=rgb('3f9fb0'), width=max(2, h // 26))
                last = (x, y)
    towns = [a['at'] for a in areas if a['kind'] == 'cidade']
    for a, b in zip(areas, [] if name == 'vila_inicial' else areas[1:]):
        d.line((*a['at'], *b['at']), fill=shade(sand, .92), width=3)
    if name == 'vila_inicial' and areas:
        for a in areas:  # todos os caminhos saem dos arredores
            d.line((*areas[1]['at'], *a['at']), fill=shade(sand, .92), width=3)
        d.ellipse((150, 88, 168, 97), fill=rgb('4d9fd0'), outline=shade(sand, .8))
    spots = []
    houses, trees = (round(v * crowd) for v in cfg['n'])
    for tries in range(4000):
        built = sum(k for _, _, k in spots)
        is_house = built < houses and tries < 2000
        if not is_house and len(spots) - built >= trees:
            if built >= houses or tries >= 2000:
                break
            continue
        x, y = rnd.randrange(4, w - 4), rnd.randrange(6, h - 4)
        if depth(x, y) < .2 or depth(x, y - 2) < .12:
            continue
        if towns and is_house and min(math.hypot((x - a) / 24, (y - b) / 15) for a, b in towns) > 1:
            continue
        if towns and not is_house and min(math.hypot((x - a) / 26, (y - b) / 17) for a, b in towns) < 1:
            continue
        if any(abs(x - a['at'][0]) < 13 and -16 < y - a['at'][1] < 9 for a in areas if a['kind'] == 'masmorra'):
            continue
        if areas and im.getpixel((x, y))[:3] in (shade(sand, .92)[:3], rgb('3f9fb0')[:3], rgb('4d9fd0')[:3]):
            continue
        if not areas and math.hypot((x - cx) / 13, (y - cy + 3) / 9) < 1:
            continue
        if any(abs(x - a) < (9 if is_house else 6) and abs(y - b) < (6 if is_house else 4) for a, b, _ in spots):
            continue
        spots.append((x, y, is_house))
    items = [(y, 0, x, k) for x, y, k in spots]
    if not areas:
        items.append((round(cy) + 2, 1, round(cx), None))
    items += [(a['at'][1], 2, a['at'][0], a['id']) for a in areas if a['kind'] == 'masmorra']
    items += [(b + 1, 3, a, None) for a, b in towns]
    if name == 'vila_inicial' and areas:
        items.append((68, 4, 34, None))
    for y, kind, x, is_house in sorted(items, key=lambda i: i[:3]):
        if kind == 1:
            landmark(name, d, x, y, w, h)
        elif kind == 2:
            ruin(d, x, y, RUINS[is_house])
        elif kind == 3 and name == 'jangamarelo':
            chapel(d, x, y)
        elif kind == 3:
            obelisk(d, x, y)
        elif kind == 4:
            volcano(d, x, y, 9, 14)
        elif is_house:
            house(d, x, y, rnd.choice(cfg['roofs']))
        else:
            t = rnd.choice(cfg['trees'])
            if t == 'palm':
                palm(d, x, y)
            elif t == 'rock':
                rock(d, x, y)
            elif rnd.random() < .3 and name not in ('ohbela_city',):
                pine(d, x, y, t)
            else:
                tree(d, x, y, t)
    return im


def parchment(w, h):
    rnd = random.Random(7)
    im = Image.new('RGBA', (w, h), CLEAR)
    px = im.load()
    top = [2 + round(1.5 * math.sin(x * .21) + rnd.random() * 1.6) for x in range(w)]
    low = [2 + round(1.5 * math.sin(x * .17 + 2) + rnd.random() * 1.6) for x in range(w)]
    lef = [2 + round(1.5 * math.sin(y * .19) + rnd.random() * 1.6) for y in range(h)]
    rig = [2 + round(1.5 * math.sin(y * .23 + 1) + rnd.random() * 1.6) for y in range(h)]
    base = rgb('dcc08a')
    for y in range(h):
        for x in range(w):
            e = min(x - lef[y], w - 1 - x - rig[y], y - top[x], h - 1 - y - low[x])
            if e < 0:
                continue
            if e == 0:
                px[x, y] = rgb('6d4a2c')
                continue
            wave = math.sin(x * .031 + 1) * math.cos(y * .043) + math.sin((x + y) * .017)
            k = 1 + .035 * round(wave * 1.5)
            k *= .78 if e < 3 else .88 if e < 8 + 3 * math.sin((x + y) * .08) else 1
            px[x, y] = shade(base, k)
    d = ImageDraw.Draw(im)
    for _ in range(150):  # fibras do papel
        x, y = rnd.randrange(10, w - 14), rnd.randrange(10, h - 10)
        d.line((x, y, x + rnd.randrange(2, 6), y), fill=shade(base, .93))
    for gx in range(50, w - 10, 50):  # quadriculado de navegação
        for y in range(12, h - 12, 4):
            d.point((gx, y), fill=shade(base, .84))
    for gy in range(50, h - 10, 50):
        for x in range(12, w - 12, 4):
            d.point((x, gy), fill=shade(base, .84))
    ink = rgb('a07a4c')
    for _ in range(46):  # ondas
        x, y = rnd.randrange(14, w - 24), rnd.randrange(14, h - 14)
        d.point([(x, y + 1), (x + 1, y), (x + 2, y), (x + 3, y + 1), (x + 4, y + 1), (x + 5, y), (x + 6, y), (x + 7, y + 1)], fill=ink)
    # Rosa dos ventos, no canto livre
    cx, cy, dark = w - 50, 52, rgb('6d4a2c')
    d.ellipse((cx - 19, cy - 19, cx + 19, cy + 19), outline=ink)
    d.ellipse((cx - 15, cy - 15, cx + 15, cy + 15), outline=ink)
    for a in range(8):
        r = 24 if a % 2 == 0 else 12
        t = a * math.pi / 4
        tip = (cx + r * math.sin(t), cy - r * math.cos(t))
        for side, fill in ((-1, dark), (1, rgb('e9d6a6'))):
            s = t + side * math.pi / 4
            d.polygon([(cx, cy), (cx + 5 * math.sin(s), cy - 5 * math.cos(s)), tip], fill=fill, outline=dark)
    d.polygon([(cx - 3, cy - 14), (cx, cy - 24), (cx, cy - 14)], fill=rgb('a8482f'))
    # Serpente do mar
    sx, sy = round(w * .68), h - 22
    for i in range(3):
        d.arc((sx + i * 13, sy - 7 + i, sx + 11 + i * 13, sy + 9), 180, 360, fill=dark, width=3)
    d.line((sx - 5, sy - 8, sx - 5, sy + 2), fill=dark, width=3)
    d.polygon([(sx - 14, sy - 8), (sx - 9, sy - 13), (sx - 4, sy - 12), (sx - 4, sy - 7)], fill=dark)
    d.point((sx - 9, sy - 11), fill=rgb('e9d6a6'))
    d.line((sx - 17, sy - 7, sx - 14, sy - 8), fill=rgb('a8482f'))
    return im


def cloud(w, h, seed):
    rnd = random.Random(seed)
    balls = [(rnd.uniform(.2, .8) * w, h * rnd.uniform(.45, .62), h * rnd.uniform(.22, .36)) for _ in range(6)]
    balls += [(w * .22, h * .64, h * .24), (w * .78, h * .64, h * .24), (w * .5, h * .42, h * .36)]
    im = Image.new('RGBA', (w, h), CLEAR)
    px = im.load()
    inside = [[any(math.hypot(x - a, (y - b)) < r for a, b, r in balls) and y < h * .82 for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if inside[y][x]:
                edge = any(not (0 <= x + i < w and 0 <= y + j < h and inside[y + j][x + i]) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                low = any(y + j >= h or not inside[y + j][x] for j in range(1, 5))
                px[x, y] = rgb('9a8468') if edge else rgb('d9cbb0') if low else rgb('f7efdc')
    return im


def bus():
    im = Image.new('RGBA', (22, 14), CLEAR)
    d = ImageDraw.Draw(im)
    d.rectangle((1, 2, 20, 11), fill=INK)
    d.rectangle((2, 3, 19, 6), fill=rgb('f3c64f'))
    d.rectangle((2, 7, 19, 10), fill=rgb('3f9e58'))
    for x in (3, 7, 11):
        d.rectangle((x, 4, x + 2, 6), fill=rgb('7fd0e0'))
    d.rectangle((15, 4, 16, 10), fill=rgb('2a4a4a'))
    d.rectangle((18, 4, 19, 6), fill=rgb('7fd0e0'))
    d.rectangle((4, 0, 7, 1), fill=rgb('8a5a34'))
    d.rectangle((9, 0, 12, 1), fill=rgb('e08a4a'))
    for x in (5, 16):
        d.ellipse((x - 2, 9, x + 2, 13), fill=INK)
        d.point((x, 11), fill=rgb('d5cfe0'))
    return im


def main():
    """Com nomes de ilhas nos argumentos, desenha só elas."""
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1:]
    routes = json.loads((ROOT / 'data' / 'routes.json').read_text(encoding='utf8'))['entries']
    areas = {r['id']: r.get('areas', []) for r in routes}
    for name in only or ISLES:
        isle(name, 72, 52).save(OUT / f'ilha_{name}.png')
    for name in ('vila_inicial', 'igarasselva', 'jangamarelo'):  # as que já abrem ganham o mapa grande
        if only and name not in only:
            continue
        isle(name, 200, 146, 3.2, areas[name]).save(OUT / f'grande_{name}.png')
    if only:
        return
    parchment(400, 306).save(OUT / 'pergaminho.png')
    cloud(52, 28, 1).save(OUT / 'nuvem_0.png')
    cloud(40, 22, 5).save(OUT / 'nuvem_1.png')
    bus().save(OUT / 'onibus.png')


if __name__ == '__main__':
    main()
