"""Arte de Salário Mínimo, Esforço Máximo. Requer Python 3 e Pillow."""
from argparse import ArgumentParser
import json
from math import sin, tau
from pathlib import Path
from random import Random
from zipfile import ZIP_DEFLATED, ZipFile

from PIL import Image, ImageColor, ImageDraw, ImageFont, ImageSequence

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/dominios/clt"
PALETTE = """
1b1424 213846 3272a3 6fb9ed a8c6d8 b2f5ff e9c660 fff1a6 614332 ffb97c
106dff 00eaf9 9affff 747884 7d818d 878b96 a1a5af 555966
ab512e f38739 ffc064 982d43 ef4155 483342
""".split()
(K, NAVY, STEEL, SKY, ICE, WHITE, GOLD, CREAM, BROWN, SKIN,
 BLUE, CYAN, FOAM, SHADE, FLOOR, NAP, DUST, SLATE, RUST, FIRE,
 AMBER, WINE, RED, SMOKE) = ["#" + color for color in PALETTE]
ASSETS = {}
NEAREST = Image.Resampling.NEAREST


class Pixel:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h))
        self.draw = ImageDraw.Draw(self.im)

    def box(self, color, x, y, right, bottom):
        self.draw.rectangle((x, y, right, bottom), fill=color)

    def poly(self, color, *points):
        self.draw.polygon(points, fill=color)

    def line(self, color, *points):
        self.draw.line(points, fill=color)

    def dot(self, color, x, y):
        self.draw.point((x, y), fill=color)

    def panel(self, color, highlight, x, y, right, bottom):
        self.box(K, x, y, right, bottom)
        self.box(color, x + 1, y + 1, right - 1, bottom - 1)
        self.line(highlight, (x + 1, bottom - 2), (x + 1, y + 1),
                  (right - 2, y + 1))

    def oval(self, color, x, y, right, bottom):
        self.draw.ellipse((x, y, right, bottom), fill=color)


# Alfabeto de três por cinco pixels, com avanços de quatro pixels.
GLYPHS = dict(zip(
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:",
    """
    25755 65656 34443 65556 74647 74644 34553 55755 72227 11152
    55655 44447 57755 57775 25552 65644 25573 65655 34616 72222
    55557 55552 55775 55255 55222 71247 75557 26227 71247 71617
    55711 74617 74657 71122 75757 75717 02020
    """.split(),
))


def lettering(p, message, x, y, color, scale=1):
    for index, letter in enumerate(message):
        if letter == " ":
            continue
        for row, bits in enumerate(GLYPHS[letter]):
            for col in range(3):
                if int(bits) & (4 >> col):
                    px, py = x + (index * 4 + col) * scale, y + row * scale
                    p.box(color, px, py, px + scale - 1, py + scale - 1)


