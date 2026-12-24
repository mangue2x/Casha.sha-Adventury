"""Efeitos da queda e da reanimação: partículas de cura (12 quadros), ressurreição
(16), escudo de invulnerabilidade (8), pedido de socorro (2) e o altar (4).
O corpo caído não está aqui: ele sai da folha de cada personagem, no jogo, em
scripts/ui/art/downed_frames.gd.

Uso: python tools/sprites/gerar_reanimacao.py
"""
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
EFFECTS = ROOT / "assets/effects"
DARK = (27, 20, 36, 255)
GREENS = [(217, 255, 227, 255), (135, 255, 173, 255), (89, 217, 139, 255), (46, 143, 96, 255)]
GOLDS = [(255, 249, 219, 255), (255, 224, 130, 255), (255, 203, 84, 255), (201, 138, 46, 255)]
BLUES = [(240, 252, 255, 255), (156, 230, 255, 255), (92, 179, 255, 255)]
STONES = [(201, 196, 212, 255), (141, 136, 158, 255), (94, 89, 112, 255)]


def dot(img, x, y, color):
    x, y = round(x), round(y)
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x, y, w, h, color):
    for j in range(h):
        for i in range(w):
            dot(img, x + i, y + j, color)


def plus(img, x, y, size, color):
    x, y = round(x), round(y)
    for i in range(-size, size + 1):
        dot(img, x + i, y, color)
        dot(img, x, y + i, color)


def strip(frames, path):
    out = Image.new("RGBA", (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        out.paste(f, (i * f.width, 0))
    out.save(path)


def heal():
    """Cruzes verdes que sobem em volta do aliado; o último quadro emenda no primeiro."""
    seeds = [(5, 0), (27, 3), (12, 6), (21, 9), (8, 4.5), (24, 7.5), (16, 1.5), (30, 10.5), (2, 8)]
    frames = []
    for n in range(12):
        img = Image.new("RGBA", (32, 40))
        for x, start in seeds:
            t = ((n + start) % 12) / 12
            y = 36 - t * 32
            size = 2 if 0.15 < t < 0.6 else 1
            plus(img, x + math.sin(t * 6 + start) * 1.5, y, size, GREENS[min(3, int(t * 4))])
            if size == 2:
                dot(img, round(x + math.sin(t * 6 + start) * 1.5), y, GREENS[0])
        frames.append(img)
    strip(frames, EFFECTS / "reanimar_cura.png")


def rise():
    """Coluna de luz que abre do chão, sobe com asas de brilho e se desfaz."""
    frames = []
    for n in range(16):
        img = Image.new("RGBA", (48, 64))
        t = n / 15
        wide = round(11 * math.sin(min(1, t * 2.2) * math.pi / 2) * (1 - max(0, t - 0.6) / 0.4))
        top = round(56 - 54 * min(1, t * 2.5))
        for y in range(top, 58):
            for x in range(-wide, wide + 1):
                edge = abs(x) / max(1, wide)
                if edge > 0.8:
                    dot(img, 24 + x, y, GOLDS[2])
                elif (x + y + n) % 2 == 0 and edge > 0.3:
                    dot(img, 24 + x, y, GOLDS[1])
                elif edge <= 0.3 and (y + n * 2) % 3:
                    dot(img, 24 + x, y, GOLDS[0])
        ring = 5 + min(1, t * 2) * 15
        if n < 14:
            for a in range(40):
                if (a + n) % 5 != 0:
                    ang = a / 40 * math.tau
                    dot(img, 24 + math.cos(ang) * ring, 57 + math.sin(ang) * ring * 0.3, GOLDS[2 if n < 9 else 3])
        if 4 <= n <= 13:
            open_ = min(1, (n - 3) / 4)
            for side in (-1, 1):
                for k in range(6):
                    length = round((9 - k) * open_)
                    for i in range(length):
                        dot(img, 24 + side * (8 + i), 26 + k * 3 - i * 0.7 * open_, GOLDS[0] if i < length - 2 else GOLDS[1])
        for k in range(8):
            up = (t * 1.4 + k / 8) % 1
            if n > 1:
                plus(img, 24 + math.sin(k * 2.4) * 19, 56 - up * 50, 1, GREENS[1] if k % 2 else GOLDS[1])
        frames.append(img)
    strip(frames, EFFECTS / "reanimar_ressurreicao.png")


def shield():
    """Bolha que gira o brilho em oito passos."""
    frames = []
    for n in range(8):
        img = Image.new("RGBA", (32, 32))
        for a in range(120):
            ang = a / 120 * math.tau
            shine = (a / 120 - n / 8) % 1
            color = BLUES[0] if shine < 0.12 else BLUES[1] if shine < 0.4 else BLUES[2]
            dot(img, 15.5 + math.cos(ang) * 13.5, 15.5 + math.sin(ang) * 14.5, color)
            if shine < 0.3:
                dot(img, 15.5 + math.cos(ang) * 12.5, 15.5 + math.sin(ang) * 13.5, BLUES[1])
        for k in range(3):
            ang = (k / 3 + n / 24) * math.tau
            plus(img, 15.5 + math.cos(ang) * 9, 15.5 + math.sin(ang) * 10, 1, BLUES[0])
        frames.append(img)
    strip(frames, EFFECTS / "reanimar_escudo.png")


def call():
    """Balão vermelho com a cruz branca, normal e aceso."""
    frames = []
    for color in ((219, 72, 78, 255), (255, 119, 110, 255)):
        img = Image.new("RGBA", (16, 18))
        rect(img, 2, 0, 12, 15, DARK)
        rect(img, 1, 1, 14, 13, DARK)
        rect(img, 2, 1, 12, 13, color)
        rect(img, 6, 14, 4, 2, DARK)
        rect(img, 7, 14, 2, 1, color)
        rect(img, 7, 16, 2, 1, DARK)
        rect(img, 7, 3, 2, 9, (255, 255, 255, 255))
        rect(img, 4, 6, 8, 3, (255, 255, 255, 255))
        frames.append(img)
    strip(frames, EFFECTS / "reanimar_socorro.png")


def altar():
    """Quatro quadros do altar aceso; o jogo escurece o que já foi usado."""
    frames = []
    for n in range(4):
        img = Image.new("RGBA", (32, 40))
        for y, x, w, h, c in [(33, 3, 26, 6, 1), (29, 6, 20, 5, 0), (18, 10, 12, 12, 1), (14, 6, 20, 5, 0)]:
            rect(img, x - 1, y - 1, w + 2, h + 2, DARK)
            rect(img, x, y, w, h, STONES[c])
            rect(img, x, y + h - 1, w, 1, STONES[2])
        rect(img, 15, 20, 2, 8, GOLDS[2])
        rect(img, 13, 22, 6, 2, GOLDS[2])
        for side in (-1, 1):  # asas de pedra
            for k in range(4):
                rect(img, 15 + side * (8 + k) if side > 0 else 16 + side * (8 + k), 12 - k * 2, 1, 6 - k, GOLDS[1])
        high = [9, 11, 10, 8][n]
        for y in range(high):
            w = max(1, round(4 * math.sin((y + 1) / (high + 1) * math.pi)))
            lean = [0, 1, 0, -1][n] if y > high / 2 else 0
            for x in range(-w, w):
                dot(img, 16 + x + lean, 13 - y, GREENS[0] if abs(x + 0.5) < w / 2 else GREENS[1] if y < high / 2 else GREENS[2])
        frames.append(img)
    strip(frames, ROOT / "assets/masmorras/comum/altar.png")


if __name__ == "__main__":
    for make in (heal, rise, shield, call, altar):
        make()
