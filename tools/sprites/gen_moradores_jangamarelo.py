"""Moradores de Jangamarelo: o corpo do Modelo 02 com roupas de outra cor.

Uso: python3 tools/sprites/gen_moradores_jangamarelo.py   (precisa do Pillow)
Cada troca é (matiz de, matiz até) -> (matiz novo, força da cor, brilho). Pele, contorno e
brancos ficam como estão.
"""
import colorsys
from pathlib import Path
from PIL import Image

NPCS = Path(__file__).resolve().parents[2] / 'assets/characters/npcs'
TROCAS = {
    'seu_matheus': ('mercador', [((190, 260), (28, 1.0, 1.15))]),
    'quiteria': ('dona_iraci', [((90, 175), (205, 1.0, 1.1))]),
    'cida_coco': ('nalva', [((130, 200), (330, .8, 1.35))]),
    'bastiao': ('robson', [((340, 375), (215, .9, .9)), ((15, 45), (220, .7, .85))]),
    'frei_damasio': ('betinho', [((80, 175), (28, .9, .95))]),
    'seu_mare': ('biu_canoeiro', [((70, 130), (45, .8, 1.35)), ((190, 240), (0, 1.0, 1.0))]),
    'dona_nene': ('dona_creuza', [((300, 345), (165, .9, .9)), ((250, 299), (165, .8, 1.0))]),
    'olivia': ('jurema', [((340, 372), (275, .8, 1.0))]),
    'juninho': ('crianca', [((340, 375), (130, .85, .85))]),
    'ze_da_rede': ('gilvan', [((36, 60), (150, .75, .8))]),
}
SKIN = (12, 34)


def main():
    for nome, (base, trocas) in TROCAS.items():
        im = Image.open(NPCS / f'{base}.png').convert('RGBA')
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                h *= 360
                if not a or s < .35 or v < .22:
                    continue
                for (de, ate), (novo, forca, luz) in trocas:
                    if (de <= h <= ate or de <= h + 360 <= ate) and not (nome == 'bastiao' and SKIN[0] <= h <= SKIN[1] and y % 32 < 20) \
                            and not (nome == 'juninho' and y % 32 > 11):
                        c = colorsys.hsv_to_rgb(novo / 360, min(1, s * forca), min(1, v * luz))
                        px[x, y] = tuple(round(i * 255) for i in c) + (a,)
                        break
        im.save(NPCS / f'{nome}.png', optimize=True)


if __name__ == '__main__':
    main()
