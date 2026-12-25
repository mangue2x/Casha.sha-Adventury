"""Mobs que anunciam os chefes: folhas de 112x16 (7 quadros de 16x16).

Quadros 0 a 3: andar. 4 a 6: atacar (preparo, golpe, volta). É o mesmo formato de
assets/creatures/, então cada folha entra no jogo sem mudar código de desenho.
    python tools/sprites/gen_mobs_chefes.py [pasta de saída]

Os corpos caídos saem de tools/sprites/modelo02/gerar.py, como os das outras criaturas.
"""
import sys
from pathlib import Path

from PIL import Image

OUTLINE = "#1b1424"


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def px(*items):
    """Pontos soltos: (x, y, chave) ou (x, y, largura, chave)."""
    out = []
    for it in items:
        if len(it) == 3:
            out.append(it)
        else:
            out += [(it[0] + i, it[1], it[3]) for i in range(it[2])]
    return out


# top: linha em que o corpo começa. legs: (x, cor), pés de 2x2 nas linhas 13 e 14.
# extra[quadro]: pontos presos ao corpo. free[quadro]: pontos soltos, sem balanço nem contorno.
# face[quadro]: troca de pontos do rosto. "_" apaga.
MOBS = {}

# ---------------------------------------------------------------- Renato: fumaça
MOBS["cigarrito"] = {
    "colors": {"w": "#f4ecda", "W": "#cdbfae", "f": "#e2964a", "F": "#b3642e", "s": "#f5c06e", "e": "#ff6a2b",
               "y": "#ffd36a", "a": "#8d8798", "A": "#625c70", "o": OUTLINE, "g": "#bdb8c9", "G": "#e6e2ee", "r": "#e58f86"},
    "top": 2,
    "body": ["......aaaA......", ".....eyeeye.....", ".....wwwwwW.....", ".....wwwwwW.....", ".....wowwoW.....", ".....wowwoW.....",
             ".....rwwwwr.....", ".....wwoowW.....", ".....fsfffF.....", ".....fffsfF.....", ".....fsfffF....."],
    "legs": [(5, "F"), (9, "F")],
    "extra": {0: px((4, 8, "W"), (3, 9, "W"), (11, 8, "W"), (12, 9, "W")), 1: px((4, 8, "W"), (3, 7, "W"), (11, 8, "W"), (12, 9, "W")),
              2: px((4, 8, "W"), (3, 9, "W"), (11, 8, "W"), (12, 9, "W")), 3: px((4, 8, "W"), (3, 9, "W"), (11, 8, "W"), (12, 7, "W")),
              4: px((4, 8, "W"), (3, 7, "W"), (11, 8, "W"), (12, 7, "W"), (6, 2, 4, "y")),
              5: px((4, 8, "W"), (3, 9, "W"), (11, 8, "W"), (12, 8, "W"), (7, 9, 2, "o"), (7, 10, 2, "o")),
              6: px((4, 8, "W"), (3, 9, "W"), (11, 8, "W"), (12, 9, "W"))},
    "free": {0: px((8, 1, "g")), 1: px((9, 1, "g"), (8, 0, "G")), 2: px((7, 1, "g"), (8, 0, "g")), 3: px((7, 0, "G")),
             4: px((7, 0, 2, "y")), 5: px((13, 8, "G"), (14, 7, 2, "G"), (14, 8, 2, "g"), (14, 9, 2, "G"), (13, 10, "g")), 6: px((15, 7, "g"), (14, 9, "g"))},
}
MOBS["beque_lerdo"] = {
    "colors": {"w": "#efe2bf", "W": "#c9b48a", "l": "#fff6dc", "v": "#6fa546", "V": "#3f7038", "e": "#ff6a2b", "y": "#ffd36a",
               "r": "#e2405a", "c": "#b98b57", "C": "#8a6038", "o": OUTLINE, "g": "#b6c9a8", "G": "#dfead2", "p": "#e79c8c"},
    "top": 1,
    "body": [".......e........", "......yeW.......", "......wWw.......", "....vlwwwWv.....", "...lwwwwwwwW....", "...lwwwwwWwW....",
             "...looowooow....", "...lrrowrroW....", "...pwwwwwwwp....", "....wwoooWW.....", "....VlwwwW......", "....cCccCc......"],
    "legs": [(4, "C"), (8, "C")],
    "extra": {0: px((12, 9, "W"), (12, 10, "w")), 1: px((12, 9, "W"), (12, 10, "w")), 2: px((12, 9, "W"), (12, 10, "w")), 3: px((12, 9, "W"), (12, 10, "w")), 4: px((4, 8, 3, "o"), (8, 8, 3, "o"), (12, 8, "W"), (13, 7, "w")), 5: px((6, 11, 3, "r"), (12, 9, "W"), (13, 9, "w")), 6: px((12, 9, "W"), (12, 10, "w"))},
    "free": {0: px((9, 0, "g")), 1: px((9, 0, "G"), (10, 1, "g")), 2: px((10, 0, "g")), 3: px((9, 1, "g"), (10, 0, "G")),
             5: px((1, 5, 2, "g"), (0, 6, "G"), (1, 8, 2, "g"), (0, 10, 2, "G"), (14, 5, 2, "g"), (15, 8, "G"), (14, 10, 2, "g")),
             6: px((0, 5, "G"), (0, 9, "g"), (15, 6, "g"), (15, 10, "G"))},
}
MOBS["fumacinha"] = {
    "colors": {"w": "#e9f0f7", "l": "#ffffff", "s": "#b3c2d6", "S": "#8797b3", "o": OUTLINE, "p": "#f2a6b4", "m": "#4b3a5e"},
    "top": 2, "float": True,
    "body": [".......lw.......", "......lws.......", "......wws.......", ".....lwwwws.....", "....lwwwwwws....", "....wwowwows....",
             "....wwowwows....", "....wpwwwwps....", ".....wwmmws.....", "......wwws......"],
    "legs": [],
    "tail": [[(8, 12), (9, 12), (10, 13)], [(8, 12), (8, 13), (9, 13)], [(7, 12), (6, 13), (7, 13)], [(8, 12), (7, 13), (8, 13)],
             [(7, 12), (8, 12)], [(6, 12), (5, 12), (4, 13)], [(7, 12), (7, 13)]],
    "extra": {4: px((6, 7, "w"), (9, 7, "w"), (6, 8, "o"), (9, 8, "o")), 5: px((7, 9, 2, "m"), (7, 10, 2, "m"), (7, 11, 2, "m"))},
    "free": {5: px((1, 4, 2, "s"), (0, 6, 3, "S"), (1, 8, 2, "s")), 6: px((1, 6, "s"))},
}
MOBS["isqueirinho"] = {
    "flame": True,
    "colors": {"r": "#e2434f", "R": "#a02846", "l": "#ff8f86", "m": "#c3ccd8", "M": "#7d879b", "k": "#e8edf4", "o": OUTLINE,
               "y": "#ffd36a", "e": "#ff8a3c", "h": "#fff4c4", "w": "#ffffff", "d": "#4b4a63"},
    "top": 4,
    "body": [".....mkmMdd.....", ".....mkmMMd.....", "....lrrrrrrR....", "....lrrrrrrR....", "....lwwrwwrR....", "....lwowwoRR....",
             "....rrrrrrRR....", "....rroooorR....", "....rrrrrrRR...."],
    "legs": [(5, "d"), (9, "d")],
    "extra": {},
    "free": {0: px((6, 3, 2, "e"), (6, 2, "y"), (7, 2, "e"), (6, 1, "e")), 1: px((6, 3, 2, "e"), (7, 2, "y"), (6, 2, "e"), (7, 1, "e")),
             2: px((6, 3, 2, "e"), (6, 2, "y"), (6, 1, "e"), (7, 2, "e")), 3: px((6, 3, 2, "e"), (7, 2, "y"), (7, 1, "e"), (6, 2, "e")),
             4: px((6, 4, "d")), 5: px((5, 3, 4, "e"), (6, 3, 2, "h"), (5, 2, 4, "e"), (6, 2, 2, "y"), (5, 1, 3, "e"), (6, 1, "y"), (6, 0, 2, "e"), (9, 1, "y")),
             6: px((6, 3, 2, "e"), (6, 2, 2, "y"), (7, 1, "e"), (6, 0, "e"))},
}

