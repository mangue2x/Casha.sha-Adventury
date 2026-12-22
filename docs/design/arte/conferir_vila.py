"""Confere as peças da vila. Uso: python conferir_vila.py <pasta de novos>"""
import json, sys
from pathlib import Path
from PIL import Image

aqui = Path(__file__).parent
novos = Path(sys.argv[1])
pecas = json.loads((aqui / "pecas_vila.json").read_text(encoding="utf8"))["pecas"]
falhas = 0
for nome, p in pecas.items():
    arq = novos / ("vila_" + nome)
    if not arq.parent.exists():
        continue
    erros = []
    if not arq.exists():
        erros.append("falta o arquivo")
    else:
        im = Image.open(arq)
        if im.info:
            erros.append("tem metadados")
        im = im.convert("RGBA")
        if list(im.size) != p["tamanho"]:
            erros.append(f"mede {im.width}x{im.height}, esperado {p['tamanho'][0]}x{p['tamanho'][1]}")
        elif any(im.getchannel("A").histogram()[1:255]):
            erros.append("tem pixel meio transparente")
        else:
            w, h = p["quadro"]
            for y in range(0, im.height, h):
                for x in range(0, im.width, w):
                    if im.crop((x, y, x + w, y + h)).getchannel("A").getbbox() is None:
                        erros.append(f"quadro vazio em {x},{y}")
    falhas += bool(erros)
    print("FALHA" if erros else "ok   ", nome, "; ".join(erros))
sys.exit(1 if falhas else 0)
