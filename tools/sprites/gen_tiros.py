"""O que cada criatura atira: um objeto por coluna de 16x16, apontando para a direita,
com o contorno escuro da arte e, por fora, um fio laranja que diz que é perigo.
    python tools/sprites/gen_tiros.py
A ordem das colunas é a de EnemyShots.ART.
"""
from pathlib import Path

from PIL import Image

ASSETS = Path(__file__).resolve().parents[2] / "assets"
INK, HOT = (27, 20, 36, 255), (255, 92, 46, 255)
CORES = {"w": "fff0c5", "W": "ffffff", "c": "ccd3e4", "s": "96a2be", "g": "b9b3c7", "G": "6d6780", "h": "8a8399",
    "o": "ff8a3a", "r": "e0562a", "y": "ffcb54", "Y": "fff1a6", "b": "7a4a2a", "B": "b07a44", "t": "dbad73",
    "p": "f6809a", "P": "c0566a", "m": "81f5cf", "M": "10302f", "n": "1f6f5e", "a": "8fd8ff", "A": "3f7fc0", "v": "8fd66a", "V": "3c7a3a",
    "k": "1b1424", "l": "d6ff5a"}
TIROS = {
    "bituca": ["............", "ttttwwwwwG..", "tBttwcwwcGro", "BttBwwwwwGoy", "tttBccccchr."],
    "fumaca": ["...ggg....", ".gggWggg..", "gggWggggh.", "gWgggkggkh", "gggggkggkh", "hgggggggh.", ".hhghkkhG.", "..hhhhGG.."],
    "fofoca": [".wwwwwwww.", "wwwwwwwwww", "wwkwwkwwkw", "wwkwwkwwkw", "wwwwwwwwww", "wwkwwkwwkw", ".wwwwwwww.", "..ww......", "..w......."],
    "brasa": ["..kGGk...", ".kGkkroG.", "kkroykokk", "GkoYyokkk", "kkkoykroG", "Gkokkkork", ".kkGkkkk.", "..kkGk..."],
    "chama": ["....rr......", "..rrroor....", "rrooooyyor..", "..royyYYyor.", "rrooyyYWYyor", "..royyYYyor.", "rrooooyyor..", "..rrroor....", "....rr......"],
    "banana": ["b.........", "yy........", "Yyy.......", "Yyyy....b.", ".Yyyyyyyy.", "..Yyyyyo..", "...ooo...."],
    "coco": ["..bbbb..", ".bBBbbb.", "bBBbbbbb", "bBbbkbkb", "bbbbbbbb", "bbbbkbbb", ".bbbbbb.", "..bbbb.."],
    "casca": ["....b....", "...yyy...", "..Yyyyo..", ".Yyywyyo.", "Yyo.w.yyo", "yy..w..yy", "yo.ywo.oy", "...yo...."],
    "zero": [".mmmm.", "mmMMmm", "mm..mm", "mm..mm", "mm..mm", "mm..mm", "mmMMmm", ".mmmm."],
    "um": ["..mm..", ".mmm..", "mmmm..", "..mm..", "..mm..", "..mm..", "mmmmmm", "mmmmmm"],
    "pente": ["pppppppppppp", "pWWppppppppp", "PPPPPPPPPPPP", "P.P.P.P.P.PP", "P.P.P.P.P.PP", "P.P.P.P.P.PP"],
    "grampo": [".ssssssssss.", "sWccWcccWccw", "s...........", "s...........", "sccWccWccc..", ".sssssssss.."],
    "bobe": ["PpPpPpPp", "pkkkkkkp", "PpWpWpPp", "pWpWpWpp", "PpPpPpPp", "pkkkkkkp", "PpPpPpPp"],
    "gelo": ["..aaaaaa..", ".aWWaaaaA.", "aWaaaaaaaA", "aWaaWaaaaA", "aaaaaWaaAA", ".aaaaaaAA.", "..AAAAAA.."],
    "espuma": ["..ww.ww...", ".wWWwWWwc.", "wWWwwwWWwc", "wwwWWwwwcc", ".wwWwwwwc.", "..cwwcwc..", "...cc.cc.."],
    "pedra": ["..tttt..", ".tttBBB.", "tttBBBBb", "ttBBkBBb", "tBBBBkBb", "BBBBBbbb", ".Bbbbbb.", "..bbbb.."],
    "tijolo": ["rrrrwrrrrr", "PPPPwPPPPP", "wwwwwwwwww", "rrwrrrrwrr", "PPwPPPPwPP", "wwwwwwwwww", "rrrrwrrrrr", "PPPPwPPPPP"],
    "dobradura": ["ww......cc", "www....ccs", ".www..ccs.", "..wwWccs..", "..ccWwws..", ".scc..www.", "scc....www", "cc......ww"],
    "martelo": ["......bbbb", "......BBBt", "......bbbb", "bBBBBBBBBt", "BbbbbbBBBt", "......bbbb", "......BBBt", "......bbbb"],
}


def fio(im, cor):
    out = im.copy()
    for y in range(16):
        for x in range(16):
            if im.getpixel((x, y))[3] == 0 and any(0 <= x + i < 16 and 0 <= y + j < 16 and im.getpixel((x + i, y + j))[3] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), cor)
    return out


if __name__ == "__main__":
    folha = Image.new("RGBA", (16 * len(TIROS), 16))
    for n, desenho in enumerate(TIROS.values()):
        quadro = Image.new("RGBA", (16, 16))
        largura = max(map(len, desenho))
        for y, linha in enumerate(desenho):
            for x, c in enumerate(linha):
                if c != ".":
                    quadro.putpixel(((16 - largura) // 2 + x, (16 - len(desenho)) // 2 + y), tuple(bytes.fromhex(CORES[c])) + (255,))
        folha.paste(fio(fio(quadro, INK), HOT), (n * 16, 0))
    folha.save(ASSETS / "effects/tiros.png")
    print(len(TIROS), "tiros")