# ---------------------------------------------------------------- Rita: cabelo e soco
HAIR = {"h": "#3a2a4a", "H": "#7a5596"}
MOBS["pente_fino"] = {
    "colors": dict(HAIR, p="#e06aa0", P="#a63f7c", l="#ffabc9", o=OUTLINE, w="#ffffff"),
    "top": 3,
    "body": ["...lllllllll....", "..lppppppppPP...", "..lpwwppwwppP...", "..lpwoppowppP...", "..lppppppppPP...", "..ppppoooppPP...",
             "..PPPPPPPPPPP..."],
    "legs": [],
    "teeth": {"cols": [2, 4, 6, 8, 10, 12], "y": 10, "h": 4, "c": ("p", "P")},
    "extra": {0: px((2, 2, 3, "h"), (1, 3, "h"), (1, 4, "H"), (1, 5, "h")), 1: px((2, 2, 3, "h"), (1, 3, "h"), (0, 4, "H"), (0, 5, "h")),
              2: px((2, 2, 3, "h"), (1, 3, "H"), (1, 4, "h"), (1, 5, "h")), 3: px((2, 2, 3, "h"), (1, 3, "h"), (1, 4, "h"), (0, 5, "H")),
              4: px((2, 2, 3, "h"), (1, 1, 2, "h"), (0, 0, 2, "H"), (4, 6, "o"), (9, 6, "o")),
              5: px((9, 2, 3, "h"), (12, 1, 2, "H"), (14, 1, 2, "h"), (13, 2, 3, "h")),
              6: px((9, 2, 3, "h"), (12, 3, 2, "H"), (14, 4, "h"), (14, 5, "h"))},
    "free": {},
}
MOBS["bobe_doido"] = {
    "colors": dict(HAIR, c="#5fc7c0", C="#2f8590", l="#b4f2e2", o=OUTLINE, w="#ffffff", d="#1f5a6a", y="#ffcb54"),
    "top": 3,
    "body": ["....ccccccc.....", "..clcCcCcCcCC...", "..lcccccccccC...", "..lcwwccwwccC...", "..ccwoccowccC...", "..cccccccccCC...",
             "..cCcooocCcCC...", "..CcCcCcCcCCC...", "....CCCCCCC....."],
    "legs": [(4, "d"), (9, "d")],
    "extra": {0: px((6, 2, 3, "h"), (9, 1, 2, "H")), 1: px((6, 2, 3, "h"), (9, 2, 2, "H")), 2: px((6, 2, 3, "h"), (9, 1, 2, "H")), 3: px((6, 2, 3, "h"), (9, 2, 2, "H"))},
    "roll": True,
    "free": {},
}
MOBS["secadorzinho"] = {
    "colors": {"b": "#f0a13c", "B": "#b9632c", "l": "#ffd58a", "d": "#4b4a63", "D": "#33304a", "o": OUTLINE, "w": "#ffffff", "v": "#cdeff5", "V": "#8fc7de", "r": "#e2405a"},
    "top": 3,
    "body": ["....llllb.......", "...lbbbbbbbbdd..", "..lbbbbbbbbBdd..", "..lbwwbwwbbBdD..", "..bbwobowbbBdD..", "..bbbbbbbbBBdd..",
             "...bboobbBB.....", "....bbbbB.......", "....bbbB........", "....brbB........"],
    "legs": [(4, "D"), (8, "D")],
    "extra": {0: px((3, 11, "D"), (2, 12, "D"), (1, 12, "D")), 1: px((3, 11, "D"), (2, 11, "D"), (1, 12, "D")),
              2: px((3, 11, "D"), (2, 12, "D"), (1, 11, "D")), 3: px((3, 11, "D"), (2, 11, "D"), (1, 11, "D")),
              4: px((5, 6, "o"), (7, 6, "o"), (3, 11, "D")), 5: px((3, 11, "D"), (5, 9, 2, "r")), 6: px((3, 11, "D"), (2, 12, "D"))},
    "free": {5: px((15, 4, "v"), (15, 6, "V"), (15, 8, "v")), 6: px((15, 5, "V"), (15, 7, "v"))},
}

