"""Ícones e telas da logo do caranguejo, a partir de art/logo_original.png.

Uso: python tools/sprites/gen_logo.py [cor de fundo]
Só recorta, reduz e centraliza a arte; o desenho não muda.
"""
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/logo"
FUNDO = sys.argv[1] if len(sys.argv) > 1 else "#35285c"
ICO = [16, 24, 32, 48, 64, 128, 256]


def arte() -> Image.Image:
    im = Image.open(ROOT / "art/logo_original.png").convert("RGBA")
    # Sobras quase invisíveis do recorte do fundo saem daqui.
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a < 48 else a))
    return im.crop(im.getbbox())


def no_centro(im: Image.Image, tela: tuple, lado: int, fundo=(0, 0, 0, 0)) -> Image.Image:
    """Arte com `lado` px no maior lado, no centro de uma tela."""
    k = lado / max(im.size)
    p = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    base = Image.new("RGBA", tela, fundo)
    base.alpha_composite(p, ((tela[0] - p.width) // 2, (tela[1] - p.height) // 2))
    return base


def lado_no_circulo(im: Image.Image, raio: float) -> int:
    """Maior lado em que nenhum pixel da arte sai do círculo."""
    a = im.getchannel("A").load()
    cx, cy = im.width / 2, im.height / 2
    longe = max(math.hypot(x - cx, y - cy) for y in range(0, im.height, 2)
                for x in range(0, im.width, 2) if a[x, y] > 127)
    return int(raio / longe * max(im.size))


def silhueta(im: Image.Image) -> Image.Image:
    """Versão de uma cor (ícones temáticos do Android): o contorno fica vazado."""
    branco = Image.new("RGBA", im.size, "white")
    luz = im.convert("RGB").convert("L").point(lambda v: min(255, max(0, (v - 28) * 6)))
    a = Image.new("L", im.size)
    a.paste(luz, mask=im.getchannel("A"))
    branco.putalpha(a)
    return branco


def main() -> None:
    OUT.mkdir(exist_ok=True)
    im = arte()
    no_centro(im, (512, 512), 508).save(OUT / "icone.png")
    quadros = [no_centro(im, (n, n), n) for n in ICO]
    quadros[-1].save(OUT / "icone.ico", sizes=[(n, n) for n in ICO], append_images=quadros[:-1])
    no_centro(im, (1024, 1024), 880, FUNDO).convert("RGB").save(OUT / "iphone_1024.png")
    no_centro(im, (192, 192), 168, FUNDO).convert("RGB").save(OUT / "android_192.png")
    # Área segura do ícone adaptável: círculo de 66 dp numa tela de 108 dp.
    seguro = lado_no_circulo(im, 432 * 33 / 108)
    no_centro(im, (432, 432), seguro).save(OUT / "android_frente.png")
    no_centro(silhueta(im), (432, 432), seguro).save(OUT / "android_silhueta.png")
    Image.new("RGB", (432, 432), FUNDO).save(OUT / "android_fundo.png")
    no_centro(im, (1280, 720), 470).save(OUT / "carregamento.png")
    # 4x o tamanho na tela, como a logo do título.
    no_centro(im, (480, 480), 480).save(OUT / "titulo.png")


if __name__ == "__main__":
    main()
