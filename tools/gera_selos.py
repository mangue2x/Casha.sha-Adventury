"""Gera a correspondência entre as poções e os selos do Bora Bora.

Lê data/bora_bora/catalogo_bora.json (preços e vendedores) e as receitas atuais
da alquimia. Escreve data/seals.json, data/bora_bora/migracao_v1.json e
docs/bora_bora/RELATORIO_POCOES.md. Rode na raiz do projeto.
"""
import itertools
import json


def ler(nome):
    with open(f"data/{nome}.json", encoding="utf8") as f:
        return json.load(f)


def gravar(caminho, texto):
    with open(caminho, "w", encoding="utf8", newline="\n") as f:
        f.write(texto)


def hash_godot(s):
    h = 5381
    for c in s:
        h = (h * 33 + ord(c)) & 0xFFFFFFFF
    return h


catalogo = ler("bora_bora/catalogo_bora")
essencias = {e["id"]: e for e in ler("ingredients")["entries"]}
combos = {c["id"]: c for c in ler("combos")["entries"]}
catalisadores = {c["id"]: c for c in ler("catalysts")["entries"]}
regras = next(e for e in ler("balance")["entries"] if e["id"] == "alquimia")
CATS = list(catalisadores)
DE = {e["element"]: e["id"] for e in essencias.values()}
CAOS = [c for c in combos if not combos[c]["elements"]]


def combo_de(p, s):
    if not s:
        return ""
    par = sorted([essencias[p]["element"], essencias[s]["element"]])
    for c in combos.values():
        if sorted(c["elements"]) == par:
            return c["id"]
    return CAOS[hash_godot("+".join(par)) % len(CAOS)]


def familia(p, s):
    return combo_de(p, s) or p


# Par que representa cada combinação: a ordem do próprio arquivo; no caos, o primeiro par.
PAR = {e: (e, "") for e in essencias}
for c in combos.values():
    if c["elements"]:
        PAR[c["id"]] = (DE[c["elements"][0]], DE[c["elements"][1]])
for p, s in itertools.permutations(essencias, 2):
    PAR.setdefault(combo_de(p, s), (p, s))

# Iniciais primeiro: são os cinco selos mais baratos.
INICIAIS = [("raiz_carmim", "brasa"), ("concha_azul", "ambar"), ("sal_de_vento", "sereno"),
            ("cogumelo_ambar", "ambar"), ("semente_faisca", "brasa")]
TARDE = [("baga_noturna", "sereno"), ("flor_dourada", "sereno"), ("cristal_violeta", "sereno")]
puras = [(e, c) for e in essencias for c in CATS]
nomeadas = [c for c in combos if c not in CAOS]
cedo = ["regeneracao", "plasma", "magma"]
filas = {
    "Comum": INICIAIS + [x for x in puras if x not in INICIAIS + TARDE],
    "Incomum": TARDE + [(f, c) for f in cedo + CAOS for c in CATS],
    "Raro": [(f, c) for f in nomeadas if f not in cedo for c in CATS]
    + [("regeneracao", "ambar"), ("armadura_viva", "ambar"), ("eclipse", "brasa"), ("plasma", "brasa")],
}
premium = [(f, c) for c in ("brasa", "sereno", "ambar") for f in nomeadas]
filas["Épico"] = premium[:17]
filas["Lendário"] = premium[17:22]

selos, primeiro, usados = [], {}, {}
for item in sorted(catalogo, key=lambda i: (i["moedas"], i["id"])):
    n = usados.get(item["raridade"], 0)
    usados[item["raridade"]] = n + 1
    fam, cat = filas[item["raridade"]][n]
    p, s = PAR[fam]
    selos.append({"id": item["selo"], "number": item["id"], "frame": item["frame"], "name": item["rotulo"],
                  "file": item["arquivo"], "collection": item["colecao"], "rarity": item["raridade"],
                  "price": item["moedas"], "sellers": item["vendedores"], "family": fam,
                  "primary": p, "secondary": s, "catalyst": cat, "look_of": primeiro.get((fam, cat), "")})
    primeiro.setdefault((fam, cat), item["selo"])
assert len(selos) == 95 and len(primeiro) == 69
assert all(len(f) == usados[r] for r, f in filas.items())

mapa = {}
for p in essencias:
    for s in [""] + [e for e in essencias if e != p]:
        for c in CATS:
            mapa["+".join(x for x in (p, s, c) if x)] = primeiro[(familia(p, s), c)]
assert len(mapa) == 300
premium_ids = {s["id"] for s in selos if s["sellers"] == ["Cleitinho"]}
assert not premium_ids & set(mapa.values())

gravar("data/seals.json", json.dumps({
    "schema_version": 1, "category": "seals", "owner_agent": 5,
    "note": "Gerado por tools/gera_selos.py. Preço e vendedor vêm de bora_bora/catalogo_bora.json; a receita é a da poção antiga. look_of: selo de mesmo efeito, só a arte muda.",
    "entries": selos}, ensure_ascii=False, indent=2) + "\n")
