"""Cachorro Ouvido (id `peludinho`): folha, retrato, ícone do poder e a corrida de quatro.
As formas do Estouro da Horda ficam em gen_cachorro_formas.py.
Uso: python tools/sprites/gen_cachorro.py [pasta]; sem a pasta, troca a arte do jogo.
"""
import sys
from pathlib import Path

from PIL import Image

from sprite_utils import ROOT, save_png

PAL = {
    "o": "#1b1424",  # contorno, olhos e focinho
    "c": "#e39a48", "d": "#b3672d", "l": "#f8c878",  # pelo caramelo
    "e": "#7c3f28",  # ponta das orelhas
    "i": "#f0a08c",  # dentro da orelha
    "w": "#fff1d6", "s": "#dcc3a2",  # focinho, peito e patas
    "p": "#f08aa8", "t": "#e4546e",  # bochecha e língua
    "g": "#4a9a48", "G": "#2f6a34", "h": "#74c25e",  # lenço: own_cloth
    "y": "#ffcb54", "u": "#d8c4a4", "W": "#ffffff",  # medalha, poeira e brilho
}


def grid(rows, width=16):
    img = Image.new("RGBA", (width, len(rows)))
    for y, row in enumerate(rows):
        assert len(row) == width, (y, row, len(row))
        for x, key in enumerate(row):
            if key != ".":
                img.putpixel((x, y), tuple(int(PAL[key][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
    return img


def swap(rows, changes):
    """Troca pontos de uma grade: {(x, y): tecla}."""
    rows = [list(r) for r in rows]
    for (x, y), key in changes.items():
        rows[y][x] = key
    return ["".join(r) for r in rows]


# Cabeças. A orelha direita de quem olha é a caída; a esquerda fica em pé, ouvindo.
FRONT = [
    ".oo.............",
    "oeeo........ooo.",
    "oeido.oooo.odeeo",
    "odildolllcodceeo",
    "ooddcclwlccccdeo",
    ".oocclcwccccoeeo",
    "..ocolcwccocdoo.",
    "..ocolwwwcocdo..",
    "..opcwooowcpdo..",
    "...odwwowwddo...",
    "....oowtwooo....",
]
FRONT_BLINK = swap(FRONT, {(4, 6): "c", (10, 6): "c"})
FRONT_HURT = swap(FRONT, {(4, 6): "o", (5, 6): "c", (4, 7): "c", (5, 7): "o", (10, 6): "o", (9, 7): "o", (10, 7): "c", (7, 10): "o"})
FRONT_BITE = swap(FRONT, {(5, 5): "o", (9, 5): "o", (5, 9): "W", (9, 9): "W", (6, 9): "t", (8, 9): "t"})
BACK = [
    ".oo.............",
    "oeeo........ooo.",
    "oeddo.oooo.odeeo",
    "odcddolllcodceeo",
    "ooddclllccccddeo",
    ".ooclllccccdoeeo",
    "..ocllcccccddoo.",
    "..occlccccddo...",
    "..occccccdddo...",
    "...odccddddo....",
    "....oooooooo....",
]
SIDE = [
    "..oo............",
    ".oeeo...........",
    ".odeeoooo.......",
    ".oddidolllo.....",
    "..ocdidllcco....",
    "..occddccccco...",
    "..ocdccccowcoo..",
    "..odcccccowwwwo.",
    "..oddccpccwwwoo.",
    "...oddcccwwwwo..",
    "....ooooowtoo...",
]
SIDE_BLINK = swap(SIDE, {(9, 6): "c", (9, 7): "o"})
SIDE_HURT = swap(SIDE, {(9, 6): "o", (8, 7): "o", (9, 7): "c", (11, 9): "o"})
SIDE_BITE = swap(SIDE, {(8, 5): "o", (10, 9): "W", (12, 9): "W", (11, 9): "t", (10, 10): "t"})

# Corpos de 6 linhas, com o lenço no alto. Os pés ficam na última.
FRONT_BODY = {
    "a": ["................", "...oghhhhggo....", "..ocdghyggdco...", "..owodwwwdowo...", "...oocwwcdoo....", "....owo.owo....."],
    "b": ["................", "...oghhhhggo....", "..ocdghyggdco...", "..owodwwwdowo...", "...oocwwcdoo....", "....ooo.owo....."],
    "c": ["................", "...oghhhhggo....", "..ocdghyggdco...", "..owodwwwdowo...", "...oocwwcdoo....", "....owo.ooo....."],
}
BACK_BODY = {
    "a": ["................", "...oghhhgggo....", "..occdgGGddco...", "..owodddddowo...", "...ooddddddo....", "....owo.owo....."],
    "b": ["................", "...oghhhgggo....", "..occdgGGddco...", "..owodddddowo...", "...ooddddddo....", "....ooo.owo....."],
    "c": ["................", "...oghhhgggo....", "..occdgGGddco...", "..owodddddowo...", "...ooddddddo....", "....owo.ooo....."],
}
SIDE_BODY = {
    "a": ["................", "....oghhhggo....", "....odccgyoo....", "....ocdcwwo.....", "....odcowwo.....", "....owwowwo....."],
    "b": ["................", "....oghhhggo....", "....odccgyoo....", "....ocdcwwo.....", "...odcoocwo.....", "...owwo.owwo...."],
    "c": ["................", "....oghhhggo....", "....odccgyoo....", "....ocdcwwo.....", "....oodcwo......", ".....owwwo......"],
}

TAIL = [grid(["..oo", ".owo", "olco", "occo", "odo.", ".o.."], 4), grid([".oo.", ".owo", ".olo", "occo", "odo.", ".o.."], 4),
        grid(["....", "...o", ".oow", "olco", "odo.", ".o.."], 4)]
TAIL_BACK = [grid([".oo..", "owwo.", "olco.", ".occo", ".oddo", "..oo."], 5), grid(["..oo.", ".owwo", ".olco", "occo.", "oddo.", ".oo.."], 5)]

PAW = grid([".oo.", "owwo", "owwo", ".oo."], 4)
CLAWS = grid(["WW....", "..Wy..", "...Wy.", "W...Wy", ".Wy.Wy", "..W.W."], 6)
DUST = grid([".u..", "uu.u", ".uuu"], 4)
SPARK = grid(["y.y", ".W.", "y.y"], 3)


def put(canvas, img, x, y):
    """Cola um pedaço, cortando o que sai do quadro."""
    layer = Image.new("RGBA", canvas.size)
    layer.paste(img, (x, y))
    canvas.alpha_composite(layer)


def compose(view, head, body, hy=0, hx=0, tail=0, by=0):
    out = Image.new("RGBA", (16, 16))
    heads, bodies = {"down": (FRONT, FRONT_BODY), "up": (BACK, BACK_BODY), "side": (SIDE, SIDE_BODY)}[view]
    if view == "down":
        put(out, TAIL[tail], 12, 8 + by)
    elif view == "side":
        put(out, TAIL[tail].transpose(Image.FLIP_LEFT_RIGHT), 1, 9 + by)
    put(out, grid(bodies[body]), 0, 10 + by)
    if view == "up":
        put(out, TAIL_BACK[tail % 2], 6, 10 + by)
    put(out, grid(head or heads), hx, hy)
    return out


def frames(view):
    blink = {"down": FRONT_BLINK, "up": BACK, "side": SIDE_BLINK}[view]
    hurt = {"down": FRONT_HURT, "up": BACK, "side": SIDE_HURT}[view]
    bite = {"down": FRONT_BITE, "up": BACK, "side": SIDE_BITE}[view]
    out = [compose(view, None, "a"), compose(view, blink, "a", hy=1, tail=1)]
    for body, hy, tail in (("b", 0, 1), ("a", 1, 0), ("c", 0, 2), ("a", 1, 0)):
        out.append(compose(view, None, body, hy=hy, tail=tail))
    # Ataque: recolhe, avança com a pata e as garras, volta.
    reach = {"down": ((1, 9), (9, 12), (8, 11)), "up": ((1, 9), (11, 2), (11, 4)), "side": ((3, 10), (12, 10), (10, 11))}[view]
    for i, (px, py) in enumerate(reach):
        frame = compose(view, bite if i == 1 else None, ["a", "b", "a"][i], hy=1 if i == 0 else 0, hx=[-1, 1, 0][i] if view == "side" else 0, tail=i)
        put(frame, PAW, px, py)
        if i == 1:
            put(frame, CLAWS, 10, {"down": 9, "up": 0, "side": 8}[view])
        out.append(frame)
    # Esquiva: corpo baixo, com poeira.
    for i in range(2):
        frame = Image.new("RGBA", (16, 16))
        put(frame, compose(view, blink if i else None, "bc"[i], hy=3, tail=2), 0, 0)
        put(frame, DUST, 0 if i == 0 else 1, 13)
        out.append(frame)
    frame = compose(view, hurt, "b", hy=1, hx=0, tail=2)
    put(frame, SPARK, 13, 0)
    out.append(frame)
    # Caído de lado.
    down = compose(view, hurt, "a", hy=0, tail=2).rotate(90 if view != "up" else -90)
    lying = Image.new("RGBA", (16, 16))
    put(lying, down, 0, 0)
    box = lying.getbbox()
    out.append(Image.new("RGBA", (16, 16)))
    put(out[-1], lying.crop(box), box[0], 16 - (box[3] - box[1]))
    return out


def flip(img):
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def character(folder):
    sheet = Image.new("RGBA", (208, 64))
    side = frames("side")
    for row, line in enumerate([frames("down"), frames("up"), side, [flip(f) for f in side]]):
        for i, frame in enumerate(line):
            sheet.paste(frame, (i * 16, row * 16))
    save_png(sheet, folder / "peludinho.png")


if __name__ == "__main__":
    character(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/characters")
