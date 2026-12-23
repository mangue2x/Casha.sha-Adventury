"""Fundos dos interiores e as peças pequenas que não vieram das artes de referência.

Uso: python tools/sprites/gen_interiores.py
Cada fundo tem só parede e piso, em 304x140; os móveis são peças separadas, em
assets/interiores, recortadas das referências por recortar_interiores.py.
"""
import os
import random

from PIL import Image, ImageDraw

INK = "#231a30"
W, H, WALL = 304, 140, 58
OUT = "assets/interiores"

# nome: (parede clara, parede escura, rodapé, viga, piso claro, piso escuro, tipo de piso)
ROOMS = {
    "zefinha": ("#ecd6b0", "#dcc096", "#8a5638", "#5c3527", "#ab6a45", "#8b5236", "tabua"),
    "cozinha": ("#e9c3a4", "#d9ab8c", "#7a4630", "#5c3326", "#b06c43", "#8f5335", "tabua"),
    "cartografo": ("#e6cdb6", "#d3b59c", "#7a4a35", "#5a3428", "#a8683f", "#885032", "tabua"),
    "quarto": ("#e8c9ad", "#d8b394", "#84503a", "#5c3527", "#a9663d", "#8a4f31", "tabua"),
    "costura": ("#eac4b8", "#dcaba2", "#8a4f42", "#5e3430", "#b3714a", "#92583a", "tabua"),
    "ferraria": ("#8c7a78", "#766566", "#4a3b42", "#4a2f2a", "#59505e", "#453d4b", "pedra"),
    "estufa": ("#a99a6c", "#93855c", "#5c4a30", "#4c3a26", "#9a6440", "#7c4e33", "tabua"),
    "mercearia": ("#c98e5c", "#b67c4e", "#6b3f2a", "#532f22", "#a5683f", "#875132", "tabua"),
    "deposito": ("#b08c70", "#9b785f", "#644030", "#4e2e22", "#99613d", "#7b4c31", "tabua"),
    "pesca": ("#9c6440", "#865335", "#5a3426", "#452720", "#ad7048", "#8e5838", "tabua"),
    "companheiros": ("#f0cfb0", "#e2ba98", "#8b5138", "#643a2a", "#b7764b", "#97603c", "tabua"),
    "galeria": ("#4a2f6e", "#3d2560", "#6a3f94", "#2a1842", "#4a3466", "#3a2752", "ladrilho"),
    "terminal_mata": ("#8a5a38", "#744a2d", "#4f3020", "#4a2d1e", "#a5673d", "#84502f", "tabua"),
    "companheiros_mata": ("#5d6b3c", "#4d5a31", "#6b4226", "#4a2d1e", "#aa6c40", "#885432", "tabua"),
    "feira_mata": ("#7d5534", "#69462a", "#4a2e1e", "#4a2d1e", "#a86a3f", "#865231", "tabua"),
    "sala_01": ("#4c4a4e", "#3e3d42", "#2f4a3c", "#3a2a22", "#8f5a3a", "#70452c", "tabua"),
    "terminal": ("#e6d3b4", "#d3bd9b", "#2f6aa0", "#5e3829", "#b08a63", "#96724f", "ladrilho"),
}


def new(w, h):
    im = Image.new("RGBA", (w, h))
    return im, ImageDraw.Draw(im)


def box(d, x, y, w, h, fill, line=INK):
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=fill, outline=line)


def shade(color, k):
    r, g, b = (int(color[i:i + 2], 16) for i in (1, 3, 5))
    return tuple(max(0, min(255, int(c * k))) for c in (r, g, b))


