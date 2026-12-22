"""Confere a arte do carregamento. Uso: python conferir_carregamento.py <pasta>"""
import json, sys
from pathlib import Path
from PIL import Image

pecas = json.loads((Path(__file__).parent / "pecas_carregamento.json").read_text(encoding="utf8"))["pecas"]
falhas = achados = 0
for nome, p in pecas.items():
    arq = Path(sys.argv[1]) / nome
    if not arq.exists():
        continue
    achados += 1
    im = Image.open(arq)
    erros = ["tem metadados"] if im.info else []
    im = im.convert("RGBA")
    alfa = im.getchannel("A").histogram()
    if list(im.size) != p["tamanho"]:
        erros.append(f"mede {im.width}x{im.height}, esperado {p['tamanho'][0]}x{p['tamanho'][1]}")
    elif any(alfa[1:255]):
        erros.append("tem pixel meio transparente")
    elif p.get("opaco") and alfa[0]:
        erros.append("tem buraco transparente")
    if p.get("opaco") and im.getcolors(64) is None:
        erros.append("tem mais de 64 cores")
    falhas += bool(erros)
    print("FALHA" if erros else "ok   ", nome, "; ".join(erros))
print(achados, "arquivos conferidos,", falhas, "com falha")
sys.exit(1 if falhas or not achados else 0)
