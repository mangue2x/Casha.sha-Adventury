"""Peças comuns das propostas de domínio de chefe: heróis com roteiro, chefe, fumaça e avisos."""
import sys
from chefes_pecas import *

OUT = Path(sys.argv[1]); PREVIEW = "previa" in sys.argv
CH = ROOT / "assets/characters"
HERO = {n: [cut(CH / f"{n}.png", (32, 32), r) for r in range(4)] for n in ("taroba", "mendigo", "clt", "crianca")}
MOBS = Path("/mnt/project-files/mobs-chefes/sprites")
mob = lambda n: cut(MOBS / f"{n}.png", (16, 16))
FL = Image.Transpose.FLIP_LEFT_RIGHT


def P(w, h=None):
    return Pixel(w, h)


def key(path, f):
    """Posição num roteiro [(quadro, x, y)...]."""
    if f <= path[0][0]:
        return path[0][1:]
    for (a, x0, y0), (b, x1, y1) in zip(path, path[1:]):
        if f <= b:
            k = (f - a) / max(1, b - a)
            return x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
    return path[-1][1:]


def rim(im, color):
    a = im.getchannel("A").point(lambda v: 255 if v else 0)
    out = Image.new("RGBA", (im.width + 2, im.height + 2))
    for dx, dy in ((0, 1), (2, 1), (1, 0), (1, 2)):
        out.paste(color, (dx, dy), a)
    out.alpha_composite(im, (1, 1))
    return out


class Boss:
    def __init__(self, name, path, glow, acts=(), hide=(), left=None):
        self.fr = cut(ROOT / f"assets/creatures/{name}.png", (32, 32))
        self.path, self.glow, self.acts, self.hide, self.left = path, glow, acts, hide, left

    def pose(self, f):
        x, y = key(self.path, f)
        px, _ = key(self.path, f - 1)
        nx, _ = key(self.path, f + 1)
        i = 1 + f // 2 % 4 if abs(nx - px) > .5 else (0, 2)[f // 5 % 2]
        for a, b in self.acts:
            if a <= f < b:
                i = 5 + (f - a) // 3 % 2
        left = self.left if self.left is not None and abs(nx - px) < .5 else nx < px if abs(nx - px) > .5 else x > 160
        s = self.fr[i]
        return rim(s.transpose(FL) if left else s, self.glow), x, y

    def seen(self, f):
        return not any(a <= f < b for a, b in self.hide)


class Man:
    def __init__(self, kind, path, hits=(), hurt=(), look=None, slow=None):
        self.fr, self.path, self.hits, self.hurt, self.look, self.slow = HERO[kind], path, hits, hurt, look, slow

    def at(self, f):
        return key(self.path, f)

    def draw(self, im, f):
        x, y = self.at(f)
        px, py = self.at(f - 1)
        nx, ny = self.at(f + 1)
        dx, dy = nx - px, ny - py
        go = abs(dx) + abs(dy) > .6
        row = (3 if dx < 0 else 2) if go and abs(dx) >= abs(dy) * .6 else (1 if dy < 0 else 0) if go else self.look if self.look is not None else (3 if x > 160 else 2)
        i = 2 + f // 2 % 4 if go else f // 4 % 2
        hit = None
        for a, b in self.hits:
            if a <= f < b and not go:
                hit = (f - a) % 5
                if hit < 3:
                    i = 6 + hit
        s = self.fr[row][i]
        for h in self.hurt:
            if h <= f < h + 3:
                s = tint(s, "#ffffff", .8)
            elif h + 3 <= f < h + 12 and f % 2:
                s = fade(s, .45)
        shadow(im, x, y - 1, 18)
        center(im, s, x, y)
        if hit is not None and hit < 3:
            c = slash(hit)
            center(im, c.transpose(FL) if row == 3 else c, x + (-14 if row == 3 else 14), y + 1)


def slash(i, color="#ffffff", edge="#a8c6d8"):
    p = P(34, 30)
    a0 = -1.5 + i * .5
    for w, c in ((3, edge), (1, color)):
        p.line(c, *[(16 + 13 * cos(a0 + t * .2), 15 + 12 * sin(a0 + t * .2)) for t in range(8)], width=w)
    return p.im


