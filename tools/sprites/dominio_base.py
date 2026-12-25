"""Peças comuns das propostas de domínio: desenho, folhas, texto e montagem da cena."""
from math import cos, sin, tau, hypot
from pathlib import Path
from random import Random
import re

from PIL import Image, ImageChops, ImageColor, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
INK = "#1b1424"
W, H = 320, 180


class Pixel:
    def __init__(self, w, h=None):
        self.im = Image.new("RGBA", (w, w if h is None else h))
        self.d = ImageDraw.Draw(self.im)

    def box(self, c, x0, y0, x1, y1):
        self.d.rectangle((min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)), fill=c)

    def dot(self, c, *pts):
        for x, y in pts:
            self.d.point((round(x), round(y)), fill=c)

    def line(self, c, *pts, width=1):
        self.d.line([(round(x), round(y)) for x, y in pts], fill=c, width=width)

    def poly(self, c, *pts):
        self.d.polygon([(round(x), round(y)) for x, y in pts], fill=c)

    def oval(self, c, x0, y0, x1, y1):
        self.d.ellipse((round(x0), round(y0), round(x1), round(y1)), fill=c)

    def ball(self, tones, cx, cy, rx, ry):
        """Volume com luz no alto à esquerda: escuro, médio e claro."""
        dark, mid, light = tones
        self.oval(dark, cx - rx, cy - ry, cx + rx, cy + ry)
        m = Image.new("L", self.im.size)
        ImageDraw.Draw(m).ellipse([round(v) for v in (cx - rx, cy - ry, cx + rx, cy + ry)], fill=255)
        for color, k in ((mid, 0.18), (light, 0.62)):
            n = Image.new("L", self.im.size)
            s = 1 if k < 0.5 else 0.55
            ImageDraw.Draw(n).ellipse([round(v) for v in (
                cx - rx * s - rx * k * s, cy - ry * s - ry * k * s,
                cx + rx * s - rx * k * s, cy + ry * s - ry * k * s)], fill=255)
            self.im.paste(color, (0, 0), ImageChops.multiply(m, n).point(lambda v: 255 if v > 127 else 0))

    def outline(self, color=INK):
        a = self.im.getchannel("A").point(lambda v: 255 if v else 0)
        grow = a
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            m = Image.new("L", a.size)
            m.paste(a, (dx, dy))
            grow = ImageChops.lighter(grow, m)
        base = Image.new("RGBA", a.size)
        base.paste(color, (0, 0), grow)
        base.alpha_composite(self.im)
        self.im = base
        self.d = ImageDraw.Draw(base)
        return self

    def put(self, other, x, y):
        im = other.im if isinstance(other, Pixel) else other
        self.im.alpha_composite(im, (max(0, round(x)), max(0, round(y))))
        self.d = ImageDraw.Draw(self.im)

    def flip(self):
        self.im = self.im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        self.d = ImageDraw.Draw(self.im)
        return self