def background(name, spec):
    wall, wall2, base, beam, floor, floor2, kind = spec
    rng = random.Random(name)
    im, d = new(W, H)
    d.rectangle((0, 0, W, WALL), fill=wall)
    if name in ("pesca", "mercearia", "galeria") or name.endswith("_mata"):  # parede de tábuas
        for x in range(0, W, 13):
            d.line((x, 0, x, WALL), fill=wall2)
            d.point((x + 6, rng.randrange(12, WALL - 8)), fill=shade(wall, 0.72))
    else:  # reboco com manchas e tijolos à mostra
        for _ in range(70):
            x, y = rng.randrange(W), rng.randrange(8, WALL - 8)
            d.line((x, y, x + rng.randrange(2, 7), y), fill=wall2)
        for _ in range(9):
            x, y = rng.randrange(8, W - 20), rng.randrange(12, WALL - 14)
            for i in range(3):
                d.rectangle((x + i * 5 + (i % 2) * 2, y + i % 2 * 3, x + 3 + i * 5 + (i % 2) * 2, y + 1 + i % 2 * 3), fill=wall2)
    d.rectangle((0, 0, W, 4), fill=beam)
    d.line((0, 1, W, 1), fill=shade(beam, 1.35))
    d.line((0, 5, W, 5), fill=INK)
    d.rectangle((0, 6, W, 7), fill=shade(wall, 0.78))
    for x in range(22, W, 52):  # pontas das vigas
        box(d, x, 3, 7, 6, beam)
        d.line((x + 1, 4, x + 5, 4), fill=shade(beam, 1.4))
    d.rectangle((0, WALL - 7, W, WALL - 2), fill=base)
    d.line((0, WALL - 7, W, WALL - 7), fill=shade(base, 1.35))
    if name == "terminal":
        d.rectangle((0, WALL - 11, W, WALL - 8), fill="#e7b33c")
    d.rectangle((0, WALL - 1, W, WALL - 1), fill=INK)
    d.rectangle((0, WALL, W, H), fill=floor)
    if kind == "tabua":
        for row, y in enumerate(range(WALL, H, 8)):
            for x in range(0, W, 2):
                if rng.random() < 0.10:
                    d.line((x, y + rng.randrange(2, 7), x + rng.randrange(3, 9), y + rng.randrange(2, 7)), fill=shade(floor, rng.choice([0.94, 1.06])))
            d.line((0, y, W, y), fill=floor2)
            d.line((0, y + 1, W, y + 1), fill=shade(floor, 1.09))
            for x in range(rng.randrange(40), W, 46):
                d.line((x, y, x, y + 7), fill=floor2)
                d.point((x + 2, y + 3), fill=shade(floor2, 0.8))
    elif kind == "pedra":
        for row, y in enumerate(range(WALL, H, 9)):
            x = -rng.randrange(12)
            while x < W:
                w = rng.randrange(13, 23)
                d.rectangle((x, y, x + w, y + 8), fill=shade(floor, rng.choice([0.92, 1.0, 1.0, 1.08])), outline=floor2)
                d.line((x + 1, y + 1, x + w - 2, y + 1), fill=shade(floor, 1.2))
                x += w
    else:
        for row, y in enumerate(range(WALL, H, 12)):
            for col, x in enumerate(range(0, W, 19)):
                d.rectangle((x, y, x + 19, y + 12), fill=floor if (row + col) % 2 else shade(floor, 0.9), outline=floor2)
                d.line((x + 1, y + 1, x + 17, y + 1), fill=shade(floor, 1.12))
    # A parede faz sombra no piso, e as laterais fecham a sala.
    veil, v = new(W, H)
    v.rectangle((0, WALL, W, WALL + 3), fill=(30, 16, 40, 70))
    v.rectangle((0, WALL + 4, W, WALL + 7), fill=(30, 16, 40, 34))
    v.rectangle((W - 9, WALL, W, H), fill=(30, 16, 40, 40))
    im = Image.alpha_composite(im, veil)
    d = ImageDraw.Draw(im)
    for x in (0, W - 5):
        d.rectangle((x, 0, x + 4, H), fill=beam)
        d.line((x + 1, 0, x + 1, H), fill=shade(beam, 1.35))
        d.line((x + (4 if x == 0 else 0), 0, x + (4 if x == 0 else 0), H), fill=INK)
    d.rectangle((0, H - 5, W, H), fill=beam)  # soleira, com a porta da rua no meio
    d.line((0, H - 5, W, H - 5), fill=INK)
    d.rectangle((138, H - 5, 166, H), fill=shade(floor, 1.1))
    for x in (134, 166):
        box(d, x, H - 8, 5, 8, shade(base, 1.2))
    if name.endswith("_mata") or name == "sala_01":
        vines(d, rng)
    im.save(f"{OUT}/fundo_{name}.png")


