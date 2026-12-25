"""Call Center 17h59: o cenário reformado de Salário Mínimo, Esforço Máximo e as peças
do estagiário, do boleto, do café e da Rescisão Geral. Requer Python 3 e Pillow.
Uso: python tools/sprites/gen_clt_call_center.py"""
from dominio_base import *

KIT = Kit("clt")


def carpet(i):
    """56 peças: as pares e as ímpares formam o xadrez do carpete."""
    a, b, c = ("#2b4a6e", "#31557d", "#264263") if i % 2 else ("#27446a", "#2d4e76", "#223c5e")
    p = Pixel(16)
    p.box(a, 0, 0, 15, 15)
    r = Random(i * 91)
    for _ in range(7):
        p.dot(b if r.random() < .6 else c, (r.randrange(16), r.randrange(16)))
    return p


def aisle(i):
    """Corredor laranja que leva ao placar: quatro colunas por três linhas."""
    p = Pixel(64, 48)
    p.box("#c4622e", 0, 0, 63, 47)
    p.box("#d9793a", 3, 0, 60, 47)
    for y in range(0, 48, 12):
        p.poly("#e89550", (32, y), (48, y + 6), (32, y + 12), (16, y + 6))
        p.poly("#d9793a", (32, y + 3), (40, y + 6), (32, y + 9), (24, y + 6))
    p.box("#ffc064", 1, 0, 1, 47)
    p.box("#ffc064", 62, 0, 62, 47)
    out = Pixel(16)
    out.im.paste(p.im.crop((i % 4 * 16, i // 4 * 16, i % 4 * 16 + 16, i // 4 * 16 + 16)))
    return out


def wall(front):
    p = Pixel(16)
    p.box("#2a2145", 0, 0, 15, 15)
    if front:
        p.box("#3d3163", 0, 11, 15, 13)
        p.box("#15102a", 0, 14, 15, 15)
    else:
        p.box("#332857", 1, 1, 14, 14)
        p.box("#3d3163", 1, 1, 14, 1)
    return p


def cabinet(i):
    """Arquivo de aço no lugar das pedras que travam o caminho dentro da sala."""
    p = Pixel(16, 24)
    p.box(INK, 0, 0, 15, 23)
    p.box("#5d6480", 1, 1, 14, 22)
    p.box("#93aec2", 1, 1, 14, 3)
    for y in (5, 11, 17):
        p.box("#737a98", 2, y, 13, y + 4)
        p.box("#40465c", 2, y + 5, 13, y + 5)
        p.box("#e9c660", 6, y + 1, 9, y + 2)
    if i:  # papel saindo da gaveta
        p.box("#fffbe8", 3, 9, 8, 11)
        p.box("#a8c6d8", 4, 10, 6, 10)
    return p


def window():
    """Pôr do sol: é a hora de ir embora, e ninguém vai."""
    p = Pixel(48, 36)
    for y in range(36):
        p.line(("#5a2a6b", "#8f3568", "#cf4d58", "#f37b42", "#ffae4e")[min(4, y * 5 // 34)], (0, y), (47, y))
    p.oval("#fff1a6", 28, 16, 40, 28)
    r = Random(8)
    for t, tone in enumerate(("#4a2350", "#2a1638")):
        x = 0
        while x < 48:
            w = r.randrange(7, 13)
            h = r.randrange(9, 22) - t * 4
            p.box(tone, x, 33 - h, x + w, 33)
            for yy in range(35 - h, 32, 3):
                for xx in range(x + 2, x + w - 1, 3):
                    if r.random() < .4:
                        p.dot(("#ffc064", "#ff8a4a")[r.randrange(2)], (xx, yy))
            x += w + r.randrange(3)
    p.d.rectangle((0, 0, 47, 35), outline="#120d22", width=2)
    p.box("#6a5a9a", 23, 2, 24, 33)
    p.box("#8a78bd", 0, 34, 47, 35)
    return p


SEGMENTS = {"0": "abcdef", "1": "bc", "5": "afgcd", "7": "abc", "8": "abcdefg", "9": "abcdfg"}


def leds(p, text, x, y, on, k=3):
    w, h = 4 * k, 8 * k
    for c in text:
        if c == ":":
            for part in (.28, .66):
                p.box(on, x, y + int(h * part), x + k - 1, y + int(h * part) + k - 1)
            x += 2 * k
            continue
        m = y + h // 2 - k // 2
        bars = {"a": (x + 1, y, x + w - 2, y + k - 1), "g": (x + 1, m, x + w - 2, m + k - 1), "d": (x + 1, y + h - k, x + w - 2, y + h - 1),
                "f": (x, y + 1, x + k - 1, m), "b": (x + w - k, y + 1, x + w - 1, m), "e": (x, m + 1, x + k - 1, y + h - 2),
                "c": (x + w - k, m + 1, x + w - 1, y + h - 2)}
        for name in SEGMENTS[c]:
            p.box(on, *bars[name])
        x += w + k


def board(i):
    """17:59 aceso e piscando; depois 18:00."""
    p = Pixel(82, 40)
    p.box("#120d22", 0, 0, 81, 38)
    p.box("#4c4a6a", 1, 1, 80, 37)
    p.box("#1c0c18", 4, 4, 77, 34)
    p.box("#7a78a0", 1, 1, 80, 1)
    if i < 2:
        leds(p, "17:59", 7, 7, ("#ff5a4a", "#ffb0a0")[i])
    else:
        leds(p, "18:00", 7, 7, ("#6fe08a", "#d8ffe0")[i - 2])
    return p


def plant(i):
    p = Pixel(20, 30)
    for a, h in ((-8, 14), (-4, 20), (1, 23), (5, 18), (8, 12)):
        q = sin(tau * i / 8 + a) * .8
        p.line("#1f6b4a", (10, 22), (10 + a * .6, 22 - h * .6), (10 + a + q, 22 - h), width=3)
        p.line("#4fbf6a", (10, 21), (10 + a * .6 - 1, 21 - h * .6), (9 + a + q, 22 - h))
    p.poly("#8a3f2c", (4, 20), (16, 20), (14, 29), (6, 29))
    p.box("#d0704a", 4, 20, 16, 22)
    p.box("#b5573a", 6, 23, 8, 28)
    return p.outline()


def cooler(i):
    p = Pixel(18, 34)
    p.box("#cfe3ee", 3, 14, 14, 32)
    p.box("#93aec2", 11, 14, 14, 32)
    p.box("#6fb9ed", 4, 2, 13, 13)
    p.box("#b2f0ff", 5, 3, 6, 12)
    p.box("#3f86c4", 11, 3, 13, 13)
    p.dot("#ffffff", (8, 11 - i), (9, (15 - i) % 12 + 1))
    p.box("#1b1424", 5, 18, 12, 23)
    p.box("#ef4155", 6, 18, 7, 19)
    p.box("#6fb9ed", 10, 18, 11, 19)
    return p.outline()


def intern(i):
    """Dois estagiários, dois quadros cada: um com café, outro com a pasta."""
    who, b = divmod(i, 2)
    hair = ("#c4622e", "#3a2230")[who]
    p = Pixel(20, 24)
    p.box("#3a4a7a", 6, 17, 8, 21 - b)
    p.box("#3a4a7a", 11, 17, 13, 20 + b)
    p.box("#ffffff", 5, 12, 14, 17)
    p.box("#ff8a3c", 9, 12, 10, 16)
    p.box("#e0a878", 5, 4 + b, 14, 11 + b)
    p.box(hair, 4, 2 + b, 15, 5 + b)
    p.box(hair, 4, 5 + b, 5, 8 + b)
    p.box(INK, 10, 7 + b, 10, 9 + b)
    p.box(INK, 13, 7 + b, 13, 9 + b)
    p.box("#7fdc8a", 6, 14, 7, 16)
    if who == 0:
        p.box("#ffffff", 15, 12, 17, 15)
        p.box("#6b3a20", 15, 12, 17, 12)
    else:
        p.box("#f0c23c", 14, 11, 18, 16)
        p.box("#fff1a6", 15, 12, 17, 12)
    return p.outline()


def poof(i):
    p = Pixel(36, 30)
    for k in range(7):
        a = tau * k / 7
        q = max(1, 6 - i)
        x, y = 18 + (4 + i * 2) * cos(a), 16 + (3 + i * 1.4) * sin(a)
        p.oval("#a8c6d8", x - q, y - q, x + q, y + q)
        p.oval("#ffffff", x - q, y - q, x + q - 2, y + q - 2)
    return p


def slip(level):
    p = Pixel(24, 18)
    p.box(("#fffbe8", "#fff1a6", "#ffc064", "#ff7a5a")[level], 1, 1, 22, 16)
    p.box("#3272a3", 1, 1, 22, 3)
    for k, x in enumerate(range(4, 20, 2)):
        p.box(INK, x, 11, x + (k % 3 == 0), 14)
    p.box("#8a5a34", 4, 6, 14, 6)
    p.box("#8a5a34", 4, 8, 11, 8)
    return p.outline()


def boom(i):
    p = Pixel(84, 64)
    r = (8, 20, 28, 33, 36, 38, 39, 40)[i]
    rng = Random(6)
    if i < 5:
        q = (12, 22, 26, 20, 10)[i]
        for k, c in ((1, "#982d43"), (.8, "#ef4155"), (.55, "#ffc064"), (.3, "#ffffff")):
            p.oval(c, 42 - q * k, 34 - q * k * .8, 42 + q * k, 34 + q * k * .8)
    for n in range(16):
        a = tau * n / 16 + rng.random()
        k = .6 + rng.random() * .5
        x, y = 42 + r * k * cos(a), 32 + r * k * .7 * sin(a) + i
        p.poly("#fffbe8" if n % 3 else "#ef4155", (x - 3, y), (x + 1, y - 2), (x + 3, y + 1), (x - 1, y + 3))
    return p


def mug(i):
    p = Pixel(20, 26)
    for n in range(2):
        p.line("#ffffff", *[(7 + n * 5 + 1.6 * sin(y / 2 + tau * i / 8 + n * 2), y) for y in range(1, 9)])
    p.box("#ffffff", 3, 11, 14, 23)
    p.box("#a8c6d8", 12, 11, 14, 23)
    p.box("#6b3a20", 4, 11, 13, 13)
    p.d.rectangle((14, 14, 17, 19), outline="#ffffff")
    p.box("#ef4155", 6, 16, 10, 20)
    return p.outline()


def seal(_i):
    p = Pixel(180, 96)
    p.ball(("#6a3018", "#a85a2c", "#e0985a"), 90, 14, 20, 13)
    p.box("#6a3018", 78, 20, 102, 48)
    p.box("#a85a2c", 80, 20, 96, 48)
    p.box("#e0985a", 82, 22, 86, 46)
    p.box("#5a1428", 4, 46, 176, 92)
    p.box("#982d43", 6, 44, 174, 84)
    p.box("#ef4155", 8, 44, 172, 50)
    p.box("#c4364a", 8, 52, 172, 80)
    p.box("#ffc064", 14, 55, 166, 78)
    p.box("#982d43", 16, 57, 164, 76)
    write(p.im, "RESCISÃO", 90 - text_width("RESCISÃO", 2) // 2, 57, "#fff1a6", 2, "#5a1428")
    return p.outline()


def mark(_i):
    """O que o carimbo deixa no chão."""
    p = Pixel(200, 54)
    p.d.rectangle((1, 1, 198, 52), outline="#ef4155", width=3)
    p.d.rectangle((6, 6, 193, 47), outline="#ef4155")
    write(p.im, "RESCISÃO", 100 - text_width("RESCISÃO", 3) // 2, 11, "#ef4155", 3, None)
    return p


if __name__ == "__main__":
    KIT.add("chao_azul", 56, carpet, 8)
    KIT.add("corredor", 12, aisle, 4)
    KIT.add("divisoria_frente", 1, lambda _i: wall(True))
    KIT.add("divisoria_topo", 1, lambda _i: wall(False))
    KIT.add("arquivo", 2, cabinet)
    KIT.add("janela", 1, lambda _i: window())
    KIT.add("placar", 4, board)
    KIT.add("planta", 8, plant)
    KIT.add("bebedouro", 8, cooler)
    KIT.add("estagiario", 4, intern)
    KIT.add("poeira", 6, poof)
    KIT.add("boleto", 4, slip)
    KIT.add("boleto_estoura", 8, boom)
    KIT.add("cafe", 8, mug)
    KIT.add("rescisao", 1, seal)
    KIT.add("rescisao_marca", 1, mark)
