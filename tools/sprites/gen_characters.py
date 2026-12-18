#!/usr/bin/env python3
"""Gerador de sprites base dos personagens — Casha.sha Adventury (Manguex Development).

Monta personagens chibi 16x16 a partir de camadas modulares (corpo, raça, rosto,
cabelo, chapéu, roupa, acessório) e paletas por papel de cor.
Saída: folhas de sprites 96x64 (6 colunas x 4 direções), camadas-modelo e prévia.

Uso:  python3 gen_characters.py <pasta_folhas> [pasta_previas]
      ex.: python3 tools/sprites/gen_characters.py assets/characters previews
Dependência: Pillow (gratuita).
"""
import json, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from templates import BODY, LEGS, FACE, RACE_FEATURE, HAIR, HEADWEAR, OUTFIT, OUTFIT_ROW0, ACCESSORY

FRAME = 16
DIRS = ["down", "up", "right", "left"]           # linhas da folha
# colunas: idle_0, idle_1, walk_0..walk_3
ANIM = [("idle", 0, "stand", 0), ("idle", 1, "stand", 1),
        ("walk", 0, "stand", 0), ("walk", 1, "step_a", -1),
        ("walk", 2, "stand", 0), ("walk", 3, "step_b", -1)]

def hx(s):
    s = s.lstrip("#"); return tuple(int(s[i:i+2], 16) for i in (0, 2, 4)) + (255,)

OUTLINE = "#1b1424"
SKIN = {  # base, sombra
  "humano_claro": ("#f2c08f", "#d08f5f"), "humano_medio": ("#d99560", "#a8683c"),
  "humano_escuro": ("#8f5634", "#6a3a22"), "sylvan": ("#e8d59a", "#b9a462"),
  "terrano": ("#b88a64", "#8a6244"), "umbrano": ("#9b88c9", "#6f5c9e"),
  "feral": ("#e0a872", "#b07644"), "aquaris": ("#8fd0d8", "#5c9fb0"),
}
HAIRC = {  # base, sombra, luz
  "preto": ("#3a3148", "#241d30", "#5a4e6e"), "castanho": ("#7a4a2a", "#55311b", "#a06a3e"),
  "ruivo": ("#d2553a", "#9c3426", "#f08a5a"), "loiro": ("#f0c850", "#c0922c", "#fff09a"),
  "branco": ("#e6e2ee", "#b4aec8", "#ffffff"), "verde": ("#5aa84a", "#3a7a34", "#8ad46a"),
  "azul": ("#3e6fd0", "#2a4a96", "#6a9ef0"), "rosa": ("#e0609a", "#a83a70", "#ff9ac4"),
}
CLOTH = {  # base, sombra, luz, detalhe
  "vermelho": ("#d63a3a", "#9c2430", "#f06a5a", "#f2d04a"),
  "azul": ("#3a64c8", "#263f8a", "#5e8ae8", "#e8b84a"),
  "verde": ("#4a9a48", "#2f6a34", "#74c25e", "#d8b04a"),
  "roxo": ("#7a4ab0", "#4f2e7c", "#a272d6", "#e0c060"),
  "marrom": ("#8a6a3a", "#5e4526", "#b08c52", "#d8c06a"),
  "cinza": ("#8a90a6", "#5c6178", "#c0c6d8", "#e8c24a"),
  "teal": ("#2e9a9a", "#1e6a70", "#5ac8c0", "#f2a24a"),
}
GEAR = {  # base, sombra, luz
  "ferro": ("#9aa2b8", "#646a82", "#d8deec"), "couro": ("#9a6a3a", "#6a4424", "#c4925a"),
  "vermelho": ("#d24a4a", "#962a34", "#f27a6a"), "palha": ("#c8a050", "#94702e", "#ecd28a"),
  "roxo": ("#6a4ab0", "#45307c", "#9a7ad8"), "verde": ("#4a8a4a", "#2e5e34", "#7ab86a"),
}
LEG = {"calca": "#4a3a5a", "bota": "#5a3a26"}
EYE = {"preto": "#1b1424", "brilho": "#f2e24a", "azul": "#2a6ad0"}
BLUSH = "#f08aa8"

def palette(skin, hair, cloth, gear, eye="preto", race="humano"):
    sb, ss = SKIN[skin]; hb, hs, hl = HAIRC[hair]
    cb, cs, cl, ca = CLOTH[cloth]; gb, gs, gl = GEAR[gear]
    p = {"O": OUTLINE, "S": sb, "s": ss, "H": hb, "h": hs, "L": hl,
         "C": cb, "c": cs, "K": cl, "A": ca, "G": gb, "g": gs, "Y": gl,
         "D": LEG["calca"], "B": LEG["bota"], "E": EYE[eye], "P": BLUSH}
    if race == "aquaris": p["A_RACE"] = hb
    return p

