"""Desenha as molduras do retrato dos troféus: 56x56, com 48x48 livres no meio."""
from pathlib import Path
from PIL import Image

SAIDA = Path(__file__).resolve().parents[2] / "assets/ui/molduras"
ESCURO = "1b1424"
# borda: luz, meio, sombra; enfeite: letras do canto, espelhado nos quatro
CORES = {
    "renato": {"b": ["d8c8ee", "8a5bd8", "4a2c80"], "e": {"o": "6d5a86", "O": "a892c4", "x": "ff7a3a", "y": "ffcb54"}},
    "rita": {"b": ["ff9ab0", "c0284a", "641430"], "e": {"o": "2c2238", "O": "54446a", "x": "ff3e62", "y": "ffd0da"}},
    "malucaca": {"b": ["fff0a0", "e8b02a", "8a5a14"], "e": {"o": "3f9a3a", "O": "8fe06a", "x": "ffe14a", "y": "fffbe0"}},
    "mago": {"b": ["b8fff0", "2fa893", "17544f"], "e": {"o": "3a2c5e", "O": "7a5cc0", "x": "70f7d6", "y": "f4fff8"}},
}
CANTOS = {
    # brasa com fumaça subindo
    "renato": ["...OO.....", "..OooO....", ".OoooOO...", ".OooxooO..", "..oxyxoO..", "..oxyyxo..", "...oxxoO..", "....ooO...", "..........", ".........."],
    # laço de fios com uma mecha caída
    "rita": ["OO...OO...", "OoO.OooO..", ".OoxxooO..", "..xyyxO...", "..xyyx....", ".OoxxoO...", ".Oo.OoO...", ".oO..oO...", ".o....o...", "oO........"],
    # folha e banana
    "malucaca": ["..OO......", ".OooO.....", "OoooOxx...", "OooOxyyx..", ".OOxyyxx..", "..xyyx....", "..xyx..OO.", "..xx..OoO.", ".......O..", ".........."],
    # janela com um zero e um um, e pixels fora do lugar
    "mago": ["oooooooo.x", "oOOOOOOo..", "oyyyooyox.", "oyoyooyo..", "oyoyooyo.x", "oyoyooyo..", "oyyyooyo..", "oooooooo..", "..x...x...", "x...x....."],
}


def cor(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def moldura(nome):
    im = Image.new("RGBA", (56, 56))
    luz, meio, sombra = CORES[nome]["b"]
    aneis = [ESCURO, luz, meio, sombra, ESCURO]
    for y in range(56):
        for x in range(56):
            d = min(x, y, 55 - x, 55 - y)
            if d < 5:
                tom = aneis[d]
                if d == 1 and (x > 53 or y > 53):
                    tom = sombra
                elif d == 2 and (x + y) % 8 == 0:
                    tom = luz
                im.putpixel((x, y), cor(tom))
    for flip_x in (0, 1):
        for flip_y in (0, 1):
            pontos = {}
            for y, linha in enumerate(CANTOS[nome]):
                for x, c in enumerate(linha):
                    if c != ".":
                        pontos[(x, y)] = CORES[nome]["e"][c]
            for (x, y) in list(pontos):
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if x + a >= 0 and y + b >= 0:
                        pontos.setdefault((x + a, y + b), ESCURO)
            for (x, y), c in pontos.items():
                im.putpixel((55 - x if flip_x else x, 55 - y if flip_y else y), cor(c))
    im.save(SAIDA / f"{nome}.png")


if __name__ == "__main__":
    SAIDA.mkdir(parents=True, exist_ok=True)
    for nome in CORES:
        moldura(nome)