def vines(d, rng):
    """Cipós pendurados na viga, com folhas dos dois lados."""
    for x in range(8, W - 6, 11):
        size = rng.choice([4, 7, 9, 13, 18, 26]) if x < 40 or x > W - 44 else rng.choice([3, 4, 6, 8])
        for y in range(5, 5 + size, 3):
            wave = x + rng.randrange(-1, 2)
            leaf = rng.choice(["#3f7a2e", "#5a9a35", "#7fbf3f"])
            d.line((wave, y, wave, y + 3), fill="#2c4a24")
            d.rectangle((wave - 3, y, wave - 1, y + 1), fill=leaf)
            d.rectangle((wave + 1, y + 1, wave + 3, y + 2), fill=shade(leaf, 0.8))


def door(name, frame, leaf, mark):
    """Porta interna de frente, 24x40."""
    im, d = new(24, 40)
    d.rounded_rectangle((0, 0, 23, 45), 6, fill=frame, outline=INK)
    d.line((3, 3, 3, 39), fill=shade(frame, 1.35))
    d.rounded_rectangle((4, 4, 19, 45), 4, fill=leaf, outline=INK)
    for x in (8, 12, 16):
        d.line((x, 6, x, 39), fill=shade(leaf, 0.78))
    d.line((6, 9, 6, 38), fill=shade(leaf, 1.25))
    d.rectangle((4, 14, 19, 15), fill=shade(leaf, 0.65))
    d.rectangle((4, 31, 19, 32), fill=shade(leaf, 0.65))
    d.rectangle((15, 23, 16, 25), fill="#ffcb54")
    if mark:
        d.rectangle((9, 7, 14, 11), fill=mark, outline=INK)
    im.save(f"{OUT}/{name}.png")


