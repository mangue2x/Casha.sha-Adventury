"""Desenha o Uber visto da calçada, em 1x: uber_lado.png, com os três dentro, e
uber_vazio.png, só com o motorista, em assets/abertura/.

Uso: python tools/abertura/gera_uber.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

W, H = 88, 42
MOTORISTA = [(40, "#2c2233", "#8a5a44")]
AMIGOS = [(57, "#4a3020", "#a87a5c"), (64, "#1c161f", "#96664c")]
OUT, DARK, BODY, LIGHT, SHINE = "#15111f", "#34364a", "#50536a", "#6d7189", "#a3a7bb"
GLASS, GLASS_2, SHADE, LAMP = "#1b2744", "#36527c", "#0f1424", "#c98a58"


def carro(people):
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)

    # Sombra no asfalto
    d.ellipse((3, 34, 84, 41), fill=(12, 9, 24, 130))
    # Carroceria: contorno e depois o miolo
    shell = [(2, 21), (4, 18), (17, 15), (29, 4), (33, 2), (62, 2), (68, 4), (79, 15), (84, 18), (85, 31), (83, 34), (4, 34), (2, 31)]
    d.polygon(shell, fill=BODY, outline=OUT)
    d.polygon([(4, 20), (17, 17), (80, 17), (83, 20), (83, 23), (3, 23)], fill=LIGHT)      # ombro iluminado
    d.rectangle((3, 28, 84, 33), fill=DARK)                                                 # saia
    d.line((3, 34, 84, 34), fill=OUT)
    d.line((34, 3, 61, 3), fill=SHINE)                                                      # teto
    d.line((32, 4, 64, 4), fill=LIGHT)
    d.line((6, 18, 16, 16), fill=SHINE)                                                     # capô
    d.line((20, 17, 78, 17), fill=SHINE)
    # Vidros
    d.polygon([(20, 15), (31, 6), (35, 6), (35, 15)], fill=GLASS, outline=OUT)
    d.rectangle((37, 6, 53, 15), fill=GLASS, outline=OUT)
    d.polygon([(55, 6), (64, 6), (74, 15), (55, 15)], fill=GLASS, outline=OUT)
    for x in (30, 49, 64):                                                                  # reflexo do poste
        d.line((x, 8, x - 5, 14), fill=GLASS_2)
        d.line((x + 1, 8, x - 4, 14), fill=GLASS_2)
    # Quem está dentro: motorista na frente, os dois amigos atrás
    for x, hair, skin in people:
        d.rectangle((x, 9, x + 4, 11), fill=hair)
        d.rectangle((x, 12, x + 4, 14), fill=skin)
    # Portas, maçanetas e retrovisor
    for x in (36, 54):
        d.line((x, 16, x, 32), fill=OUT)
    d.line((71, 16, 71, 25), fill=DARK)
    for x in (48, 65):
        d.line((x, 21, x + 4, 21), fill=OUT)
        d.line((x, 20, x + 4, 20), fill=SHINE)
    d.rectangle((21, 14, 25, 17), fill=DARK, outline=OUT)
    d.line((22, 14, 24, 14), fill=SHINE)
    d.line((26, 28, 60, 28), fill=BODY)
    # Farol, lanterna e para-choques
    d.polygon([(3, 20), (10, 19), (11, 22), (3, 23)], fill="#ffe7a3", outline=OUT)
    d.rectangle((4, 21, 6, 21), fill="#ffffff")
    d.rectangle((82, 19, 84, 24), fill="#e8534f", outline=OUT)
    d.line((3, 26, 9, 26), fill=OUT)
    d.line((3, 29, 8, 29), fill=LAMP)
    d.line((78, 29, 84, 29), fill=OUT)
    # Rodas
    for x in (19, 68):
        d.pieslice((x - 9, 23, x + 9, 41), 180, 360, fill=OUT)
        d.ellipse((x - 7, 26, x + 7, 40), fill="#1d1a28", outline=OUT)
        d.ellipse((x - 4, 29, x + 4, 37), fill="#8b8fa3", outline="#3a3b4c")
        d.line((x - 3, 33, x + 3, 33), fill="#3a3b4c")
        d.line((x, 30, x, 36), fill="#3a3b4c")
        d.point((x - 2, 31), fill="#dfe2ec")
    return im


out = Path(__file__).resolve().parents[2] / "assets/abertura"
carro(MOTORISTA + AMIGOS).save(out / "uber_lado.png")
carro(MOTORISTA).save(out / "uber_vazio.png")
