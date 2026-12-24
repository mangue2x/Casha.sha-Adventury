"""Materiais das armaduras, 16x16, em assets/materials. Cada desenho é um mapa
de letras; o contorno escuro sai sozinho em volta. Uso: python gen_materiais_armadura.py"""
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "materials"
DARK = (25, 21, 35, 255)

ART = {
    "sucata": ({"a": "aebed5", "b": "747f9f", "c": "4a5170", "o": "c8743a", "w": "f0f6ff"}, """
......aa......
.....abba.....
..aa.abba.aa..
.awbaabbaabba.
.abbbbbbbbbbc.
..abbcccbbbc..
.aabbc..cbbcc.
.awbbc..cbbbc.
.abbbbccbbbco.
..abbbbbbbbc..
.abbbcbbccbbc.
.oab..bc..oc..
......cc......"""),
    "retalho_curtido": ({"a": "c98a55", "b": "a5673c", "c": "7a4528", "w": "e8b887", "s": "6fdcc3"}, """
..aaa....aaa..
.awwwaaaawwwa.
.awbbbbbbbbwa.
..abbbbbbbba..
..absbsbsbba..
...abbbbbba...
...abbbbbbb...
..abbbbbbbbc..
..absbsbsbbc..
.aabbbbbbbbcc.
.abbbbccbbbbc.
.bbcc...cbbcc.
..cc.....cc..."""),
    "ferro_antigo": ({"a": "8fa0c4", "b": "5f6d96", "c": "3c4568", "w": "dfe9fb", "y": "e8b84a", "o": "b8653a"}, """
....aaaaaa....
..aawwaaaabb..
.awwaaaaabbbb.
.awaayyyyabbc.
.aaaaayyaabbc.
.aaaaayyaabbc.
.aaaayyyyabbc.
.aaaaaaaabbbc.
.oaaaaaabbbcc.
..oaaaabbbcc..
...oaabbbco...
....obbcc.....
.....cc......."""),
    "quitina_mare": ({"a": "ff9a62", "b": "e2583e", "c": "a4303c", "w": "ffd9a8"}, """
.aa........aa.
.awa......aba.
..aba....aba..
..abaaaaaaba..
...awwaaabb...
..awwaaabbbb..
.awaabaabbabb.
.aaaaabbbbbbc.
.aabaabbabbbc.
..abbbbbbbbc..
...bbbbbbcc...
....bcbccc....
.....c.c......"""),
    "fibra_espinheiro": ({"a": "9be37a", "b": "4fae5a", "c": "2b7350", "w": "f4e7c9", "o": "c98a55"}, """
...w..........
...ab....w....
.w.abb..ab....
..aabb.abb.w..
...abbabb.ab..
...oooooooob..
...occccccoo..
...oooooooo...
..abbc.bbc.w..
.wabb..abbab..
..abb...abbc..
.abb.w...bbc..
.bc.......c..."""),
    "fio_nevoa": ({"a": "e4d8ff", "b": "b98cff", "c": "7a5ad0", "o": "c98a55", "d": "7a4528", "w": "ffffff"}, """
..oooooooooo..
..dddddddddd..
...awwaaabb...
...bbbbbbbc...
...awaaaabb...
...bbbbbbbc...
...awaaaabbc..
...bbbbbbbc.a.
...aaaaabbb.a.
...bbbbbbbc.b.
..oooooooooob.
..ddddddddddb.
..........bb.."""),
    "fivela_rubra": ({"a": "ffd77a", "b": "e8a23a", "c": "a8642a", "r": "e2384e", "s": "8c1f3c", "w": "fff6d8"}, """
..............
...awwaaaab...
..awaaaaaabb..
rraa......bbrr
rrab..aa..bcss
rrabrrabrrbcss
rrabrrabrrbcss
rrabrrabrrbcss
ssab..bb..bcss
ssab......ccss
..abbbbbbbcc..
...bbccccccc..
.............."""),
    "folha_real": ({"a": "d8f28a", "b": "8fd14f", "c": "4c9a3e", "d": "2b6a3a", "y": "ffcb54", "w": "fff6d8"}, """
...y..y..y....
...yy.y.yy....
...ywyyyyy....
...yyyyyyy....
...aabbbcc....
..aabbybbcc...
.aabbbybbbcc..
.abybbybbybc..
.abbybybybbc..
..abbyyybbc...
...bbbybcc....
....bbycc.....
......y......."""),
    "folha_trancada": ({"a": "7fd6b0", "b": "3aa58a", "c": "1f6a6a", "d": "c8e86a", "e": "86b43c"}, """
..aa..dd..aa..
.aabbddeeaabb.
.abbdaabeddbc.
..bdaabbdeec..
..ddabbcaaee..
.ddeeccaabbe..
.deeaaddabbc..
..eaabddeebc..
..aabbaaddec..
.aabbaabbdee..
.abbc.abbc.ec.
..cc...cc..c..
.............."""),
    "bordado_sagrado": ({"a": "ffffff", "b": "e6ddf4", "c": "b8a9d6", "y": "ffcb54", "o": "d98a2e", "r": "e2384e"}, """
.yyyyyyyyyyyy.
.yaaaaaaaabby.
.yaaaayyaabby.
.yaaaayyaabby.
.yaayyyyyybby.
.yaayyryyybby.
.yaaaayyaabby.
.yaaaayyabbby.
.yaaaayybbbcy.
.yaaabbbbbccy.
.oyoyoyoyoyoo.
.o.o.o.o.o.o..
.............."""),
    "fragmento_01": ({"a": "8ff6ff", "b": "38c6f0", "c": "2a63d6", "d": "26317f", "w": "ffffff", "y": "ffcb54"}, """
......aa......
.....awbb.....
....awbbbc....
...aabbbbcc...
..aawwbbybcc..
..awbbwyybcc..
.aabwbwbybccd.
.abbwbwbybccd.
..bbwbwbybcd..
..bbbwbyyydd..
...bbbbcccd...
....bbcccd....
.....ccdd....."""),
}


def color(value):
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


for name, (palette, rows) in ART.items():
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    lines = rows.strip("\n").split("\n")
    for y, line in enumerate(lines):
        for x, letter in enumerate(line):
            if letter != ".":
                img.putpixel((x + 1, y + 1), color(palette[letter]))
    solid = {(x, y) for x in range(16) for y in range(16) if img.getpixel((x, y))[3]}
    for x in range(16):
        for y in range(16):
            if (x, y) not in solid and {(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)} & solid:
                img.putpixel((x, y), DARK)
    img.save(OUT / f"{name}.png")
print(len(ART), "desenhos")
