"""Recorta do mapa de referência os marcos de Igarasselva, em tamanho natural.

Uso: python tools/sprites/recortar_mapa.py Mapa.png
As coordenadas são do mapa de 1536x1024: 16 pixels por célula, como no jogo.
Precisa de opencv. O mapa grande não fica no repositório.
"""
import sys

import cv2
import numpy as np
from PIL import Image

OUT = "assets/tilesets/igarasselva"
INK = (35, 26, 48)
# nome: contorno
PIECES = {
    "cachoeira": [(140, 0), (215, 0), (240, 46), (262, 56), (292, 60), (304, 92), (300, 130), (285, 158), (330, 164), (352, 172),
                  (398, 186), (424, 200), (424, 252), (402, 262), (372, 250), (330, 256), (318, 274), (246, 280), (222, 262), (192, 270),
                  (168, 262), (160, 200), (152, 168), (196, 156), (200, 112), (152, 104), (152, 72), (182, 60), (150, 30)],
    "cachoeira_alta": [(152, 72), (182, 60), (196, 50), (240, 46), (262, 56), (292, 60), (304, 92), (300, 130), (285, 158), (262, 168),
                       (206, 168), (196, 156), (200, 112), (152, 104)],
    "portal_01": [(612, 120), (618, 70), (640, 24), (700, 10), (760, 0), (850, 10), (900, 30), (924, 80), (924, 140), (900, 168),
                  (850, 176), (800, 198), (794, 202), (742, 202), (728, 196), (680, 180), (626, 164)],
    "arco_pedra": [(746, 470), (746, 440), (744, 425), (760, 408), (785, 402), (806, 408), (824, 425), (824, 440), (820, 470), (800, 470),
                   (802, 436), (795, 422), (782, 416), (768, 422), (764, 436), (766, 470)],
    "barraca_a": [(80, 455), (82, 440), (98, 412), (125, 418), (148, 452), (102, 459)],
    "barraca_b": [(136, 415), (158, 388), (164, 395), (190, 394), (212, 425), (166, 433), (140, 424)],
    "fogueira": [(174, 460), (184, 448), (192, 430), (197, 432), (206, 446), (217, 455), (214, 468), (195, 473), (178, 468)],
    "toco": [(222, 433), (232, 428), (242, 434), (242, 450), (232, 454), (222, 450)],
    "arvore_ancestral": [(0, 770), (0, 740), (40, 725), (80, 690), (130, 670), (140, 640), (200, 630), (250, 625), (300, 640), (330, 680),
                         (350, 700), (375, 735), (370, 760), (330, 778), (300, 800), (300, 846), (350, 886), (396, 934), (380, 944),
                         (330, 925), (292, 944), (262, 940), (262, 926), (194, 926), (194, 954), (160, 928), (150, 946), (120, 930),
                         (90, 930), (46, 924), (52, 906), (100, 880), (130, 860), (160, 838), (166, 815), (140, 806), (60, 800), (30, 780)],
    "passarela": [(1103, 118), (1103, 142), (1115, 150), (1127, 204), (1150, 204), (1155, 150), (1180, 146), (1250, 162), (1310, 160),
                  (1390, 132), (1392, 143), (1420, 150), (1435, 204), (1460, 204), (1462, 150), (1478, 142), (1478, 118), (1468, 116),
                  (1470, 78), (1478, 62), (1440, 84), (1384, 64), (1384, 108), (1330, 130), (1300, 137), (1240, 141), (1190, 121)],
    "igreja": [(1114, 365), (1124, 365), (1124, 374), (1132, 376), (1132, 384), (1124, 386), (1125, 396), (1145, 408), (1160, 422),
               (1160, 440), (1172, 448), (1180, 436), (1190, 436), (1198, 446), (1256, 490), (1250, 500), (1240, 502), (1240, 580),
               (1200, 582), (1200, 612), (1040, 612), (1038, 582), (1000, 580), (1000, 502), (985, 500), (985, 490), (1040, 448),
               (1048, 436), (1060, 436), (1066, 450), (1080, 440), (1078, 422), (1096, 408), (1112, 396), (1113, 386), (1106, 384),
               (1106, 376), (1114, 374)],
    "santuario": [(1226, 765), (1235, 750), (1260, 750), (1270, 728), (1300, 722), (1330, 738), (1345, 765), (1335, 790), (1338, 814),
                  (1254, 814), (1256, 790), (1240, 772)],
    "pedra_rio": [(1232, 735), (1240, 730), (1256, 732), (1262, 740), (1258, 747), (1240, 748), (1233, 742)],
    "cogumelo": [(98, 936), (106, 922), (118, 919), (130, 922), (138, 934), (130, 941), (128, 955), (114, 955), (112, 941)],
    "cristal": [(820, 110), (825, 95), (830, 98), (835, 86), (842, 98), (848, 97), (851, 108), (845, 118), (826, 118)],
    "coluna": [(824, 170), (832, 164), (843, 168), (843, 206), (824, 206)],
    "ipe": [(452, 96), (460, 80), (478, 74), (482, 60), (508, 50), (546, 52), (568, 66), (572, 80), (580, 98), (566, 112), (544, 106),
            (530, 124), (528, 150), (512, 150), (510, 126), (490, 104), (470, 110)],
    "palmeira": [(355, 90), (360, 70), (380, 58), (398, 72), (402, 50), (418, 48), (408, 66), (430, 60), (438, 76), (440, 92), (424, 86),
                 (422, 106), (408, 96), (406, 128), (392, 128), (393, 98), (380, 106), (374, 88)],
}
FLOWS = [(200, 62, 262, 156), (252, 180, 304, 262)]  # quedas da cachoeira


