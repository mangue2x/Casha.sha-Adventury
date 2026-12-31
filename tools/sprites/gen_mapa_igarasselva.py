"""Mapa ampliado da vila de Igarasselva: 96x64 células, com o núcleo antigo intacto.

Uso: python tools/sprites/gen_mapa_igarasselva.py   (precisa de opencv)
Lê o núcleo de 32x20 em tools/sprites/igarasselva/ e as peças recortadas por
recortar_mapa.py. Escreve chao.png e vila.json em assets/tilesets/igarasselva.

Depois dele, rode gen_texturas_igarasselva.py, que pinta o chao.png final.

Para mudar o terreno, edite TRAILS, CLEARINGS e WATER. As medidas são em células.
"""
import json
import random
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "assets/tilesets/igarasselva"
CORE = ROOT / "tools/sprites/igarasselva"
DOBRO = {"arvore0", "arvore1", "arvore2", "arvore3", "arvore4", "arvore5", "arvore_ancestral", "ipe", "moita", "palmeira", "toco", "cogumelo"}
T, W, H = 16, 96, 64
OFF = (30, 38)   # canto do núcleo. O mesmo de IslandMap.CORE
EARTH, WATER_ID, DEEP, WOODS = 2, 3, 4, 5

# Trilhas de terra: (largura, pontos)
TRAILS = [
    (2.2, [(31, 49), (25, 47), (21, 41), (16, 36), (12, 31)]),                    # núcleo, acampamento
    (2.0, [(12, 31), (14.5, 31), (16.5, 29), (16.5, 27)]),                       # volta da fogueira
    (2.0, [(16.5, 27), (15, 24.2), (11, 23), (7, 22.4)]),                        # acampamento, margem oeste
    (2.0, [(16, 27), (22, 26), (28, 23), (31, 19)]),                             # acampamento, margem leste
    (2.0, [(31, 20), (37, 20), (43, 22), (48.5, 24)]),                           # cachoeiras, arcos
    (2.2, [(46, 41), (46, 37), (47.2, 34), (49.3, 31), (48.5, 26), (48, 20), (48, 12)]),  # núcleo, portal 01
    (2.0, [(49, 21), (56, 20), (62, 17.5), (69, 16)]),                           # arcos, passarelas
    (2.0, [(49, 25.6), (54.5, 25.8)]),                                           # arcos, Salão do Comandante
    (2.0, [(91.5, 15.8), (91, 17), (91, 23), (87, 29), (82, 34), (76, 40), (73, 41), (70, 40)]),  # passarelas, igreja
    (2.2, [(61, 49), (64, 46), (67, 43), (70, 40)]),                             # núcleo, igreja
    (2.0, [(73, 41), (75, 44), (76.5, 45.5)]),                                   # igreja, pedras do norte
    (2.2, [(46, 56), (46, 61), (47, 61.8), (68, 61.8), (80, 61.8), (84, 61)]),   # núcleo, margem sul
    (2.0, [(46, 61.8), (38, 61.8), (33, 60.6)]),
]
# Caminho de grama, sem terra: só os cogumelos mostram.
HIDDEN = [(2.4, [(33, 60), (27, 61), (21, 60.5), (14, 60)]), (2.0, [(27, 61), (27.5, 55), (25.5, 49)])]
# Clareiras: (centro, raios)
CLEARINGS = [((11, 28.5), (7.5, 4)), ((14, 60.5), (6.5, 2)), ((7, 22), (3.5, 1.6)), ((31, 19), (3, 3)), ((48.5, 24), (5.5, 7)), ((55, 25.5), (4, 2.6)), ((92, 15.6), (3.4, 2.2)),
             ((69.5, 41), (9, 2.8)), ((91, 17), (3.2, 4)), ((68, 16.5), (2.6, 2.4)), ((82, 61), (4, 1.8)), ((87, 28), (3.5, 2.5))]
