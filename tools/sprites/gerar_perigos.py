"""Desenha o que os chefes e as armadilhas deixam no chão: fumaça, gosma, banana e espinhos."""
import math
import random
from pathlib import Path
from PIL import Image

SAIDA = Path(__file__).resolve().parents[2] / "assets/enemies/effects"
CONTORNO = (0x1B, 0x14, 0x24, 255)


def cor(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def contornar(im, tom=CONTORNO):
    out = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if im.getpixel((x, y))[3]:
                continue
            if any(0 <= x + a < im.width and 0 <= y + b < im.height and im.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), tom)
    return out


def folha(quadros, nome):
    w, h = quadros[0].size
    im = Image.new("RGBA", (w * len(quadros), h))
    for i, q in enumerate(quadros):
        im.paste(q, (i * w, 0))
    im.save(SAIDA / nome)


def bolhas(sementes, tons, n, achatar=1.0, tam=64):
    """Uma mancha feita de bolas, com luz em cima e sombra embaixo."""
    quadros = []
    for q in range(n):
        im = Image.new("RGBA", (tam, tam))
        bolas = [(tam / 2 + math.cos(a) * d + math.sin(q / n * math.tau + f) * 1.6,
                  tam / 2 + math.sin(a) * d * achatar + math.cos(q / n * math.tau + f) * 1.2, r) for a, d, r, f in sementes]
        for y in range(tam):
            for x in range(tam):
                melhor = None
                for bx, by, r in bolas:
                    d = math.hypot(x - bx, (y - by) / achatar)
                    if d <= r and (melhor is None or d / r < melhor[0]):
                        melhor = (d / r, (y - by) / r)
                if melhor:
                    alto = melhor[1] / achatar
                    im.putpixel((x, y), tons[0] if alto < -0.45 else tons[1] if alto < 0.35 else tons[2])
        quadros.append(im)
    return quadros


def fumaca():
    r = random.Random(4)
    s = [(0, 0, 13, 0)] + [(i / 9 * math.tau, 17 + r.random() * 3, 8 + r.random() * 3, r.random() * 6) for i in range(9)]
    folha([contornar(q, cor("3a3547", 200)) for q in bolhas(s, [cor("b9b4c9", 215), cor("8b859f", 205), cor("625c78", 200)], 4)], "nuvem.png")


def gosma():
    r = random.Random(9)
    s = [(0, 0, 17, 0)] + [(i / 7 * math.tau, 17 + r.random() * 4, 6 + r.random() * 4, r.random() * 6) for i in range(7)]
    quadros = [contornar(q) for q in bolhas(s, [cor("c8f06a", 235), cor("8ccb3f", 230), cor("5d9a35", 235)], 4, 0.8)]
    for i, q in enumerate(quadros):  # bolhas que estouram
        for k, (x, y) in enumerate(((24, 28), (38, 34), (30, 40), (41, 25))):
            if (i + k) % 4 < 2:
                q.putpixel((x, y), cor("f4ffd0"))
                q.putpixel((x + 1, y), cor("f4ffd0"))
    folha(quadros, "poca.png")


def banana():
    desenho = ["......bb..", ".....yyb..", "....wyy...", "...wyyo...", "..wyyyo...", ".wyyyo....", "byyyo.....", ".bo......."]
    tons = {"b": cor("7a5230"), "y": cor("ffd84a"), "w": cor("fff4a8"), "o": cor("d99a2b")}
    base = Image.new("RGBA", (16, 16))
    for y, l in enumerate(desenho):
        for x, c in enumerate(l):
            if c != ".":
                base.putpixel((x + 3, y + 4), tons[c])
    folha([contornar(base.rotate(90 * i)) for i in range(4)], "banana.png")


def espinhos():
    """Recolhidos, subindo e de pé."""
    quadros = []
    for alto in (0, 4, 11):
        im = Image.new("RGBA", (32, 32))
        for by, bx in ((14, 6), (14, 16), (14, 26), (24, 11), (24, 21)):
            for x in range(-3, 4):
                im.putpixel((bx + x, by + 1), cor("1b1424"))
                im.putpixel((bx + x, by + 2), cor("4a4458"))
            for k in range(alto):
                meio = max(0, round((alto - k) / alto * 2.4) - 1)
                for x in range(-meio, meio + 1):
                    im.putpixel((bx + x, by - k), cor("f4f0ff") if x < 0 or k > alto - 3 else cor("a7a2bd"))
        quadros.append(contornar(im) if alto else im)
    folha(quadros, "espinhos.png")


def mecha():
    """Uma mecha de cabelo que sai do chão, ondula e volta."""
    quadros = []
    for q, alto in enumerate((12, 26, 28, 16)):
        im = Image.new("RGBA", (32, 32))
        for lado, atraso in ((-6, 1.4), (6, 0.7), (0, 0)):
            topo = alto if lado == 0 else alto * 0.7
            for k in range(int(topo)):
                parte = k / topo
                x = 16 + lado * (1 - parte * 0.4) + math.sin(k * 0.32 + q * 1.5 + atraso) * 3.2 * parte
                meio = 2.6 * (1 - parte) + 0.5
                for dx in range(-3, 4):
                    if abs(dx) <= meio:
                        tom = "b98cff" if dx <= -meio + 0.9 and k % 7 < 4 else "5a3f7a" if dx < 1 else "38264f"
                        im.putpixel((max(0, min(31, round(x + dx))), 30 - k), cor(tom))
        quadros.append(contornar(im))
    folha(quadros, "mecha.png")


def digito():
    """Zeros e uns que caem, alternando."""
    glifos = [[".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."], ["..#..", ".##..", "#.#..", "..#..", "..#..", "..#..", "#####"]]
    quadros = []
    for q in range(4):
        im = Image.new("RGBA", (16, 16))
        for y, l in enumerate(glifos[q % 2]):
            for x, c in enumerate(l):
                if c == "#":
                    im.putpixel((x + 5, y + 5), cor("f4fff8") if y < 2 else cor("70f7d6") if y < 5 else cor("2fa893"))
        quadros.append(contornar(im))
    folha(quadros, "digito.png")


def glitch():
    """A casa do chão quebra em faixas deslocadas, com as cores fora do lugar."""
    r = random.Random(404)
    quadros = []
    for forca in (0.6, 1.0, 0.7, 0.3):
        im = Image.new("RGBA", (48, 48))
        y = 6
        while y < 42:
            alto = r.randint(1, 4)
            larg = int((30 + r.randint(-8, 6)) * (0.5 + forca / 2))
            x0 = 24 - larg // 2 + r.randint(-5, 5)
            if r.random() < 0.35 + forca * 0.6:
                tom = r.choice(["70f7d6", "70f7d6", "ff4a9a", "ffcb54", "2b1f45"])
                for yy in range(y, min(42, y + alto)):
                    for x in range(x0, x0 + larg):
                        if 0 <= x < 48 and (x + yy) % 5:
                            im.putpixel((x, yy), cor(tom, 235))
                    for x, t in ((x0 - 2, "ff4a9a"), (x0 - 1, "ff4a9a"), (x0 + larg, "70f7d6"), (x0 + larg + 1, "70f7d6")):
                        if 0 <= x < 48:
                            im.putpixel((x, yy), cor(t))
            y += alto + r.randint(0, 2)
        quadros.append(im)
    folha(quadros, "glitch.png")


mecha(), fumaca(), gosma(), banana(), espinhos(), digito(), glitch()
