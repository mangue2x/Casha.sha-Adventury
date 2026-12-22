"""Confere as folhas de cenário e monta os 47 encaixes que o jogo usa.

Uso: python montar_terreno.py <pasta com chao.png e agua.png> <pasta de saida>
Cada bloco de terreno tem 32x48: em (0,0) o meio, em (16,0) os cantos internos e
em (0,16) um quadrado de 32x32 com as bordas. Em chao.png, x 32-47 traz três
variações do meio.
"""
import sys
from pathlib import Path
from PIL import Image

TERRENOS = ["grama", "terra", "areia", "pedra"]


def _normal(m):
    for d, a, b in [(1, 0, 2), (3, 2, 4), (5, 4, 6), (7, 6, 0)]:
        if not (m >> a & 1 and m >> b & 1):
            m &= ~(1 << d)
    return m


MASCARAS = sorted({_normal(i) for i in range(256)})


def peca(bloco, m):
    """Monta um quadro 16x16 com quatro cantos de 8x8."""
    out = Image.new("RGBA", (16, 16))
    # canto: (coluna, linha, bit vertical, bit horizontal, bit diagonal)
    for cx, cy, v, h, d in [(0, 0, 0, 6, 7), (1, 0, 0, 2, 1), (0, 1, 4, 6, 5), (1, 1, 4, 2, 3)]:
        tv, th, td = m >> v & 1, m >> h & 1, m >> d & 1
        if tv and th and td:
            x, y = cx * 8, cy * 8
        elif tv and th:
            x, y = 16 + cx * 8, cy * 8
        else:
            # Com vizinho, usa o meio do quadrado; sem vizinho, a borda.
            x = (16 - cx * 8 if th else cx * 24)
            y = 16 + (16 - cy * 8 if tv else cy * 24)
        out.paste(bloco.crop((x, y, x + 8, y + 8)), (cx * 8, cy * 8))
    return out


def abrir(path, tamanho):
    im = Image.open(path).convert("RGBA")
    erros = []
    if im.size != tamanho:
        raise SystemExit(f"{path.name}: mede {im.size[0]}x{im.size[1]}, esperado {tamanho[0]}x{tamanho[1]}")
    if {a for *_, a in im.get_flattened_data()} - {0, 255}:
        erros.append("tem pixel meio transparente")
    print(f"{path.name}: {len(im.getcolors(65536))} cores", *erros)
    return im


def main():
    origem, saida = Path(sys.argv[1]), Path(sys.argv[2])
    saida.mkdir(parents=True, exist_ok=True)
    chao = abrir(origem / "chao.png", (192, 48))
    for i, nome in enumerate(TERRENOS):
        bloco = chao.crop((i * 48, 0, i * 48 + 48, 48))
        folha = Image.new("RGBA", (128, 112))  # linha 6: três variações do meio
        for j, m in enumerate(MASCARAS):
            folha.paste(peca(bloco, m), (j % 8 * 16, j // 8 * 16))
        for v in range(3):
            folha.paste(bloco.crop((32, v * 16, 48, v * 16 + 16)), (v * 16, 96))
        folha.save(saida / f"{nome}.png")
    agua = abrir(origem / "agua.png", (128, 48))
    folha = Image.new("RGBA", (64, 16 * len(MASCARAS)))
    for q in range(4):
        bloco = agua.crop((q * 32, 0, q * 32 + 32, 48))
        for j, m in enumerate(MASCARAS):
            folha.paste(peca(bloco, m), (q * 16, j * 16))
    folha.save(saida / "agua.png")


if __name__ == "__main__":
    main()