class Kit:
    """Guarda e grava as folhas de um domínio."""

    def __init__(self, folder):
        self.folder = ROOT / "assets/dominios" / folder
        self.art = {}

    def add(self, name, count, draw, cols=None):
        frames = [draw(i) for i in range(count)]
        frames = [f.im if isinstance(f, Pixel) else f for f in frames]
        w, h = frames[0].size
        cols = cols or count
        sheet = Image.new("RGBA", (w * cols, h * ((count + cols - 1) // cols)))
        for i, f in enumerate(frames):
            assert f.size == (w, h), name
            sheet.paste(f, (w * (i % cols), h * (i // cols)))
        self.folder.mkdir(parents=True, exist_ok=True)
        sheet.save(self.folder / f"{name}.png")
        self.art[name] = frames

    def __getitem__(self, name):
        return self.art[name]

    def board(self, path, names, scale=3, width=430, bg="#2b2436"):
        """Prancha com o primeiro quadro bom de cada peça, com nome."""
        cells = []
        for name, label, idx in names:
            ims = [self.art[name][i % len(self.art[name])] for i in idx]
            w = sum(i.width + 2 for i in ims)
            im = Image.new("RGBA", (max(w, text_width(label)) + 2, ims[0].height + 12))
            x = 0
            for i in ims:
                im.alpha_composite(i, (x, 0))
                x += i.width + 2
            write(im, label, 0, ims[0].height + 2, "#f1e6d4")
            cells.append(im)
        rows, row, x = [], [], 0
        for c in cells:
            if x + c.width > width - 8 and row:
                rows.append(row)
                row, x = [], 0
            row.append(c)
            x += c.width + 8
        rows.append(row)
        h = sum(max(c.height for c in r) + 6 for r in rows) + 8
        out = Image.new("RGBA", (width, h), bg)
        y = 6
        for r in rows:
            x, rh = 6, max(c.height for c in r)
            for c in r:
                out.alpha_composite(c, (x, y + rh - c.height))
                x += c.width + 8
            y += rh + 6
        out.resize((out.width * scale, out.height * scale), 0).convert("RGB").save(path)


# ---- texto -------------------------------------------------------------
_FONT = Image.open(ROOT / "assets/ui/fonte_pixel.png").convert("RGBA").getchannel("A")
_CHARS = {}
for _l in (ROOT / "assets/ui/fonte_pixel.fnt").read_text().splitlines():
    if _l.startswith("char "):
        v = {k: int(n) for k, n in re.findall(r"(\w+)=(-?\d+)", _l)}
        _CHARS[v["id"]] = v


def text_width(s, k=1):
    return sum(_CHARS.get(ord(c), _CHARS[63])["xadvance"] for c in s) * k


def write(im, s, x, y, color, k=1, shade=INK):
    layer = Image.new("L", (text_width(s) + 4, 16))
    px = 1
    for c in s:
        v = _CHARS.get(ord(c), _CHARS[63])
        g = _FONT.crop((v["x"], v["y"], v["x"] + v["width"], v["y"] + v["height"]))
        layer.paste(255, (px + v["xoffset"], 3 + v["yoffset"]), g)
        px += v["xadvance"]
    layer = layer.point(lambda a: 255 if a > 100 else 0).resize((layer.width * k, layer.height * k), 0)
    if shade:
        for dx, dy in ((k, 0), (0, k), (k, k), (-k, 0), (0, -k)):
            im.paste(shade, (round(x) + dx, round(y) + dy - 3 * k), layer)
    im.paste(color, (round(x), round(y) - 3 * k), layer)


# ---- sprites que já existem --------------------------------------------
def cut(path, size, row=0):
    s = Image.open(path).convert("RGBA")
    w, h = size
    return [s.crop((x, row * h, x + w, row * h + h)) for x in range(0, s.width, w)]


def fade(im, k):
    if k >= 1:
        return im
    im = im.copy()
    im.putalpha(im.getchannel("A").point(lambda a: int(a * max(0, k))))
    return im


def tint(im, color, k):
    solid = Image.new("RGBA", im.size, color)
    solid.putalpha(im.getchannel("A"))
    return Image.blend(im, solid, k)


def center(dst, im, x, y):
    """Desenha pelo pé: x no meio, y na base."""
    x, y = round(x - im.width / 2), round(y - im.height)
    dst.alpha_composite(im, (max(x, 0), max(y, 0)), (max(-x, 0), max(-y, 0))) \
        if x < dst.width and y < dst.height and x > -im.width and y > -im.height else None


def shadow(dst, x, y, w):
    s = Image.new("RGBA", (w, max(3, w // 4)))
    ImageDraw.Draw(s).ellipse((0, 0, s.width - 1, s.height - 1), fill=(10, 6, 16, 110))
    center(dst, s, x, y + s.height // 2)


def room(floor, top, front, top2=None, front2=None, eyes=None, f=0, mix=False):
    """Sala de 18 por 8 casas de chão, na mesma medida do jogo (16 px)."""
    im = Image.new("RGBA", (W, H), INK)
    for y in range(12):
        for x in range(20):
            i = (x * 13 + y * 29 + x * y * 3) % len(floor)
            if mix:      # espalha os detalhes, sem formar fileira
                i = Random(x * 131 + y * 977).randrange(len(floor))
            if y in (0, 11) or x in (0, 19):
                t = top if (x * 7 + y * 5) % 4 else (top2 or top)
            elif y == 1:
                t = front if (x * 5) % 3 else (front2 or front)
                if eyes and x % 5 == 3:
                    t = eyes[(f + x * 3) % len(eyes)]
            else:
                t = floor[i]
            im.alpha_composite(t, (x * 16, y * 16)) if y * 16 < H else None
    return im


def tiles(path, size=16):
    s = Image.open(path).convert("RGBA")
    return [s.crop((x, y, x + size, y + size)) for y in range(0, s.height, size) for x in range(0, s.width, size)]


_D = ROOT / "assets/masmorras/ruinas_fumaca"
_one = lambda n: Image.open(_D / n).convert("RGBA").crop((0, 0, 16, 16))
DUNGEON = room(tiles(_D / "piso.png"), _one("parede_topo.png"), _one("parede_frente.png"),
               _one("parede_topo_2.png"), _one("parede_frente_2.png"))

_C = ROOT / "assets/creatures"
CREATURES = {n: cut(_C / f"{n}.png", (16, 16)) for n in ("slime", "rato", "morcego", "lobo", "corvo_nebuloso")}
CREATURES["golem"] = cut(_C / "golem_pedra.png", (32, 32))


class Foe:
    def __init__(self, kind, x, y, hp=1.0):
        self.kind, self.x, self.y, self.hp = kind, float(x), float(y), hp
        self.hurt, self.dead, self.ox, self.oy, self.left = 0, 0, x, y, False
        self.fx = {}

    def walk(self, tx, ty, v):
        dx, dy = tx - self.x, ty - self.y
        n = hypot(dx, dy)
        if n > 1:
            self.x += dx / n * min(v, n)
            self.y += dy / n * min(v, n)
            self.left = dx < 0
        self.x, self.y = min(max(self.x, 26), 294), min(max(self.y, 48), 172)
        return n

    def hit(self, amount):
        if self.hp > 0:
            self.hp, self.hurt = self.hp - amount, 3
            if self.hp <= 0.001:
                self.hp, self.dead = 0, 1

    def draw(self, dst, f):
        if self.dead > 5:
            return
        fr = CREATURES[self.kind]
        im = fr[(f // 1 + int(self.ox)) % 4]
        if self.left:
            im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if self.hurt:
            im = tint(im, "#ffffff", 0.75)
        if self.dead:
            im = fade(tint(im, "#ffffff", 0.6), 1 - self.dead / 6)
        shadow(dst, self.x, self.y - 1, im.width * 3 // 4)
        center(dst, im, self.x, self.y - (5 if self.kind in ("morcego", "corvo_nebuloso") else 0))
        if not self.dead and self.hp < 1:
            w = 14 if im.width == 16 else 24
            d = ImageDraw.Draw(dst)
            y = round(self.y - im.height - 3)
            x = round(self.x - w / 2)
            d.rectangle((x - 1, y - 1, x + w, y + 1), fill=INK)
            d.line((x, y, x + max(0, round((w - 1) * self.hp)), y), fill="#e8474f")

    def tick(self):
        self.hurt = max(0, self.hurt - 1)
        if self.dead:
            self.dead += 1


def caption(im, title, sub, color):
    w = max(text_width(title), text_width(sub)) + 12
    x = (W - w) // 2
    veil = Image.new("RGBA", (w, 25), (18, 12, 26, 215))
    im.alpha_composite(veil, (x, 152))
    d = ImageDraw.Draw(im)
    d.rectangle((x, 152, x + w - 1, 176), outline=color)
    write(im, title, (W - text_width(title)) // 2, 156, color)
    write(im, sub, (W - text_width(sub)) // 2, 166, "#fffbeb")


def clock(im, seconds, color, icon):
    d = ImageDraw.Draw(im)
    d.rectangle((236, 3, 316, 21), fill=(18, 12, 26, 225), outline=color)
    im.alpha_composite(icon, (238, 4))
    write(im, f"{seconds:>2} s", 256, 5, "#fffbeb")
    d.rectangle((256, 16, 312, 18), fill="#40354d")
    d.rectangle((256, 16, 256 + round(56 * seconds / 60), 18), fill=color)


def reveal(before, after, x, y, r, rim):
    """Onda redonda que troca a sala antiga pela nova."""
    m = Image.new("L", (W, H))
    ImageDraw.Draw(m).ellipse((x - r, y - r * 0.8, x + r, y + r * 0.8), fill=255)
    out = Image.composite(after, before, m)
    d = ImageDraw.Draw(out)
    for k, c in enumerate(rim):
        q = r + k * 2
        d.ellipse((x - q, y - q * 0.8, x + q, y + q * 0.8), outline=c, width=2)
    return out


def banner(im, who, name, colors, k):
    """Faixa com o nome. k vai de 0 a 1 na abertura."""
    dark, main, light = colors
    h = round(19 * min(1, k * 4))
    if h < 2:
        return
    y = 44
    veil = Image.new("RGBA", (W, h * 2), ImageColor.getrgb(dark) + (235,))
    im.alpha_composite(veil, (0, y - h))
    d = ImageDraw.Draw(im)
    for yy in (y - h, y + h - 1):
        d.line((0, yy, W, yy), fill=main)
    if h > 16:
        s = 2
        slide = round((1 - min(1, k * 3)) * 60)
        write(im, who, (W - text_width(who)) // 2, y - 15, light)
        write(im, name, (W - text_width(name, s)) // 2 - slide, y - 4, main, s)


def save_gif(frames, path, ms=100, scale=2):
    """Uma paleta só, tirada de amostras, para as cores não piscarem."""
    pick = frames[::max(1, len(frames) // 16)]
    strip = Image.new("RGB", (W, H * len(pick)))
    for i, f in enumerate(pick):
        strip.paste(f.convert("RGB"), (0, H * i))
    seen = {}
    for n, c in strip.getcolors(1 << 24):
        q = tuple(v >> 2 for v in c)
        m, t = seen.get(q, (0, c))
        seen[q] = (m + n, t)
    # Cor de peça pequena também ganha lugar: o peso cresce devagar com a área.
    dots = [c for n, c in seen.values() for _ in range(max(1, round(n ** 0.4))) if n > 3]
    side = int(len(dots) ** 0.5)
    swatch = Image.new("RGB", (side, side))
    swatch.putdata(dots[:side * side])
    pal = swatch.quantize(255, Image.Quantize.MEDIANCUT, kmeans=2)
    out = [f.convert("RGB").quantize(palette=pal, dither=0).resize((W * scale, H * scale), 0) for f in frames]
    out[0].save(path, save_all=True, append_images=out[1:], duration=ms, loop=0, optimize=False)
    print(path, len(out), "quadros", round(Path(path).stat().st_size / 1e6, 2), "MB")


def opening(frames, who, name, colors, pose, first, extra=None):
    """Dois segundos iguais aos dos domínios prontos: sala parada, pose, nome e onda."""
    for f in range(27):
        im = DUNGEON.copy()
        for e in sorted(first, key=lambda e: e.y):
            e.draw(im, f if f < 7 else 0)
        if f < 7:
            shadow(im, 160, 103, 12)
            center(im, pose[0], 160, 104 + (pose[0].height - 32) // 2)
        else:
            k = min(1, (f - 6) / 5)
            im = Image.blend(im, Image.new("RGBA", im.size, colors[0]), 0.72 * k)
            i = min(len(pose) - 1, (f - 7) * len(pose) // 15)
            glow = Image.new("RGBA", (64, 24))
            r = 8 + (f - 7) * 2
            ImageDraw.Draw(glow).ellipse((32 - min(r, 31), 12 - min(r, 31) * .36, 32 + min(r, 31), 12 + min(r, 31) * .36),
                                         outline=colors[1], width=2)
            center(im, glow, 160, 116)
            center(im, pose[i].resize((pose[i].width * 2, pose[i].height * 2), 0), 160, 112)
            if extra:
                extra(im, f - 7)
            banner(im, who, name, colors, (f - 9) / 8 if f > 9 else 0)
        frames.append(im)


def wave(frames, after, colors, n=6):
    before = frames[-1]
    for f in range(n):
        frames.append(reveal(before, after, 160, 100, 20 + f * 38, (colors[2], colors[1], colors[1])))


def ending(frames, first, hero, colors, n=9):
    last = frames[-1]
    for f in range(n):
        im = DUNGEON.copy()
        shadow(im, 160, 103, 12)
        center(im, hero, 160, 104)
        frames.append(reveal(im, last, 160, 100, 210 - f * 26, (colors[1], colors[0])) if f < 7 else im)
