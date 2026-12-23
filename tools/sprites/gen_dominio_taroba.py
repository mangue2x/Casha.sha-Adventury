"""Generate the Inferno Baiano pixel art, previews and art-only Godot demos."""
from argparse import ArgumentParser
from math import cos, sin, tau
from pathlib import Path
from random import Random
from zipfile import ZIP_DEFLATED, ZipFile

from PIL import Image, ImageColor, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
DOMAIN = Path("assets/dominios/taroba")
DEFAULT_PREVIEWS = ROOT.parent / "dominios-ideias/taroba"
COLORS = (
    "#130f1d", "#1b1424", "#2b1a40", "#422461", "#6e3aae", "#b36bff",
    "#f4baff", "#b46b2d", "#ffdb75", "#fffbeb", "#351523", "#591b30",
    "#88243b", "#c83a47", "#fa614c", "#ffa075", "#23605c", "#53d6b0",
    "#adffe1", "#0d0a14",
)
INK, OBS, PLUM, EDGE, VIOLET, LILAC, PINK, BRONZE, GOLD, WHITE, \
    WINE, CRACK, RED, HOT, EMBER, FLASH, JADE, MINT, PALE, BLACK = COLORS


class Pixel:
    def __init__(self, w, h=None):
        self.im = Image.new("RGBA", (w, w if h is None else h))
        self.d = ImageDraw.Draw(self.im)

    def box(self, color, x0, y0, x1, y1):
        self.d.rectangle((x0, y0, x1, y1), fill=color)

    def line(self, color, *points, width=1):
        self.d.line(points, fill=color, width=width)

    def poly(self, color, *points):
        self.d.polygon(points, fill=color)

    def oval(self, color, x0, y0, x1, y1):
        self.d.ellipse((x0, y0, x1, y1), fill=color)


ART = {}


