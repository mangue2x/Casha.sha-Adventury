"""Mede quanto o corpo de cada folha própria sai do lugar em cada quadro e grava data/armor_fit.json, para a armadura
acompanhar o corpo. Execute na raiz com Python e Pillow."""
import json
from PIL import Image

# head: quanto o elmo sobe para os olhos aparecerem. poses: quadros em que o corpo deita, vira ou some.
LINEAGES = {
    "crianca": {"head": 0, "poses": {"9": "deitado", "10": "virado"}},
    "mendigo": {"head": -1, "poses": {"12": "deitado"}},
    "clt": {"head": -1, "poses": {"12": "deitado"}},
    "taroba": {"head": -1, "poses": {"9": "sem", "10": "sem", "12": "deitado"}},
    "peludinho": {"head": -1, "poses": {"12": "deitado"}},
    "mariapolus": {"head": -1, "poses": {"12": "deitado"}},
    "ratao": {"head": -1, "poses": {"12": "deitado"}},
}
NOTE = ("Encaixe da armadura nas folhas próprias, gerado por tools/sprites/encaixe_armaduras.py. shifts: [x, y] do corpo em "
        "cada quadro, por direção (baixo, cima, direita, esquerda) e coluna da folha. head: ajuste do elmo em y.")


def shift(sheet, row, column):
    """O deslocamento que mais repete a cabeça do primeiro quadro."""
    first = sheet.crop((0, row * 16, 16, row * 16 + 16)).load()
    here = sheet.crop((column * 16, row * 16, column * 16 + 16, row * 16 + 16)).load()
    best, found = -1, [0, 0]
    for dy in sorted(range(-2, 5), key=abs):
        for dx in sorted(range(-2, 3), key=abs):
            same = sum(1 for y in range(11) for x in range(16)
                       if first[x, y][3] > 200 and 0 <= x + dx < 16 and 0 <= y + dy < 16 and here[x + dx, y + dy] == first[x, y])
            if same > best:
                best, found = same, [dx, dy]
    return found


entries = []
for name, fit in LINEAGES.items():
    art = Image.open(f"assets/characters/{name}.png").convert("RGBA")
    entries.append({"id": name, **fit, "shifts": [[shift(art, r, c) for c in range(13)] for r in range(4)]})
rows = ",\n".join("    " + json.dumps(e, ensure_ascii=False) for e in entries)
with open("data/armor_fit.json", "w", encoding="utf8", newline="\n") as out:
    out.write('{\n  "schema_version": 1,\n  "category": "armor_fit",\n  "owner_agent": 9,\n  "note": %s,\n  "entries": [\n%s\n  ]\n}\n'
              % (json.dumps(NOTE, ensure_ascii=False), rows))
