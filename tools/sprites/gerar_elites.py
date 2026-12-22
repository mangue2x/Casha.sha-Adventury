"""Desenha a coroa dos elites e os símbolos dos modificadores (9x9, na ordem de data/elites.json)."""
from pathlib import Path
from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets/enemies/elites"
PALETA = {".": (0, 0, 0, 0), "#": (0x1B, 0x14, 0x24, 255), "o": (0xE7, 0x9A, 0x3C, 255), "y": (0xFF, 0xCB, 0x54, 255),
          "w": (0xFF, 0xF4, 0xC9, 255), "r": (0xFF, 0x5A, 0x4A, 255)}
COROA = """
.#...###...#.
#y#.#ywy#.#y#
#yy##yyy##yy#
#ywyyyryyywy#
#yryyyyyyyry#
#ooooooooooo#
.###########."""
# c é a cor do modificador
SIMBOLOS = {
    "frenetico": ("ff6e5a", "..c...c..|.cc..cc..|cc..cc...|.cc..cc..|..cc..cc.|.cc..cc..|cc..cc...|.........|ccccccc.."),
    "blindado": ("c4d4ff", "ccccccccc|cwccccccc|cwccccccc|cwccccccc|ccccccccc|.ccccccc.|.ccccccc.|..ccccc..|....c...."),
    "eletrico": ("ffb43c", "....ccc..|...ccc...|..ccc....|.ccccccc.|...wccc..|...ccc...|..ccc....|..cc.....|..c......"),
    "congelante": ("46ffd2", "....c....|.c..c..c.|..c.c.c..|...ccc...|ccccwcccc|...ccc...|..c.c.c..|.c..c..c.|....c...."),
    "duplicador": ("dc8cff", "cccccc...|c....c...|c.cccccc.|c.cwwwwc.|c.cwwwwc.|cccwwwwc.|..cwwwwc.|..cccccc.|........."),
    "regenerador": ("8cff64", "...ccc...|...cwc...|...cwc...|cccccwccc|cwwwwwwwc|ccccwcccc|...cwc...|...cwc...|...ccc..."),
    "sombrio": ("a064d2", "..cccc...|.ccc.....|ccc......|ccc...c..|ccc......|cccc...c.|.cccccccc|..cccccc.|...cccc.."),
    "guardiao": ("fff0c8", "....c....|...ccc...|..ccccc..|....c....|ccc.c.ccc|c.c.c.c.c|c.cccccc.|cccccccc.|..ccccc.."),
}


def pintar(linhas, cores):
    im = Image.new("RGBA", (max(map(len, linhas)), len(linhas)))
    for y, linha in enumerate(linhas):
        for x, letra in enumerate(linha):
            im.putpixel((x, y), cores[letra])
    return im


def main():
    pintar(COROA.strip("\n").split("\n"), PALETA).save(SAIDA / "coroa.png")
    folha = Image.new("RGBA", (11 * len(SIMBOLOS), 11))
    for i, (cor, desenho) in enumerate(SIMBOLOS.values()):
        c = tuple(int(cor[k:k + 2], 16) for k in (0, 2, 4)) + (255,)
        arte = pintar(desenho.split("|"), PALETA | {"c": c})
        for y in range(11):  # contorno de 1 px em volta do símbolo
            for x in range(11):
                perto = [(x - 1 + a, y - 1 + b) for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))]
                cheio = [0 <= px < arte.width and 0 <= py < 9 and arte.getpixel((px, py))[3] > 0 for px, py in perto]
                if cheio[0]:
                    folha.putpixel((i * 11 + x, y), arte.getpixel(perto[0]))
                elif any(cheio):
                    folha.putpixel((i * 11 + x, y), PALETA["#"])
    folha.save(SAIDA / "simbolos.png")


main()