def put_rows(grid, rows, row0=0):
    for r, line in enumerate(rows):
        assert len(line) == 16, f"linha com {len(line)} chars: {line!r}"
        for c, ch in enumerate(line):
            if ch != "." and 0 <= row0 + r < 16:
                grid[row0 + r][c] = ch

def put_dict_rows(grid, d):
    for r, line in d.items(): put_rows(grid, [line], r)

def shift(grid, dy):
    if dy == 0: return grid
    out = [["."] * 16 for _ in range(16)]
    for r in range(16):
        if 0 <= r + dy < 16: out[r + dy] = grid[r][:]
    return out

def overlay(dst, src):
    for r in range(16):
        for c in range(16):
            if src[r][c] != ".": dst[r][c] = src[r][c]

def blank(): return [["."] * 16 for _ in range(16)]

def compose(cfg, d, legs_key, dy):
    """Retorna grade 16x16 de papéis para a direção d (down/up/right)."""
    acc = ACCESSORY[cfg["accessory"]]
    final = blank()
    # 1) acessório de trás (capa/cachecol voando)
    back = blank(); put_dict_rows(back, acc["back"].get(d, {}))
    overlay(final, shift(back, dy))
    # 2) pernas (não sobem com o balanço)
    put_rows(final, LEGS[d][legs_key], 13)
    # 3) corpo superior (sobe com o balanço)
    up = blank(); put_rows(up, BODY[d])
    for (r, c, ch) in RACE_FEATURE[cfg["race"]][d]:
        if ch == "A": ch = "R"          # barbatana usa cor de raça
        up[r][c] = ch
    put_rows(up, OUTFIT[cfg["outfit"]][d], OUTFIT_ROW0)
    for (r, c), ch in FACE[d].items(): up[r][c] = ch
    hw = cfg["headwear"]
    if hw in ("nenhum", "chapeu", "chapeu_mago"):
        put_rows(up, HAIR[cfg["hair"]][d])
    if hw != "nenhum":
        put_rows(up, HEADWEAR[hw][d])
    # traços de raça por cima do cabelo (orelhas/chifres no topo somem sob chapéus)
    for (r, c, ch) in RACE_FEATURE[cfg["race"]][d]:
        if r < 3 and hw != "nenhum": continue
        if r >= 3 and hw in ("capuz", "elmo"): continue
        if ch == "A": ch = "R"
        up[r][c] = ch
    put_dict_rows(up, acc["front"].get(d, {}))
    overlay(final, shift(up, dy))
    return final

def render(grid, pal, flip=False):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = img.load()
    for r in range(16):
        for c in range(16):
            ch = grid[r][c]
            if ch == ".": continue
            if ch == "R": col = pal.get("RACE", pal["A"])
            else: col = pal[ch]
            px[(15 - c) if flip else c, r] = hx(col)
    return img

def sheet(cfg):
    pal = palette(cfg["skin"], cfg["hair_color"], cfg["cloth"], cfg["gear"], cfg.get("eye", "preto"))
    if cfg["race"] == "aquaris": pal["RACE"] = SKIN["aquaris"][1]
    if cfg["race"] == "umbrano": pal["Y"] = "#e8e0c8"
    img = Image.new("RGBA", (FRAME * len(ANIM), FRAME * len(DIRS)), (0, 0, 0, 0))
    for row, d in enumerate(DIRS):
        base_d = "right" if d == "left" else d
        for col, (_, _, legs, dy) in enumerate(ANIM):
            g = compose(cfg, base_d, legs, dy)
            img.paste(render(g, pal, flip=(d == "left")), (col * FRAME, row * FRAME))
    return img