def puff(tones, r, seed=1):
    """Tufo de fumaça em três tons, borda dura."""
    p = P(r * 2 + 6, round(r * 1.5) + 6)
    rr = Random(seed)
    cx, cy = r + 3, round(r * .75) + 3
    balls = [(cx + (r * .55) * cos(a) + rr.uniform(-1, 1), cy + r * .3 * sin(a) + rr.uniform(-1, 1), r * rr.uniform(.36, .5)) for a in [tau * k / 7 for k in range(7)]]
    for c, d, s in zip(tones, (0, -1.4, -2.8), (1, .78, .42)):
        for x, y, q in balls:
            p.oval(c, x - q * s + d * .7, y - q * s + d, x + q * s + d * .7, y + q * s + d)
    return p.im


GREY = ("#6d6483", "#a79fb8", "#e4deec")
GREEN = ("#2f7a45", "#6cc65a", "#c8f08a")
PUFF = {(n, r, s): puff(t, r, s) for n, t in (("cinza", GREY), ("verde", GREEN), ("roxa", ("#3a2a58", "#5b4684", "#8a74b4"))) for r in (6, 9, 13, 18, 26) for s in range(3)}


def smoke(im, kind, x, y, r, s=0, k=1.0):
    q = min((6, 9, 13, 18, 26), key=lambda v: abs(v - r))
    center(im, fade(PUFF[kind, q, s % 3], k), x, y + q * .75 + 3)


def ring(im, x, y, r, color, w=2, flat=.55):
    ImageDraw.Draw(im).ellipse((x - r, y - r * flat, x + r, y + r * flat), outline=color, width=w)


def zone(im, shape, box, color, k, edge=None):
    """Aviso no chão: área translúcida com borda firme."""
    lay = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(lay)
    getattr(d, shape)(box, fill=ImageColor.getrgb(color) + (round(255 * k),), outline=edge or color)
    im.alpha_composite(lay)


class Act:
    """Uma animação: cenário, chefe, heróis, extras com profundidade e texto."""

    def __init__(self, place, name, title, n, boss, men, tag=None):
        self.p, self.name, self.title, self.n, self.boss, self.men, self.tag = place, name, title, n, boss, men, tag
        self.pops, self.shake = [], {}

    def pop(self, s, x, y, color, f):
        self.pops.append((s, x, y, color, f))

    def frame(self, f, back=None, deep=(), front=None):
        im = self.p.ground(f)
        if back:
            back(im, f)
        items = [(m.at(f)[1], 1, m.draw) for m in self.men]
        if self.boss and self.boss.seen(f):
            def bd(im, f):
                s, x, y = self.boss.pose(f)
                self.p.aura(im, f, x, y); shadow(im, x, y - 1, 20); center(im, s, x, y + 1)
            items.append((key(self.boss.path, f)[1], 2, bd))
        items += [(y, 0, d) for y, d in deep]
        for _, _, d in sorted(items, key=lambda i: i[:2]):
            d(im, f)
        self.p.air(im, f)
        if front:
            front(im, f)
        for s, x, y, c, t0 in self.pops:
            if 0 <= f - t0 < 12:
                write(im, s, min(max(3, x - text_width(s) / 2), W - text_width(s) - 5), y - min(8, (f - t0) * 1.5), c)
        if f in self.shake:
            q = Image.new("RGBA", (W, H), INK); q.paste(im, self.shake[f]); im = q
        w = text_width(self.title) + 14
        x = (W - w) // 2
        im.alpha_composite(Image.new("RGBA", (w, 15), (14, 10, 22, 235)), (x, 163))
        ImageDraw.Draw(im).rectangle((x, 163, x + w - 1, 177), outline=self.p.accent)
        write(im, self.title, x + 7, 164, "#fffbeb")
        return im

    def run(self, **kw):
        deep = kw.pop("deep", None)
        self.save([self.frame(f, deep=deep(f) if deep else (), **kw) for f in range(self.n)])

    def save(self, frames):
        if PREVIEW:
            im = Image.new("RGB", (W * 3, H * 3))
            for n in range(9):
                im.paste(frames[round(n * (len(frames) - 1) / 8)].convert("RGB"), (n % 3 * W, n // 3 * H))
            im.save(OUT / f"{self.name}.png")
        else:
            save_gif(frames, OUT / f"{self.name}.gif", 90)


def boom(f, t):
    q = {0: (3, -3), 1: (-3, 2), 2: (2, 2), 3: (-1, -1)}
    return {t + k: v for k, v in q.items()}


def main(acts):
    OUT.mkdir(parents=True, exist_ok=True)
    pick = [a for a in sys.argv[2:] if a != "previa"]
    for k, fn in acts.items():
        if not pick or k in pick:
            fn()
