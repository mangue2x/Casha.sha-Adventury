"""Trilha, masmorra, criaturas e chefe de Igarasselva.

Uso: python tools/sprites/gen_igarasselva.py <pasta do pacote de arte>
O pacote traz a trilha, o Mago, o macaco, os efeitos e o cenário. O resto é
desenhado aqui: as criaturas, o Seu Bugio, os materiais e as peças da masmorra.
"""
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

from sprite_utils import OUTLINE, ROOT, save_png, sheet

PACK = Path(sys.argv[1])
TILES = ROOT / "assets/tilesets/igarasselva"
DUNGEON = ROOT / "assets/masmorras/masmorra_mago"
CYAN, PALE, GOLD = "#6ff7d6", "#d9fff2", "#ffcb54"
DIGITS = {"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"]}


def art(name):
    return Image.open(PACK / name).convert("RGBA")


def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def digit(im, value, x, y, color):
    for j, row in enumerate(DIGITS[value]):
        for i, on in enumerate(row):
            if on == "1" and 0 <= x + i < im.width and 0 <= y + j < im.height:
                im.putpixel((x + i, y + j), rgb(color))


def outlined(im):
    """Contorno escuro em volta do desenho, sem passar da folha."""
    alpha = im.getchannel("A").point(lambda a: 255 if a else 0)
    edge = Image.new("L", im.size)
    for step in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        moved = Image.new("L", im.size)
        moved.paste(alpha, step)
        edge = ImageChops.lighter(edge, moved)
    out = Image.new("RGBA", im.size)
    out.paste(rgb(OUTLINE), mask=edge)
    out.alpha_composite(im)
    return out


# --- Trilha

