"""Folhas dos pets: a forma inicial vem do pacote Igarasselva; as outras três
são desenhadas por cima dela. Também gera os acessórios, os pontos da cabeça e
as peças da Casa dos Companheiros.

Uso: python tools/sprites/gen_pets.py [pasta do pacote Igarasselva]
Sem a pasta, refaz só o que sai de assets/pets/<id>.png.
Folha: quadros de 24x24, 8 colunas. Linhas: repouso, marcha, descanso, ataque,
salto, sono, bônus e dano.
"""
import colorsys
import json
import os
import shutil
import sys

from PIL import Image

OUT = "assets/pets"
CELL = 24
ELEMENT = {"fogo": "e8603c", "gelo": "8fd8f0", "natureza": "4f9d4a", "sombra": "7a4bb0", "eletricidade": "f2c230",
           "agua": "3f8fd8", "terra": "a8703c", "luz": "f6e6a0", "caos": "d048a8", "": "d8433f"}
GOLD = (255, 203, 84, 255)
INK = (27, 20, 36, 255)


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def body(frame):
    """Maior mancha ligada do quadro: o bicho, sem o Z do sono e sem as estrelas."""
    px = frame.load()
    left = {(x, y) for y in range(CELL) for x in range(CELL) if px[x, y][3] > 0}
    best = set()
    while left:
        blob, todo = set(), [left.pop()]
        while todo:
            x, y = todo.pop()
            blob.add((x, y))
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in left:
                    left.remove(n)
                    todo.append(n)
        best = max(best, blob, key=len)
    return best


def head(blob):
    """Meio da cabeça: a linha mais alta com pelo menos seis pontos seguidos no centro."""
    middle = (min(x for x, _ in blob) + max(x for x, _ in blob) + 1) // 2
    top = min(y for _, y in blob)
    for y in range(top, CELL):
        if all((x, y) in blob for x in range(middle - 3, middle + 3)):
            return [middle, y]
    return [middle, top]


def form(frame, blob, color, level):
    out = frame.copy()
    px = out.load()
    if level >= 2:  # evolução visual: cor mais viva e pelagem de dois tons
        low = max(y for _, y in blob)
        for x, y in blob:
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if v < .28:
                continue
            h, s = (h + .035) % 1, min(1, s * 1.18)
            v = min(1, v * (.82 if (low - y) < 7 else 1.08))
            px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v)) + (a,)
    mid, top = head(blob)
    neck = min(top + 10, max(y for _, y in blob) - 3)
    row = [x for x in range(CELL) if (x, neck) in blob]
    row = [x for x in row if abs(x - mid) <= 5]
    dark = tuple(c * 2 // 3 for c in color[:3]) + (255,)
    for x in row:
        px[x, neck] = color
    if level >= 1 and row:  # lenço
        for x, y in ((mid - 1, neck + 1), (mid, neck + 1), (mid, neck + 2)):
            if 0 <= y < CELL:
                px[x, y] = dark
    if level >= 2 and row:  # ombreiras
        for x in (row[0], row[-1]):
            for y in (neck - 1, neck):
                px[x, y] = GOLD if level >= 3 else color
    if level >= 3:  # forma máxima: contorno dourado e faíscas
        for x, y in blob:
            if sum(px[x, y][:3]) < 170 and any((x + i, y + j) not in blob for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = (201, 140, 40, 255)
    return out


def sheets(ids):
    points = {}
    for pet, element in ids:
        base = Image.open(f"{OUT}/{pet}.png").convert("RGBA")
        points[pet] = []
        made = [Image.new("RGBA", base.size) for _ in range(3)]
        for i in range(64):
            box = (i % 8 * CELL, i // 8 * CELL)
            frame = base.crop(box + (box[0] + CELL, box[1] + CELL))
            blob = body(frame)
            points[pet].append(head(blob))
            for k in range(3):
                made[k].paste(form(frame, blob, rgb(ELEMENT[element]), k + 1), box)
        for k in range(3):
            made[k].save(f"{OUT}/{pet}_{k + 1}.png")
    with open(f"{OUT}/cabecas.json", "w", newline="\n") as f:
        f.write(json.dumps(points, separators=(",", ":")) + "\n")


ART = {
    "chapeu_palha": (["....kkkkk....", "...kyyyyyk...", "...krrrrrk...", "kkkyyyyyyykkk", "kyyyyyyyyyyyk", ".kkkkkkkkkkk."],
                     {"y": "e8c46a", "r": "c8463c"}),
    "laco": ([".kkk.kkk.", "kpppkpppk", "kppdkdppk", "kpppkpppk", ".kkk.kkk."], {"p": "f07ab0", "d": "b84880"}),
    "flor": ([".kkk.", "kwywk", "kyoyk", "kwywk", ".kkk."], {"w": "f6f0e4", "y": "f6d2e0", "o": "f2b230"}),
    "bone": (["..kkkkkk...", ".kbbbbbbk..", "kbbwwbbbbk.", "kbbbbbbbbkk", "kkkkkkkssssk"], {"b": "3f7fd0", "w": "f6f0e4", "s": "2c5a9c"}),
    "pata": (["....ww..ww....", "....ww..ww....", ".ww.ww..ww.ww.", ".ww........ww.", ".ww..wwww..ww.", "....wwwwww....", "...wwwwwwww...", "...wwwwwwww...", "....ww..ww...."], {"w": "f4e7c9"}),
    "coroa": (["k.k.k.k", "kykykyk", "kyryryk", "kyyyyyk", "kkkkkkk"], {"y": "ffcb54", "r": "d8433f"}),
}


def accessories():
    for name, (rows, colors) in ART.items():
        im = Image.new("RGBA", (max(map(len, rows)), len(rows)))
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c != ".":
                    im.putpixel((x, y), INK if c == "k" else rgb(colors[c]))
        im.save(f"{OUT}/{'' if name == 'pata' else 'acessorio_'}{name}.png")


if __name__ == "__main__":
    pets = [(p["id"], p["element"]) for p in json.load(open("data/pets.json", encoding="utf8"))["entries"]]
    if len(sys.argv) > 1:
        for pet, _ in pets:
            shutil.copy(os.path.join(sys.argv[1], "pets", pet + ".png"), f"{OUT}/{pet}.png")
        shutil.copy(os.path.join(sys.argv[1], "interiores", "casa_pets.png"), f"{OUT}/casa.png")
        shutil.copy(os.path.join(sys.argv[1], "interiores", "arena_pets.png"), f"{OUT}/arena.png")
        shutil.copy("assets/tilesets/igarasselva/companheiros.png", "assets/vila/companheiros.png")
    sheets(pets)
    accessories()