# ---------------------------------------------------------------- Malucaca: banana e gosma
MOBS["casca_grossa"] = {
    "colors": {"y": "#f6d04d", "Y": "#c9922f", "l": "#fff0a0", "c": "#fbf0c4", "b": "#6e4a2a", "o": OUTLINE, "g": "#a5cf3f", "G": "#6a9a34"},
    "top": 2,
    "body": [".......bb.......", ".......yb.......", "......lyyY......", ".....lyyyyY.....", ".....lyyyyY.....", ".....yoyyoY.....",
             ".....yoyyoY.....", "....lyyyyyyY....", "...lyyyooyyyY...", "..lyyYyyyyYyyY.."],
    "legs": [],
    "flaps": True,
    "extra": {4: px((6, 6, 2, "o"), (8, 6, 2, "o"), (6, 7, "y"), (9, 7, "y")), 5: px((7, 9, 2, "o"), (7, 10, 2, "o"))},
    "free": {},
}
MOBS["cacho_doido"] = {
    "colors": {"y": "#f6d04d", "Y": "#c9922f", "l": "#fff0a0", "b": "#6e4a2a", "B": "#47301f", "o": OUTLINE, "w": "#ffffff", "g": "#7fae3a", "r": "#e2405a"},
    "top": 1,
    "body": ["......bBb.......", ".....gbBbg......", ".....yyyyyY.....", "....yylyyyYy....", "...yyYlyyyYyY...", "..yyY.lyyyY.yY..",
             "..yY.lwwywwY.yY.", ".yyY.lwoyowY.yyY", ".yyY.lyyyyyY.yyY", ".yY..lyoooyY..yY", ".b...YyyyyYY...b", "......YYbY......"],
    "legs": [(5, "b"), (9, "b")],
    "extra": {4: px((6, 6, 5, "y"), (6, 7, 2, "o"), (9, 7, 2, "o")), 5: px((7, 10, 3, "r"), (1, 3, 2, "y"), (13, 3, 2, "y"))},
    "free": {5: px((2, 0, 2, "y"), (1, 1, 2, "y"), (12, 0, 2, "y"), (13, 1, 2, "y")), 6: px((13, 0, "y"), (2, 0, "y"))},
}
MOBS["picolezinho"] = {
    "colors": {"y": "#ffe27a", "Y": "#e0a840", "l": "#fff8d0", "i": "#bfeaf7", "I": "#7cc0e0", "w": "#ffffff", "s": "#d9a468", "S": "#a06c3c", "o": OUTLINE, "p": "#f59a8c"},
    "top": 1,
    "body": ["......wwii......", ".....wiiiiI.....", "....wiiyyiiI....", "....lyyyyyyY....", "....lyyyyyyY....", "....lyoyyoyY....",
             "....lyoyyoyY....", "....pyyyyyyp....", "....lyyooyyY....", "....lyyyyyyY....", "....YYYYYYYY....", ".......sS......."],
    "legs": [],
    "hop": True,
    "extra": {i: px((7, 13, "s"), (8, 13, "S")) for i in range(7)},
    "free": {4: px((2, 3, "i"), (13, 3, "i")), 5: px((13, 5, "w"), (15, 5, "w"), (14, 6, "i"), (13, 7, "w"), (15, 7, "w"), (14, 4, "i"), (14, 8, "i"), (12, 6, "i")),
             6: px((14, 7, "i"), (13, 10, "w"))},
}