def clean(im):
    """Tira do desenho o que o jogo põe vivo: macacos, padres e o baú."""
    hole = np.zeros(im.shape[:2], np.uint8)
    for x1, y1, x2, y2 in ((1428, 96, 1462, 124), (1226, 112, 1262, 141), (1292, 106, 1330, 136)):
        hole[y1:y2, x1:x2] = 255
    im = cv2.inpaint(im, hole, 5, cv2.INPAINT_TELEA)
    for x in range(1038, 1090):  # base da fachada, atrás dos padres
        im[572:592, x] = im[566:567, x]
        im[592:613, x] = im[592:613, 1094]
    for x in range(1150, 1202):
        im[572:592, x] = im[566:567, x]
        im[592:613, x] = im[592:613, 1146]
    rng = np.random.default_rng(3)
    for y in range(876, 926):  # o oco da árvore fica vazio
        for x in range(196, 260):
            im[y, x] = (52, 26, 38) if rng.random() < 0.9 else (92, 44, 70)
    return im


def only_wood(piece):
    """A mata pintada entre as cordas da passarela vira transparência."""
    a = np.array(piece)
    r, g, b = (a[..., i].astype(int) for i in range(3))
    wood = ((r > g + 8) & (r > b + 25) & (a[..., 3] > 0)).astype(np.uint8)
    count, marks, stats, _ = cv2.connectedComponentsWithStats(wood, connectivity=8)
    for i in range(1, count):
        if stats[i, cv2.CC_STAT_AREA] < 14:
            wood[marks == i] = 0
    near = cv2.dilate(wood, np.ones((3, 3), np.uint8))
    a[..., 3] = np.where(near > 0, 255, 0)
    a[(near > 0) & (wood == 0), :3] = INK
    return Image.fromarray(a, "RGBA")


def cut(im, points):
    xs, ys = zip(*points)
    x, y, w, h = min(xs), min(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
    mask = np.zeros((h, w), np.uint8)
    cv2.fillPoly(mask, [np.array([(a - x, b - y) for a, b in points], np.int32)], 255)
    rgb = Image.fromarray(im[y:y + h, x:x + w, ::-1]).quantize(40, dither=0).convert("RGB")
    out = np.dstack([np.array(rgb), mask])
    inner = cv2.erode(np.pad(mask, 1), np.ones((3, 3), np.uint8))[1:-1, 1:-1]
    out[(mask > 0) & (inner == 0), :3] = INK
    return Image.fromarray(out, "RGBA")


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h))
    for i, frame in enumerate(frames):
        out.paste(frame, (i * w, 0))
    return out


def flowing(im, name, frames=4):
    """A água desce: cinco pixels por quadro."""
    out = []
    for i in range(frames):
        now = im.copy()
        for x1, y1, x2, y2 in FLOWS:
            part = im[y1:y2, x1:x2]
            wet = (part[..., 0].astype(int) > part[..., 2].astype(int) + 25) | (part.min(axis=2) > 205)
            moved = np.roll(part, 5 * i, axis=0)
            wet2 = np.roll(wet, 5 * i, axis=0)
            now[y1:y2, x1:x2] = np.where((wet & wet2)[..., None], moved, part)
        out.append(cut(now, PIECES[name]))
    return out


def burning(im, frames=3):
    fire = cut(im, PIECES["fogueira"])
    out = [fire]
    for i in range(1, frames):
        a = np.array(fire)
        hot = (a[..., 0] > 200) & (a[..., 1] > 90) & (a[..., 2] < 120) & (a[..., 3] > 0)
        b = a.copy()
        for y in range(2, 26):
            row = np.where(hot[y])[0]
            if len(row):
                shift = [0, 1, -1][(y // 4 + i) % 3]
                b[y, row] = a[y, np.clip(row + shift, row[0], row[-1])]
        out.append(Image.fromarray(b, "RGBA"))
    return out


if __name__ == "__main__":
    art = clean(cv2.imread(sys.argv[1])[:, :, :3])
    for name, points in PIECES.items():
        if name.startswith("cachoeira"):
            piece = sheet(flowing(art, name))
        elif name == "fogueira":
            piece = sheet(burning(art))
        else:
            piece = cut(art, points)
            if name == "passarela":
                piece = only_wood(piece)
        piece.save(f"{OUT}/{name}.png")