# Água: (centro, raios) e, no fim, o que volta a ser terra
WATER = [((21, 19.2), (8.6, 3.4)), ((7, 18.2), (6.4, 2.6)), ((13, 19.6), (6, 2.2)), ((80, 15.6), (10.5, 3)),
         ((79, 52), (16, 7.6)), ((64, 54.4), (8, 3.8))]
ISLETS = [((14, 20.2), (1.7, 1.5)), ((80, 50.8), (5, 2.4))]
PLANKS = [((9.5, 19.5), 2), ((16, 19.5), 6), ((70, 15), 10)]   # pontes: canto e quantas peças de 2x2
# Pedras para pisar: centros, em células
STONES = [(27.8, 17.6), (26.6, 17.3), (25.4, 17.2), (24.2, 16.9), (23.2, 16.6),
          (76.2, 44.4), (76.2, 45.4), (76.4, 46.4), (76.9, 47.5), (77.4, 48.6), (78.2, 49.6),
          (80.4, 53.4), (80.0, 54.5), (80.4, 55.6), (81.0, 56.7), (81.4, 57.8), (81.6, 58.9), (81.6, 59.8)]
# Marcos pintados no chão: peça e canto em pixels
BAKED = [("arvore_ancestral", 0, 625), ("portal_01", 612, 0), ("santuario", 1226, 722), ("passarela", 1103, 42)]
FLAT_MASK = [("cachoeira", 140, 0, 4), ("cachoeira_alta", 12, 128, 4)]
# Peças com altura: podem cobrir um jogador
STANDING = [("bau", 212, 893), ("arco_pedra", 744, 400), ("arco_pedra", 728, 308), ("arco_pedra", 728, 216), ("barraca_a", 80, 412), ("barraca_b", 150, 388),
            ("fogueira", 172, 452), ("toco", 142, 452), ("toco", 226, 446), ("coluna", 700, 296),
            ("coluna", 684, 204), ("coluna", 838, 206), ("cristal", 690, 330), ("cristal", 806, 372), ("ipe", 470, 180), ("ipe", 1406, 392),
            ("porta_salao", 832, 331), ("porta_jokenpo", 1432, 171),
            ("igreja", 985, 365), ("poste", 1052, 590), ("poste", 1158, 590)]
MUSHROOMS = [(32.6, 58.6), (29.4, 62), (28.8, 58.4), (24.4, 59), (22, 62.2), (18.4, 58.8), (10.6, 58.4), (17.4, 57.6)]
# Parte de cada peça em pé que bloqueia, em pixels a partir do canto dela
FEET = {"arco_pedra": [(0, 55, 22, 14), (58, 55, 23, 14)], "barraca_a": [(4, 22, 62, 24)], "barraca_b": [(4, 20, 68, 24)],
        "fogueira": [(4, 24, 36, 18)], "toco": [(2, 12, 17, 14)], "coluna": [(1, 28, 18, 15)], "cristal": [(2, 14, 28, 18)],
        "ipe": [(54, 80, 26, 20)], "igreja": [(40, 160, 216, 83)]}
# Nomes que o mapa mostra depois da descoberta
LANDMARKS = [(23, 16, "Gruta das Cachoeiras"), (10, 31, "Acampamento"), (14, 59, "Árvore Ancestral"), (80, 16, "Passarelas"),
             (80, 52, "Santuário da Lagoa"), (48, 30, "Arcos de pedra"), (70, 40, "Igreja dos Mariapolus")]
# Luzes dos marcos pintados: x, y, cor, alcance
LIGHTS = [(772, 92, "6ff7d6", 76), (690, 96, "b98cff", 60), (850, 96, "b98cff", 60), (366, 238, "6ff7d6", 46), (228, 900, "e07bff", 56),
          (872, 376, "ff6a5a", 60), (1472, 216, "ffcb54", 60), (1290, 780, "ffe9a8", 48), (1121, 560, "ffcf87", 70)]
OPEN = [(15, 0, 5, 3), (45 - 30, 19, 2, 1), (0, 9, 3, 1)]   # passagens novas na borda do núcleo