# ---------------------------------------------------------------- Mago: zero e um

# ---------------------------------------------------------------- Obelisco Rabugento: pedra e sono
MOBS["despertaldo"] = {
    "colors": {"r": "#e2434f", "R": "#a02846", "l": "#ff9c8f", "w": "#f7efda", "W": "#cfc0a4", "m": "#e8b64c", "M": "#a9742e", "o": OUTLINE, "d": "#4b4a63", "y": "#fff0a0"},
    "top": 2,
    "body": ["...mmm.dd.mmM...", "..mmmm.dd.mmmM..", "...m.rrrrrr.M...", "....rwwwwwwR....", "...lwwwowwwwR...", "...lwowowwowR...",
             "...rwowoowowR...", "...rwwwwwwwwR...", "...rWwooowwWR...", "....rWwwwwWR....", ".....RRRRRR....."],
    "legs": [(4, "d"), (10, "d")],
    "extra": {4: px((5, 7, "w"), (10, 7, "w"), (4, 6, 2, "o"), (10, 6, 2, "o")), 5: px((6, 10, 4, "o"), (6, 11, 4, "r"))},
    "free": {4: px((0, 2, "y"), (15, 2, "y")), 5: px((0, 0, "y"), (1, 1, "y"), (15, 0, "y"), (14, 1, "y"), (0, 4, "y"), (15, 4, "y"), (7, 0, 2, "y"), (0, 8, "y"), (15, 8, "y")), 6: px((0, 5, "y"), (15, 5, "y"))},
    "shake": True,
}
MOBS["cotoco"] = {
    "colors": {"p": "#965b75", "P": "#593c60", "l": "#d18c89", "e": "#f3d77a", "o": OUTLINE, "c": "#c49a53", "C": "#e3a06f"},
    "top": 2,
    "body": [".......pP.......", "......lppP......", ".....lppppP.....", ".....ooppoo.....", ".....leppeP.....", ".....lppppP.....",
             ".....pooooP.....", "....lpppCppP....", "....lppCCppP....", "....pppCpppP....", "....PPPPPPPP...."],
    "legs": [(4, "P"), (10, "P")],
    "extra": {0: px((2, 9, 2, "p"), (12, 9, 2, "P")), 1: px((2, 8, 2, "p"), (12, 9, 2, "P")), 2: px((2, 9, 2, "p"), (12, 9, 2, "P")), 3: px((2, 9, 2, "p"), (12, 8, 2, "P")),
              4: px((2, 5, 2, "l"), (2, 6, 2, "p"), (12, 5, 2, "p"), (12, 6, 2, "P")), 5: px((2, 11, 2, "p"), (2, 12, 2, "p"), (12, 11, 2, "P"), (12, 12, 2, "P"), (7, 8, 2, "l")),
              6: px((2, 10, 2, "p"), (12, 10, 2, "P"))},
    "free": {5: px((0, 13, "C"), (1, 14, "l"), (15, 13, "C"), (14, 14, "l")), 6: px((0, 14, "l"), (15, 14, "l"))},
}
MOBS["gelo_baiano"] = {
    "colors": {"c": "#b9bcc4", "C": "#7d8194", "y": "#f2c53d", "k": "#33304a", "i": "#d8f6ff", "I": "#86c9ea", "w": "#ffffff", "o": OUTLINE, "d": "#5a5d73"},
    "top": 3,
    "body": ["......wii.......", "....wiiiiiiI....", "....iIiiIiiI....", "....cIccIcIC....", "....cocccocC....", "....cocccocC....",
             "...cccoooccCC...", "...yykkyykkyy...", "..ykkyykkyykky..", "..cccccccccCCC..", "..CCCCCCCCCCCC.."],
    "legs": [(3, "d"), (11, "d")],
    "extra": {4: px((5, 7, "c"), (9, 7, "c")), 5: px((6, 9, 3, "o"), (6, 10, 3, "i"))},
    "free": {5: px((14, 6, "w"), (15, 8, "i"), (14, 9, "w"), (15, 5, "I"), (0, 6, "w"), (1, 8, "i"), (0, 9, "I")), 6: px((15, 7, "i"), (0, 7, "i"))},
}

