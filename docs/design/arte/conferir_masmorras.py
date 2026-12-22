"""Confere o cenário das masmorras. Uso: python conferir_masmorras.py <pasta novos/masmorras>"""
import json, sys
from pathlib import Path
from PIL import Image

spec = json.loads((Path(__file__).parent / "pecas_masmorras.json").read_text(encoding="utf8"))
falhas = achados = 0
for grupo in spec["masmorras"] + ["comum"]:
    pasta = Path(sys.argv[1]) / grupo
    if not pasta.exists():
        continue
    pecas = {}
    for nome, p in spec["comum" if grupo == "comum" else "cenario"].items():
        w, h = p["quadro"]
        pecas["kit_piso.png" if nome == "piso.png" else nome] = [48, 48] if nome == "piso.png" else [w * p["quadros"], h]
    for nome, tam in pecas.items():
        achados += 1
        erros = []
        if not (pasta / nome).exists():
            erros.append("falta o arquivo")
        else:
            im = Image.open(pasta / nome)
            if im.info:
                erros.append("tem metadados")
            im = im.convert("RGBA")
            alfa = im.getchannel("A").histogram()
            if list(im.size) != tam:
                erros.append(f"mede {im.width}x{im.height}, esperado {tam[0]}x{tam[1]}")
            if any(alfa[1:255]):
                erros.append("tem pixel meio transparente")
            if alfa[0] and (nome.startswith("parede") or nome in ("kit_piso.png", "porta_fechada.png")):
                erros.append("precisa ser opaco")
        falhas += bool(erros)
        print("FALHA" if erros else "ok   ", f"{grupo}/{nome}", "; ".join(erros))
print(achados, "peças conferidas,", falhas, "com falha")
sys.exit(1 if falhas or not achados else 0)