# ---- Elenco de exemplo (originais), um por raça + variações ----
CAST = [
  {"id": "aprendiz_ardor",  "race": "humano",  "skin": "humano_medio",  "hair": "curto",    "hair_color": "castanho", "headwear": "capuz",       "outfit": "manto",    "cloth": "vermelho", "gear": "ferro",    "accessory": "nenhum"},
  {"id": "batedor_sylvan",  "race": "sylvan",  "skin": "sylvan",        "hair": "longo",    "hair_color": "loiro",    "headwear": "nenhum",      "outfit": "tunica",   "cloth": "verde",    "gear": "verde",    "accessory": "cachecol"},
  {"id": "guarda_terrano",  "race": "terrano", "skin": "terrano",       "hair": "curto",    "hair_color": "preto",    "headwear": "elmo",        "outfit": "armadura", "cloth": "cinza",    "gear": "ferro",    "accessory": "capa"},
  {"id": "mistico_umbrano", "race": "umbrano", "skin": "umbrano",       "hair": "longo",    "hair_color": "branco",   "headwear": "nenhum"     , "outfit": "manto",    "cloth": "roxo",     "gear": "roxo",     "accessory": "nenhum", "eye": "brilho"},
  {"id": "cacador_feral",   "race": "feral",   "skin": "feral",         "hair": "curto"   , "hair_color": "ruivo",    "headwear": "nenhum",      "outfit": "colete",   "cloth": "marrom",   "gear": "vermelho", "accessory": "cachecol"},
  {"id": "maruja_aquaris",  "race": "aquaris", "skin": "aquaris",       "hair": "longo",    "hair_color": "azul",     "headwear": "nenhum",      "outfit": "tunica",   "cloth": "teal",     "gear": "couro",    "accessory": "nenhum"},
  {"id": "viajante_piratobas","race": "humano","skin": "humano_escuro", "hair": "curto",    "hair_color": "preto",    "headwear": "chapeu",      "outfit": "colete",   "cloth": "azul",     "gear": "palha",    "accessory": "capa"},
  {"id": "alquimista_ludegreens","race":"humano","skin":"humano_claro", "hair": "espetado", "hair_color": "rosa",     "headwear": "chapeu_mago", "outfit": "manto",    "cloth": "verde",    "gear": "couro",    "accessory": "nenhum"},
]

def preview(sheets, scale=6, out=None):
    """Prévia: cada personagem (frente, costas, lado) + tira de caminhada, ampliado."""
    pad = 4; cell = FRAME * scale
    cols = 4  # 3 direções + espaço
    w = len(sheets) * (3 * cell + pad * 4) + pad
    h = cell * 2 + pad * 3
    # layout em grade: 4 personagens por linha
    per_row = 4
    rows = (len(sheets) + per_row - 1) // per_row
    bw = 3 * cell + 2 * pad; bh = 2 * cell + pad
    W = per_row * bw + (per_row + 1) * pad * 3; H = rows * bh + (rows + 1) * pad * 3
    canvas = Image.new("RGBA", (W, H), hx("#8a9bc4"))
    for i, (cid, sh) in enumerate(sheets):
        ox = pad * 3 + (i % per_row) * (bw + pad * 3); oy = pad * 3 + (i // per_row) * (bh + pad * 3)
        for j, rowi in enumerate([0, 1, 2]):   # down, up, right idle_0
            f = sh.crop((0, rowi * FRAME, FRAME, rowi * FRAME + FRAME)).resize((cell, cell), Image.NEAREST)
            canvas.alpha_composite(f, (ox + j * (cell + pad), oy))
        strip = sh.crop((FRAME * 2, 0, FRAME * 6, FRAME)).resize((cell * 4 // 2 * 1, cell // 2), Image.NEAREST)
        strip = sh.crop((FRAME * 2, 2 * FRAME, FRAME * 6, 3 * FRAME))
        strip = strip.resize((strip.width * scale * 3 // 4, strip.height * scale * 3 // 4), Image.NEAREST)
        canvas.alpha_composite(strip, (ox, oy + cell + pad))
    canvas.save(out)

def main(outdir, prevdir):
    os.makedirs(outdir, exist_ok=True); os.makedirs(prevdir, exist_ok=True)
    sheets = []
    for cfg in CAST:
        sh = sheet(cfg)
        sh.save(os.path.join(outdir, f"{cfg['id']}.png"))
        sh.resize((sh.width * 4, sh.height * 4), Image.NEAREST).save(os.path.join(prevdir, f"{cfg['id']}_x4.png"))
        sheets.append((cfg["id"], sh))
    preview(sheets, out=os.path.join(prevdir, "preview.png"))
    meta = {
      "frame_size": [FRAME, FRAME],
      "rows": DIRS,
      "columns": [f"{a}_{i}" for a, i, _, _ in ANIM],
      "animations": {"idle": {"columns": [0, 1], "fps": 2, "loop": True},
                     "walk": {"columns": [2, 3, 4, 5], "fps": 8, "loop": True}},
      "options": {"race": list(RACE_FEATURE), "skin": list(SKIN), "hair": list(HAIR),
                  "hair_color": list(HAIRC), "headwear": list(HEADWEAR), "outfit": list(OUTFIT),
                  "cloth": list(CLOTH), "gear": list(GEAR), "accessory": list(ACCESSORY), "eye": list(EYE)},
      "cast": CAST,
    }
    with open(os.path.join(outdir, "characters.json"), "w", encoding="utf8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
    print("ok", len(CAST), "personagens")

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/characters",
         sys.argv[2] if len(sys.argv) > 2 else "previews")