# ---------------------------------------------------------------- Guardião das Rachaduras: fogo e cofre
MOBS["chifrinho"] = {
    "colors": {"d": "#3a2a5c", "D": "#241a3a", "h": "#7a4fb0", "l": "#5c4588", "r": "#ff5a4a", "y": "#ffb06a", "o": OUTLINE},
    "top": 2,
    "body": ["..h..........h..", "..hh........hh..", "...hh.llll.hh...", "....hlddddDh....", "....lddddddD....", "...lryddddryD...",
             "...ldrrddrrdD...", "...dddddddddD...", "...ddryrryrdD...", "...DddddrdddD...", "....DDDrDDDD...."],
    "legs": [(4, "D"), (10, "D")],
    "extra": {4: px((4, 7, 2, "y"), (10, 7, 2, "y")), 5: px((5, 10, 6, "y"))},
    "free": {4: px((1, 13, "y"), (0, 12, "y")), 5: px((0, 9, "y"), (0, 12, "r"), (1, 13, "y"))},
    "charge": True,
}
MOBS["mao_boba"] = {
    "colors": {"d": "#5c3f8c", "D": "#352552", "l": "#8d66c4", "r": "#ff5a4a", "y": "#ffb06a", "o": OUTLINE, "k": "#4a2030", "w": "#ffffff"},
    "top": 1, "still": True,
    "body": ["................", "......l..l......", "....l.d..d.l....", "....d.d..d.d....", "....d.d..d.D....", "....dldlldlD.l..",
             "....lddddddD.d..", "....lowddowDdD..", "....loodooddD...", "....ddddddDD....", ".....drrrdD.....", ".....dddDD......"],
    "legs": [],
    "crack": True,
    "extra": {1: px((4, 3, "_"), (6, 2, "_")), 2: px((9, 2, "_"), (11, 3, "_")), 3: px((13, 6, "_"), (9, 2, "_"))},
    "free": {},
    "grab": True,
}
MOBS["cadeado_zangado"] = {
    "colors": {"g": "#e0a840", "G": "#9a6428", "l": "#ffe08a", "m": "#b9bcc4", "M": "#6e7188", "o": OUTLINE, "r": "#ff5a4a", "y": "#ffb06a", "b": "#5a3a24"},
    "top": 1,
    "body": ["................", ".....mmmmmM.....", "....mm...mMM....", "....mM....mM....", "....mM....mM....", "...lgggggggGG...",
             "..lggggggggggG..", "..lgooggggoogG..", "..lgggoggogggG..", "..ggggggggggGG..", "..ggggooogggGG..", "...GgggogGGGG..."],
    "legs": [(4, "b"), (10, "b")],
    "extra": {4: px((5, 8, "r"), (10, 8, "r")), 5: px((7, 11, "y"), (6, 10, 3, "r"), (10, 3, 2, "_"), (10, 4, 2, "_"), (10, 5, 2, "_"), (5, 8, "r"), (10, 8, "r")),
              6: px((10, 5, 2, "_"), (5, 8, "r"), (10, 8, "r"))},
    "free": {5: px((0, 8, "r"), (0, 5, "y"), (1, 3, "r"), (15, 8, "r"), (0, 11, "y"), (15, 11, "y")), 6: px((0, 6, "r"), (15, 10, "y"))},
}
MOBS["extintor_vencido"] = {
    "colors": {"r": "#e2434f", "R": "#a02846", "l": "#ff9c8f", "k": "#33304a", "K": "#5a5672", "w": "#f7efda", "b": "#6fb7ee", "B": "#bfeaf7", "o": OUTLINE, "y": "#ffcb54"},
    "top": 1,
    "body": ["......kKKk......", ".....kkkk.kk....", "......yk....k...", ".....lrrrR..k...", "....lrrrrrR.k...", "....lrrrrrR.K...",
             "....rorrorR.K...", "....rorrorR.....", "....rrrrrrR.....", "....wwoowwW.....", "....wwwwwwW.....", "....rrrrrRR....."],
    "legs": [(4, "k"), (8, "k")],
    "extra": {4: px((5, 7, "r"), (8, 7, "r")), 5: px((12, 7, 2, "K"))},
    "free": {5: px((15, 6, "B"), (14, 7, 2, "b"), (15, 8, "B"), (14, 9, "b")), 6: px((14, 9, "b"), (13, 11, "B"))},
}
MOBS["gelo_baiano"]["colors"]["W"] = MOBS["extintor_vencido"]["colors"]["W"] = "#cfc0a4"


# ---------------------------------------------------------------- Segunda rodada (25/12)
# A turma da 01, a marca de roupa do Mago: os próprios números, de boné.
BRAND = {"n": "#2c3f78", "N": "#1c2850", "w": "#f7f4ff", "W": "#b3b4d6", "g": "#ffcb54", "G": "#c98a2e", "y": "#ffcb54", "o": OUTLINE,
         "c": "#6ff7d6", "k": "#120d1c", "b": "#8a5a36", "B": "#5f3b24"}