def strokes(items):
    m = np.zeros((H * T, W * T), np.uint8)
    for width, points in items:
        cv2.polylines(m, [np.array([(x * T, y * T) for x, y in points], np.int32)], False, 255, int(width * T))
    return m


def blobs(items):
    m = np.zeros((H * T, W * T), np.uint8)
    for (x, y), (a, b) in items:
        cv2.ellipse(m, (int(x * T), int(y * T)), (int(a * T), int(b * T)), 0, 0, 360, 255, -1)
    return m


def rough(m, amount, seed):
    """Borda irregular, para nada parecer desenhado com régua."""
    noise = np.random.default_rng(seed).normal(0, 1, (H + 2, W + 2)).astype(np.float32)
    noise = cv2.resize(noise, (W * T, H * T), interpolation=cv2.INTER_CUBIC)
    return cv2.GaussianBlur(m, (0, 0), 7).astype(np.float32) / 255 + noise * amount > 0.5


def cells(m, part):
    return m.reshape(H, T, W, T).mean(axis=(1, 3)) >= part


def tiles():
    """Os ladrilhos do núcleo, para o terreno novo falar a mesma língua."""
    ground = np.array(Image.open(CORE / "nucleo_chao.png").convert("RGB"))
    rows = json.loads((CORE / "nucleo.json").read_text(encoding="utf-8"))["tiles"]
    out = {}
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            out.setdefault(c, []).append(ground[y * T:(y + 1) * T, x * T:(x + 1) * T])
    return ground, rows, out


def carpet(options, rnd):
    return np.vstack([np.hstack([rnd.choice(options) for _ in range(W)]) for _ in range(H)])


