#!/usr/bin/env python3
"""Desenha os três sacerdotes de Igarasselva e o aventureiro do acampamento.

Uso: python tools/sprites/gen_sacerdotes.py [PASTA_DE_SAIDA]
Para cada um: folha 96x64 (baixo, cima, direita, esquerda; 2 quadros parados e 4
andando), gesto 32x64 (2 quadros por direção) e retrato 32x32.
"""
import os, sys
from PIL import Image, ImageDraw
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/characters/npcs"
DIRS = ["down", "up", "right"]
BASE = {"O": "#1b1424", "E": "#1b1424", "P": "#f08aa8", "W": "#f6f1e4", "w": "#cfc6c4", "B": "#3a64c8", "b": "#263f8a", "G": "#f2c84a", "g": "#b98528",
        "L": "#8ad46a", "l": "#4a9a48", "Y": "#d8efff"}
WHO = {
    "amaro": {"S": "#d99560", "s": "#a8683c", "H": "#7a4a2a", "h": "#55311b"},
    "luzia": {"S": "#8f5634", "s": "#6a3a22", "H": "#f6f1e4", "h": "#5e8ae8"},
    "bento": {"S": "#f2c08f", "s": "#d08f5f", "H": "#b4aec8", "h": "#8a84a4"},
    "davi": {"S": "#d99560", "s": "#a8683c", "H": "#3a3148", "h": "#241d30", "W": "#4a9a48", "w": "#2f6a34", "B": "#8a6a3a", "b": "#5e4526"},
}
# linhas 0 a 12: cabeça e tronco, que balançam; 13 a 15: barra da roupa e pés
ART = {
 "amaro": {
  "down": ["................", "....OOOOOOOO....", "...OHHHHHHHHO...", "..OHHHHHHHHHHO..", "..OHHSSSSSSHHO..", "..OHSSSSSSSSHO..", "..OSSESSSSESSO..", "..OSSESSSSESSO..",
           "...OSPSSSSPSO...", "....OOSSSSOO....", "...OWBBWWBBWO...", "..OWWGBWWBGWWO..", "..OSWWBWWBWWSO..", "...OWWGBBGWWO...", "...OWWBWWBWWO...", "...OOOOOOOOOO..."],
  "up": ["................", "....OOOOOOOO....", "...OHHHHHHHHO...", "..OHHHHHHHHHHO..", "..OHHHHHHHHHHO..", "..OHHHHHHHHHHO..", "..OHhHHHHHHhHO..", "..OShHHHHHHhSO..",
         "...OShhhhhhSO...", "....OOSSSSOO....", "...OWBBBBBBWO...", "..OWWGBBBBGWWO..", "..OSWWWWWWWWSO..", "...OWWWWWWWWO...", "...OWWWwwWWWO...", "...OOOOOOOOOO..."],
  "right": ["................", "....OOOOOOO.....", "...OHHHHHHHO....", "..OHHHHHHHHHO...", "..OHHHHSSSSSO...", "..OHHHSSSSSSO...", "..OHHSSSSESSO...", "..OhHSSSSESSO...",
            "...OhSSSSPSO....", "....OOSSSOO.....", "....OWWBBWO.....", "...OWWWGBWO.....", "...OWWSSBWO.....", "...OWWWWGWO.....", "...OwWWWBWWO....", "...OOOOOOOOO...."]},
 "luzia": {
  "down": ["................", "....OOOOOOOO....", "...OHHHHHHHHO...", "..OHHHHHHHHHHO..", "..OHhhhhhhhhHO..", "..OHSSSSSSSSHO..", "..OHSESSSSESHO..", "..OHSESSSSESHO..",
           "..OHSPSSSSPSHO..", "...OHOSSSSOHO...", "...OWWBWWBllO...", "..OSSOWWWlOSSO..", "..OSSOWWlWOLLO..", "...OOBWlWBlLLO..", "...OWWWWWWWOO...", "...OOOOOOOOOO..."],
  "up": ["................", "....OOOOOOOO....", "...OHHHHHHHHO...", "..OHHHHHHHHHHO..", "..OHhhhhhhhhHO..", "..OHHHHHHHHHHO..", "..OHHHHHHHHHHO..", "..OHHHHHHHHHHO..",
         "..OHwHHHHHHwHO..", "...OwHHHHHHwO...", "...OWwHHHHwlO...", "..OSSOwwwlOSSO..", "..OSSOWWlWOSSO..", "..OLLlWlWWWOO...", "...OLWWWWWWO....", "...OOOOOOOOOO..."],
  "right": ["................", "....OOOOOOO.....", "...OHHHHHHHO....", "..OHHHHHHHHHO...", "..OHHHhhhhhhO...", "..OHHHSSSSSSO...", "..OHHSSSSESSO...", "..OHHSSSSESSO...",
            "..OHHSSSSPSO....", "..OwHOSSSOO.....", "...OwWWlBWO.....", "...OWWSSOWO.....", "...OLlSSOWO.....", "...OLLlWWBO.....", "...OOlWWWWWO....", "...OOOOOOOOO...."]},
 "bento": {
  "down": ["................", "....OOOOOOOO....", "...OSSSSSSSSO...", "..OSSSSSSSSSSO..", "..OHSSSSSSSSHO..", "..OHOOOSSOOOHO..", "..OSOYEOOEYOSO..", "..OSOYEOOEYOSO..",
           "..OSSOOSSOOSSO..", "...OOHHHHHHOO...", "...OBWWHHWWBO...", "..OWBOOOOOOBWO..", "..OSObBBBBbOSO..", "...OObBGGBbOO...", "...OWOOOOOOWO...", "...OOOOOOOOOO..."],
  "up": ["................", "....OOOOOOOO....", "...OSSSSSSSSO...", "..OSSSSSSSSSSO..", "..OHSSSSSSSSHO..", "..OHHSSSSSSHHO..", "..OHHHHHHHHHHO..", "..OSHHHHHHHHSO..",
         "...OShhhhhhSO...", "....OOSSSSOO....", "...OBBWWWWBBO...", "..OWWBWWWWBWWO..", "..OSWWBBBBWWSO..", "...OWWWWWWWWO...", "...OBWBWWBWBO...", "...OOOOOOOOOO..."],
  "right": ["................", "....OOOOOOO.....", "...OSSSSSSSO....", "..OSSSSSSSSSO...", "..OHHSSSSSSSO...", "..OHHHSSOOOOO...", "..OHHOOOOYEYO...", "..OSHSSSOYEYO...",
            "...OhSSSSOOO....", "....OOHHHHO.....", "....OWBBHO......", "...OWWWOOOO.....", "...OWWSObBBO....", "...OWWWObBGO....", "...OBWBOOOOO....", "...OOOOOOOOO...."]},
 "davi": {
  "down": ["................", "....OOOOOOOO....", "...OHHHHHHHHO...", "..OHHHHHHHHHHO..", "..OYYYYYYYYYYO..", "..OHSSSSSSSYHO..", "..OSSESSSSESSO..", "..OSSESSSSESSO..",
           "...OSPSSSSPSO...", "....OOSSSSOO....", "...OWWBWWWBWO...", "..OWWOBWWBOWWO..", "..OSSOWBBWOSSO..", "...OObBGBBbOO...", "...OBBBOOBBBO...", "...OOOOOOOOOO..."],
  "up": ["................", "....OOOOOOOO....", "...OHHHHHHHHO...", "..OHHHHHHHHHHO..", "..OYYYYYYYYYYO..", "..OHHHHHHHHHHO..", "..OHhHHHHHHhHO..", "..OShHHHHHHhSO..",
         "...OShhhhhhSO...", "....OOSSSSOO....", "...OWbBBBBbWO...", "..OWWOBBBBOWWO..", "..OSSObBBbOSSO..", "...OObBBBBbOO...", "...OBBBOOBBBO...", "...OOOOOOOOOO..."],
  "right": ["................", "....OOOOOOO.....", "...OHHHHHHHO....", "..OHHHHHHHHHO...", "..OYYYYYYYYYO...", "..OHHYSSSSSSO...", "..OHHSSSSESSO...", "..OhHSSSSESSO...",
            "...OhSSSSPSO....", "....OOSSSOO.....", "...ObWWBWO......", "..OBbWWWBO......", "..OBbSSWWO......", "...OObBBGO......", "....OBBBBBO.....", "....OOOOOOO....."]},
}
# O gesto: [direção: {quadro: [(linha, coluna, texto)]}], por cima do quadro parado
KEY = [(4, 13, "GG"), (5, 13, "GG"), (6, 13, "g."), (7, 13, "gG"), (8, 13, "g.")]
HERB = [(5, 13, "L.L"), (6, 13, "LlL"), (7, 13, ".l."), (8, 13, ".l.")]
def lift(what, dy): return [(r + dy, c, t) for r, c, t in what]
ARM = [(9, 12, "OO."), (10, 12, "SSO"), (11, 11, "SSO"), (12, 12, "O..")]
GESTURE = {
 "amaro": lambda d, f: ARM + lift(KEY, 1 - f),
 "luzia": lambda d, f: ARM + lift(HERB, 1 - f),
 "bento": lambda d, f: {"down": [(10 - f, 3, "OOOOOOOOOO"), (11 - f, 3, "OBBWWWWBBO"), (12 - f, 3, "OBWwWWwWBO"), (13 - f, 3, "OBBBBBBBBO"), (14 - f, 3, "OOOOOOOOOO")],
                        "right": [(10 - f, 8, "OOOOOO"), (11 - f, 8, "OWWwBO"), (12 - f, 8, "OWwWBO"), (13 - f, 8, "OOOOOO")], "up": [(11 - f, 2, "OB"), (11 - f, 12, "BO"), (12 - f, 2, "OB"), (12 - f, 12, "BO")]}[d],
 "davi": lambda d, f: ARM + lift([(6, 13, "OO"), (7, 13, "SS"), (8, 13, "SS")], 1 - f),
}