MOBS["zero"] = {
    "colors": BRAND, "top": 1,
    "body": ["....wwwwwww.....", "...wwwwwwwwW....", "..wwwwwwwwwwW...", "..www....wwwW...", "..wow....wowW...", "..wow....wowW...",
             "..www....wwwW...", "..www....wwwW...", "..www....wwwW...", "..wwwwwwwwwwW...", "...wwwwwwwwW....", "....wWWWWWW....."],
    "legs": [(4, "n"), (9, "n")],
    "extra": {4: px((3, 5, "w"), (10, 5, "w"), (2, 4, 3, "o"), (9, 4, 3, "o")), 5: px((5, 4, 4, "c"), (5, 9, 4, "c"))},
    "free": {5: px((14, 6, "c"), (15, 7, "c"), (14, 8, "c")), 6: px((15, 7, "c"))},
}
MOBS["um"] = {
    "colors": BRAND, "top": 1,
    "body": ["......ggggG.....", ".....gggggG.....", "....ggggggG.....", "...gggggggG.....", "...gg.gogoG.....", "......gogoG.....",
             "......ggggG.....", "......googG.....", "......ggggG.....", "......ggggG.....", "...gggggggggG...", "...GGGGGGGGGG..."],
    "legs": [(4, "n"), (10, "n")],
    "extra": {4: px((7, 5, "g"), (9, 5, "g"), (6, 4, 2, "o"), (9, 4, 2, "o")), 5: px((11, 7, 3, "g"), (7, 8, 3, "w"))},
    "free": {5: px((15, 5, "w"), (15, 7, "w")), 6: px((14, 6, "w"))},
}
MOBS["zero_um"] = {
    "colors": BRAND, "top": 1,
    "body": ["...nnnnnnnnn....", "..nnnnnnnnnnN...", "..wwwwW..ggG.ww.", ".wwwwwwWgggG....", ".wwwowwWgogG....", ".wwwowwWgogG....",
             ".ww...wW.ggG....", ".ww...wW.ggG....", ".ww...wW.ggG....", ".wwwwwwW.ggG....", "..wwwwW.ggggG...", "........GGGGG..."],
    "legs": [(3, "n"), (9, "n")],
    "extra": {4: px((3, 5, 2, "o"), (9, 5, 2, "o")), 5: px((12, 7, 2, "g"), (0, 7, "w"))},
    "free": {4: px((14, 1, "c")), 5: px((7, 0, "c"), (15, 6, "c"), (15, 8, "y"), (0, 5, "c"), (7, 15, "c")), 6: px((15, 7, "c"))},
}
MOBS["moletom_de_barro"] = {
    "colors": BRAND, "top": 1,
    "body": [".....nnnnnn.....", "....nnkkkknN....", "....nkckkckN....", "....nkckkckN....", "....nnkkkknN....", "..nnnnnnnnnnNN..",
             ".nnnwwwnnwnnnNN.", ".nnnwnwnwwnnnNN.", ".nnnwnwnnwnnnNN.", ".bbnwnwnnwnnnbb.", "...nwwwnwwwnN...", "...bbnbbbnbbB..."],
    "legs": [(4, "B"), (9, "B")],
    "extra": {4: px((6, 3, "k"), (9, 3, "k")), 5: px((1, 9, "b"), (2, 9, "b"), (13, 9, 2, "b"))},
    "free": {5: px((0, 7, "b"), (15, 6, 1, "b"), (15, 12, "b"), (0, 13, "b")), 6: px((0, 14, "b"), (15, 14, "b"))},
}
MOBS["narguilson"] = {
    "colors": {"e": "#ff6a2b", "y": "#ffd36a", "a": "#8d8798", "m": "#e8b64c", "M": "#a9742e", "p": "#3f9ec2", "P": "#26608f", "l": "#a8e6ee",
               "h": "#c2475f", "w": "#ffffff", "o": OUTLINE, "g": "#bdb8c9", "G": "#e6e2ee"},
    "top": 1,
    "body": ["......eyye......", ".....aaaaaa.....", ".......mM.......", ".......mM..hh...", "......mmMMh..h..", ".......mM....h..",
             ".....pppppP..h..", "....lppppppP.h..", "...lpwoppwopPh..", "...lpwoppwopPh..", "...pppooooppP...", "....ppppppPP...."],
    "legs": [(4, "M"), (9, "M")],
    "extra": {4: px((5, 9, "p"), (6, 9, "p"), (9, 9, "p"), (10, 9, "p")), 5: px((6, 1, 4, "y"), (6, 12, 4, "o"))},
    "free": {0: px((7, 0, "g")), 1: px((8, 1, "G"), (8, 0, "g")), 2: px((8, 0, "G")), 3: px((7, 1, "g"), (6, 0, "g")),
             5: px((1, 1, 2, "G"), (0, 2, 2, "g"), (13, 1, 2, "G"), (14, 2, 2, "g"), (0, 6, "g"), (15, 6, "g")), 6: px((1, 0, "g"), (14, 0, "g"))},
}
MOBS["chapinha_quente"] = {
    "colors": {"p": "#7f5fd0", "P": "#4a3590", "l": "#b9a0ff", "r": "#ff8a3c", "y": "#ffe27a", "w": "#ffffff", "o": OUTLINE, "k": "#33304a"},
    "top": 2,
    "body": ["..........llpP..", "......llllpppP..", "...wwlpppppprr..", "..pwoppppprry...", "..ppppppprry....", "..pppppry.......",
             "..ppppprrr......", "..ppppppprrrrr..", "..Ppppppppppyyy.", "...PPPPPPPPPPP.."],
    "legs": [(4, "k"), (10, "k")],
    "extra": {0: px((1, 8, "k"), (0, 9, "k")), 1: px((1, 8, "k"), (0, 7, "k")), 2: px((1, 8, "k"), (0, 9, "k")), 3: px((1, 8, "k"), (0, 8, "k")),
              5: px((9, 7, 5, "r"), (8, 8, 6, "y"), (10, 6, 4, "p"), (11, 5, 3, "l"), (10, 2, 4, "_"), (6, 3, 8, "_"), (12, 4, 2, "_"))},
    "free": {4: px((14, 1, "y")), 5: px((15, 6, "y"), (15, 9, "r"), (14, 13, "y")), 6: px((15, 7, "r"))},
}
MOBS["caixote_suspeito"] = {
    "colors": {"b": "#c48a4c", "B": "#7a4e2a", "l": "#e8b878", "k": "#241a24", "w": "#ffffff", "o": OUTLINE, "y": "#f6d04d", "m": "#8a5230", "M": "#5f3520", "t": "#f0bd8a", "r": "#e2405a"},
    "top": 3,
    "body": ["..llllllllllbB..", "..kkkkkkkkkkkk..", "..kwwkkkkwwkkk..", "..kwokkkkwokkk..", "..lbbbbbbbbbbB..", "..BBBByyBBBBBB..",
             "..lbbbyyybbbbB..", "..lbbbbyyyybbB..", "..BBBBBBBBBBBB..", "..bbbbbbbbbbBB.."],
    "legs": [(4, "M"), (10, "M")],
    "extra": {4: px((3, 5, 2, "k"), (9, 5, 2, "k")),
              5: px((5, 1, 6, "m"), (4, 2, 8, "m"), (6, 2, 4, "t"), (4, 3, 8, "m"), (5, 3, 6, "t"), (6, 3, "o"), (9, 3, "o"), (5, 4, 6, "t"), (7, 4, 2, "r"), (3, 5, 2, "m"), (9, 5, 2, "m"),
                    (3, 6, 2, "k"), (9, 6, 2, "k")),
              6: px((4, 5, "w"))},
    "free": {5: px((1, 2, 2, "l"), (0, 3, 2, "b"), (13, 1, 2, "l"), (14, 2, 2, "b"))},
}
MOBS["paredaozinho"] = {
    "colors": {"r": "#e2434f", "R": "#a02846", "k": "#33304a", "K": "#241f38", "y": "#fff0a0", "g": "#8d93a8", "G": "#5a5d73", "o": OUTLINE, "c": "#6ff7d6", "m": "#ff8fc0", "l": "#ff9c8f"},
    "top": 1,
    "body": ["...llrrrrrrR....", "...rkkkkkkkR....", "...ryykkyykR....", "...ryokkyokR....", "...rkkkkkkkR....", "...rkkggggkR....",
             "...rkgGGGGgR....", "...rkgGooGgR....", "...rkgGooGgR....", "...rkgGGGGgR....", "...rkkggggkR....", "...RRRRRRRRR...."],
    "legs": [(4, "k"), (9, "k")],
    "extra": {1: px((5, 5, "c"), (7, 5, "m")), 3: px((6, 5, "m"), (8, 5, "c")), 4: px((4, 3, 2, "k"), (8, 3, 2, "k")),
              5: px((6, 7, 4, "y"), (5, 8, "y"), (10, 8, "y"), (5, 9, "y"), (10, 9, "y"), (6, 10, 4, "y"), (4, 5, 6, "c"))},
    "free": {5: px((13, 4, "m"), (14, 3, "m"), (14, 4, "m"), (13, 8, "c"), (15, 7, "c"), (1, 5, "c"), (0, 9, "m")), 6: px((14, 2, "m"), (1, 3, "c"))},
    "shake": True,
}
MOBS["porquinho_rachado"] = {
    "colors": {"p": "#e08a8e", "P": "#9a4a66", "l": "#ffc0b4", "s": "#f5a9a0", "k": "#33203a", "r": "#ff5a4a", "y": "#ffcb54", "o": OUTLINE, "w": "#ffffff"},
    "top": 3,
    "body": ["......kkkk.Pp...", "....llllllppp...", "...lppppppppppP.", "..lpppppppppwoP.", ".Plpppkpppppposs", "P.lppkkppppppsks",
             "..ppppkpppppppss", "..pppkkppppppP..", "..PppppppppppP..", "...PPPPPPPPPP..."],
    "legs": [(4, "P"), (10, "P")],
    "extra": {4: px((6, 7, "r"), (5, 8, 2, "r"), (6, 9, "r"), (5, 10, 2, "r"), (12, 6, "r")),
              5: px((6, 7, "y"), (5, 8, 2, "r"), (6, 9, "y"), (5, 10, 2, "r"), (8, 6, "r"), (9, 7, "r"), (8, 8, "r"), (9, 9, "y"), (12, 6, "r")),
              6: px((6, 7, "r"), (5, 8, 2, "r"), (6, 9, "r"), (5, 10, 2, "r"), (8, 7, "r"), (9, 8, "r"), (12, 6, "r"))},
    "free": {5: px((6, 1, 2, "y"), (9, 0, "y"), (4, 0, "y"), (0, 12, "r")), 6: px((3, 1, "y"), (10, 1, "y"))},
    "charge": True,
}