def art(name):
    im = Image.open(ART / f"{name}.png").convert("RGBA")
    # Peças em dobro (gen_texturas_igarasselva.py) voltam à medida do mapa.
    return im.resize((im.width // 2, im.height // 2), Image.NEAREST) if name in DOBRO else im


def main():
    rnd = random.Random(20)
    core_ground, core_rows, kinds = tiles()
    grass = carpet([t for k in kinds if k not in "234" for t in kinds[k]], rnd)
    earth, sea = carpet(kinds["2"], rnd), carpet(kinds["3"] + kinds["4"], rnd)
    core = np.zeros((H, W), bool)
    core[OFF[1]:OFF[1] + 20, OFF[0]:OFF[0] + 32] = True
    core_px = np.kron(core, np.ones((T, T), bool)).astype(bool)

    water = rough(blobs(WATER), 0.05, 1) & ~rough(blobs(ISLETS), 0.02, 2)
    path = rough(strokes(TRAILS), 0.07, 3) & ~water
    open_px = rough(cv2.max(cv2.max(strokes([(w + 1.6, p) for w, p in TRAILS]), blobs(CLEARINGS)), strokes(HIDDEN)), 0.05, 4)
    open_px |= rough(blobs(ISLETS), 0.02, 2)

    # --- Chão
    img = (grass * 0.56 + np.array([4, 12, 22])).astype(np.uint8)   # mata fechada
    fringe = cv2.dilate(open_px.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
    img[fringe] = (grass[fringe] * 0.78).astype(np.uint8)
    img[open_px] = grass[open_px]
    rim = cv2.dilate(path.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    img[rim & ~water] = (150, 104, 66)
    img[path] = earth[path]
    bank = cv2.dilate(water.astype(np.uint8), np.ones((7, 7), np.uint8)) > 0
    img[bank & ~water] = (94, 78, 62)
    img[water] = sea[water]
    foam = water & (cv2.erode(water.astype(np.uint8), np.ones((5, 5), np.uint8)) == 0)
    img[foam] = (118, 196, 196)
    x0, y0 = OFF[0] * T, OFF[1] * T
    img[y0:y0 + 320, x0:x0 + 512] = core_ground

    # --- Células
    grid = np.where(cells(open_px, 0.55), 0, WOODS)
    grid[cells(path, 0.5) & (grid != WOODS)] = EARTH
    grid[cells(water, 0.4)] = WATER_ID
    for y, row in enumerate(core_rows):
        for x, c in enumerate(row):
            grid[OFF[1] + y, OFF[0] + x] = int(c)
    grid[OFF[1] + 13:OFF[1] + 15, OFF[0] + 23:OFF[0] + 29] = EARTH   # píer do lago
    x, y = OFF[0] + 17, OFF[1] + 3   # da rua ao arco da trilha
    img[y * T:(y + 1) * T, x * T:(x + 3) * T] = np.hstack(kinds["2"][:3])
    grid[y, x:x + 3] = EARTH
    edges = [(0, 0, 15, 3), (17, 0, 15, 3), (0, 0, 3, 10), (0, 12, 3, 8), (29, 0, 3, 10), (29, 12, 3, 2), (0, 19, 21, 1)]
    for x, y, w, h in edges:
        for j in range(y, y + h):
            for i in range(x, x + w):
                if not any(a <= i < a + c and b <= j < b + d for a, b, c, d in OPEN):
                    grid[OFF[1] + j, OFF[0] + i] = WOODS
    picture = Image.fromarray(img).convert("RGBA")
    pieces = []

    def block(area, margin=0.5):
        """Fecha as células que uma peça pintada ocupa de verdade."""
        name, x, y, frames = area
        im = art(name)
        im = im.crop((0, 0, im.width // frames, im.height))
        mask = np.zeros((H * T, W * T), bool)
        a = np.array(im)[..., 3] > 0
        h, w = min(a.shape[0], H * T - y), min(a.shape[1], W * T - x)
        mask[y:y + h, x:x + w] = a[:h, :w]
        grid[cells(mask, margin)] = WOODS
        return im

    painted = [(im, x, y) for (name, x, y) in BAKED for im in [block((name, x, y, 1), 0.3)]]
    for name, x, y, frames in FLAT_MASK:
        block((name, x, y, frames), 0.4)
        pieces.append([name, x, y])
    # Aberturas nos marcos: escada do portal, boca da gruta, oco da árvore, frente do santuário
    for x, y, w, h in ((47, 7, 2, 6), (22, 15, 2, 2), (28, 17, 1, 1), (13, 57, 3, 2), (79, 51, 3, 2)):
        grid[y:y + h, x:x + w] = 0
    for (x, y), count in PLANKS:
        for i in range(count):
            pieces.append(["ponte", int((x + i * 2) * T), int(y * T) + 2])
            grid[int(y + 0.5):int(y + 0.5) + 2, int(x + i * 2):int(x + i * 2) + 2] = EARTH
    stone = art("pedra_rio")
    for x, y in STONES:
        painted.append((stone, int(x * T) - 16, int(y * T) - 9))
        grid[int(y), int(x)] = EARTH
        grid[int(y), int(x - 0.5)] = EARTH
    for x, y in MUSHROOMS:
        pieces.append(["cogumelo", int(x * T) - 20, int(y * T) - 30])
    pieces += [[n, x, y] for n, x, y in STANDING]

    free = ~np.isin(grid, (WATER_ID, DEEP, WOODS))
    # --- Mata: as árvores de trás são pintadas; nenhuma cobre lugar de andar
    trees = [art(f"arvore{i}") for i in range(6)]
    busy = np.kron(free | (grid == WATER_ID), np.ones((T, T), bool)).astype(bool)
    marks = np.zeros((H * T, W * T), bool)
    for im, x, y in painted:
        a = np.array(im)[..., 3] > 0
        h, w = min(a.shape[0], H * T - y), min(a.shape[1], W * T - x)
        marks[y:y + h, x:x + w] |= a[:h, :w]
    for name, x, y, frames in FLAT_MASK:
        im = art(name)
        a = np.array(im.crop((0, 0, im.width // frames, im.height)))[..., 3] > 0
        marks[y:y + a.shape[0], x:x + a.shape[1]] |= a
    stop = busy | marks | core_px
    spots = []
    for y in range(-10, H * T - 30, 15):
        for x in range(-26, W * T - 10, 22):
            spots.append((x + rnd.randint(-7, 7), y + rnd.randint(-5, 5)))
    spots.sort(key=lambda p: p[1])
    woods = Image.new("RGBA", picture.size)
    count = 0
    bush, palm = art("moita"), art("palmeira")
    for x, y in spots:
        im = palm if rnd.random() < 0.04 else rnd.choice(trees)
        a = np.array(im)[..., 3] > 0
        sx, sy = max(0, x), max(0, y)
        ex, ey = min(W * T, x + im.width), min(H * T, y + im.height)
        if (stop[sy:ey, sx:ex] & a[sy - y:ey - y, sx - x:ex - x]).any():
            continue
        woods.alpha_composite(im.crop((sx - x, sy - y, ex - x, ey - y)), (sx, sy))
        count += 1
    shade = np.array(woods)[..., 3] > 0
    # Moitas onde a árvore não coube, para a borda ler como parede
    for cy in range(H):
        for cx in range(W):
            if grid[cy, cx] == WOODS and not core[cy, cx] and rnd.random() < 0.62:
                x, y = cx * T - 8 + rnd.randint(-3, 3), cy * T - 14
                if x < 0 or y < 0 or x + 32 > W * T or y + 32 > H * T:
                    continue
                a = np.array(bush)[..., 3] > 0
                if (stop[y:y + 32, x:x + 32] & a).any() or shade[y:y + 32, x:x + 32][a].mean() > 0.6:
                    continue
                woods.alpha_composite(bush, (x, y))
    picture.alpha_composite(woods)
    for im, x, y in painted:
        picture.alpha_composite(im.crop((0, 0, min(im.width, W * T - x), min(im.height, H * T - y))), (x, y))

    # --- Peças do núcleo, com as árvores das passagens novas retiradas
    gone = np.zeros((H * T, W * T), bool)
    for a, b, c, d in OPEN + [(0, 10, 3, 2), (29, 10, 3, 2)]:
        gone[(OFF[1] + b) * T:(OFF[1] + b + d) * T, (OFF[0] + a) * T:(OFF[0] + a + c) * T] = True
    for name, x, y in json.loads((CORE / "nucleo.json").read_text(encoding="utf-8"))["pieces"]:
        x, y = x + x0, y + y0
        if name.startswith("arvore"):
            a = np.array(art(name))[..., 3] > 0
            sx, sy, ex, ey = max(x, 0), max(y, 0), min(x + 52, W * T), min(y + 64, H * T)
            a = a[sy - y:ey - y, sx - x:ex - x]
            if gone[sy:ey, sx:ex][a].any() or marks[sy:ey, sx:ex][a].any():
                continue
            if not (np.kron(free, np.ones((T, T), bool)).astype(bool)[sy:ey, sx:ex] & a).any():
                picture.alpha_composite(art(name).crop((sx - x, sy - y, ex - x, ey - y)), (sx, sy))
                continue
        pieces.append([name, x, y])
    for name, x, y in STANDING:
        for a, b, w, h in FEET.get(name, []):
            solid = np.zeros((H * T, W * T), bool)
            solid[y + b:y + b + h, x + a:x + a + w] = True
            grid[cells(solid, 0.4)] = WOODS
    picture.convert("RGB").quantize(200, dither=0).save(ART / "chao.png", optimize=True)
    text = {"size": [W, H], "tiles": ["".join(map(str, row)) for row in grid], "pieces": pieces, "landmarks": LANDMARKS, "lights": LIGHTS}
    (ART / "vila.json").write_text(json.dumps(text, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")
    for row in text["tiles"]:
        print(row.translate(str.maketrans("012345", "..#~~ ")))
    print(count, "árvores pintadas,", len(pieces), "peças")


if __name__ == "__main__":
    main()