def piece(name, size, count, draw, cols=None, folder=DOMAIN, delay=90):
    frames = [draw(i).im for i in range(count)]
    w, h = size
    assert all(frame.size == size for frame in frames), name
    cols = cols or count
    sheet = Image.new("RGBA", (w * cols, h * ((count + cols - 1) // cols)))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (w * (i % cols), h * (i // cols)))
    ART[name] = folder, sheet, frames, delay


def floor(i):
    p = Pixel(16)
    rng = Random(1979 + i)
    p.box(INK, 0, 0, 15, 15)
    p.poly(OBS, (1, 2), (3, 1), (13, 1), (14, 3), (14, 12),
           (12, 14), (2, 14), (1, 13))
    p.line(BLACK, (0, 15), (15, 15), (15, 0))
    p.line(PLUM, (2, 1), (7 + i % 6, 1))
    for _ in range(4 + i % 4):
        x, y = rng.randrange(2, 13), rng.randrange(3, 14)
        p.line(rng.choice((INK, INK, PLUM)), (x, y), (x + rng.randrange(2), y))
    if i % 7 == 2:
        p.line(WINE, (0, 8), (4, 8), (6, 11), (10, 10), (13, 15))
        p.line(CRACK, (4, 8), (6, 11), (8, 10))
    return p


def wall(i, front=False):
    p = Pixel(16)
    p.box(BLACK, 0, 0, 15, 15)
    p.box(INK, 0, 1, 15, 13)
    p.box(PLUM, 0, 2, 15, 4 if front else 11)
    p.line(EDGE, (0, 2), (15, 2))
    p.box(OBS, 0, 5 if front else 8, 15, 12)
    if front:
        x = 4 if i else 11
        p.line(BLACK, (x, 5), (x, 11))
        p.line(PLUM, (x + 1, 6), (x + 1, 10))
        p.line(WINE, (0, 13), (15, 13))
    else:
        x = 4 if i else 10
        p.line(OBS, (x, 3), (x + 2, 5), (x + 1, 7))
        p.line(EDGE, (1, 10), (6, 10))
    return p


def eye(i):
    p = wall(0, True)
    aperture = (0, 1, 2, 3, 3, 3, 2, 1)[i]
    p.poly(PLUM, (1, 8), (5, 5), (10, 5), (14, 8), (10, 12), (5, 12))
    p.line(EDGE, (1, 8), (5, 5), (10, 5), (14, 8))
    p.poly(BLACK, (2, 8), (6, 8 - aperture), (10, 8 - aperture),
           (13, 8), (9, 8 + aperture), (6, 8 + aperture))
    if aperture:
        x = (7, 7, 6, 5, 7, 10, 9, 8)[i]
        p.line(RED, (x, 8 - aperture + 1), (x, 8 + aperture - 1))
        p.box(HOT, x, 8, x, 8)
    return p


def fissure(i):
    p = Pixel(16)
    spine = ((0, 10), (4, 8), (6, 9), (9, 5), (12, 6), (15, 4))
    p.line(BLACK, *spine, width=3)
    p.line((WINE, CRACK, RED, HOT, HOT, RED, CRACK, WINE)[i], *spine)
    p.line(CRACK, (4, 8), (3, 5), (5, 2))
    if i in (2, 3, 4, 5):
        p.line(RED, (9, 5), (8, 2), (10 + i % 2, 0))
        p.line(CRACK, (6, 9), (9, 12), (8, 15))
    if i in (3, 4):
        p.line(EMBER, (7, 8), (9, 5), (11, 6))
    p.box(CRACK, 5 + i, 12 - i % 3, 5 + i, 12 - i % 3)
    return p


def chain(i, broken=False):
    p = Pixel(32)
    swing = (0, 1, 2, 3, 2, 1, 0, -1)[i]
    for n in range(7):
        side = -1 if n < 3 else 1
        if broken and n == 3 and i > 1:
            continue
        x = 15 + round(swing * sin(n / 6 * tau / 2))
        y = n * 4 + 3
        if broken:
            x += side * max(0, i - 1)
            y += (i - 1) ** 2 // 4 if side > 0 else -i // 3
        w = 3 if n % 2 == 0 else 2
        p.d.rounded_rectangle((x - w, y - 2, x + w, y + 3), radius=2,
                              outline=BLACK, width=2)
        p.line(EDGE, (x - w + 1, y + 1), (x - w + 1, y - 1), (x, y - 2))
        p.line(PLUM, (x + w - 1, y), (x + w - 1, y + 2), (x, y + 3))
        if n == i % 7:
            p.box(BRONZE, x, y - 2, x, y - 2)
    if broken and 1 <= i <= 5:
        for dx, dy in ((-2, -4), (3, -2), (2, 4), (-4, 2)):
            p.line(FLASH if i < 3 else HOT, (16 + dx, 15 + dy),
                   (16 + dx * i, 15 + dy * i))
    return p


def flame(p, x, y, width, height, i, bright=False):
    tip = (0, -2, -3, -1, 2, 3, 2, 1)[i % 8]
    fork = (1, 0, 2, 1, -1, -2, -1, 0)[i % 8]
    h = height + (0, 2, 0, -2, 0, 1, 3, 1)[i % 8]
    p.poly(HOT if bright else BLACK, (x - width, y), (x - width - 1, y - 4),
           (x - width + fork, y - h + 5), (x - 2, y - h + 8),
           (x + tip, y - h), (x + width - 2, y - 7),
           (x + width + fork, y - h // 2 - 1), (x + width + 1, y - 3),
           (x + width, y))
    p.poly(FLASH if bright else WINE, (x - width + 2, y),
           (x - 2 + fork, y - h // 2), (x + 1 + tip, y - h // 2 - 2),
           (x + width - 2, y))
    if not bright:
        p.line(PLUM, (x - width + fork, y - h + 5), (x - 2, y - h + 8), (x + tip, y - h))
        p.line(RED, (x - width + 1, y - 1), (x - 1, y - 3), (x + width - 1, y - 1))


def vault(i, shutting=False):
    p = Pixel(48)
    p.poly(BLACK, (0, 44), (3, 17), (8, 9), (15, 5), (32, 5), (40, 9),
           (45, 17), (47, 44), (43, 47), (4, 47))
    p.poly(PLUM, (3, 43), (5, 17), (10, 11), (16, 7), (32, 7),
           (39, 11), (43, 17), (44, 43))
    p.line(EDGE, (4, 40), (6, 18), (12, 11), (17, 8), (31, 8), (38, 12))
    p.poly(INK, (9, 42), (10, 20), (17, 12), (31, 12), (38, 20), (39, 42))
    p.poly(BLACK, (12, 41), (13, 21), (18, 15), (30, 15), (35, 21), (36, 41))
    p.line(BRONZE, (10, 40), (11, 20), (17, 13), (31, 13), (37, 20), (38, 40))
    for x in (7, 41):
        for y in (20, 29, 38):
            p.box(BRONZE, x, y, x + 1, y + 1)
    if not shutting or i < 6:
        flame(p, 17, 39, 6, 18 - (i if shutting else 0), i)
        flame(p, 26, 41, 9, 25 - (2 * i if shutting else 0), i + 3)
        flame(p, 34, 42, 6, 13, i + 5)
        for n in range(3):
            x, y = 17 + n * 6 + (i + n) % 3, 19 + (i * 3 + n * 7) % 17
            p.box(RED, x, y, x, y)
    if shutting:
        inset = (1, 3, 5, 6, 8, 10, 11, 12)[i]
        for x, direction in ((12, 1), (36, -1)):
            end = x + inset * direction
            p.poly(OBS, (x, 41), (x, 21), (x + 5 * direction, 15),
                   (end, 18), (end, 41))
            p.line(EDGE, (end, 19), (end, 40))
            p.box(BRONZE, end - 1, 30, end + 1, 31)
    p.box(OBS, 3, 42, 44, 45)
    p.line(EDGE, (4, 42), (43, 42))
    p.line(BLACK, (9, 46), (39, 46))
    return p


def jar(i):
    """Mesmo quadro da caixa da masmorra: 16x20, para não invadir a célula vizinha."""
    p = Pixel(16, 20)
    p.poly(BLACK, (3, 3), (3, 1), (12, 1), (12, 3), (15, 7), (15, 14), (12, 19), (3, 19), (0, 14), (0, 7))
    p.poly(PLUM, (3, 4), (12, 4), (14, 7), (14, 14), (12, 18), (3, 18), (1, 14), (1, 7))
    p.poly(OBS, (13, 7), (14, 8), (14, 14), (12, 18), (6, 18), (11, 15))
    p.line(EDGE, (2, 8), (3, 5), (6, 5))
    p.box(BRONZE, 3, 2, 12, 3)
    p.poly(BRONZE, (4, 9), (6, 7), (9, 7), (11, 9), (11, 12), (9, 13), (9, 15), (6, 15), (6, 13), (4, 12))
    p.line(GOLD, (5, 8), (6, 7), (9, 7))
    p.box(INK, 5, 10, 6, 11)
    p.box(INK, 9, 10, 10, 11)
    p.box(INK, 7, 12, 8, 13)
    if i:
        p.line(BLACK, (11, 4), (9, 7), (12, 10), (10, 13), (12, 16), (10, 18))
        p.line(RED, (11, 11), (12, 10), (13, 10))
    return p


def jar_break(i):
    p = Pixel(32)
    if i == 0:
        p.im.paste(jar(1).im, (8, 10))
        return p
    for n, (x, y) in enumerate(((7, 23), (11, 26), (14, 20), (18, 23), (23, 25), (25, 21))):
        x += (n - 2) * i // 2
        y += min(3, i - 1) ** 2 if i > 4 else -i * (2 + n % 2)
        s = max(1, 4 - i // 2)
        p.poly(BLACK, (x - 1, y + s), (x + 1, y - s), (x + s, y), (x + s, y + s))
        p.poly(PLUM if n % 3 else BRONZE, (x, y + s - 1), (x + 1, y - s + 1),
               (x + s, y + (i + n) % 3))
    for n in range(9 - i):
        p.box(RED if i < 4 else WINE, 6 + (n * 7 + i) % 21, 25 - (n * 3 + i) % (4 + i),
              6 + (n * 7 + i) % 21, 25 - (n * 3 + i) % (4 + i))
    return p


def group_a():
    piece("piso", (16, 16), 56, floor, 8)
    for suffix, n in (("", 0), ("_2", 1)):
        piece("parede_topo" + suffix, (16, 16), 1, lambda _: wall(n))
        piece("parede_frente" + suffix, (16, 16), 1, lambda _: wall(n, True))
    piece("parede_olhos", (16, 16), 8, eye, delay=135)
    piece("rachadura", (16, 16), 8, fissure)
    piece("correntes", (32, 32), 8, chain, delay=110)
    piece("correntes_rompem", (32, 32), 8, lambda i: chain(i, True))
    piece("cofre", (48, 48), 8, vault)
    piece("cofre_fecha", (48, 48), 8, lambda i: vault(i, True))
    piece("jarro", (16, 20), 2, jar, delay=400)
    piece("jarro_quebra", (32, 32), 8, jar_break)


def blade(p, hand, tip, glow=EMBER):
    x, y = hand
    u, v = tip
    dx, dy = (1 if abs(v - y) > abs(u - x) else 0), (1 if abs(u - x) >= abs(v - y) else 0)
    p.poly(BLACK, hand, (u + dx, v + dy), tip, (u - dx, v - dy),
           (x - 2 * dx, y - 2 * dy))
    p.line(glow, (x + dx, y + dy), tip)
    p.line(WINE, hand, (u - dx, v - dy))
    p.line(GOLD, (x - 2 * dx, y - 2 * dy), (x + 2 * dx, y + 2 * dy))
    p.box(BRONZE, x, y, x, y)


def reference(path):
    return Image.open(ROOT / "assets" / path).convert("RGBA")


def taroba(col=0, row=0):
    s = 16
    return reference("characters/taroba.png").crop((col * s, row * s, (col + 1) * s, (row + 1) * s))


def palette_sprite(frame):
    palette = [ImageColor.getrgb(color) for color in COLORS]
    result = frame.copy()
    pixels = frame.get_flattened_data() if hasattr(frame, "get_flattened_data") else frame.getdata()
    def quantize(pixel):
        if pixel[3] < 128:
            return (0, 0, 0, 0)
        nearest = min(palette, key=lambda color: sum((a - b) ** 2 for a, b in zip(color, pixel)))
        return (*nearest, 255)
    result.putdata([quantize(pixel) for pixel in pixels])
    return result


def summon(i):
    p = Pixel(32)
    body = palette_sprite(taroba((0, 0, 1, 0, 6, 7, 8, 0)[i]))
    p.im.alpha_composite(body, (7, 11 if i in (1, 2) else 13))
    grips = ((20, 20), (17, 13), (16, 11), (19, 13), (20, 20), (19, 23), (19, 21), (20, 20))
    tips = ((28, 15), (22, 3), (16, 0), (29, 8), (25, 29), (19, 30), (19, 30), (20, 29))
    x, y = grips[i]
    p.line(INK, (18, 21), grips[i], width=4)
    p.line(VIOLET, (18, 20), grips[i], width=2)
    blade(p, grips[i], tips[i], FLASH if i in (2, 4, 5) else EMBER)
    p.box(GOLD, x - 1, y - 1, x, y)
    if 4 <= i <= 6:
        p.line(FLASH if i == 4 else RED, (11, 29), (17, 28), (22, 29), (29, 27 + i % 2))
        p.box(EMBER, 27 - i, 25 + i % 2, 27 - i, 25 + i % 2)
    return p


def wave(i):
    p = Pixel(16)
    lead = 2 + i
    p.line(CRACK, (0, lead + 3), (3, lead + 1), (9, lead), (15, lead + 3), width=3)
    p.line((RED, HOT, FLASH, EMBER, HOT, RED, CRACK, WINE)[i],
           (0, lead + 2), (3, lead), (9, lead - 1), (15, lead + 2))
    for n in range(3):
        x, y = 2 + (n * 5 + i) % 13, max(0, lead - 3 - n)
        p.box(HOT if i < 5 else WINE, x, y, x, y)
    return p


def arms(i, phase):
    p = Pixel(32)
    open_amount = (1, 3, 6, 9, 12, 13, 12, 11)
    rise = (open_amount[i] if phase == "surgir" else
            (11, 12, 12, 11, 10, 10, 11, 12)[i] if phase == "segurar" else
            (12, 14, 12, 10, 8, 6, 3, 1)[i])
    p.line(CRACK, (3, 25), (8, 23), (15, 25), (22, 23), (29, 25))
    for side in (-1, 1):
        x = 16 + 12 * side
        wrist = (16 + (10 + (i % 3 == 1)) * side, 25 - rise)
        elbow = (x, 25 - rise // 2)
        p.line(BLACK, (x + 3 * -side, 24), elbow, wrist, width=5)
        p.line(EDGE, (x, 23), elbow, wrist)
        if rise >= 6:
            p.line(VIOLET, elbow, (wrist[0], wrist[1] + 2))
        if rise < 4:
            continue
        for k in range(3):
            spread = 2 + k + (phase == "soltar") * i // 3
            mid = (wrist[0] - side * (spread - 1), wrist[1] - (k + 2))
            tip = (wrist[0] - side * spread, wrist[1] + k - 3 + (phase == "segurar"))
            p.line(BLACK, (wrist[0], wrist[1] + k - 1), mid, tip, width=2)
            p.box(RED if k == 1 else EDGE, *tip, *tip)
    return p


def sword_icon(_):
    p = Pixel(16)
    blade(p, (4, 11), (13, 2), FLASH)
    p.line(BLACK, (3, 12), (1, 14), width=2)
    p.line(BRONZE, (3, 12), (2, 13))
    return p


def extinguish(i):
    p = Pixel(32)
    blade(p, (13, 19), (25, 5), (FLASH, EMBER, HOT, RED, CRACK, WINE, EDGE, PLUM)[i])
    for k in range(7 - i):
        x, y = 15 + (k * 5 + i) % 14, 13 - (k * 3 + i) % 13
        p.box(HOT if i < 3 else WINE, x, y, x, y)
    p.line(BLACK, (12, 20), (8, 24), width=3)
    p.line(BRONZE, (12, 20), (9, 23))
    return p


def slash(i):
    p = Pixel(32)
    start = (-1.25, -1.15, -1.05, -.9, -.6, -.2, .25, .7)[i]
    span = (.27, .55, .95, 1.6, 1.65, 1.18, .75, .34)[i]
    radius = (8, 11, 14, 15, 15, 14, 13, 12)[i]
    def arc(r):
        return [(15 + round(r * cos(start + span * n / 10)),
                 15 + round(r * sin(start + span * n / 10))) for n in range(11)]
    p.poly(BLACK, *arc(radius + 1), *reversed(arc(radius - 4)))
    p.poly((CRACK, RED, HOT, EMBER, EMBER, HOT, RED, CRACK)[i],
           *arc(radius), *reversed(arc(radius - (4 if i in (3, 4) else 2))))
    if 2 <= i <= 5:
        p.line(FLASH, *arc(radius)[2:8])
    p.box(RED, 17 + i, 17 + i // 2, 17 + i, 17 + i // 2)
    return p


def aura(i):
    p = Pixel(16)
    for k in range(6):
        t = tau * (k / 6 + i / 48)
        x, y = 8 + round(6 * cos(t)), 10 + round(4 * sin(t))
        p.line(WINE, (x - 1, y), (x + 1, y))
        p.box(RED if k % 2 else HOT, x, y - (i + k) % 3, x, y)
    return p


def badge(i):
    p = Pixel(16)
    p.poly(BLACK, (1, 5), (4, 1), (11, 1), (14, 5), (14, 10),
           (11, 14), (4, 14), (1, 10))
    p.line(BRONZE, (2, 5), (5, 2), (10, 2), (13, 5), (13, 10), (10, 13), (5, 13), (2, 10), (2, 5))
    flame(p, 7, 11, 3, 6, i, True)
    return p


def group_b():
    piece("pose_entrada", (32, 32), 8, summon, delay=135)
    piece("onda", (16, 16), 8, wave)
    for phase in ("surgir", "segurar", "soltar"):
        piece("bracos_" + phase, (32, 32), 8, lambda i: arms(i, phase))
    piece("espada_icone", (16, 16), 1, sword_icon)
    piece("espada_apaga", (32, 32), 8, extinguish)
    piece("corte", (32, 32), 8, slash, delay=70)
    piece("aura", (16, 16), 8, aura)
    piece("icone_dominio", (16, 16), 8, badge)


def ember(i):
    p = Pixel(16)
    bend = (0, -1, -2, -1, 0, 1, 2, 1)[i]
    p.poly(BLACK, (5, 12), (4, 9), (7 + bend, 5 + i % 2),
           (8, 8), (10 + bend // 2, 7), (11, 11), (9, 13), (6, 13))
    p.poly(HOT, (6, 11), (6, 9), (7 + bend, 7 + i % 2), (9, 9), (10, 11), (8, 12))
    p.line(FLASH, (7, 11), (8, 10))
    p.box(EMBER, 8 + bend, 3 + (i * 3) % 4, 8 + bend, 3 + (i * 3) % 4)
    return p


def demon(i, born=False):
    p = Pixel(16)
    cx = 9 if not born else 7 + i // 4
    cy = 8 if not born else 12 - i
    if born and i < 2:
        p.poly(RED, (3, 13), (6, 11 - i), (9, 11), (12, 14), (7, 13))
        p.box(FLASH, 7 + i, 12, 7 + i, 12)
        return p
    tilt = (0, -1, -3, -4, -2, 1, 3, 2)[i]
    p.poly(RED, (cx - 2, cy + 1), (1, cy + tilt), (4, cy + 2), (0, cy + 3),
           (7, cy + 3))
    p.poly(BLACK, (cx - 5, cy + 1), (cx - 4, cy - 2), (cx - 5, cy + tilt),
           (cx - 1, cy - 2), (cx, cy - 4), (cx + 1, cy - 2),
           (cx + 3, cy - 4), (cx + 3, cy - 1), (cx + 5, cy + 1),
           (cx + 3, cy + 3), (cx - 1, cy + 3))
    p.line(VIOLET, (cx - 3, cy + 1), (cx - 1, cy - 1), (cx + 2, cy - 1))
    p.line(EMBER, (cx + 1, cy), (cx + 3, cy))
    return p


def ally(i):
    p = Pixel(16)
    width = (4, 5, 6, 5, 4, 3, 3, 4)[i]
    y = (7, 6, 6, 7, 8, 8, 8, 7)[i]
    p.poly(BLACK, (7 - width, y - 2), (7, y + 1), (7 + width, y - 2),
           (7 + width, y + 1), (7, y + 5), (7 - width, y + 1))
    p.line(MINT, (7 - width, y), (7, y + 3), (7 + width, y), width=2)
    p.box(PALE, 7, y + 2, 7, y + 3)
    p.box(MINT, 7, y - 2 - i % 2, 7, y - 2 - i % 2)
    return p


def burst(i, size, friendly=False):
    p = Pixel(size)
    c = size // 2
    tint = MINT if friendly else HOT
    hot = PALE if friendly else FLASH
    reach = min(c - 2, 2 + i * 2)
    for k in range(8 - i // 2):
        t = tau * (k / 8 + i / 50)
        x, y = c + round(reach * cos(t)), c + round(reach * sin(t))
        q = 1 + (i < 4)
        p.poly(JADE if friendly else CRACK, (x - q, y), (x, y - q),
               (x + q, y), (x, y + q))
        p.box(tint if i > 2 else hot, x, y, x, y)
    if i <= 3:
        p.poly(hot, (c - 3, c), (c, c - 3 - i), (c + 3, c), (c, c + 3 + i))
    return p


def ash(i):
    p = Pixel(32)
    for n in range(21 - 2 * i):
        x = 5 + (n * 7 + (n % 4 - 1) * i) % 21
        y = 25 - (n * 3 + i * 2) % (5 + i * 3)
        color = (WINE, EDGE, PLUM, RED if i < 3 else EDGE)[n % 4]
        p.box(color, x, y, x + (i < 3), y + (i == 0))
    return p


def group_c():
    piece("brasa", (16, 16), 8, ember)
    piece("demonio_nasce", (16, 16), 8, lambda i: demon(i, True))
    piece("demonio_voa", (16, 16), 8, demon, delay=75)
    piece("conversao", (32, 32), 8, lambda i: burst(i, 32, True))
    piece("marca_aliado", (16, 16), 8, ally, delay=115)
    piece("demonio_impacto", (16, 16), 8, lambda i: burst(i, 16))
    piece("cinzas", (32, 32), 8, ash, delay=110)


def hexu(i):
    row, col = divmod(i, 9)
    if row == 3:
        p = Pixel(48)
        p.im = hexu(18 + col).im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        return p
    p = Pixel(48)
    step = (0, 0, -3, -1, 3, 1, 0, 4, 2)[col]
    bob = (0, 1, 1, 0, 1, 0, 2, -1, 1)[col]
    strike = col >= 6
    side = row == 2
    back = row == 1
    head = 24 + (step if side and strike else 0)
    p.oval(BLACK, 9, 39, 38, 45)

    for direction in (-1, 1):
        hip = (24 + direction * 5, 30 + bob)
        knee = (24 + direction * 6 + step, 36 - direction * step // 3)
        hoof = (24 + direction * 8 - step, 42 - max(0, direction * step))
        p.line(BLACK, hip, knee, hoof, width=7)
        p.line(PLUM, hip, knee, hoof, width=4)
        p.line(EDGE, knee, hoof, width=1)
        p.box(INK, hoof[0] - 3, hoof[1] - 1, hoof[0] + 2, hoof[1] + 1)
        p.line(RED if strike else CRACK, (hoof[0] - 2, hoof[1]), (hoof[0] + 1, hoof[1]))
    p.poly(BLACK, (11, 23 + bob), (17, 18 + bob), (31, 18 + bob), (37, 23 + bob),
           (29, 35 + bob), (18, 35 + bob))
    p.poly(PLUM, (13, 23 + bob), (19, 19 + bob), (28, 20 + bob),
           (34, 23 + bob), (28, 31 + bob), (22, 35 + bob), (18, 31 + bob))
    p.poly(OBS, (18, 25 + bob), (24, 22 + bob), (32, 24 + bob),
           (27, 32 + bob), (21, 34 + bob))
    for direction in (-1, 1):
        shoulder = (24 + direction * 10, 23 + bob)
        elbow = (24 + direction * 13 + step, 28 + bob)
        hand = (24 + direction * 14 + step, 34 + bob)
        if strike and direction == 1:
            elbow = (35 + step, 23 + bob - (col == 6) * 5)
            hand = (39 + step, (17, 23, 31)[col - 6])
        p.line(BLACK, shoulder, elbow, hand, width=7)
        p.line(PLUM, shoulder, elbow, hand, width=4)
        p.line(RED if strike else EDGE, shoulder, elbow, hand)
        for n in range(3):
            p.line(BLACK, hand, (hand[0] + direction * 2, hand[1] + n - 1))
    for direction in (-1, 1):
        x = head + direction * 7
        p.poly(BLACK, (x - 4, 13 + bob), (x + direction * 5, 8 + bob),
               (x + direction * 7, 2 + bob), (x + direction * 9, 4 + bob),
               (x + direction * 8, 11 + bob), (x + 4, 17 + bob), (x - 3, 17 + bob))
        p.line(EDGE, (x + direction * 2, 12 + bob), (x + direction * 6, 8 + bob),
               (x + direction * 7, 4 + bob), width=2)
        p.box(RED if strike else CRACK, x + direction * 5, 9 + bob, x + direction * 5, 9 + bob)
    p.poly(BLACK, (head - 9, 12 + bob), (head - 5, 10 + bob), (head + 5, 10 + bob),
           (head + 10, 13 + bob), (head + (13 if side else 5), 20 + bob),
           (head + (7 if side else 2), 26 + bob), (head - 4, 24 + bob), (head - 8, 18 + bob))
    p.poly(PLUM, (head - 7, 13 + bob), (head - 3, 11 + bob), (head + 5, 12 + bob),
           (head + 8, 15 + bob), (head + (10 if side else 4), 20 + bob),
           (head + (6 if side else 1), 24 + bob), (head - 3, 22 + bob))
    p.line(VIOLET, (head - 5, 14 + bob), (head, 12 + bob), (head + 4, 13 + bob))
    p.line(EDGE, (13, 23 + bob), (19, 19 + bob), (22, 20 + bob))
    glow = (HOT, FLASH, EMBER)[col - 6] if strike else RED
    if not back:
        p.line(glow, (head + 3, 16 + bob), (head + 6, 15 + bob), width=2)
        if not side:
            p.line(glow, (head - 6, 15 + bob), (head - 3, 16 + bob), width=2)
        p.line(BLACK, (head - 1, 21 + bob), (head + (8 if side else 3), 21 + bob))
    else:
        p.line(CRACK, (head, 13 + bob), (head + 2, 16 + bob), (head - 2, 19 + bob))
    p.line(glow, (21, 24 + bob), (24, 27 + bob), (22, 29 + bob), (25, 32 + bob))
    p.line(RED if strike else CRACK, (24, 27 + bob), (29, 25 + bob), (32, 25 + bob))
    return p


def group_d():
    piece("hexu_inferno", (48, 48), 36, hexu, 9, Path("assets/characters/formas"), delay=115)


MISSION = DOMAIN / "missao"


def seal(i):
    p = Pixel(48)
    pulse = i % 8
    active = i >= 8
    radius = 17 + pulse % 3
    points = [(24 + round(radius * cos(-tau / 4 + tau * n / 5)),
               24 + round(radius * sin(-tau / 4 + tau * n / 5))) for n in range(5)]
    p.d.ellipse((4, 4, 43, 43), outline=BLACK, width=3)
    p.d.ellipse((5, 5, 42, 42), outline=(RED if active else PLUM))
    star = [points[n % 5] for n in (0, 2, 4, 1, 3, 0)]
    p.line(BLACK, *star, width=3)
    p.line((HOT if active else WINE), *star)
    for n, (x, y) in enumerate(points):
        if (n + pulse) % 3 == 0:
            p.poly(FLASH if active else CRACK, (x, y - 2), (x + 2, y), (x, y + 2), (x - 2, y))
    return p


def guardian(i, action):
    p = Pixel(48)
    x = 24 + ((0, -1, -2, 2, 5, 4, 2, 0)[i] if action == "chifrada" else 0)
    y = 22 + ((0, 1, 2, 1, 0, -1, 0, 1)[i])
    if action == "derrota":
        y += min(10, i * 2)
    if action == "chifrada":
        y += (0, 1, 3, 2, 2, 1, 0, 0)[i]
    attack = action not in ("base", "dano", "derrota") or (action == "base" and i >= 4)
    glow = (FLASH if i in (3, 4) else EMBER) if attack else RED
    p.oval(BLACK, 4, 38, 43, 45)
    stride = (-2, 0, 2, 0)[i % 4]
    for s in (-1, 1):
        foot = (24 + s * 10 + stride, 42 - max(0, s * stride))
        p.line(BLACK, (x + s * 6, y + 8), (24 + s * 11, 36), foot, width=10)
        p.line(PLUM, (x + s * 6, y + 8), (24 + s * 11, 36), foot, width=6)
        p.line(EDGE, (foot[0] - 2, foot[1]), (foot[0] + 2, foot[1]))
    p.poly(BLACK, (x - 15, y - 2), (x - 9, y - 7), (x + 8, y - 7),
           (x + 14, y - 1), (x + 11, y + 10), (x, y + 14), (x - 11, y + 9))
    p.poly(PLUM, (x - 13, y - 1), (x - 7, y - 5), (x + 5, y - 5),
           (x + 12, y - 1), (x + 9, y + 8), (x, y + 12), (x - 10, y + 6))
    p.poly(OBS, (x - 4, y + 2), (x + 10, y + 1), (x + 8, y + 8), (x, y + 11))
    for s in (-1, 1):
        if action in ("bracos", "anel"):
            offset = (0, 3, 5, 8, 10, 7, 4, 2)[i]
        elif attack:
            offset = i % 4
        else:
            offset = -stride * s
        fist = (24 + s * (15 + min(3, offset)), y + 9 - offset)
        p.line(BLACK, (x + s * 11, y), (24 + s * 17, y + 4 - offset), fist, width=9)
        p.line(EDGE if action == "dano" and i == 0 else PLUM,
               (x + s * 11, y), fist, width=5)
        p.line(glow, (fist[0] - 2, fist[1] - 1), (fist[0] + 2, fist[1] + 1))
    p.poly(BLACK, (x - 12, y - 9), (x - 16, y - 18), (x - 12, y - 16), (x - 7, y - 10),
           (x + 3, y - 10), (x + 8, y - 12), (x + 9, y - 19), (x + 13, y - 16),
           (x + 14, y - 9), (x + 9, y - 1), (x - 1, y + 1), (x - 8, y - 3))
    p.line(EDGE, (x - 13, y - 15), (x - 10, y - 10), (x - 6, y - 8), width=2)
    p.line(EDGE, (x + 11, y - 16), (x + 11, y - 10), (x + 7, y - 7), width=2)
    p.poly(OBS, (x - 9, y - 8), (x - 5, y - 9), (x + 4, y - 8),
           (x + 8, y - 5), (x + 3, y - 1), (x - 5, y - 2))
    p.line(glow, (x - 6, y - 6), (x - 2, y - 5), width=2)
    p.line(glow, (x + 5, y - 6), (x + 2, y - 5), width=2)
    p.line(glow, (x + 1, y + 2), (x - 2, y + 5), (x + 1, y + 7), (x - 1, y + 10))
    if action == "derrota":
        p.im.alpha_composite(ash(i).im, (8, 10))
        if i > 3:
            for px in range(48):
                for py in range(48):
                    if (px * 19 + py * 17) % 19 < (i - 3) * 3:
                        p.im.putpixel((px, py), (0, 0, 0, 0))
    return p


def charge_warning(i):
    p = Pixel(16)
    p.box(WINE, 0, 5, 15, 10)
    p.line(RED, (0, 5), (15, 5))
    p.line(CRACK, (0, 10), (15, 10))
    x = 3 + i
    p.line(FLASH if i > 4 else HOT, (x, 6), (x + 2, 8), (x, 9))
    return p


def arm_warning(i):
    p = Pixel(32)
    r = (7, 8, 9, 10, 11, 12, 13, 14)[i]
    p.d.ellipse((15 - r, 18 - r, 15 + r, 18 + r), outline=RED if i < 5 else FLASH)
    p.im.alpha_composite(fissure(i).im, (8, 10))
    return p


def ring_fire(i):
    p = Pixel(16)
    p.line(WINE, (0, 14), (15, 14), width=3)
    flame(p, 7, 13, 5, 9, i, True)
    p.box(EMBER, 3 + i, 4 - i % 3, 3 + i, 4 - i % 3)
    return p


def group_e():
    piece("pentagrama", (48, 48), 16, seal, folder=MISSION)
    for suffix, action, n in (("", "base", 7), ("_chifrada", "chifrada", 8),
                              ("_bracos", "bracos", 8), ("_anel", "anel", 8),
                              ("_dano", "dano", 2), ("_derrota", "derrota", 8)):
        piece("guardiao" + suffix, (48, 48), n,
              lambda i: guardian(i, action), folder=MISSION)
    piece("aviso_chifrada", (16, 16), 8, charge_warning, folder=MISSION)
    piece("aviso_bracos", (32, 32), 8, arm_warning, folder=MISSION)
    piece("fogo_anel", (16, 16), 8, ring_fire, folder=MISSION)


DEMO = Path("tests/dominio_taroba")
SPEECH = "Com esse tesouro, eu invoco o INFERNO!"


def arc_points(x, y, radius, count):
    return [(x + round(radius * cos(tau * j / count)), y + round(radius * sin(tau * j / count)))
            for j in range(count)]


def game_copies():
    """Peças já desenhadas, nas pastas e nos formatos que o jogo lê."""
    boss = ART["guardiao"][2]
    piece_from("guardiao", boss, Path("assets/creatures"), "criatura_guardiao")
    arena = Path("assets/masmorras/cofre_rachado")
    copies = {"piso": ART["piso"][2], "porta_fechada": ART["parede_olhos"][2][4:5],
              "objetos": [ART["rachadura"][2][i] for i in (0, 2, 4)],
              "luz": [on_wall(ART["fogo_anel"][2][i]) for i in (0, 2, 4, 6)]}
    for name in ("parede_topo", "parede_topo_2", "parede_frente", "parede_frente_2"):
        copies[name] = ART[name][2]
    for name, frames in copies.items():
        piece_from(name, frames, arena, "arena_" + name, 8 if name == "piso" else None)
    # A Espada do Inferno usa o golpe da espada comum com o aço em brasa.
    for folder, side in (("mao", 16), ("ataque", 32)):
        base = Image.open(ROOT / "assets/weapons" / folder / "espada.png").convert("RGBA")
        out = Image.new("RGBA", base.size)
        for y in range(base.height):
            for x in range(base.width):
                r, g, b, a = base.getpixel((x, y))
                if a < 128:
                    continue
                light = (r * 3 + g * 6 + b) // 10
                steel = max(r, g, b) - min(r, g, b) < 60
                ramp = (INK, WINE, RED, HOT, EMBER, FLASH) if steel else (INK, PLUM, BRONZE, BRONZE, GOLD, GOLD)
                out.putpixel((x, y), ImageColor.getrgb(ramp[min(5, light // 43)]) + (255,))
        frames = [out.crop((x, 0, x + side, side)) for x in range(0, out.width, side)]
        piece_from("espada_inferno", frames, Path("assets/weapons") / folder, "arma_" + folder)


def on_wall(flame_frame):
    wall_tile = ART["parede_frente"][2][0].copy()
    wall_tile.alpha_composite(flame_frame.crop((3, 3, 13, 15)), (3, 2))
    return wall_tile


def piece_from(name, frames, folder, key, cols=None):
    w, h = frames[0].size
    cols = cols or len(frames)
    sheet = Image.new("RGBA", (w * cols, h * ((len(frames) + cols - 1) // cols)))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (w * (i % cols), h * (i // cols)))
    path = ROOT / folder / (name + ".png")
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)


def scene_layers(t, w, h, kind):
    """Return the painter's order of centered sprites for one demonstration tick."""
    F = t % 8
    ax, ay = w * 8, h * 8 + 10
    layers = []
    def place(name, index, x, y):
        layers.append([name, index, x, y])

    close = kind == "fim" or (kind == "sala" and t >= 80)
    clash = kind == "clash_vitoria"
    loss = kind == "derrota"
    place("cofre_fecha" if close else "cofre",
          min(7, max(0, t - (80 if kind == "sala" else 4))) if close else F, ax, 25)
    for x in (24, w * 16 - 24):
        place("correntes_rompem" if clash and t >= 4 else "correntes",
              min(t - 4, 7) if clash and t >= 4 else F, x, 32)
    place("jarro", 0, 40, h * 16 - 34)
    if kind == "sala" and 42 <= t < 50:
        place("jarro_quebra", t - 42, w * 16 - 40, h * 16 - 40)
    elif kind != "sala" or t < 42:
        place("jarro", int(kind == "sala" and t >= 38), w * 16 - 40, h * 16 - 34)

    if kind == "guardiao":
        boss_x, boss_y = w * 16 - 58, ay
        if t < 8:
            place("pentagrama", t, ax, ay + 15)
        elif t < 16:
            place("pentagrama", t, ax, ay + 15)
        if 16 <= t < 31:
            for x in range(32, boss_x - 8, 16):
                place("aviso_chifrada", F, x, boss_y + 7)
        if 24 <= t < 32:
            boss_x -= (0, 0, 12, 40, 74, 92, 100, 102)[F]
            boss = "guardiao_chifrada"
        elif 32 <= t < 40:
            boss = "guardiao"
            boss_x -= round(102 * (39 - t) / 7)
        elif 40 <= t < 48:
            boss = "guardiao_bracos"
            for x, y in ((ax - 35, ay + 13), (ax + 5, ay - 14), (ax + 24, ay + 27)):
                place("aviso_bracos", F, x, y)
        elif 48 <= t < 56:
            boss = "guardiao_bracos"
            for x, y in ((ax - 35, ay + 13), (ax + 5, ay - 14), (ax + 24, ay + 27)):
                place("rachadura", F, x, y + 7)
                place("bracos_surgir", F, x, y)
        elif 60 <= t < 76:
            boss = "guardiao_anel"
            for n, (x, y) in enumerate(arc_points(ax + 15, ay - 2, 49, 26)):
                if n not in (11, 12, 13, 14, 15):
                    if t < 64:
                        place("rachadura", (F + n) % 8, x, y)
                    else:
                        place("fogo_anel", (F + n) % 8, x, y)
        elif 76 <= t < 78:
            boss = "guardiao_dano"
        elif 78 <= t < 86:
            boss = "guardiao_derrota"
        else:
            boss = "guardiao"
        index = F % 4 if boss == "guardiao" else t - 76 if boss == "guardiao_dano" else (
            t - 78 if boss == "guardiao_derrota" else F)
        place("taroba_ref", (0 if t < 23 else 2 + F % 4) + 2 * 13, ax - 53, ay + 12)
        place(boss, index, boss_x, boss_y)
        if 74 <= t < 82:
            place("demonio_impacto", t - 74, boss_x - 8, boss_y - 2)
        return layers, ""

    if kind == "entrada":
        tick = t
    elif kind == "conversao":
        tick = t + 39
    elif close or clash or loss:
        tick = t + 69
    else:
        tick = t
    enemy_x = (ax + 22, ax + 58)
    enemy_y = (ay + 1, ay - 9)
    entry = tick < 16
    for n, (x, y) in enumerate(zip(enemy_x, enemy_y)):
        if 16 <= tick < 36:
            place("rachadura", F, x, y + 8)
            phase = "surgir" if tick < 22 else "segurar" if tick < 30 else "soltar"
            if phase == "surgir":
                arm_frame = F
            elif phase == "soltar":
                arm_frame = min(7, tick - 30)
            else:
                arm_frame = F
            place("bracos_" + phase, arm_frame, x, y)
        if n == 0 and tick >= 44:
            continue
        fade = (t - 86 if kind == "sala" else t - 8 if loss or clash or close else -1)
        if n == 1 and fade >= 0:
            if fade < 8:
                place("cinzas", fade, x, y)
            continue
        place("bugio_ref", (F // 2 + n) % 4, x, y)
        if tick >= 61 and n == 1:
            place("marca_aliado", F, x, y - 15)
        elif tick >= 21:
            place("brasa", F, x, y - 15)
    if 12 <= tick < 20:
        for x, y in arc_points(ax - 22, ay + 7, 12 + (tick - 12) * 5, 12):
            place("onda", tick - 12, x, y)
    if entry:
        place("pose_entrada", max(0, min(7, tick - 7)), ax - 22, ay - 1)
    elif kind == "sala" and 67 <= tick < 80:
        place("hexu_inferno", 18 + (tick - 67) % 9, ax - 12, ay - 11)
    else:
        place("taroba_ref", (6 + (tick - 36) // 3 if 36 <= tick < 44 else 0) + 26, ax - 23, ay + 4)
    if 36 <= tick < 44:
        place("corte", tick - 36, ax - 2, ay + 2)
    if 44 <= tick < 52:
        place("demonio_nasce", tick - 44, enemy_x[0], enemy_y[0])
    if 52 <= tick < 61:
        travel = (tick - 52) / 8
        place("demonio_voa", F, round(enemy_x[0] + (enemy_x[1] - enemy_x[0]) * travel),
              round(enemy_y[0] - travel * 10 - 13 * sin(travel * tau / 2)))
    if 61 <= tick < 69:
        place("conversao", tick - 61, enemy_x[1], enemy_y[1])
    if loss:
        place("espada_apaga", max(0, min(7, t - 4)), ax - 6, ay + 3)
    return layers, SPEECH if t < 12 and kind in ("sala", "entrada") else ""


def room_tiles(w, h, t):
    for y in range(h):
        for x in range(w):
            if y == 0:
                key = "parede_topo_2" if x % 3 == 2 else "parede_topo"
                yield key, 0, x * 16 + 8, 8
            elif y == 1 or y == h - 1 or x in (0, w - 1):
                if y == 1 and x % 3 == 1:
                    yield "parede_olhos", (t + x % 3) % 8, x * 16 + 8, 24
                else:
                    key = "parede_frente_2" if (x + y) % 2 else "parede_frente"
                    yield key, 0, x * 16 + 8, y * 16 + 8
            else:
                yield "piso", (x * 17 + y * 29 + x * y * 3) % 56, x * 16 + 8, y * 16 + 8


def full_strip(sheet, w, h):
    return [sheet.crop((x, y, x + w, y + h)) for y in range(0, sheet.height, h)
            for x in range(0, sheet.width, w)]


def render_room(w, h, t, kind, lookup):
    im = Image.new("RGBA", (w * 16, h * 16 + 16), BLACK)
    layers, speech = scene_layers(t, w, h, kind)
    for name, i, x, y in [*room_tiles(w, h, t), *layers]:
        frame = lookup[name][i]
        im.alpha_composite(frame, (x - frame.width // 2, y - frame.height // 2 + 16))
    label = speech or ({"guardiao": "Guardião das Rachaduras", "fim": "O cofre fecha",
                        "clash_vitoria": "Clash - vitória", "derrota": "A espada se apaga"}
                       .get(kind, f"Inferno Baiano   {w}x{h}"))
    d = ImageDraw.Draw(im)
    font = ImageFont.load_default(size=10)
    if d.textlength(label, font=font) > im.width - 12:
        font = ImageFont.load_default(size=8)
    d.text((6, 2), label, fill=GOLD if speech else LILAC, font=font)
    return im


def produce_demos(previews):
    import json
    base = ROOT / DEMO
    base.mkdir(parents=True, exist_ok=True)
    lookup = {key: frames for key, (_, _, frames, _) in ART.items()}
    refs = {"taroba_ref": "characters/taroba.png", "bugio_ref": "creatures/seu_bugio.png"}
    lookup.update({key: full_strip(reference(path), 16, 16) for key, path in refs.items()})
    assert len(lookup["taroba_ref"]) == 52
    textures = {key: [str((folder / (key + ".png")).as_posix()), *frames[0].size, sheet.width // frames[0].width]
                for key, (folder, sheet, frames, _) in ART.items()}
    textures.update({key: ["assets/" + path, 16, 16, reference(path).width // 16] for key, path in refs.items()})
    shows = {kind: [[w, h, [scene_layers(t, w, h, kind) for t in range(n)]]
                    for w, h in rooms]
             for kind, n, rooms in (("sala", 96, ((11, 9), (14, 11))), ("guardiao", 86, ((14, 11),)))}
    (base / "roteiro.json").write_text(json.dumps({"textures": textures, "shows": shows},
                                                 ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    for kind in shows:
        sc = '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://tests/dominio_taroba/mostra.gd" id="1"]\n'
        sc += f'\n[node name="{kind.title()}" type="Node2D"]\nscript = ExtResource("1")\nmostra = "{kind}"\n'
        (base / (kind + ".tscn")).write_text(sc, encoding="utf-8")
    sizes = (("sala", 96), ("entrada", 29), ("conversao", 33), ("guardiao", 86),
             ("clash_vitoria", 17), ("derrota", 21), ("fim", 17))
    for kind, n in sizes:
        frames = [render_room(14, 11, t, kind, lookup) for t in range(n)]
        if kind == 'sala':
            for t, large in enumerate(frames):
                small = render_room(11, 9, t, kind, lookup)
                pair = Image.new('RGBA', (small.width + 8 + large.width, large.height), BLACK)
                pair.alpha_composite(small)
                pair.alpha_composite(large, (small.width + 8, 0))
                frames[t] = pair
        gif(previews / (kind + ".gif"), frames, 90, strict=False)
    hframes = []
    for col in range(9):
        p = Image.new("RGBA", (192, 48), BLACK)
        for row in range(4):
            p.alpha_composite(lookup["hexu_inferno"][row * 9 + col], (row * 48, 0))
        hframes.append(p)
    gif(previews / "hexu_inferno.gif", hframes, 125)


def check_art():
    allowed = {ImageColor.getrgb(color) for color in COLORS}
    for name, (_, sheet, frames, _) in ART.items():
        w, h = frames[0].size
        assert sheet.width % w == 0 and sheet.height % h == 0, name
        assert (sheet.width // w) * (sheet.height // h) == len(frames), name
        colors = sheet.getcolors(1 << 16)
        assert colors is not None, name
        assert all(a == 0 or (a == 255 and (r, g, b) in allowed)
                   for _, (r, g, b, a) in colors), name
        assert all(frame.getbbox() for frame in frames), name
        pixels = [frame.tobytes() for frame in frames]
        assert all(a != b for a, b in zip(pixels, pixels[1:])), name


def gif(path, frames, delay, strict=True):
    images = []
    for frame in frames:
        p = Image.new("RGBA", frame.size, OBS)
        p.alpha_composite(frame)
        large = p.resize((p.width * 3, p.height * 3), Image.Resampling.NEAREST)
        images.append(large.convert("RGB"))
    images[0].save(path, save_all=True, append_images=images[1:],
                   loop=0, duration=delay, disposal=2, optimize=False)
    with Image.open(path) as saved:
        assert saved.n_frames == len(images) if strict else saved.n_frames > 1, path.name
        assert saved.size == images[0].size
        for i in range(saved.n_frames):
            saved.seek(i)
            saved.load()


def contact_sheet(dest):
    canvas = Image.new("RGB", (1120, 120 + ((len(ART) + 3) // 4) * 152), BLACK)
    d = ImageDraw.Draw(canvas)
    title = ImageFont.load_default(size=30)
    caption = ImageFont.load_default(size=15)
    d.text((22, 15), "INFERNO BAIANO", font=title, fill=WHITE)
    d.text((22, 56), "Taroba / folhas de sprites", font=caption, fill=LILAC)
    for i, color in enumerate(COLORS):
        x = 22 + i * 24
        d.rectangle((x, 86, x + 19, 99), fill=color, outline=EDGE)
    for j, (name, (_, sheet, frames, _)) in enumerate(ART.items()):
        x, y = 12 + (j % 4) * 276, 112 + (j // 4) * 152
        d.rectangle((x, y, x + 265, y + 141), fill=OBS, outline=PLUM)
        d.text((x + 9, y + 7), name, font=caption, fill=WHITE)
        w, h = frames[0].size
        d.text((x + 9, y + 26), f"{w}x{h} px  /  {len(frames)} quadros"
               f"  /  {sheet.width}x{sheet.height}", font=caption, fill=LILAC)
        indices = (0, len(frames) // 2, len(frames) - 1) if len(frames) > 2 else range(len(frames))
        for col, index in enumerate(indices):
            f = frames[index]
            scale = 2 if f.width <= 32 else 1
            f = f.resize((f.width * scale, f.height * scale), Image.Resampling.NEAREST)
            pos = (x + 12 + col * 84 + (72 - f.width) // 2, y + 87 - f.height // 2)
            canvas.paste(f, pos, f)
            d.text((x + 42 + col * 84, y + 122), str(index + 1), fill=LILAC)
    canvas.save(dest)


def export(previews):
    previews.mkdir(parents=True, exist_ok=True)
    palette = previews / "paleta.hex"
    palette.write_text("\n".join(COLORS) + "\n", encoding="utf-8")
    contact_sheet(previews / "folha.png")
    pieces = previews / "pecas"
    pieces.mkdir(exist_ok=True)
    produce_demos(previews)
    with ZipFile(previews / "taroba.zip", "w", ZIP_DEFLATED) as archive:
        for name, (folder, sheet, frames, delay) in ART.items():
            path = ROOT / folder / (name + ".png")
            path.parent.mkdir(parents=True, exist_ok=True)
            sheet.save(path)
            with Image.open(path) as saved:
                assert saved.mode == "RGBA" and saved.tobytes() == sheet.tobytes(), name
            archive.write(path, path.relative_to(ROOT))
            if len(frames) > 1 and name != "piso":
                path = pieces / (name + ".gif")
                gif(path, frames, delay)
                archive.write(path, "previas/pecas/" + path.name)
        for name in ("sala", "entrada", "conversao", "hexu_inferno", "clash_vitoria", "derrota", "fim", "guardiao"):
            archive.write(previews / (name + ".gif"), "previas/" + name + ".gif")
        for name in ("sala.tscn", "guardiao.tscn", "roteiro.json", "mostra.gd"):
            archive.write(ROOT / DEMO / name, DEMO / name)
        archive.write(Path(__file__), "tools/sprites/gen_dominio_taroba.py")
        archive.write(palette, palette.name)
        archive.write(previews / "folha.png", "previas/folha.png")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--previews", type=Path, default=DEFAULT_PREVIEWS)
    args = parser.parse_args()
    group_a()
    group_b()
    group_c()
    group_d()
    group_e()
    check_art()
    game_copies()
    export(args.previews)
    print(f"{len(ART)} folhas validadas")


if __name__ == "__main__":
    main()