gravar("data/bora_bora/migracao_v1.json", json.dumps({"version": 1, "recipes": mapa}, ensure_ascii=False, indent=1) + "\n")

NOME = {"damage_pct": "ataque {:+g}%", "defense": "bloqueio {:+g}%", "crit_pct": "crítico {:+g}%",
        "haste_pct": "cadência {:+g}%", "speed_pct": "velocidade {:+g}%", "regen_pct": "vida {:+g}%/s",
        "shield_pct": "escudo {:g}% da vida", "sight_pct": "visão das criaturas {:+g}%",
        "slow_s": "lentidão da arma {:g} s", "infuse": "dá o elemento à arma"}


def texto_mods(p, combo, pot):
    total = {}
    for m in (essencias[p]["mods"], combos.get(combo, {}).get("mods", {})):
        for k, v in m.items():
            total[k] = total.get(k, 0) + (v if k in ("infuse", "slow_s") else v * pot)
    partes = [NOME[k].format(round(v, 1)) for k, v in total.items()]
    c = combos.get(combo, {})
    if c.get("heal_pct"):
        partes.append(f"cura {round(c['heal_pct'] * pot, 1):g}% na hora")
    if c.get("burst"):
        b = c["burst"]
        extra = "".join(f", {n} {b[k]:g}{u}" for k, n, u in (("push", "empurrão", ""), ("stun", "atordoa", " s"), ("slow", "lentidão", " s")) if b[k])
        partes.append(f"explosão {round(b['power'] * pot, 2):g} em raio {b['radius']}{extra}")
    if c.get("visual"):
        partes.append("aparência: " + c["visual"])
    return "; ".join(partes)


linhas = ["# Relatório das poções e correspondência com os selos", "",
          "Gerado por `tools/gera_selos.py`. Não edite à mão.", "",
          "## Como as poções funcionam hoje", "",
          "As poções não têm ID próprio: cada uma dos cinco atalhos é uma receita `essência + segunda essência + catalisador`.",
          f"São 10 essências puras e 90 pares ordenados, com 3 catalisadores: {len(mapa)} receitas e 23 famílias de efeito.", "",
          "| Campo | Valor atual, igual para todas |", "|---|---|",
          f"| Cargas | {regras['doses']} por preparo |",
          f"| Duração | {regras['duration_s']} s × catalisador × Inteligência |",
          f"| Recarga | {regras['cooldown_s']} s × catalisador, por atalho |",
          f"| Acúmulo | {regras['max_active']} efeitos ao mesmo tempo; repetir o mesmo atalho renova o efeito |",
          f"| Intensidade | catalisador × afinidade × Inteligência; receita pura × {regras['pure_mult']} |",
          "| Condição | estar no mundo, de pé, com carga e sem recarga |",
          "| Alvo | o próprio jogador; as explosões atingem criaturas no raio e com visão livre |",
          "| Persistência | cargas e efeitos ativos ficam na ficha; a recarga é só da sessão; cair apaga os efeitos |",
          "| Partículas | anel `drink` na cor do elemento, com o raio da explosão |",
          "| Origem | achados pelo mapa, baús, missões, lojas e preparo com ingredientes |",
          "| Alcoolismo | +30 de energia de arma por uso, igual para todas |", "",
          "Não existe poção de mana nem poção que cause efeito negativo no próprio jogador, fora o Gigantismo (velocidade menor).",
          "Comidas, ingredientes, peixes e materiais não são poções e não mudam. Nenhum baú, loja, missão ou criatura entrega poção pronta.", "",
          "## Os 95 selos", "",
          "| Selo | Rótulo | Raridade | Moedas | Família de efeito | Receita antiga | Efeito base | Duração | Recarga | Mesmo efeito que |",
          "|---|---|---|---|---|---|---|---|---|---|"]
nome_de = {s["id"]: s["name"] for s in selos}
for s in selos:
    cat = catalisadores[s["catalyst"]]
    combo = s["family"] if s["family"] in combos else ""
    pot = cat["power"] * (1 if combo else regras["pure_mult"])
    fam = combos[combo]["name"] if combo else essencias[s["family"]]["name"]
    rec = " + ".join(essencias[x]["name"] for x in (s["primary"], s["secondary"]) if x) + " + " + cat["name"]
    linhas.append(f"| {s['id']} | {s['name']} | {s['rarity']} | {s['price']} | {fam} | {rec} | {texto_mods(s['primary'], combo, pot)} | "
                  f"{regras['duration_s'] * cat['duration']:g} s | {regras['cooldown_s'] * cat['cooldown']:g} s | {nome_de.get(s['look_of'], '')} |")
linhas += ["", "## As 300 receitas", "",
           "Cada receita antiga recebe o selo da mesma família e do mesmo catalisador e guarda a essência principal e a segunda.",
           "Por isso os números não mudam. O mapa completo está em `data/bora_bora/migracao_v1.json`.", ""]
gravar("docs/bora_bora/RELATORIO_POCOES.md", "\n".join(linhas))
for s in selos:
    print(s["number"], s["name"], s["rarity"], s["price"], s["family"], s["catalyst"], s["look_of"], sep="|")
