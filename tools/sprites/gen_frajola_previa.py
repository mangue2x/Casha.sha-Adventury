"""Renderiza o Frajola da prévia aprovada na folha de oito ações do jogo."""
import json
from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parents[2] / "assets/pets"
CELL = 24


def draw_cat(step=0):
    sprite = Image.new("RGBA", (24, 24))
    draw = ImageDraw.Draw(sprite)
    box, poly = draw.rectangle, draw.polygon
    ink = "#292135"
    y = (0, 0, -1, -1, 0, 0, -1, -1)[step]
    fur, light = "#55506e", "#837791"
    cream = "#f4ddb3"
    shift = (0, 0, 1, 1, 0, 0, 1, 1)[step]
    poly([(8, 13), (4, 13), (2, 11 + shift), (2, 8 + shift), (1, 7 + shift),
          (0, 8 + shift), (0, 12 + shift), (3, 16), (8, 17)], fill=ink)
    poly([(7, 14), (4, 14), (2, 12 + shift), (1, 9 + shift), (1, 12 + shift),
          (4, 15), (7, 16)], fill=light)
    for index, x in enumerate((6, 11, 16)):
        lift = int((step + (index % 2) * 4) % 8 in (1, 2, 3))
        box((x, 16, x + 3, 20 - lift), fill=ink)
        box((x + 1, 18 - lift, x + 2, 19 - lift), fill=cream)
    poly([(6, 11+y), (14, 10+y), (19, 13+y), (20, 16+y), (18, 18+y),
          (6, 18+y), (4, 16+y), (4, 13+y)], fill=ink)
    poly([(6, 12+y), (13, 11+y), (18, 13+y), (18, 16+y), (16, 17+y),
          (6, 17+y), (5, 15+y)], fill=fur)
    box((6, 13+y, 9, 13+y), fill=light)
    poly([(10, 10+y), (10, 3+y), (12, 3+y), (15, 6+y), (18, 6+y),
          (20, 3+y), (21, 3+y), (22, 9+y), (23, 11+y), (23, 14+y),
          (21, 16+y), (13, 16+y), (10, 14+y)], fill=ink)
    poly([(11, 5+y), (12, 5+y), (15, 7+y), (18, 7+y), (20, 5+y), (21, 8+y),
          (21, 10+y), (22, 11+y), (22, 13+y), (20, 15+y), (13, 15+y),
          (11, 13+y)], fill=fur)
    box((20, 6+y, 20, 7+y), fill="#c37584")
    box((12, 6+y, 12, 7+y), fill="#c37584")
    poly([(17, 10+y), (18, 10+y), (19, 12+y), (21, 12+y), (21, 14+y),
          (19, 15+y), (15, 15+y), (14, 13+y), (16, 12+y)], fill=cream)
    for x in (13, 20):
        box((x, 10+y, x, 11+y), fill="#e6cb74")
    box((17, 12+y, 18, 12+y), fill="#ad6275")
    draw.point((18, 13+y), fill=ink)
    box((11, 15+y, 13, 16+y), fill="#4f9b92")
    draw.point((13, 16+y), fill="#e7bf65")
    return sprite, y


def pose(row, step):
    sprite, y = draw_cat(step if row in (1, 3, 4) else 0)
    art = Image.new("RGBA", sprite.size)
    shift_x = shift_y = 0
    if row in (2, 5):
        sprite = sprite.resize((CELL, 19), Image.Resampling.NEAREST)
        shift_y = 4
    elif row == 3:
        shift_x = (0, -1, -1, 1, 2, 1, 0, 0)[step]
    elif row == 4:
        shift_y = (0, -1, -2, -3, -3, -2, -1, 0)[step]
    elif row == 6:
        shift_y = (0, -1, -1, 0, 0, -1, -1, 0)[step]
    elif row == 7:
        shift_x = (0, -1, 0, -1, 0, -1, 0, 0)[step]
    art.alpha_composite(sprite, (shift_x, shift_y))
    draw = ImageDraw.Draw(art)
    if row == 5:
        for x in (13, 20):
            draw.point((x, 12), fill="#292135")
            draw.point((x, 13), fill="#55506e")
        drift = step % 4
        draw.line([(18, 6-drift), (21, 6-drift), (18, 9-drift), (21, 9-drift)], fill="#aeb1db")
    elif row == 6 and step in (1, 2, 5, 6):
        draw.line((5, 5, 9, 5), fill="#e7bf65")
        draw.line((7, 3, 7, 7), fill="#e7bf65")
    top = round((7 + y) * sprite.height / CELL)
    return art, [16 + shift_x, top + shift_y]


def main():
    atlas = Image.new("RGBA", (CELL * 8, CELL * 8))
    heads = []
    for row in range(8):
        for column in range(8):
            sprite, head = pose(row, column)
            atlas.paste(sprite, (column * CELL, row * CELL))
            heads.append(head)
    atlas.save(OUT / "frajola_previa.png", optimize=True)
    (OUT / "frajola_previa_cabeca.json").write_text(json.dumps(heads) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