def trail():
    # A partir da v0.302.0, trilha.json e trilha_chao.png têm ajustes feitos à mão: não rode por cima deles.
    data = json.loads((PACK / "mapas/trilha.json").read_text(encoding="utf-8"))
    save_png(art("mapas/trilha_chao.png"), TILES / "trilha_chao.png")
    pieces = [[o["sprite"], o["x"], o["y"]] for o in data["objetos"]]
    for name in {p[0] for p in pieces} | {"bananas"}:
        if not (TILES / f"{name}.png").exists():
            save_png(art(f"cenario/{name}.png"), TILES / f"{name}.png")
    size = [len(data["tiles"][0]), len(data["tiles"])]
    text = {"size": size, "tiles": ["".join(map(str, row)) for row in data["tiles"]], "pieces": pieces}
    (TILES / "trilha.json").write_text(json.dumps(text, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")
    save_png(art("efeitos/entrada.png"), TILES / "entrada.png")


# --- Criaturas de 16x16: caminhada em quatro quadros e ataque em três

SMALL = {
    "cipoaldo": {"colors": {"g": "#4f9a4a", "G": "#2f6b3f", "l": "#a6d65c", "w": "#f4f1c9", "o": OUTLINE, "k": "#7a2f45", "t": "#8a5a36"},
        "body": [".......ll.......", "......llG.......", ".......G........", ".....gggggg.....", "....glggGggg....",
                 "...glgGgggGgg...", "...gwwgggwwgG...", "...gwogggwogG...", "...ggggGggggG...", "...gGgkkkkggG...",
                 "....gGgggGgG....", ".....GgGggG....."],
        "legs": [(5, "t"), (10, "t")], "arms": "g"},
    "mutucao": {"colors": {"b": "#4b4a63", "B": "#33304a", "r": "#e2405a", "R": "#ff9c8f", "y": "#e8b64c", "w": "#bfe9ee", "s": "#f4f1c9"},
        "body": ["................", "................", ".....b....b.....", "......b..b......", "....rrrbbrrr....",
                 "....rRrbbrRr....", "....rrrbbrrr....", ".....bbbbbb.....", ".....yyyyyy.....", ".....BBBBBB.....",
                 "......yyyy......", ".......BB......."],
        "legs": [(6, "B"), (9, "B")], "wings": "w", "sting": "s"},
    "jacarelho": {"colors": {"g": "#5f8f3f", "G": "#3f6637", "l": "#a9c65a", "w": "#f4f1c9", "o": OUTLINE, "e": "#ffcb54"},
        "body": ["................", "................", "................", "......GG........", "....GgeogG......",
                 "...Ggggggggggg..", "...gggggggggggg.", "...gggwgwgwgwg..", "..Gggggllllll...", "..Ggggllllg.....",
                 ".GGgggllllg.....", "GG.gGgllgg......"],
        "legs": [(4, "G"), (8, "G")], "jaw": True},
    "zerildo": {"colors": {"c": "#3fd6b4", "C": "#1f8f86", "l": "#c9fff0", "o": OUTLINE, "m": "#7a2f86"},
        "body": ["................", ".....cccccc.....", "....clcccccC....", "...clc....ccC...", "...cc......cC...",
                 "...cc.l..l.cC...", "...cc.o..o.cC...", "...cc......cC...", "...cc..mm..cC...", "...ccc....ccC...",
                 "....cccccccC....", ".....CCCCCC....."],
        "legs": [(5, "C"), (10, "C")], "hollow": "#241a3a"},
    "umbelino": {"colors": {"p": "#9a62e0", "P": "#5f3a9c", "l": "#e2c6ff", "o": OUTLINE, "w": "#f4f1ff", "m": "#3a1f55"},
        "body": ["................", "......lppP......", ".....lpppP......", "....lppppP......", "....pppppP......",
                 "....P.wowoP.....", "......pppP......", "......pmmP......", "......pppP......", "......pppP......",
                 "....pppppppP....", "....PPPPPPPP...."],
        "legs": [(5, "P"), (9, "P")]},
}


def small(spec, frame):
    attack, phase = frame >= 4, (frame - 4 if frame >= 4 else frame)
    col = {k: rgb(v) for k, v in spec["colors"].items()}
    im = Image.new("RGBA", (16, 16))

    def put(x, y, key):
        if 0 <= x < 16 and 0 <= y < 16:
            im.putpixel((x, y), col[key])
    bob = phase % 2 if not attack else [1, -1, 0][phase]
    dx = [-1, 1, 0][phase] if attack else 0
    if "wings" in spec:  # as asas batem atrás do corpo
        lift = [0, 3, 0, 3][phase] if not attack else [0, 3, 1][phase]
        for side in (-1, 1):
            for i in range(5):
                for j in range(3 if i else 2):
                    put(8 + (side < 0) * -1 + side * (2 + i) + dx, 5 + bob + j + (lift if i > 1 else lift // 2) - i // 2, "w")
    if "hollow" in spec:
        ImageDraw.Draw(im).rectangle((5 + dx, 4 + bob, 10 + dx, 9 + bob), fill=rgb(spec["hollow"]))
    for y, row in enumerate(spec["body"]):
        for x, c in enumerate(row):
            if c != ".":
                put(x + dx, y + bob + 1, c)
    for i, (x, c) in enumerate(spec["legs"]):
        up = 1 if (phase + i * 2) % 4 == 1 and not attack else 0
        for y in range(13, 15 - up):
            put(x + dx, y, c)
            put(x + 1 + dx, y, c)
    if "arms" in spec:  # cipós que balançam e chicoteiam
        for i in range(4):
            reach = i if attack and phase == 1 else i // 2
            put(12 + reach + dx, 8 + bob + (i if not (attack and phase == 1) else 0), "g")
            put(3 - i // 2 + dx, 8 + bob + i, "G")
    if spec.get("jaw") and attack and phase == 1:  # boca aberta
        for x in range(8, 15):
            put(x + dx, 7 + bob, "o")
            put(x + dx, 9 + bob, "l")
    if "sting" in spec:
        for i in range(3 if attack and phase == 1 else 1):
            put(8 + dx, 13 + bob + i, "s")
    return outlined(im)


def bugio(frame):
    """Seu Bugio, o subchefe: um bugio ruivo com pedaços que não carregaram."""
    attack, phase = frame >= 4, (frame - 4 if frame >= 4 else frame)
    fur, dark, light, face = "#a8502f", "#74321f", "#d98a4a", "#4a2c33"
    im = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(im)
    bob = phase % 2 if not attack else [1, -1, 0][phase]
    step = [0, 1, 0, -1][phase] if not attack else 0
    d.arc((1, 10 + bob, 11, 26 + bob), 80, 260, fill=dark, width=2)  # rabo
    d.rectangle((9, 26, 13, 29 - max(0, step)), fill=dark)
    d.rectangle((18, 26, 22, 29 - max(0, -step)), fill=dark)
    d.ellipse((7, 13 + bob, 24, 28), fill=fur)
    d.ellipse((11, 17 + bob, 20, 27), fill=light)
    if attack and phase == 1:  # braços para o alto
        for x in (4, 24):
            d.rectangle((x, 6, x + 3, 17), fill=fur)
            d.rectangle((x, 4, x + 3, 7), fill=face)
    else:
        for x, s in ((4, step), (24, -step)):
            d.rectangle((x, 15 + bob + s, x + 3, 24 + s), fill=fur)
            d.rectangle((x, 24 + s, x + 3, 26 + s), fill=face)
    d.ellipse((7, 2 + bob, 24, 18 + bob), fill=fur)
    d.ellipse((9, 10 + bob, 22, 20 + bob), fill=dark)  # barba
    d.ellipse((10, 5 + bob, 21, 15 + bob), fill=face)
    for x in (12, 18):
        d.rectangle((x, 8 + bob, x + 1, 10 + bob), fill=CYAN)
        im.putpixel((x, 8 + bob), rgb(PALE))
    if attack:  # o urro
        d.ellipse((13, 12 + bob, 18, 17 + bob), fill="#1b1424")
        d.rectangle((14, 15 + bob, 17, 16 + bob), fill="#e2405a")
    else:
        d.line((13, 13 + bob, 18, 13 + bob), fill="#1b1424")
    d.line((9, 3 + bob, 14, 2 + bob), fill=light)
    im = outlined(im)
    rnd = random.Random(frame * 7 + 3)  # blocos fora do lugar
    for color in (CYAN, "#9a62e0", CYAN):
        x, y = rnd.choice([(6, 14), (21, 22), (8, 4), (20, 3), (10, 24), (23, 16)])
        ImageDraw.Draw(im).rectangle((x, y + bob, x + 2, y + 1 + bob), fill=color)
    return im


def from_pack(name, size, walk, strike):
    """Sete quadros tirados das linhas de caminhada e de ataque do pacote."""
    src = art(name)
    return [src.crop((c * size, r * size, (c + 1) * size, (r + 1) * size)) for r, c in walk + strike]


def binary(frame):
    """O macaco da masmorra tem pelo roxo e olhos acesos, para não parecer um pet."""
    out = frame.copy()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = out.getpixel((x, y))
            if not a:
                continue
            light = (r + g + b) / 3
            if r > b + 20 and light < 150:  # pelo
                out.putpixel((x, y), (int(light * 0.95), int(light * 0.72), min(255, int(light * 1.7)), a))
            elif r > b and light >= 150:    # cara
                out.putpixel((x, y), (int(r * 0.72), min(255, int(g * 1.05)), min(255, int(b * 1.35)), a))
    return out


def creatures():
    made = {name: [small(spec, i) for i in range(7)] for name, spec in SMALL.items()}
    made["seu_bugio"] = [bugio(i) for i in range(7)]
    made["mago"] = from_pack("atores/mago.png", 32, [(1, 0), (1, 2), (1, 4), (1, 6)], [(2, 0), (2, 2), (2, 5)])
    made["macaco_binario"] = [binary(f) for f in from_pack("pets/macaco.png", 24, [(1, 0), (1, 2), (1, 4), (1, 6)], [(3, 1), (3, 2), (3, 3)])]
    for name, frames in made.items():
        save_png(sheet(frames, frames[0].size, 7), ROOT / f"assets/creatures/{name}.png")


# --- Masmorra

def stone(value, size=16):
    return art("cenario/terrenos.png").crop((value * 16, 0, value * 16 + 16, 16)).resize((size, size), 0)


def floor():
    masks = json.loads((ROOT / "assets/tilesets/ardor/manifest.json").read_text(encoding="utf-8"))["masks"]
    out = Image.new("RGBA", (128, 112))
    rnd = random.Random(4)
    for i, mask in enumerate(masks):
        tile = stone(5 if rnd.random() < 0.6 else 6)
        d = ImageDraw.Draw(tile)
        dark, rim = "#1d1530", "#7d63ac"
        sides = [(1, (0, 0, 15, 0), (0, 1, 15, 1)), (4, (15, 0, 15, 15), (14, 0, 14, 15)),
                 (16, (0, 15, 15, 15), (0, 14, 15, 14)), (64, (0, 0, 0, 15), (1, 0, 1, 15))]
        open_sides = [side for side in sides if not mask & side[0]]
        for _bit, _line, inner in open_sides:
            d.line(inner, fill=rim)
        for _bit, line, _inner in open_sides:
            d.line(line, fill=dark)
        for bit, both, spot in ((2, 5, (14, 0, 15, 1)), (8, 20, (14, 14, 15, 15)), (32, 80, (0, 14, 1, 15)), (128, 65, (0, 0, 1, 1))):
            if mask & both == both and not mask & bit:
                d.rectangle(spot, fill=dark)
        out.paste(tile, (i % 8 * 16, i // 8 * 16))
    for i in range(3):
        tile = stone(6 if i == 1 else 5)
        if i < 2:
            digit(tile, str(i), 6, 5, "#3f8f96")
        else:
            ImageDraw.Draw(tile).line((3, 4, 7, 8, 6, 11, 10, 13), fill="#1d1530")
        out.paste(tile, (i * 16, 96))
    return out


def dungeon():
    save = lambda im, name: save_png(im, DUNGEON / f"{name}.png")
    save(floor(), "piso")
    tree = art("cenario/arvore2.png")  # a mata azul fecha as salas
    for name, x in (("parede_topo", 10), ("parede_topo_2", 24)):
        top = Image.new("RGBA", (16, 16), rgb("#1f2a4d"))
        top.alpha_composite(tree.crop((x, 14, x + 16, 30)))
        save(top, name)
    for name, marks in (("parede_frente", ""), ("parede_frente_2", "01")):
        im = Image.new("RGBA", (16, 16), rgb("#5b6078"))
        d = ImageDraw.Draw(im)
        d.rectangle((0, 0, 15, 2), fill="#3c8f5c")
        for x in (1, 5, 6, 11, 14):
            im.putpixel((x, 3), rgb("#3c8f5c"))
        d.line((0, 8, 15, 8), fill="#3b3f58")
        for x, y in ((4, 3), (11, 3), (8, 9), (1, 9)):
            d.line((x, y + 1, x, y + 4), fill="#3b3f58")
        d.rectangle((0, 14, 15, 15), fill="#2a2740")
        if marks:
            d.rectangle((3, 5, 12, 11), fill="#2a2740")
            digit(im, "0", 4, 6, CYAN)
            digit(im, "1", 9, 6, CYAN)
        save(im, name)
    gate = Image.new("RGBA", (16, 16), rgb("#241a3a"))
    for x, column in ((1, "01"), (6, "10"), (11, "01")):
        for y, value in ((1, column[0]), (9, column[1])):
            digit(gate, value, x, y, CYAN if (x + y) % 2 else GOLD)
    ImageDraw.Draw(gate).line((0, 7, 15, 7), fill="#9a62e0")
    save(gate, "porta_fechada")
    lights = []
    for i in range(4):  # cristal que respira
        im = Image.new("RGBA", (16, 16))
        d = ImageDraw.Draw(im)
        tone = ["#7b4fd0", "#9a62e0", "#c08cff", "#9a62e0"][i]
        d.polygon([(8, 1), (11, 6), (10, 13), (6, 13), (5, 6)], fill=tone)
        d.polygon([(4, 7), (5, 13), (2, 13)], fill="#5f3a9c")
        d.polygon([(12, 8), (14, 13), (11, 13)], fill="#5f3a9c")
        d.line((7, 4, 7, 11), fill=[tone, "#c9fff0", "#ffffff", "#c9fff0"][i])
        lights.append(outlined(im))
    save(sheet(lights, (16, 16), 4), "luz")
    things = []
    shard = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(shard)
    d.polygon([(5, 5), (8, 13), (3, 13)], fill="#9a62e0")
    d.polygon([(10, 8), (13, 13), (8, 13)], fill="#6b45b8")
    d.line((5, 7, 5, 11), fill="#e2c6ff")
    things.append(outlined(shard))
    post = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(post)
    d.rectangle((4, 5, 11, 14), fill="#6b7088")
    d.rectangle((3, 3, 12, 5), fill="#3c8f5c")
    d.rectangle((4, 7, 11, 12), fill="#33304a")
    digit(post, "1", 6, 7, CYAN)
    things.append(outlined(post))
    screen = Image.new("RGBA", (16, 16))  # um terminal antigo, sem dono
    d = ImageDraw.Draw(screen)
    d.rectangle((2, 4, 13, 12), fill="#b9b08f")
    d.rectangle((4, 5, 11, 10), fill="#173a3a")
    d.line((5, 7, 8, 7), fill=CYAN)
    d.line((5, 9, 6, 9), fill=CYAN)
    d.rectangle((4, 13, 11, 14), fill="#8b8469")
    things.append(outlined(screen))
    save(sheet(things, (16, 16), 3), "objetos")
    # O círculo de zeros e uns da arena, no tamanho da sala do chefe.
    big = art("mapas/masmorra_chao.png").crop((156, 60, 356, 260))
    arena = Image.new("RGBA", (112, 112))
    d = ImageDraw.Draw(arena)
    d.ellipse((0, 0, 111, 111), fill=big.getpixel((100, 100)), outline="#1d1530", width=2)
    d.ellipse((3, 3, 108, 108), outline="#7d63ac", width=1)
    d.ellipse((16, 16, 95, 95), outline="#7d63ac", width=1)
    d.ellipse((17, 17, 94, 94), outline="#1d1530", width=1)
    for i in range(16):
        a = math.tau * i / 16
        digit(arena, str(i % 2), round(55 + 46 * math.cos(a)) - 1, round(55 + 46 * math.sin(a)) - 2, CYAN)
    save(arena, "arena")


# --- Efeitos do Mago e materiais

def effects():
    for name in ("aviso", "zero_um", "pulso", "portal"):
        save_png(art(f"efeitos/{name}.png"), ROOT / f"assets/masmorras/masmorra_mago/{name}.png")


def materials():
    byte = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(byte)
    d.rectangle((3, 3, 12, 12), fill="#33304a")
    d.rectangle((4, 4, 11, 11), fill="#1f8f86")
    digit(byte, "0", 5, 5, PALE)
    digit(byte, "1", 9, 6, GOLD)
    for i in (4, 7, 10):
        for x, y in ((i, 2), (i, 13), (2, i), (13, i)):
            byte.putpixel((x, y), rgb(GOLD))
    lens = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(lens)
    d.ellipse((2, 2, 11, 11), fill="#33304a")
    d.ellipse((3, 3, 10, 10), fill="#6fd8f7")
    d.line((5, 5, 7, 4), fill="#ffffff")
    d.line((10, 10, 13, 13), fill="#9a62e0", width=2)
    source = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(source)
    d.polygon([(8, 1), (14, 6), (11, 14), (5, 14), (2, 6)], fill="#9a62e0")
    d.polygon([(8, 3), (12, 7), (10, 12), (6, 12), (4, 7)], fill="#33205c")
    digit(source, "0", 5, 6, CYAN)
    digit(source, "1", 9, 6, GOLD)
    for name, im in (("byte_perdido", byte), ("lente_do_mago", lens), ("codigo_fonte", source)):
        save_png(outlined(im), ROOT / f"assets/materials/{name}.png")


trail()
creatures()
dungeon()
effects()
materials()