def centered(p, message, x, y, color, scale=1):
    lettering(p, message, x - ((len(message) * 4 - 1) * scale) // 2, y, color, scale)


def sheet(name, frames, cols=None):
    frames = [frame.im for frame in frames]
    cols = cols or len(frames)
    w, h = frames[0].size
    image = Image.new("RGBA", (w * cols, h * ((len(frames) + cols - 1) // cols)))
    for i, frame in enumerate(frames):
        image.paste(frame, (i % cols * w, i // cols * h))
    image.save(OUT / f"{name}.png")
    ASSETS[name] = frames


def animated(name, draw):
    sheet(name, [draw(frame) for frame in range(8)])


def wave(frame):
    return round(2 * sin(tau * frame / 8))


def carpet(index):
    p = Pixel(16, 16)
    p.box(FLOOR, 0, 0, 15, 15)
    rng = Random(1959 + index)
    for _ in range(18):
        x, y = rng.randrange(15), rng.randrange(16)
        p.line(rng.choice((SHADE, NAP, NAP)), (x, y), (x + rng.randrange(2), y))
    return p


def wall(cap, variant):
    p = Pixel(16, 16)
    p.box(NAVY, 0, 0, 15, 15)
    p.box(STEEL if cap else SLATE, 0, 2, 15, 12)
    p.box(NAVY, 0, 10, 15, 14)
    p.line(ICE if cap else STEEL, (0, 2), (15, 2))
    p.line(SLATE, (0, 13), (15, 13))
    p.line(K, (0, 15), (15, 15))
    x = 4 if variant else 13
    p.line(NAVY, (x, 3), (x, 9))
    p.line(SKY if cap else SHADE, (x + 1, 3), (x + 1, 9))
    if variant:
        p.box(NAVY, 7, 6, 12, 8)
        for dx in (8, 10):
            p.dot(ICE, dx, 7)
    return p


def booth(frame, shutdown=False):
    p = Pixel(32, 32)
    p.panel(STEEL, ICE, 1, 10, 30, 27)
    p.box(NAVY, 3, 18, 28, 25)
    p.panel(SLATE, NAP, 2, 21, 29, 27)
    p.box(K, 3, 27, 5, 31)
    p.box(K, 26, 27, 28, 31)
    p.line(NAVY, (4, 27), (4, 30))
    p.line(NAVY, (27, 27), (27, 30))
    p.panel(NAVY, DUST, 6, 9, 23, 21)
    p.box(K, 9, 12, 20, 18)
    p.box(SLATE, 12, 22, 18, 23)
    p.line(K, (10, 24), (20, 24))
    p.line(K, (22, 23), (22, 16), (24, 14), (28, 14), (30, 16), (30, 20))
    p.line(ICE, (23, 17), (23, 16), (25, 15), (27, 15), (29, 17))
    p.box(SKY, 21, 18, 23, 21)
    p.box(SKY, 28, 18, 30, 21)
    p.line(K, (29, 21), (28, 22), (26, 22))
    if shutdown:
        if frame < 4:
            width = (10, 8, 4, 2)[frame]
            p.line(ICE if frame < 2 else STEEL, (15 - width // 2, 15), (14 + width // 2, 15))
        else:
            y = (10, 8, 5, 2)[frame - 4]
            p.poly(SMOKE, (14, y + 4), (11 + frame % 2, y + 1),
                   (13, y), (17, y + 2), (18, y + 4))
            p.dot(SLATE, 15, y + 1)
        return p
    crest = wave(frame)
    lean = wave(frame + 2)
    p.poly(RUST, (10, 18), (7, 13), (8, 8 + crest), (12, 10),
           (12 + lean, 4 - crest), (15, 7), (17, 1 + crest),
           (19 + lean, 8), (22, 6 - lean), (21, 13), (19, 18))
    p.poly(FIRE, (11, 17), (10, 12), (13, 13), (15 + lean, 7 - crest),
           (16, 11), (19, 6 + crest), (19 + lean, 13), (18, 17))
    p.poly(AMBER, (13, 17), (13, 14), (16 + lean, 11 - crest), (18, 15), (17, 17))
    p.dot(AMBER, 10 + lean, 3 + crest)
    return p


def camera(frame):
    p = Pixel(16, 16)
    shift = wave(frame)
    p.box(K, 6, 0, 9, 4)
    p.line(DUST, (7, 0), (7, 4))
    p.poly(K, (2, 4), (13, 4), (14, 8), (10 + shift, 12), (4 + shift, 11), (2, 8))
    p.poly(DUST, (3, 5), (12, 5), (12, 7), (9 + shift, 10), (5 + shift, 10), (3, 8))
    p.line(WHITE, (4, 5), (11, 5))
    p.box(NAVY, 6 + shift, 7, 9 + shift, 9)
    p.dot(SKY, 7 + shift, 8)
    tilt = wave(frame + 2)
    p.line(SLATE, (5 + shift, 9), (7 + shift, 10 + tilt // 2))
    return p


def clock(frame, kind):
    p = Pixel(32, 32)
    p.panel(NAVY, ICE, 2, 7, 29, 27)
    p.panel(K, STEEL, 5, 11, 26, 20)
    time = "18:00" if kind == "fim" and frame >= 4 else "17:59"
    centered(p, time, 15, 13, WHITE)
    p.line(SLATE, (6, 23), (25, 23))
    end = 4 if time == "18:00" else wave(frame)
    tilt = (frame - 6 if time == "18:00" else wave(frame + 2))
    p.line(ICE, (15, 24), (15 + end, 21 + tilt // 2))
    p.dot(STEEL, 15 + end + tilt, 24)
    for x in (5, 25):
        p.dot(GOLD if kind == "apita" else SHADE, x, 9)
    if kind == "apita":
        for side in (-1, 1):
            x = 15 + side * (5 + frame % 4)
            p.line(AMBER, (x, 6 - frame % 4), (x + side * 2, 3 - frame % 4))
    if kind == "fim" and frame in (2, 3, 4):
        p.line(STEEL, (6, 12 + frame), (25, 12 + frame))
    return p


def voucher(frame):
    p = Pixel(48, 48)
    p.panel(WINE, RED, 3, 0, 44, 45)
    p.panel(NAVY, ICE, 8, 16, 39, 39)
    p.poly(SLATE, (9, 18), (38, 18), (38, 36), (9, 36))
    p.panel(GOLD, CREAM, 14, 22, 33, 33)
    p.box(NAVY, 16, 25, 21, 29)
    p.line(BROWN, (23, 26), (30, 26))
    p.line(BROWN, (23, 29), (28, 29))
    p.box(WINE, 0, 2, 47, 14)
    p.line(RED, (0, 2), (47, 2))
    centered(p, "QUEBRE EM", 23, 3, WHITE)
    centered(p, "CASO DE FOME", 23, 9, WHITE)
    x = 20 + wave(frame) * 3
    p.line(ICE, (x, 18), (x - 8, 26))
    drift = wave(frame + 2)
    p.line(DUST, (x + 3, 18), (x - 1 + drift, 22 + drift))
    p.box(K, 21, 40, 26, 42)
    p.line(DUST, (22, 40), (25, 40))
    return p


def paper(frame):
    p = Pixel(16, 16)
    x, y = 4 + wave(frame), 5 + wave(frame + 2)
    bend = wave(frame + 1)
    p.poly(SLATE, (x - 2, y + 2), (x + 5, y - 2), (x + 8, y + 3 + bend),
           (x + 3, y + 6), (x, y + 5))
    p.poly(ICE, (x - 1, y + 2), (x + 5, y - 1), (x + 7, y + 3 + bend), (x + 2, y + 5))
    p.line(WHITE, (x, y + 2), (x + 4, y))
    p.line(SHADE, (x + 1, y + 3), (x + 4, y + 2))
    return p


def lamp(frame):
    p = Pixel(32, 16)
    p.panel(SLATE, DUST, 1, 2, 30, 10)
    p.box(NAVY, 4, 4, 27, 8)
    length = (22, 22, 19, 10, 15, 21, 22, 22)[frame]
    color = ICE if frame in (2, 3, 4) else WHITE
    p.line(color, (5, 5), (5 + length, 5))
    p.line(SKY, (5, 6), (5 + length - (0, 1, 2, 4, 2, 2, 3, 2)[frame], 6))
    p.line(ICE, (10, 10), (min(24, 5 + length), 10))
    if frame not in (3, 4):
        p.line(STEEL, (8, 11), (24, 11))
    return p


def archive_box(cracked):
    """Caixa de papelão baixa e larga, com pastas de alturas diferentes saindo dela."""
    p = Pixel(16, 20)
    for x, top, color in ((2, 2, ICE), (6, 4, SKY), (10, 1, ICE)):
        p.box(K, x - 1, top, x + 4, 9)
        p.box(color, x, top + 1, x + 3, 9)
        p.line(STEEL, (x + 1, top + 3), (x + 2, top + 3))
    p.box(K, 0, 7, 15, 19)
    p.box(AMBER, 1, 11, 14, 18)
    p.box(SKIN, 1, 8, 14, 9)
    p.line(BROWN, (1, 10), (14, 10))
    p.box(ICE, 4, 12, 11, 16)
    p.line(STEEL, (6, 13), (9, 13))
    p.line(STEEL, (6, 15), (8, 15))
    if cracked:
        p.line(K, (12, 8), (9, 11), (12, 13), (10, 16), (11, 19))
        p.line(BROWN, (2, 18), (4, 15), (2, 13))
    return p


def burst(frame, folders=False):
    p = Pixel(32, 32)
    if frame == 7:
        p.dot(DUST, 14 if folders else 18, 25)
        return p
    for i in range(6):
        x = 16 + (i * 2 - 5) * (frame + 1) // 3
        y = 24 - (4 + i % 3) * frame + frame * frame // 2 - i % 2 * 3
        x, y = max(2, min(28, x)), max(2, min(28, y))
        if i % 3 == 0:
            radius = 2 + (frame % 4) // 2
            p.oval(SLATE, x - radius, y - radius, x + radius, y + radius)
            p.oval(DUST, x - radius, y - radius, x + 1, y)
        else:
            bend = (i + frame) % 4
            color = GOLD if folders and i % 2 else ICE
            p.poly(K, (x - 2, y), (x + 2, y - bend), (x + 3, y + 2), (x - 1, y + 3))
            p.line(color, (x - 1, y + 1), (x + 2, y))
    return p


def group_a():
    sheet("piso", [carpet(i) for i in range(56)], 8)
    for part, cap in (("topo", True), ("frente", False)):
        for variant, suffix in enumerate(("", "_2")):
            sheet("parede_" + part + suffix, [wall(cap, variant)])
    animated("baia", booth)
    animated("baia_apaga", lambda f: booth(f, True))
    animated("camera", camera)
    for suffix in ("", "_apita", "_fim"):
        animated("relogio" + suffix, lambda f: clock(f, suffix[1:]))
    animated("vale_refeicao", voucher)
    animated("papel_voando", paper)
    animated("lampada", lamp)
    sheet("caixa_arquivo", [archive_box(False), archive_box(True)])
    animated("caixa_arquivo_quebra", lambda f: burst(f, True))


def tie_pose(frame):
    p = Pixel(32, 32)
    sprite = Image.open(ROOT / "assets/characters/clt.png").convert("RGBA").crop((0, 0, 16, 16))
    colors = [ImageColor.getrgb(color) for color in (K, NAVY, STEEL, SKY, ICE, WHITE, GOLD, CREAM, BROWN, SKIN)]
    pixels = sprite.get_flattened_data() if hasattr(sprite, "get_flattened_data") else sprite.getdata()
    sprite.putdata([
        min(colors, key=lambda color: sum((a - b) ** 2 for a, b in zip(pixel, color))) + (255,)
        if pixel[3] else (0, 0, 0, 0)
        for pixel in pixels
    ])
    crouch = (0, 0, 1, 1, 0, 0, 0, 0)[frame]
    p.im.paste(sprite, (8, 9 + crouch), sprite)
    knot_x = (16, 16, 17, 18, 19, 18, 17, 17)[frame]
    knot_y = 18 + crouch
    p.line(K, (16, 17 + crouch), (knot_x, knot_y), (knot_x + 1, knot_y + 3))
    p.line(GOLD, (knot_x, knot_y), (knot_x + 1, knot_y + 2))
    hand = ((20, 21), (19, 20), (18, 19), (19, 19),
            (21, 18), (22, 19), (21, 20), (20, 21))[frame]
    p.line(K, (21, 21 + crouch), hand)
    if 1 <= frame <= 6:
        p.box(SKY, hand[0], hand[1], hand[0] + 1, hand[1] + 1)
        p.dot(SKIN, hand[0] - 1, hand[1])
    return p


def carpet_roll(frame):
    p = Pixel(16, 16)
    y = (7, 7, 6, 6, 7, 8, 8, 7)[frame]
    p.box(NAP, 0, 0, 15, y)
    p.box(K, 0, y + 1, 15, y + 7)
    p.box(SLATE, 0, y + 2, 15, y + 6)
    p.line(DUST, (0, y + 2), (15, y + 2))
    for x in range((frame * 2) % 8 - 8, 16, 8):
        p.line(FLOOR, (x, y + 3), (x + 2, y + 5), (x + 4, y + 5))
    p.line(SHADE, (0, y + 6), (15, y + 6))
    for x in range(frame % 8, 16, 8):
        p.dot(ICE, x, y + 3)
    return p


def flame(frame, large):
    p = Pixel(24, 24)
    left, mid, right = wave(frame), wave(frame + 2), wave(frame + 4)
    p.poly(BLUE, (4, 22), (1, 18), (2, 13), (1, 9 + left), (5, 12),
           (7 + left, 5), (10, 8), (12 + mid, 1), (14, 9),
           (18 + right, 3), (19, 12), (22, 9 + right), (21, 15),
           (23, 18), (19, 22), (15, 23), (8, 23))
    p.poly(CYAN, (5, 21), (3, 18), (5, 13), (7 + left, 9), (8, 14),
           (12 + mid, 5), (13, 13), (17 + right, 8), (18, 15),
           (20, 12 + right), (21, 18), (17, 21), (11, 22))
    p.poly(FOAM, (6, 20), (7, 15), (9, 16), (12 + mid, 10),
           (14, 17), (17 + right, 13), (18, 19), (14, 21), (10, 20))
    p.dot(CYAN, 3 + left, 5 + mid)
    p.dot(FOAM, 20 + right // 2, 5 - mid)
    if large:
        p.im = p.im.resize((48, 48), NEAREST)
        p.draw = ImageDraw.Draw(p.im)
        p.line(FOAM, (9, 37), (10, 32), (13 + left, 27))
        p.line(CYAN, (34, 41), (39, 37), (40, 33 + right))
        p.dot(CYAN, 43 + right, 8 + left)
        p.dot(BLUE, 5 + left, 13 + mid)
    return p


def aura(frame):
    p = Pixel(16, 16)
    radius = (3, 4, 5, 6, 7, 6, 5, 4)[frame]
    p.draw.ellipse((7 - radius, 9 - radius // 2, 8 + radius, 11 + radius // 2),
                   outline=ICE if frame < 4 else STEEL)
    for x in (4, 11):
        y = 6 - wave(frame + x)
        p.line(WHITE, (x, y), (x, y + frame % 3))
    return p


def icon(frame):
    p = Pixel(16, 16)
    p.poly(K, (2, 1), (13, 1), (15, 4), (15, 11), (12, 14), (3, 14), (0, 11), (0, 4))
    p.poly(STEEL, (3, 2), (12, 2), (14, 4), (14, 10), (11, 13), (4, 13), (1, 10), (1, 4))
    p.oval(NAVY, 3, 3, 12, 12)
    p.oval(ICE, 4, 4, 11, 11)
    p.line(K, (8, 5), (8, 8), (8 + wave(frame), 9))
    p.dot(CREAM, 1 + frame, 2 + (frame < 2))
    return p


def group_b():
    animated("pose_entrada", tie_pose)
    animated("carpete_rolo", carpet_roll)
    animated("chama_principal", lambda f: flame(f, True))
    animated("chama_copia", lambda f: flame(f, False))
    animated("aura", aura)
    animated("icone_dominio", icon)


def warning(frame):
    p = Pixel(16, 16)
    spread = (0, 1, 2, 3, 3, 2, 1, 0)[frame]
    rise = (0, 0, 1, 2, 2, 1, 0, -1)[frame]
    p.poly(K, (4, 3 - rise), (11, 3 - rise), (11, 7), (8, 10), (4, 7))
    p.poly(GOLD, (5, 4 - rise), (10, 4 - rise), (10, 7), (8, 9), (5, 7))
    p.line(K, (8, 5 - rise), (8, 6))
    p.dot(K, 8, 7)
    if frame in (4, 5, 6):
        p.line(CREAM, (6, 5 - rise), (7, 5 - rise))
    if spread:
        p.line(NAVY, (4 - spread, 6), (3 - spread, 8))
        p.line(NAVY, (11 + spread, 6), (12 + spread, 8))
    return p


def stamp(frame):
    p = Pixel(48, 32)
    if frame < 4:
        y = (1, 0, 5, 12)[frame]
        p.panel(WINE, RED, 19, y, 28, y + 10)
        p.panel(WINE, RED, 7 - (frame == 3) * 3, y + 9, 40 + (frame == 3) * 3, y + 16)
        p.line(K, (11, y + 14), (36, y + 14))
        for x in (5, 42):
            if frame == 2:
                p.line(RED, (x, 7), (x, 16))
            elif frame == 3:
                p.line(AMBER, (x, 26), (x + (3 if x > 20 else -3), 24))
    if 3 <= frame < 7:
        y = 18 if frame == 3 else 16
        p.panel(WINE, RED, 3, y, 44, y + 12)
        centered(p, "DEMITIDO", 23, y + 4, CREAM)
        if frame == 5:
            p.dot(AMBER, 3, y + 1)
            p.dot(AMBER, 44, y + 11)
        if frame == 6:
            for x in (3, 5, 42, 44):
                p.dot((0, 0, 0, 0), x, y + x % 10)
    elif frame == 7:
        for x, y in ((5, 18), (10, 24), (36, 24), (42, 19)):
            p.dot(WINE, x, y)
    return p


def registered(frame):
    p = Pixel(96, 32)
    margin = (23, 12, 5, 2, 3, 3, 4, 12)[frame]
    top = (13, 8, 5, 3, 4, 4, 5, 8)[frame]
    p.panel(NAVY, ICE, margin, top, 95 - margin, 31 - top)
    if 2 <= frame <= 6:
        centered(p, "PONTO", 47, top + 3, WHITE)
        centered(p, "REGISTRADO", 47, top + 10, CREAM)
        for x, side in ((16, 1), (77, -1)):
            y = 15 + wave(frame)
            p.line(GOLD, (x, y), (x + side * 2, y + 2), (x + side * 6, y - 3))
    else:
        p.line(STEEL, (margin + 3, 15 + (frame == 7)), (92 - margin, 15))
    return p


def group_c():
    animated("alvo_demissao", warning)
    animated("carimbo", stamp)
    animated("demitido_sai", burst)
    animated("ponto_registrado", registered)


def badge_reader(frame, state):
    p = Pixel(16, 32)
    p.panel(NAVY, DUST, 1, 2, 14, 28)
    p.box(K, 3, 5, 12, 14)
    p.line(SLATE, (3, 5), (11, 5))
    p.box(K, 4, 17, 11, 21)
    p.line(STEEL, (5, 20), (10, 20))
    p.line(ICE, (5, 18), (10, 18))
    if state == "aceito":
        p.line(WHITE, (5, 10), (7, 12), (7 + min(4, frame + 1), 12 - min(5, frame + 2)))
        card_y = (25, 23, 21, 18, 17, 19, 22, 25)[frame]
        p.panel(ICE, WHITE, 5, card_y, 11, card_y + 5)
        p.line(STEEL, (6, card_y + 2), (10, card_y + 2))
    elif state == "erro":
        radius = (1, 2, 3, 3, 2, 1, 2, 3)[frame]
        color = RED if frame not in (0, 5, 6) else WINE
        p.line(color, (8 - radius, 10 - radius), (8 + radius, 10 + radius))
        p.line(color, (8 + radius, 10 - radius), (8 - radius, 10 + radius))
        p.line(color, (4 + frame % 2, 23), (11 - frame % 3, 23))
    else:
        scan = (1, 2, 3, 5, 6, 5, 3, 2)[frame]
        p.line(SKY, (5, 9), (5 + scan, 9))
        p.line(ICE, (5 + scan, 10), (5 + scan, 10 + (frame > 4)))
    return p


def group_d():
    for state in ("", "aceito", "erro"):
        name = "leitor_cracha" + (f"_{state}" if state else "")
        animated(name, lambda f: badge_reader(f, state))


CAST = {
    "clt": ("assets/characters/clt.png", 16, 16),
    "slime": ("assets/creatures/slime.png", 16, 16),
    "vigia": ("assets/enemies/humanoids/mago/vigia_um.png", 48, 48),
    "obelisco": ("assets/creatures/chefe_obelisco.png", 32, 32),
}
ROOMS = [(11, 9), (14, 11)]
PHASES = ("entrada", "hora_extra", "avisos", "apito", "demissao",
          "clash_vitoria", "leitor", "derrota", "fim")
TIMES = (130, 145, 120, 90, 135, 165, 120, 130, 175)


def room_layers(cols, rows, phase, frame):
    """Roteiro da maquete em coordenadas inteiras. Cada item é uma pintura."""
    w, h = cols * 16, rows * 16
    layers = []

    def put(name, index, x, y, opacity=255):
        layers.append((name, index, x, y, opacity))

    cut = h - (frame * (h - 15) // 7) if phase == "entrada" else 16
    for row in range(1, rows):
        for col in range(cols):
            y = row * 16
            if y >= cut:
                put("piso", (row * 19 + col * 31) % 56, col * 16, y)
            elif y + 16 > cut:
                # O próprio rolo cobre a transição de um tile para o outro.
                put("piso", (row * 19 + col * 31) % 56, col * 16, y)
    if phase == "entrada" and 0 < frame < 7:
        for x in range(0, w, 16):
            put("carpete_rolo", frame, x, cut - 8)
    for col in range(cols):
        suffix = "_2" if col % 3 == 1 else ""
        put("parede_topo" + suffix, 0, col * 16, 0)
        if col in (0, cols - 1):
            for row in range(1, rows):
                put("parede_frente" + suffix, 0, col * 16, row * 16)
    for x in (9, 42, w - 74, w - 41):
        put("baia_apaga" if phase == "fim" else "baia", frame, x, 10)
    clock_name = {"apito": "relogio_apita", "fim": "relogio_fim"}.get(phase, "relogio")
    put(clock_name, frame, w // 2 - 16, 0)
    put("lampada", frame, w // 2 - 16, 26)
    put("camera", frame, 0, 3)
    put("camera", (frame + 2) % 8, w - 16, 3)
    put("vale_refeicao", frame, 5, h - 53)
    if phase != "fim":
        put("papel_voando", frame, 6, 43 + frame)
        put("papel_voando", (frame + 4) % 8, w - 23, 48 - frame)
    put("porta_demo", 0, w - 37, h - 36)
    state = {"derrota": "_erro", "leitor": "_aceito"}.get(phase, "")
    put("leitor_cracha" + state, frame, w - 20, h - 38)
    first_x, second_x = 41, w // 2 + 8
    middle = h // 2 + 17
    put("caixa_arquivo", 0, w // 2 - 29, h - 47)
    if phase == "demissao":
        put("caixa_arquivo_quebra", frame, w // 2 + 29, h - 54)
    elif phase not in PHASES[5:]:
        put("caixa_arquivo", 1, w // 2 + 37, h - 48)
    put("obelisco", frame % 4, w - 47, middle - 32)
    if phase in PHASES[:4] or (phase == "demissao" and frame < 4):
        put("slime", frame % 4, first_x - 8, middle - 16)
        put("vigia", frame % 4, second_x - 24, middle - 43)
    if phase in ("avisos", "apito"):
        put("alvo_demissao", frame, first_x - 8, middle - 29)
        put("alvo_demissao", frame, second_x - 8, middle - 48)
    if phase == "demissao":
        put("carimbo", frame, first_x - 24, middle - 43)
        put("carimbo", frame, second_x - 24, middle - 61)
    if (phase == "demissao" and frame >= 4) or (phase == "clash_vitoria" and frame < 4):
        exit_frame = frame - 4 if phase == "demissao" else frame + 4
        put("demitido_sai", exit_frame, first_x - 16, middle - 30)
        put("demitido_sai", exit_frame, second_x - 16, middle - 35)
    player_x, player_y = w // 2 - 5, h - 37
    if phase == "entrada" and frame < 6:
        put("pose_entrada", frame, player_x - 16, player_y - 9)
    else:
        if phase == "hora_extra":
            put("chama_principal", frame, player_x - 24, player_y - 27, 166)
            put("chama_copia", (frame + 2) % 8, player_x + 18, player_y - 6, 166)
            put("clt", frame % 3, player_x + 22, player_y + 1, 190)
        if phase in ("leitor", "derrota"):
            player_x = w - 47
            player_y = h - 29
        put("clt", frame % 3, player_x - 8, player_y)
    if phase == "clash_vitoria":
        put("ponto_registrado", frame, w // 2 - 48, h // 2 - 10)
    return layers


def demo_layout():
    textures = {name: (f"assets/dominios/clt/{name}.png", *frames[0].size)
                for name, frames in ASSETS.items()}
    textures.update(CAST)
    door = Pixel(24, 32)
    door.panel(SLATE, ICE, 0, 0, 23, 31)
    door.panel(NAVY, STEEL, 3, 4, 20, 31)
    door.panel(STEEL, SKY, 6, 7, 17, 18)
    door.line(ICE, (7, 12), (11, 8))
    door.line(DUST, (15, 24), (18, 24))
    tests = ROOT / "tests/dominio_clt"
    sheet_path = tests / "porta_demo.png"
    door.im.save(sheet_path)
    textures["porta_demo"] = ("tests/dominio_clt/porta_demo.png", 24, 32)
    frames = [[room_layers(c, r, phase, frame) for c, r in ROOMS]
              for phase in PHASES for frame in range(8)]
    layout = dict(textures=textures, frames=frames, times=TIMES)
    (tests / "sala.json").write_text(json.dumps(layout, separators=(",", ":")) + "\n", encoding="utf8")
    return layout


def render_rooms(layout):
    sources = {}
    for key, (file, w, h) in layout["textures"].items():
        atlas = Image.open(ROOT / file).convert("RGBA")
        sources[key] = [atlas.crop((x, y, x + w, y + h))
                        for y in range(0, atlas.height, h)
                        for x in range(0, atlas.width, w)]
    all_frames, closeups = [], []
    for frame in layout["frames"]:
        base = Image.new("RGBA", (420, 200), K)
        for layers, (ox, oy), (cols, rows) in zip(frame, ((5, 48), (191, 16)), ROOMS):
            room = Image.new("RGBA", (cols * 16, rows * 16), SMOKE)
            for name, index, x, y, alpha in layers:
                image = sources[name][index]
                if alpha != 255:
                    image = image.copy()
                    image.putalpha(image.getchannel("A").point(lambda value: value * alpha // 255))
                room.alpha_composite(image, (x, y))
            base.alpha_composite(room, (ox, oy))
        all_frames.append(base)
        closeups.append(base.crop((191, 16, 415, 192)))
    return all_frames, closeups


def font(size, bold=False):
    filename = "arialbd.ttf" if bold else "arial.ttf"
    try:
        return ImageFont.truetype(filename, size)
    except OSError:
        return ImageFont.load_default(size=size)


def thumb(frame, size, color=SMOKE):
    result = Image.new("RGB", size, color)
    zoom = max(1, min(size[0] // frame.width, size[1] // frame.height))
    image = frame.convert("RGBA").resize((frame.width * zoom, frame.height * zoom), NEAREST)
    result.paste(image, ((size[0] - image.width) // 2, (size[1] - image.height) // 2), image)
    return result


def validate_pngs():
    allowed = {ImageColor.getrgb("#" + color) for color in PALETTE}
    used = set()
    for name, frames in ASSETS.items():
        with Image.open(OUT / f"{name}.png") as png:
            w, h = frames[0].size
            expected = (128, 112) if name == "piso" else (w * len(frames), h)
            assert png.mode == "RGBA" and png.size == expected, name
            assert len({frame.tobytes() for frame in frames}) == len(frames), name
            for color in png.getcolors(25):
                _, (r, g, b, a) = color
                assert a in (0, 255), name
                if a == 255:
                    used.add((r, g, b))
    assert used <= allowed, used - allowed
    print(f"{len(ASSETS)} folhas validadas; {len(used)} cores opacas")


def gif(file, frames, times):
    images = [frame.resize((frame.width * 3, frame.height * 3), NEAREST) for frame in frames]
    images[0].save(file, save_all=True, append_images=images[1:], duration=times,
                   disposal=2, loop=0, optimize=False)
    with Image.open(file) as image:
        assert image.n_frames == len(images), (file, image.n_frames, len(images))


def contact_sheet(previews):
    sheet = Image.new("RGB", (1000, 116 + ((len(ASSETS) + 3) // 4) * 151), K)
    draw = ImageDraw.Draw(sheet)
    draw.text((25, 22), "Salário Mínimo, Esforço Máximo", font=font(27, True), fill=WHITE)
    draw.text((25, 66), "CLT  /  Folhas de sprites em pixel art", font=font(16), fill=ICE)
    for i, (name, frames) in enumerate(ASSETS.items()):
        w, h = frames[0].size
        x, y = 25 + i % 4 * 240, 102 + i // 4 * 151
        image = Image.open(OUT / f"{name}.png") if name == "piso" else frames[len(frames) // 2]
        sheet.paste(thumb(image, (224, 100), SLATE), (x, y))
        draw.text((x, y + 105), name, font=font(16, True), fill=WHITE)
        draw.text((x, y + 125), f"{w} × {h} px   /   {len(frames)} quadros", font=font(14), fill=ICE)
    sheet.save(previews / "folha.png")


def export_previews(previews, layout):
    previews.mkdir(parents=True, exist_ok=True)
    for name, frames in ASSETS.items():
        if len(frames) == 8:
            gif(previews / f"{name}.gif", frames, 125)
    both, close = render_rooms(layout)
    gif(previews / "sala.gif", both, [ms for ms in TIMES for _ in range(8)])
    for i, name in enumerate(PHASES):
        if name in ("avisos", "apito"):
            continue
        start = i * 8
        if name == "demissao":
            start -= 16
        gif(previews / f"{name}.gif", close[start:i * 8 + 8],
            [ms for ms in TIMES[start // 8:i + 1] for _ in range(8)])
    contact_sheet(previews)
    (previews / "paleta.txt").write_text("\n".join("#" + c for c in PALETTE) + "\n", encoding="ascii")
    with ZipFile(previews / "clt.zip", "w", ZIP_DEFLATED) as zipfile:
        for file in sorted(OUT.glob("*.png")):
            zipfile.write(file, "png/" + file.name)
        for file in sorted(previews.glob("*.gif")):
            zipfile.write(file, "gif/" + file.name)
        for name in ("folha.png", "paleta.txt"):
            zipfile.write(previews / name, name)


def catalog(file, previews):
    """Catálogo estático, com todos os quadros das peças e dos oito GIFs de cena."""
    pages = []
    page_size = (1440, 1020)
    ink, paper, rule = "#192633", "#f2f4f5", "#c6d1d7"
    labels = ("Entrada", "Hora Extra", "Avisos", "Apito", "Demissão em Massa",
              "Vitória no Clash", "Leitor aceito", "Erro no leitor", "Fim às 18:00")

    def new_page(section, title, subtitle):
        page = Image.new("RGB", page_size, paper)
        d = ImageDraw.Draw(page)
        d.rectangle((0, 0, 1440, 13), fill=STEEL)
        d.text((60, 40), section, font=font(23, True), fill=STEEL)
        d.text((60, 73), title, font=font(51, True), fill=ink)
        d.text((63, 145), subtitle, font=font(24), fill=ink)
        d.line((60, 951, 1380, 951), fill=rule, width=2)
        d.text((62, 969), "CASHA.SHA ADVENTURY   /   CATÁLOGO DE ARTE DO CLT", font=font(17), fill=ink)
        d.text((1378, 966), str(len(pages) + 1).zfill(2), anchor="ra", font=font(21, True), fill=ink)
        pages.append(page)
        return page, d

    def gif_frames(name):
        with Image.open(previews / f"{name}.gif") as source:
            return [frame.convert("RGBA").resize((source.width // 3, source.height // 3), NEAREST)
                    for frame in ImageSequence.Iterator(source)]

    page, d = new_page("DOMÍNIO DO CLT", "Salário Mínimo, Esforço Máximo",
                       "Sprites, animações e demonstração visual  •  Godot 4.8")
    room = gif_frames("sala")[12]
    page.paste(thumb(room, (1320, 630), K), (60, 202))
    for i, color in enumerate(PALETTE):
        x = 60 + i * 55
        d.rectangle((x, 860, x + 50, 903), fill="#" + color)
    d.text((60, 914), "24 cores  /  Salas de 11 × 9 e 14 × 11 células", font=font(19), fill=ink)

    pieces = list(ASSETS.items())
    page, d = new_page("A  /  CENÁRIO", "Carpete e divisórias", "Carpete de brilho médio, com variações discretas de fibra.")
    q = Image.open(OUT / "piso.png")
    page.paste(thumb(q, (625, 590), SLATE), (60, 217))
    d.text((62, 826), "piso  /  56 células de 16 × 16 px  /  folha 128 × 112 px", font=font(21, True), fill=ink)
    for i, (name, frames) in enumerate(pieces[1:5]):
        x, y = 724 + (i % 2) * 333, 217 + (i // 2) * 302
        page.paste(thumb(frames[0], (302, 236), SLATE), (x, y))
        d.text((x, y + 248), name, font=font(21, True), fill=ink)
        d.text((x, y + 275), "16 × 16 px", font=font(19), fill=ink)

    for start, end, section, title in (
        (5, 16, "A  /  CENÁRIO", "Call center às 17:59"),
        (16, 22, "B  /  ENTRADA E JOGADOR", "Da gravata à Hora Extra"),
        (22, 26, "C  /  COMBATE", "Demissão em Massa e Clash"),
        (26, 29, "D  /  MISSÃO", "Leitor de crachá"),
    ):
        subset = pieces[start:end]
        for offset in range(0, len(subset), 3):
            page, d = new_page(section, title, "Quadros na ordem de reprodução. A caixa de arquivo exibe os dois estados.")
            for row, (name, source) in enumerate(subset[offset:offset + 3]):
                y = 208 + row * 236
                w, h = source[0].size
                frames = gif_frames(name) if len(source) == 8 else source
                extension = ".gif" if len(source) == 8 else ".png"
                d.text((61, y), name + extension, font=font(26, True), fill=ink)
                d.text((1377, y + 3), f"{w} × {h} px  /  {len(source)} quadros", anchor="ra",
                       font=font(21), fill=ink)
                for i, frame in enumerate(frames):
                    x = 60 + i * 166
                    page.paste(thumb(frame, (154, 146), SLATE), (x, y + 40))
                    d.text((x + 6, y + 191), str(i + 1).zfill(2), font=font(18), fill=ink)

    scenes = [
        ("sala", "As duas salas", labels),
        ("entrada", "Entrada do CLT", ("Gravata e carpete",)),
        ("hora_extra", "Hora Extra", ("Chama principal e chama da cópia",)),
        ("demissao", "Demissão em Massa", ("Avisos", "Apito", "Carimbo e saída")),
        ("clash_vitoria", "Vitória no Clash", ("Ponto registrado",)),
        ("leitor", "Crachá aceito", ("Passagem do crachá",)),
        ("derrota", "Erro no leitor", ("Retorno visual da derrota",)),
        ("fim", "Fim do expediente", ("O relógio vira e as baias apagam",)),
    ]
    for name, title, captions in scenes:
        frames = gif_frames(name)
        if name == "sala":
            for index in range(0, len(labels), 4):
                page, d = new_page("DEMONSTRAÇÃO  /  SALA.GIF", title,
                                   "Um quadro por etapa do ciclo. À esquerda 11 × 9, à direita 14 × 11.")
                for i, label in enumerate(labels[index:index + 4]):
                    x, y = 60 + i % 2 * 670, 220 + i // 2 * 355
                    page.paste(thumb(frames[(index + i) * 8 + 4], (650, 307), K), (x, y))
                    d.text((x, y + 314), label, font=font(22, True), fill=ink)
            continue
        for index, caption in enumerate(captions):
            page, d = new_page("DEMONSTRAÇÃO  /  " + name.upper() + ".GIF", title, caption)
            for i, frame in enumerate(frames[index * 8:index * 8 + 8]):
                x, y = 60 + i % 4 * 332, 230 + i // 4 * 326
                page.paste(thumb(frame, (315, 270), K), (x, y))
                d.text((x, y + 278), f"Quadro {index * 8 + i + 1:02d}", font=font(20), fill=ink)

    from reportlab.lib.utils import ImageReader
    from reportlab.pdfgen.canvas import Canvas

    file.parent.mkdir(parents=True, exist_ok=True)
    width, height = (dimension / 2 for dimension in page_size)
    pdf = Canvas(str(file), pagesize=(width, height))
    pdf.setTitle("Salário Mínimo, Esforço Máximo")
    pdf.setAuthor("Romulo Matheus")
    for page in pages:
        pdf.drawImage(ImageReader(page), 0, 0, width, height)
        pdf.showPage()
    pdf.save()
    print(f"{len(pages)} páginas no catálogo")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--previas", type=Path)
    parser.add_argument("--pdf", type=Path, help="Catálogo opcional; requer ReportLab.")
    args = parser.parse_args()
    if args.pdf and not args.previas:
        parser.error("--pdf requer --previas")
    OUT.mkdir(parents=True, exist_ok=True)
    group_a()
    group_b()
    group_c()
    group_d()
    validate_pngs()
    layout = demo_layout()
    if args.previas:
        export_previews(args.previas, layout)
        if args.pdf:
            catalog(args.pdf, args.previas)


if __name__ == "__main__":
    main()