def paint(rows, pal):
    im = Image.new("RGBA", (16, 16)); px = im.load()
    for y, row in enumerate(rows):
        assert len(row) == 16, (row, len(row))
        for x, ch in enumerate(row):
            if ch != ".": px[x, y] = tuple(int(pal[ch][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    return im

def pose(rows, dy, step):
    top, low = [list(r) for r in rows[:13]], [list(r) for r in rows[13:]]
    if dy: top = [["."] * 16] + top[:-1] if dy > 0 else top[1:] + [top[-1]]
    if step:  # um pé à frente: a barra abre de um lado
        cols = [i for i, c in enumerate(low[2]) if c != "."]
        a, b = min(cols), max(cols)
        mid = (a + b) // 2
        for x in range(a, b + 1):
            if (x <= mid) == (step < 0): low[2][x] = "."
            if (x <= mid) == (step < 0): low[1][x] = "O"
    return ["".join(r) for r in top + low]

def over(rows, marks):
    g = [list(r) for r in rows]
    for r, c, text in marks:
        for i, ch in enumerate(text):
            if ch != "." and 0 <= r < 16 and c + i < 16: g[r][c + i] = ch
    return ["".join(r) for r in g]

def flip(im): return im.transpose(Image.FLIP_LEFT_RIGHT)

def portrait(who, pal):
    im = Image.new("RGBA", (32, 32)); d = ImageDraw.Draw(im); O = pal["O"]
    # ombros
    d.ellipse((2, 24, 29, 44), fill=pal["W"], outline=O)
    if who == "amaro":
        d.polygon([(8, 25), (12, 25), (14, 31), (9, 31)], fill=pal["B"], outline=pal["b"]); d.polygon([(23, 25), (19, 25), (17, 31), (22, 31)], fill=pal["B"], outline=pal["b"])
        d.point([(11, 28), (20, 28)], fill=pal["G"]); d.rectangle((14, 25, 17, 27), fill=pal["w"])
    if who == "luzia": d.line((6, 25, 22, 31), fill=pal["l"], width=2)
    if who == "bento": d.line((7, 25, 13, 31), fill=pal["B"], width=2); d.line((24, 25, 18, 31), fill=pal["B"], width=2)
    if who == "davi": d.line((8, 25, 11, 31), fill=pal["b"], width=3); d.line((23, 25, 20, 31), fill=pal["b"], width=3)
    if who in ("amaro", "davi"): d.ellipse((4, 1, 27, 24), fill=pal["H"], outline=O)
    if who == "luzia": d.ellipse((3, 1, 28, 29), fill=pal["H"], outline=O); d.arc((3, 1, 28, 29), 20, 160, fill=pal["w"])
    # rosto e orelhas
    if who != "luzia":
        for x in (3, 25): d.ellipse((x, 13, x + 4, 18), fill=pal["S"], outline=O)
    d.ellipse((6, 5, 25, 26), fill=pal["S"], outline=pal["s"] if who != "bento" else O)
    d.arc((7, 6, 24, 25), 30, 150, fill=pal["s"])
    if who == "amaro":
        d.pieslice((5, 2, 26, 18), 180, 360, fill=pal["H"]); d.polygon([(8, 11), (12, 9), (22, 11), (22, 13), (17, 11), (10, 13)], fill=pal["S"]); d.line((9, 5, 15, 3), fill="#a06a3e")
    if who == "davi":
        d.pieslice((5, 2, 26, 18), 180, 360, fill=pal["H"]); d.rectangle((6, 9, 25, 11), fill=pal["Y"]); d.line((6, 11, 25, 11), fill="#a9c4d8"); d.rectangle((20, 9, 22, 10), fill="#d24a4a")
    if who == "luzia":
        d.arc((6, 4, 25, 25), 190, 350, fill=pal["h"], width=2); d.line((9, 4, 21, 4), fill="#ffffff")
    if who == "bento":
        d.rectangle((6, 12, 7, 18), fill=pal["H"]); d.rectangle((24, 12, 25, 18), fill=pal["H"]); d.line((11, 8, 15, 7), fill="#ffe0b8")
    # olhos, faces e boca
    for x in (10, 19):
        d.rectangle((x, 14, x + 2, 17), fill=pal["E"]); d.point((x + 2, 14), fill="#ffffff")
        d.line((x - 1, 12, x + 2, 12 if who != "davi" else 12), fill=pal["h"] if who != "luzia" else pal["s"])
    d.line((8, 19, 9, 19), fill=pal["P"]); d.line((22, 19, 23, 19), fill=pal["P"])
    d.line((14, 21, 17, 21), fill="#7a3428"); d.point((15, 18), fill=pal["s"]); d.point((16, 18), fill=pal["s"])
    if who == "bento":
        for x in (7, 17): d.ellipse((x, 12, x + 8, 20), outline=O)
        d.line((15, 15, 17, 15), fill=O); d.point([(9, 14), (19, 14)], fill="#ffffff")
        d.polygon([(10, 22), (21, 22), (18, 28), (13, 28)], fill=pal["H"]); d.line((14, 23, 17, 23), fill="#7a3428")
    return im

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for who, own in WHO.items():
        pal = {**BASE, **own}
        body, act = Image.new("RGBA", (96, 64)), Image.new("RGBA", (32, 64))
        for row, way in enumerate(["down", "up", "right", "left"]):
            d = "right" if way == "left" else way
            rows = ART[who][d]
            frames = [paint(pose(rows, dy, st), pal) for dy, st in ((0, 0), (1, 0), (0, 0), (-1, -1), (0, 0), (-1, 1))]
            acts = [paint(over(rows, GESTURE[who](d, f)), pal) for f in (0, 1)]
            for i, f in enumerate(frames): body.paste(flip(f) if way == "left" else f, (i * 16, row * 16))
            for i, f in enumerate(acts): act.paste(flip(f) if way == "left" else f, (i * 16, row * 16))
        name = {"amaro": "padre_amaro", "luzia": "irma_luzia", "bento": "irmao_bento", "davi": "davi"}[who]
        body.save(f"{OUT}/{name}.png"); act.save(f"{OUT}/{name}_gesto.png"); portrait(who, pal).save(f"{OUT}/{name}_retrato.png")