def frame(spec, n):
    attack = n >= 4
    phase = n - 4 if attack else n
    col = {k: rgb(v) for k, v in spec["colors"].items()}
    body, loose = {}, {}
    bob = ([1, -1, 0][phase] if attack else phase % 2)
    if spec.get("still"):
        bob = 0
    if spec.get("float"):
        bob = [0, 1, 1, 0][phase] if not attack else [1, 0, 0][phase]
    dx = [-1, 1, 0][phase] if attack else 0
    if spec.get("shake") and attack:
        dx = [-1, 1, -1][phase]
    air = 0
    if spec.get("hop") and not attack:
        air = [0, -1, -1, 0][phase]
        bob = 0

    def put(x, y, k, into=body):
        x, y = x, y
        if 0 <= x < 16 and 0 <= y < 16:
            if k == "_":
                into.pop((x, y), None)
            else:
                into[(x, y)] = col[k]

    top = spec["top"]
    for y, row in enumerate(spec["body"]):
        for x, c in enumerate(row):
            if c != ".":
                put(x + dx, y + top + bob + air, c)
    for i, (x, c) in enumerate(spec["legs"]):
        up = 1 if (phase + i * 2) % 4 == 1 and not attack else 0
        spread = (-1 if i == 0 else 1) if attack and phase == 1 else 0
        for y in range(13, 15 - up):
            for w in (0, 1):
                if (x + w + dx + spread, y) not in body:
                    put(x + w + dx + spread, y, c)
    for x, y, k in spec["extra"].get(n, []):
        put(x + dx, y + bob + air, k)
    if "tail" in spec:
        for i, (x, y) in enumerate(spec["tail"][n]):
            put(x + dx, y + bob - 0, "sSS"[min(i, 2)])
    if "teeth" in spec:
        t = spec["teeth"]
        for i, x in enumerate(t["cols"]):
            up = (i + phase) % 2 if not attack else 0
            for y in range(t["y"] + bob, min(15, t["y"] + t["h"] + 1 - up)):
                put(x + dx, y, t["c"][i % 2])
    if spec.get("flaps"):  # as quatro pontas da casca andam como pés
        lift = phase % 2 if not attack else [0, 2, 1][phase]
        for x, c, i in ((2, "y", 0), (6, "Y", 1), (9, "y", 0), (13, "Y", 1)):
            up = lift if (i + phase) % 2 or attack else 0
            for y in range(12 + bob, 15 - min(up, 2)):
                put(x + dx + (-1 if x < 8 else 1) * (1 if y > 13 else 0) * (x in (2, 13)), y, c)
                put(x + dx + (1 if x < 8 else -1), y - (1 if y > 13 else 0), "c")
    if spec.get("bug"):
        for i, (x, y) in enumerate(((1, 8), (1, 11), (13, 8), (13, 11))):
            w = (phase + i) % 2
            side = -1 if x < 8 else 1
            put(x + dx, y + bob, "k")
            put(x + dx + side * (1 - w), y + 1 + bob + w, "k")
        for x in (4, 6, 8, 10):
            if (x // 2 + phase) % 2:
                put(x + dx, 14, "k")
    if spec.get("roll") and attack:  # vira um rolo girando
        body.clear()
        for y in range(16):
            for x in range(16):
                d = (x - 7.5) ** 2 + (y - 9) ** 2
                if d <= 29:
                    swirl = (x + y * [1, -1, 1][phase] + phase * 2) % 4 == 0
                    put(x, y, "l" if d > 20 and x + y < 13 else ("C" if swirl or x + y > 20 else "c"))
                if d <= 5:
                    put(x, y, "d" if d > 2 else "h")
        for i in range(3):
            put([4, 11, 9][phase] + i, [3, 4, 14][phase], "h")
    if spec.get("crack"):  # sempre presa na rachadura
        for x in range(2, 14):
            put(x, 13 + (x % 3 == 0), "r" if (x + n) % 3 else "y")
        for x in (3, 7, 8, 12):
            put(x, 14, "k")
    out = Image.new("RGBA", (16, 16))
    edge = rgb(OUTLINE)
    if spec.get("grab") and attack:  # some no chão, depois fecha a mão
        moved = {}
        shift = [5, -1, 1][phase]
        for (x, y), c in body.items():
            if y >= 13:
                moved[(x, y)] = c
            elif y + shift < 13:
                moved.setdefault((x - dx, max(0, y + shift)), c)
        body = moved
    for (x, y) in list(body):
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (x + a, y + b)
            if p not in body and 0 <= p[0] < 16 and 0 <= p[1] < 16:
                out.putpixel(p, edge)
    for p, c in body.items():
        out.putpixel(p, c)
    for x, y, k in spec["free"].get(n, []):
        y += bob if spec.get("flame") else 0
        if (x, y) not in body and 0 <= y < 16:
            out.putpixel((x, y), col[k])
    return out


def sheet(name):
    im = Image.new("RGBA", (112, 16))
    for n in range(7):
        im.paste(frame(MOBS[name], n), (n * 16, 0))
    return im


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/creatures")
    out.mkdir(parents=True, exist_ok=True)
    for name in MOBS:
        sheet(name).save(out / f"{name}.png")
    print(len(MOBS), "folhas")
