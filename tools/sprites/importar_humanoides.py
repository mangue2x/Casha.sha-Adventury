#!/usr/bin/env python3
"""Traz o pacote Humanoides (arte pronta) para as pastas do jogo.

Uso: python tools/sprites/importar_humanoides.py CAMINHO/Humanoides

O pacote usa números nos arquivos; aqui cada inimigo ganha o id de
data/enemies.json. O contorno do pacote (#181326) vira o do jogo (#1b1424), e
os .tres passam a apontar para a folha no lugar novo. Rodar de novo com o mesmo
pacote dá os mesmos arquivos.
"""
import json
import re
import sys
import unicodedata
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets"
OUTLINE = ((24, 19, 38), (27, 20, 36))
AURAS = ["frenetico", "blindado", "eletrico", "congelante", "duplicador", "regenerador", "sombrio", "guardiao"]
SHEET = (576, 2304)


def slug(name: str) -> str:
    plain = unicodedata.normalize("NFD", name).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "_", plain).strip("_")


def save(source: Path, target: Path) -> None:
    image = Image.open(source).convert("RGBA")
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            if pixels[x, y][:3] == OUTLINE[0]:
                pixels[x, y] = OUTLINE[1] + pixels[x, y][3:]
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target, optimize=True)


def main(pack: Path) -> None:
    catalog = json.loads((pack / "catalogo.json").read_text(encoding="utf-8"))
    for mob in catalog["mobs"]:
        source = pack / mob["arquivo"]
        assert Image.open(source).size == SHEET, source
        name, group = slug(mob["nome"]), slug(mob["grupo"])
        folder = ROOT / "enemies" / "humanoids" / group
        save(source, folder / f"{name}.png")
        save(source.with_name(source.stem + "_arma.png"), ROOT / "enemies" / "weapons" / f"{name}.png")
        frames = source.with_suffix(".tres").read_text(encoding="utf-8")
        old = f'path="{source.name}"'
        assert frames.count(old) == 1, source
        (folder / f"{name}.tres").write_text(
            frames.replace(old, f'path="res://assets/enemies/humanoids/{group}/{name}.png"'),
            encoding="utf-8", newline="\n")
        print(group, name)
    for source in sorted((pack / "FX").glob("*.png")):
        save(source, ROOT / "enemies" / ("elites" if source.stem in AURAS else "effects") / source.name)
    for source in sorted((pack / "UI").glob("*.png")):
        save(source, ROOT / "ui" / "difficulty" / (source.stem.lower() + ".png"))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