def small_pieces():
    # Espelho de corpo inteiro
    im, d = new(24, 48)
    d.rounded_rectangle((2, 0, 21, 41), 8, fill="#a8672f", outline=INK)
    d.rounded_rectangle((5, 3, 18, 38), 6, fill="#9fd4dd", outline="#6b3f22")
    d.line((8, 12, 13, 7), fill="#e8fbff"); d.line((8, 16, 16, 8), fill="#cdeff4")
    d.line((9, 32, 15, 26), fill="#cdeff4")
    d.line((5, 1, 15, 1), fill="#d79a52")
    for x in (3, 17):
        box(d, x, 41, 4, 7, "#7a4526")
    im.save(f"{OUT}/espelho.png")
    # Pedestal do troféu
    im, d = new(22, 20)
    box(d, 1, 0, 20, 5, "#c98a4a"); d.line((2, 1, 18, 1), fill="#eab777")
    box(d, 4, 4, 14, 12, "#99602f"); d.line((5, 6, 5, 14), fill="#c98a4a")
    d.rectangle((9, 8, 12, 11), fill="#ffcb54", outline="#6b3f22")
    box(d, 1, 15, 20, 5, "#7a4526")
    im.save(f"{OUT}/pedestal.png")
    # Caderno aberto sobre um atril
    im, d = new(20, 26)
    d.line((10, 10, 10, 24), fill=INK, width=4); d.line((10, 10, 10, 24), fill="#8a5433", width=2)
    box(d, 4, 22, 12, 4, "#7a4526")
    d.polygon([(0, 3), (9, 5), (19, 3), (19, 13), (10, 15), (0, 13)], fill="#f4e7c9", outline=INK)
    d.line((10, 5, 10, 14), fill="#b79a72")
    for y in (6, 8, 10):
        d.line((3, y, 7, y + 1), fill="#a8763f"); d.line((12, y + 1, 16, y), fill="#a8763f")
    im.save(f"{OUT}/caderno.png")
    # Lampião pendurado no teto
    im, d = new(12, 24)
    d.line((5, 0, 5, 8), fill="#6b4a35", width=2)
    box(d, 1, 8, 10, 4, "#7a4526"); d.rectangle((2, 12, 9, 19), fill="#ffcb54", outline=INK)
    d.rectangle((4, 13, 7, 18), fill="#fff2b8"); box(d, 1, 19, 10, 4, "#7a4526")
    im.save(f"{OUT}/lampiao_teto.png")
    # Passagem na parede da direita, vista de lado
    im, d = new(14, 46)
    d.polygon([(0, 8), (13, 0), (13, 45), (0, 45)], fill="#5a3480", outline=INK)
    d.polygon([(3, 11), (12, 6), (12, 44), (3, 44)], fill="#1b1030", outline="#b98cff")
    for x in (5, 8, 11):
        d.line((x, 12, x, 36 - x % 3 * 3), fill="#8a4fc0")
    d.rectangle((3, 41, 12, 44), fill="#ffcb54")
    im.save(f"{OUT}/passagem_galeria.png")
    # Ponte de corda do macaquinho
    im, d = new(104, 20)
    sag = [round(8 * (1 - ((x - 51.5) / 51.5) ** 2)) for x in range(104)]
    for x in range(104):
        d.point((x, 1 + sag[x]), fill="#e0b068"); d.point((x, 2 + sag[x]), fill="#8a5a2c")
        d.rectangle((x, 9 + sag[x], x, 11 + sag[x]), fill="#6b3f22" if x % 6 == 0 else "#c98a4a")
        d.point((x, 8 + sag[x]), fill=INK); d.point((x, 12 + sag[x] if sag[x] < 8 else 19), fill=INK)
    for x in range(3, 104, 14):
        d.line((x, 2 + sag[x], x, 9 + sag[x]), fill="#b07a40")
    im.save(f"{OUT}/ponte_corda.png")
    # Mural de cortiça
    im, d = new(44, 30)
    box(d, 0, 0, 44, 30, "#8a5433"); box(d, 3, 3, 38, 24, "#c99a63", "#6b3f22")
    for x, y, c in ((6, 6, "#f4e7c9"), (17, 8, "#cfe6ef"), (28, 5, "#f4e7c9"), (9, 16, "#ffe08a"), (25, 16, "#f3c3b0")):
        d.rectangle((x, y, x + 9, y + 8), fill=c, outline="#8a6a48")
        d.line((x + 2, y + 4, x + 7, y + 4), fill="#8a6a48"); d.line((x + 2, y + 6, x + 5, y + 6), fill="#8a6a48")
        d.point((x + 4, y + 1), fill="#d8433f")
    im.save(f"{OUT}/mural.png")
    # Mapa das linhas de ônibus
    im, d = new(48, 32)
    box(d, 0, 0, 48, 32, "#5e3829"); box(d, 2, 2, 44, 28, "#efe0bd", "#8a6a48")
    pts = [(7, 23), (14, 15), (22, 19), (29, 9), (40, 13)]
    d.line(pts, fill="#2f6aa0", width=2)
    d.line([(14, 15), (20, 7)], fill="#d8433f", width=1); d.line([(29, 9), (35, 22)], fill="#3f7a3c", width=1)
    for x, y in pts + [(20, 7), (35, 22)]:
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill="#ffcb54", outline=INK)
    im.save(f"{OUT}/mapa_linhas.png")
    # Fogareiro, com três quadros de brasa
    im, d = new(24 * 3, 26)
    for i in range(3):
        x = i * 24
        d.ellipse((x + 4, 1, x + 19, 9), fill="#4a4152", outline=INK)
        d.ellipse((x + 6, 2, x + 17, 6), fill="#c98a4a")
        d.point((x + 9 + i, 3), fill="#f4e7c9")
        d.polygon([(x + 3, 9), (x + 20, 9), (x + 17, 21), (x + 6, 21)], fill="#a8512f", outline=INK)
        d.line((x + 5, 11, x + 8, 19), fill="#d8794a")
        d.rectangle((x + 9, 13, x + 14, 18), fill="#3a1c1c")
        d.rectangle((x + 10, 15 - i % 2, x + 13, 18), fill=("#ff8a3c", "#ffb84a", "#ffcb54")[i])
        for foot in (6, 15):
            box(d, x + foot, 20, 4, 6, "#7a3a24")
    im.save(f"{OUT}/fogareiro.png")
    # Vitrine de taças: a sala desenha as medalhas por cima
    im, d = new(136, 34)
    box(d, 0, 0, 136, 34, "#7a4a9c"); box(d, 3, 3, 130, 21, "#2a1842", "#1b1030")
    d.line((1, 1, 133, 1), fill="#b98cff"); d.rectangle((3, 24, 132, 26), fill="#b98cff")
    for i in range(1, 8):
        d.line((3 + i * 16 + 1, 4, 3 + i * 16 + 1, 22), fill="#3d2560")
    for x in range(8, 132, 16):
        d.rectangle((x, 28, x + 6, 30), fill="#ffcb54")
    im.save(f"{OUT}/vitrine.png")


def lake_window():
    """Janela azul do cartógrafo: o mar da referência vira lago cercado de mata."""
    path = f"{OUT}/janela_azul.png"
    im = Image.open(path).convert("RGBA")
    rng = random.Random(4)
    glass = (17, 5, 53, 34)
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = glass
    d.rectangle(glass, fill="#a9dcef")
    d.rectangle((x0 + 5, y0 + 3, x0 + 13, y0 + 5), fill="#f1fbff"); d.rectangle((x0 + 22, y0 + 6, x0 + 29, y0 + 7), fill="#e2f5fb")
    for x in range(x0, x1 + 1):
        top = y0 + 11 + int(2 * abs(((x * 7) % 11) / 5 - 1)) - (2 if x % 9 < 4 else 0)
        d.line((x, top, x, y0 + 17), fill="#2f6b45" if x % 3 else "#3d8052")
    d.rectangle((x0, y0 + 17, x1, y0 + 17), fill="#1f4a38")
    d.rectangle((x0, y0 + 18, x1, y1), fill="#3aa39a")
    for _ in range(16):
        x, y = rng.randrange(x0, x1 - 5), rng.randrange(y0 + 19, y1)
        d.line((x, y, x + rng.randrange(2, 5), y), fill=rng.choice(["#6fcabb", "#2b857f"]))
    for x, y in ((x0 + 5, y1 - 3), (x1 - 9, y1 - 6)):  # vitórias-régias
        d.rectangle((x, y, x + 4, y + 1), fill="#6fb85a")
    d.rectangle((x0, y0, x0, y1), fill=INK); d.rectangle((x1, y0, x1, y1), fill=INK)
    d.rectangle((x0, y0, x1, y0), fill=INK); d.rectangle((x0, y1, x1, y1), fill=INK)
    im.save(f"{OUT}/janela_oeste.png")
    os.remove(path)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for room, spec in ROOMS.items():
        background(room, spec)
    door("porta_interna", "#7a4526", "#b5713f", "")
    door("porta_galeria", "#5a3480", "#8a4fc0", "#ffcb54")
    small_pieces()
    if os.path.exists(f"{OUT}/janela_azul.png"):
        lake_window()
