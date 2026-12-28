"""Gera o atlas visual com Pillow, ReportLab e pypdf. Rode da raiz do jogo."""

from dataclasses import dataclass
import argparse
from functools import lru_cache
from html import escape
from io import BytesIO
import json
import math
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile

from PIL import Image, ImageDraw
from pypdf import PdfReader, PdfWriter
from reportlab.lib import colors
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen import canvas


def entries(name):
    return json.loads(Path(f"data/{name}.json").read_text(encoding="utf-8"))["entries"]


def index(name):
    return {row["id"]: row for row in entries(name)}


@dataclass(frozen=True)
class Art:
    path: Path
    warning: tuple
    hit: tuple
    floor: Path | None = None


@dataclass(frozen=True)
class Card:
    group: str
    actor: str
    title: str
    art: Art
    form: str
    text: str
    amount: float = 0
    angle: float = 100
    seconds: float = 0
    support: bool = False
    shots: int = 3
    effect: str = ""


@lru_cache
def pixels(path):
    return Image.open(path).convert("RGBA")


def strip(path, cols, rows=1, row=0, warn=(0, 1), hit=(4, 5, 6), floor=None):
    img = pixels(path)
    width, height = img.width // cols, img.height // rows

    def cells(marks):
        return tuple((i * width, row * height, (i + 1) * width, (row + 1) * height) for i in marks)

    return Art(path, cells(warn), cells(hit), floor)


def hero(id_, floor=None):
    return strip(Path(f"assets/characters/{id_}.png"), 13, 4, 2, (0, 6), (6, 7, 8), floor)


def transform(data, base):
    path = Path(data["sheet"].removeprefix("res://"))
    img = pixels(path)
    side = img.height // 4
    cols = img.width // side
    transformed = strip(path, cols, 4, 2, (0, 1), tuple(range(max(0, cols - 4), cols)))
    return Art(path, transformed.warning, transformed.hit, base.floor)


HUMANOIDS = {path.stem: path for path in Path("assets/enemies/humanoids").rglob("*.tres")}
KING_FORMS = {"calcamento": "pedra", "meteoro": "pedra", "picote": "tesoura",
              "retalho": "tesoura", "dobradura": "papel", "revoada": "papel"}


@lru_cache
def enemy_art(id_, sprite, behavior, special=False, king_act=""):
    if id_ == "mendigo_da_roda":
        return hero("mendigo")
    if id_ == "rei_jokenpo":
        hand = KING_FORMS.get(king_act, "vazio")
        path = Path(f"assets/enemies/rei_jokenpo/{hand}.png")
        if hand == "pedra":
            warn, hit = ((13, 14), (15,)) if king_act == "meteoro" else ((10,), (11,))
            return strip(path, 16, 4, 2, warn, hit)
        if hand == "papel":
            return strip(path, 15, 4, 2, (12, 13), (14,))
        return strip(path, 9, 4, 2, (6,), (7,))
    if behavior != "humanoide":
        return strip(Path(f"assets/creatures/{sprite}.png"), 7)
    source = HUMANOIDS[Path(sprite).name]
    config = source.read_text(encoding="utf-8")
    path = Path(re.search(r'Texture2D" path="res://([^"]+)', config)[1])
    regions = re.findall(r'id="(AtlasTexture_\d+)"\]\s+atlas = .*?\s+region = Rect2\(([^)]+)\)', config)
    boxes = {}
    for ref, values in regions:
        x, y, w, h = map(int, values.split(", "))
        boxes[ref] = (x, y, x + w, y + h)

    def clip(name):
        line = next(line for line in config.splitlines() if f'&"{name}_direita"' in line)
        return tuple(boxes[ref] for ref in re.findall(r'SubResource\("(AtlasTexture_\d+)"\)', line))

    return Art(path, clip("preparar"), clip("especial" if special else "ataque"))


FORMS = {
    "cone": "Cone à frente", "faixa": "Faixa direcional", "leque": "Trajetória / leque",
    "raio": "Área circular", "marca": "Marcas onde o efeito cai", "anel": "Onda / borda do anel",
    "sala": "Área da sala", "abrigo": "Sala com área segura", "xadrez": "Casas alternadas",
    "alvo": "Alvo marcado", "cruz": "Trajetórias cruzadas", "runa": "Área das runas",
    "nenhum": "Efeito pessoal / sem área própria", "dinamico": "Área conforme o efeito ou a arma",
    "retalho": "Costura em volta do Rei", "dobradura": "Aviões lançados a partir das cópias",
}


def specials():
    powers = index("powers")
    for row in entries("lineages"):
        p = powers[row["power"]]
        art = hero(row["id"])
        if p.get("form"):
            art = transform(p["form"], art)
        kind, amount, help_ = {
            "choro": ("raio", p["mods"].get("burst_px", 0), "Empurra a partir da Criança. O crítico é no próximo ataque que acertar."),
            "robo_lixo": ("dinamico", 0, "Montagem e transformação. O golpe segue a arma equipada."),
            "hora_extra": ("dinamico", 0, "Ligação anuncia a entrada. O dano segue a arma, com disparo duplicado quando aplicável."),
            "hexu": ("dinamico", 0, "Transformação e invulnerabilidade. O ataque usa a arma equipada."),
            "estouro": ("raio", p["mods"].get("trample_px", 0), "Empurra ao se aproximar durante a corrida. Cada forma tem seu próprio golpe."),
            "invocacao": ("runa", p["mods"].get("zone_px", 0), "Cura e levanta aliados dentro do desenho das runas."),
            "mao_leve": ("dinamico", 0, "Copia o aviso, a geometria e a duração do especial sorteado ou sincronizado."),
            "jokenpo": ("nenhum", 0, "A mão sorteada muda a forma e a arma da postura."),
        }[p["id"]]
        duration = f" Duração base {p['duration']:g} s." if p["duration"] else ""
        effect = {"choro": "assets/effects/choro.png", "hora_extra": "assets/effects/ligacao.png",
                  "invocacao": "assets/effects/invocacao.png"}.get(p["id"], "")
        yield Card("Especiais", row["name"], p["name"], art, kind,
                   help_ + duration, amount, support=p["id"] in ("invocacao", "choro"), effect=effect)
        for hand, shape in p.get("forms", {}).items():
            layout = {"pedra": ("faixa", "Pedregulho lançado na direção da mira."),
                      "tesoura": ("faixa", "Rasante na direção da mira."),
                      "papel": ("leque", "Leque de nove folhas, centrado na direção da mira."),
                      "lobisomem": ("cone", "Golpe de perto em frente ao Lobisomem."),
                      "gorila": ("raio", "Pancada da melhoria em volta do Gorila."),
                      "sapo": ("alvo", "A língua da melhoria puxa um alvo à frente.")}
            form, msg = layout[hand]
            radius = {"gorila": p.get("upgrade", {}).get("slam_px", 0),
                      "sapo": p.get("upgrade", {}).get("tongue_px", 0)}.get(hand, 0)
            yield Card("Especiais", row["name"], shape.get("name", hand.title()),
                       transform(shape, art), form, msg, radius, 55, shots=9 if hand == "papel" else 3)
        if p.get("upgrade"):
            up = p["upgrade"]
            upgrade_style = {"choro": "raio", "robo_lixo": "alvo", "hora_extra": "nenhum", "hexu": "alvo",
                             "estouro": "dinamico", "invocacao": "runa", "mao_leve": "dinamico"}[p["id"]]
            yield Card("Especiais", row["name"], up["name"], art, upgrade_style, up["text"],
                       p["mods"].get("burst_px", p["mods"].get("zone_px", 0)), support=upgrade_style == "nenhum")


# Formas desenhadas em escala esquemática. Onde o jogo calcula a posição, o texto
# descreve a origem e a condição em vez de inventar uma medida em pixels.
DOMAINS = (
    ("mendigo", "mendigo", "Feijão com Farinha", [
        ("Robôs de sucata", "alvo", "Cada robô dispara contra um inimigo próximo. Distância de disparo até 56 px."),
        ("Chuva de entulho", "marca", "O alvo no chão fica fixo. O entulho cai depois de 0,65 s e atinge num raio de 38 px."),
        ("Mísseis do Robô de Lixo", "alvo", "Com o domínio e a transformação ativos, o míssil segue um inimigo e explode em 44 px.")]),
    ("crianca", "crianca", "Eu Vou Contar Pra Minha Mãe", [
        ("Pulo e bolinhas de gude", "marca", "A mãe pula no centro. As 12 bolinhas saem do ponto do pulo e ferem inimigos que pisam nelas.")]),
    ("clt", "clt", "Salário Mínimo, Esforço Máximo", [
        ("Demissão em Massa", "alvo", "Apito e marca sobre comuns abaixo de 20% de vida. O piso inteiro não recebe dano."),
        ("Estagiário", "leque", "O estagiário joga papel no inimigo mais próximo."),
        ("Boleto Vencido", "marca", "Boletos em até três inimigos marcam estouros após 4 s."),
        ("Café da Firma", "nenhum", "Café no chão concede bônus a quem pegar."),
        ("Rescisão Geral", "sala", "No fim, dano nos inimigos elegíveis da sala.")]),
    ("taroba", "taroba", "Inferno Baiano", [
        ("Queimadura e mãos", "alvo", "O domínio queima inimigos. As mãos prendem o alvo em vez de cobrir o piso inteiro."),
        ("Julgamento Infernal", "alvo", "Pentagrama e espada aparecem um segundo antes sobre cada inimigo."),
        ("Sentença Final", "sala", "Pentagrama gigante no último segundo, seguido de dano em todos os inimigos."),
        ("Explosão dos convertidos", "marca", "No encerramento normal, círculo em torno de cada convertido. Raio base de 48 px.")]),
    ("peludinho", "cachorro_ouvido", "O Bicho Vai Pegar", [
        ("Matilha e rugido", "alvo", "Lobos mordem seus alvos. Rugido marca os inimigos da sala."),
        ("Garra, pancada e língua", "dinamico", "A forma do relógio alterna a garra frontal, a pancada em área e a língua que puxa."),
        ("Lobo da Lua", "sala", "O lobo aparece aos 57 s e morde a sala aos 59,4 s.")]),
    ("mariapolus", "mariapolus", "Juízo Final", [
        ("Serafins", "alvo", "Os serafins atacam seus alvos."),
        ("Granizo", "sala", "Primeira trombeta. Dano nos inimigos vivos da sala, sem escolher um círculo no chão."),
        ("Fogo do Céu", "sala", "Segunda trombeta. Dano periódico nos inimigos vivos da sala."),
        ("Água Amarga", "sala", "Terceira trombeta. Dano periódico e restrição de cura."),
        ("Escuridão", "sala", "Quarta trombeta. Ataques dos inimigos podem falhar."),
        ("Gafanhotos", "sala", "Quinta trombeta. Inimigos ficam vulneráveis ao dano."),
        ("Trovão", "sala", "Sexta trombeta. Dano e atordoamento nos inimigos vivos da sala."),
        ("Juízo", "sala", "Sétima trombeta. Dano nos inimigos vivos da sala."),
        ("Cura dourada", "sala", "Recupera o grupo e levanta quem caiu. A sobra se converte em escudo.")]),
    ("ratao", "ratao", "Peste Negra", [
        ("Rodinha e Rodízio", "dinamico", "Os ratos mordem o alvo do dono. O Rodízio toma emprestada a forma dos outros domínios."),
        ("Ratoeira", "marca", "Explosão em volta do queijo quando a armadilha desarma."),
        ("Enxurrada", "faixa", "A onda de ratos cruza a sala de parede a parede."),
        ("Carroça da Peste", "alvo", "A corrente puxa comuns e elites marcados pela peste.")]),
)

REALM_SHAPES = {"finados": "alvo", "bitucas": "marca", "foice": "cone", "brisa": "alvo", "roda": "faixa",
                "tragada": "abrigo", "zero_um": "xadrez", "desfile": "faixa", "provador": "alvo",
                "cascata": "abrigo", "buraco": "abrigo"}


def domains(enemies):
    effects = {
        "Robôs de sucata": "robo_tv", "Chuva de entulho": "entulho", "Pulo e bolinhas de gude": "mae",
        "Demissão em Massa": "carimbo", "Boleto Vencido": "boleto_estoura", "Sentença Final": "sentenca_impacto",
        "Serafins": "serafim", "Granizo": "granizo", "Gafanhotos": "gafanhotos", "Ratoeira": "ratoeira_isca",
    }
    for actor, floor, domain, acts in DOMAINS:
        art = hero(actor, Path(f"assets/dominios/{floor}/piso.png"))
        for name, kind, note in acts:
            effect = f"assets/dominios/{floor}/{effects[name]}.png" if name in effects else ""
            dims = {"Robôs de sucata": (56, 0), "Chuva de entulho": (38, .65), "Mísseis do Robô de Lixo": (44, .55),
                    "Ratoeira": (74, 0)}.get(name, (0, 0))
            yield Card("Domínios", domain, name, art, kind, note, dims[0], seconds=dims[1],
                       support=name in ("Cura dourada", "Café da Firma"), effect=effect)
    for realm in entries("boss_domains"):
        e = enemies[realm["id"]]
        base = enemy_art(e["id"], e["sprite"], e["behavior"])
        art = Art(base.path, base.warning, base.hit, Path(f"assets/dominios/{e['id']}/piso.png"))
        rules = {"finados": "As almas atingem quem seguem. Um golpe desfaz a alma temporariamente.",
                 "bitucas": "Cada marca recebe uma bituca. A brasa que fica em pé serve de abrigo.",
                 "foice": "A foice varre o leque marcado no chão.",
                 "brisa": "Só o verdadeiro tem sombra. Bater no falso custa vida.",
                 "roda": "Faixa que gira como um ponteiro. Mova-se na frente dela.",
                 "tragada": "A caveira atinge a sala. Fique atrás de uma bituca em pé.",
                 "zero_um": "Pise no número anunciado. As outras casas recebem o golpe.",
                 "desfile": "As filas cruzam o recinto. O vão entre elas fica livre.",
                 "provador": "Cabines trocam de lugar. Acerte a que mostra o tênis do Mago.",
                 "cascata": "Os números caem nas faixas marcadas. A verde permanece livre.",
                 "buraco": "Fique dentro do buraco do zero para escapar."}
        for key, title in realm["titles"].items():
            d = realm[key]
            yield Card("Domínios", realm["name"], title.rstrip("!"), art, REALM_SHAPES[key],
                       rules[key], d.get("radius", 0), d.get("arc", 100), d.get("warn", 0))


MOVE_SHAPES = {
    "arco": "cone", "estocada": "faixa", "investida": "faixa", "tiro": "leque", "rajada": "leque",
    "feixe": "faixa", "cruz": "cruz", "onda": "raio", "anel": "anel", "teleporte": "alvo",
    "cura": "raio", "deixar": "marca", "nuvens": "marca", "salto": "marca", "area": "marca",
    "chicote": "faixa", "quebra": "marca", "chuva": "marca", "marca": "alvo", "clones": "alvo",
    "invocar": "alvo", "cacada": "alvo", "runas": "runa", "falha": "xadrez", "arena": "abrigo",
}
MOVE_NOTES = {
    "arco": "Arma varre à frente.", "tiro": "Cuidado com a trajetória do projétil.",
    "investida": "O corpo avança na direção marcada. Parede pode encurtar a corrida.",
    "estocada": "A arma percorre a faixa à frente.", "onda": "A onda expande a partir do centro marcado.",
    "teleporte": "A marca aponta a posição de chegada. O teleporte em si não é contato de arma.",
    "cura": "Efeito de cura em aliados elegíveis, sem dano direto.", "clones": "A marca mostra as cópias. O dano vem dos golpes delas.",
    "invocar": "O aviso aponta a entrada das criaturas invocadas.", "cacada": "Criatura invocada persegue o jogador marcado.",
    "runas": "A marca indica a mecânica da arena. Pisos corretos são um objetivo.",
    "deixar": "A área fica no chão durante a duração do efeito.", "quebra": "A sequência segue os pontos marcados no piso.",
    "arena": "Observe a zona segura no cenário. O recorte depende do ataque.",
}
BOSS_ACTS = {
    "guardiao": {"chifrada": ("faixa", "A investida segue até a parede."), "bracos": ("marca", "Braços saem das rachaduras marcadas."),
                 "anel": ("anel", "Atravesse pela abertura do anel.")},
    "rei_jokenpo": {"calcamento": ("marca", "Rachaduras se espalham pelas linhas da sala."), "meteoro": ("marca", "Impacto nos círculos dos jogadores."),
                    "picote": ("faixa", "Cortes cruzam o recinto."), "retalho": ("retalho", "O Rei salta. Saia de toda a área costurada antes que os fios cheguem ao centro."),
                    "dobradura": ("dobradura", "As dobras apontam de onde os aviões sairão. Passe entre as trajetórias; só o Rei real projeta sombra."),
                    "tres": ("leque", "Os aviões se espalham em várias direções.")},
    "pedregao": {"rolamento": ("faixa", "A pedra rola até a parede."), "racha": ("marca", "Rachaduras estouram ao longo da linha.")},
    "tesourao": {"metades": ("cruz", "Duas metades cruzam em diagonal e voltam a se juntar."),
                 "tesourada": ("faixa", "Corte acompanha a faixa traçada no chão.")},
    "papelao": {"bola": ("leque", "Projéteis saem em volta da bola."), "origami": ("leque", "A troca de posição solta aviões.")},
}


def mobs(enemies):
    boss_moves = index("boss_moves")
    balance = index("balance")
    for e in enemies.values():
        behavior = e["behavior"]
        if behavior == "boneco":
            continue
        group = "Chefes e subchefes" if behavior == "chefe" else "Mobs"
        art = enemy_art(e["id"], e["sprite"], behavior)
        wear = e.get("windup", 0)
        if behavior == "perseguidor":
            yield Card(group, e["name"], "Ataque de perto", art, "cone",
                       "Frente da criatura, até o alcance com a folga do golpe.", e["reach"] + 6, 140, wear)
        elif behavior == "atirador":
            yield Card(group, e["name"], "Disparo", art, "leque",
                       "A mira indica a direção, e o projétil percorre o corredor.", seconds=wear, shots=1)
        elif behavior == "investida":
            yield Card(group, e["name"], "Investida", art, "faixa", MOVE_NOTES["investida"],
                       e["dash_speed"] * e["dash_time"], seconds=wear)
        elif behavior == "chefe" and e["id"] not in BOSS_ACTS:
            if e.get("slam_radius"):
                yield Card(group, e["name"], "Pancada", art, "raio", "Área ao redor do chefe.",
                           e["slam_radius"], seconds=wear)
            if e.get("fan_shots"):
                yield Card(group, e["name"], "Tiros", art, "leque",
                           f"{e['fan_shots']} disparos em leque, {e.get('ring_shots', 0)} na fúria.",
                           angle=e.get("fan_deg", 60), seconds=wear, shots=e["fan_shots"])
            if e.get("beam"):
                yield Card(group, e["name"], "Zero Um", art, "faixa", "Feixe no corredor à frente. Na fúria o feixe se abre.", seconds=wear)
            if e.get("pulse"):
                yield Card(group, e["name"], "Pulso", art, "alvo", "Portais ao lado do Mago chamam macacos.")
        moves = {m["id"]: m for m in e.get("moves", [])}
        tier = boss_moves.get(e["id"], {})
        for mode in ("cerveja", "chicletinho", "destilado", "dupla"):
            moves.update({m["id"]: m for m in tier.get(mode, [])})
        if e.get("herald"):
            herald = e["herald"]
            moves["herald"] = {"name": herald.get("name", "Golpe característico"), **herald}
        for id_, m in moves.items():
            kind = m["kind"]
            if kind not in MOVE_SHAPES:
                raise ValueError(f"Forma de ataque ausente: {e['id']} {kind}")
            form = MOVE_SHAPES[kind]
            measured = m.get("radius", m.get("reach", 0))
            if kind in ("tiro", "rajada"):
                measured = 0
            if kind == "investida" and "speed" in m:
                measured = m["speed"] * m["time"]
            pose = enemy_art(e["id"], e["sprite"], behavior, special=kind not in ("arco", "estocada", "investida", "tiro"))
            yield Card(group, e["name"], m.get("name", id_.replace("_", " ").capitalize()), pose, form,
                       MOVE_NOTES.get(kind, FORMS[form] + "."), measured, m.get("arc", m.get("fan", 100)),
                       m.get("delay", m.get("windup", wear)), kind in ("teleporte", "cura", "invocar", "runas"),
                       m.get("shots", 1))
        if e.get("profile") == "controlador":
            profile = index("enemy_profiles")["controlador"]
            yield Card(group, e["name"], "Poça do controlador", art, "marca",
                       "Poça fica no chão e reduz o movimento de quem entra.", profile["radius"],
                       seconds=profile["delay"], support=True)
        for id_, (form, desc) in BOSS_ACTS.get(e["id"], {}).items():
            d = balance.get(e["id"] if e["id"] == "rei_jokenpo" else "maos_da_corte", {}).get(id_, {})
            pose = enemy_art(e["id"], e["sprite"], behavior, king_act=id_)
            yield Card(group, e["name"], id_.replace("_", " ").capitalize(), pose, form, desc,
                       d.get("radius", d.get("reach", 0)), seconds=.38 if id_ == "dobradura" else d.get("warn", 0),
                       shots=d.get("planes", 3))


SIZE = (288, 128)
INK = "#f1dec5"
PAPER = "#fff8ee"


def sewn_circle(draw, x, y, radius, phase, tint, fill):
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill, tint, 1)
    for i in range(18):
        angle = i * math.tau / 18
        dx, dy = math.cos(angle), math.sin(angle)
        draw.line((x + dx * (radius - 5) - dy * 2, y + dy * (radius - 5) + dx * 2,
                   x + dx * (radius + 1) + dy * 2, y + dy * (radius + 1) - dx * 2),
                  fill=INK if i < phase * 18 else tint, width=1)


def fold(draw, at, angle, size, tint):
    dx, dy = math.cos(angle), math.sin(angle)
    x, y = at
    tip = (x + dx * size, y + dy * size)
    back = (x - dx * size, y - dy * size)
    draw.polygon((tip, (back[0] - dy * size, back[1] + dx * size), at,
                  (back[0] + dy * size, back[1] - dx * size)), fill=tint)
    draw.line((back, tip), fill=INK, width=1)


def film_frame(card, step):
    width, height = SIZE
    frame = Image.new("RGBA", SIZE, "#242031")
    if card.art.floor:
        tile = pixels(card.art.floor).crop((0, 0, 32, 32))
        for y in range(0, height, tile.height):
            for x in range(0, width, tile.width):
                frame.alpha_composite(tile, (x, y))
        frame = Image.blend(frame, Image.new("RGBA", SIZE, "#242031"), 0.70)
    grid = ImageDraw.Draw(frame)
    for x in range(0, width, 16):
        grid.line((x, 0, x, height), fill="#373044")
    for y in range(0, height, 16):
        grid.line((0, y, width, y), fill="#373044")
    picture = Image.new("RGBA", SIZE)
    draw = ImageDraw.Draw(picture)
    hit = 5 <= step <= 8
    ready = 1 <= step <= 4
    tint = (255, 201, 107) if ready else ((91, 218, 205) if card.support else (255, 108, 127))
    line, fill = (*tint, 236), (*tint, 50 if ready else 92)
    form = card.form
    x, y = (144, 67) if form in ("raio", "anel", "runa", "sala", "abrigo", "xadrez", "retalho", "dobradura") else (78, 72)
    phase = step / 4 if ready else 1.0
    reach = min(172, max(43, card.amount * 1.5)) if card.amount else 132
    r = min(53, max(20, card.amount * 0.8)) if card.amount else 44
    if hit or ready:
        if form == "cone":
            bounds = (x - reach, y - reach, x + reach, y + reach)
            draw.pieslice(bounds, -card.angle / 2, card.angle / 2, fill, line, 2)
            for i in range(9):
                angle = math.radians(card.angle * (i / 9 - .5))
                right = angle + math.radians(card.angle / 9)
                draw.polygon(((x + math.cos(angle) * reach, y + math.sin(angle) * reach),
                              (x + math.cos(right) * reach, y + math.sin(right) * reach),
                              (x + math.cos((angle + right) / 2) * reach * (.7 + .15 * phase),
                               y + math.sin((angle + right) / 2) * reach * (.7 + .15 * phase))), fill=line)
        elif form in ("faixa", "cruz"):
            draw.rectangle((x, y - 12, x + reach, y + 12), fill=fill, outline=line, width=2)
            for mark in range(x + 18 + step * 2, int(x + reach) - 6, 24):
                draw.line([(mark - 6, y - 5), (mark, y), (mark - 6, y + 5)], fill=line, width=2)
            if form == "cruz":
                draw.line((x + 20, y + 40, x + reach, y - 43), fill=line, width=8)
        elif form == "leque":
            for i in range(card.shots):
                angle = (i / (card.shots - 1) - .5) * card.angle if card.shots > 1 else 0
                slope = math.tan(math.radians(max(-55, min(55, angle)))) * .48
                for j in range(4):
                    offset = 15 + (j + 0.66 * phase) * reach / 4
                    fold(draw, (x + offset, y + slope * offset), math.atan(slope), 3, line)
                if hit:
                    offset = reach * (step - 4) / 4
                    cx, cy = x + offset, y + slope * offset
                    fold(draw, (cx, cy), math.atan(slope), 5, line)
        elif form in ("raio", "anel", "runa"):
            if form == "anel":
                r = min(51, 18 + step * 4)
                draw.arc((x - r, y - r, x + r, y + r), 31, 329, fill=line, width=5)
            elif form == "runa":
                points = [(x, y - r), (x + r, y - 8), (x + r - 7, y + r), (x - r + 7, y + r), (x - r, y - 8)]
                draw.polygon(points, fill=fill, outline=line, width=2)
            else:
                sewn_circle(draw, x, y, r, phase, line, fill)
        elif form in ("marca", "alvo"):
            targets = ((147, 55), (208, 77), (254, 54)) if form == "marca" else ((190, 70),)
            for tx, ty in targets:
                rr = min(23, r)
                sewn_circle(draw, tx, ty, rr, phase, line, fill)
                for i in range(3):
                    fold(draw, (tx, ty - (3 - i) * (1 - phase) * 6), math.pi / 2, 2, line)
        elif form == "retalho":
            sewn_circle(draw, x, y, r, phase, line, fill)
            for i in range(8):
                angle = (i + .5) * math.tau / 8
                dx, dy = math.cos(angle), math.sin(angle)
                end = (x + dx * r, y + dy * r)
                cut = (x + dx * r * (1 - phase), y + dy * r * (1 - phase))
                draw.line((end, cut), fill=line, width=4 if hit else 2)
                fold(draw, cut, angle + math.pi, 4, line)
        elif form == "dobradura":
            paper = (191, 227, 237, 240)
            for src in ((72, 96), (99, 33), (213, 40), (217, 96)):
                angle = math.atan2(y - src[1], x - src[0])
                for i in range(4):
                    travel = (i + phase) * 11
                    fold(draw, (src[0] + travel * math.cos(angle), src[1] + travel * math.sin(angle)),
                         angle, 6 if hit and i == 3 else 3, paper)
        elif form in ("sala", "abrigo", "xadrez"):
            draw.rectangle((14, 18, width - 14, height - 13), fill=fill, outline=line, width=2)
            if form == "abrigo":
                draw.rectangle((182, 23, 231, height - 17), fill=(35, 82, 74, 255), outline="#6cf0b8", width=2)
            if form == "xadrez":
                for row in range(3):
                    for col in range(8):
                        color = line if (row + col) % 2 else (109, 232, 180, 215)
                        draw.rectangle((18 + col * 32, 24 + row * 29, 47 + col * 32, 49 + row * 29), outline=color)
        else:
            draw.arc((x - 17, y - 10, x + 17, y + 7), 0, 360, fill=line, width=2)
    frame.alpha_composite(picture)
    marks = card.art.hit if hit else card.art.warning
    sprite = pixels(card.art.path).crop(marks[min(len(marks) - 1, (step % 5) * len(marks) // 5)])
    crop = sprite.getbbox()
    if crop is None:
        raise ValueError(f"Quadro vazio: {card.art.path} {card.title} {step}")
    sprite = sprite.crop(crop)
    if max(sprite.size) < 44:
        sprite = sprite.resize((sprite.width * 2, sprite.height * 2), Image.Resampling.NEAREST)
    sprite.thumbnail((72, 70), Image.Resampling.NEAREST)
    frame.alpha_composite(sprite, (x - sprite.width // 2, y - sprite.height + 3))
    if card.effect and (hit or ready):
        effect = pixels(Path(card.effect))
        side = effect.height
        col = min(effect.width // side - 1, step) if effect.width >= side else 0
        piece = effect.crop((col * side, 0, min((col + 1) * side, effect.width), effect.height))
        piece.thumbnail((48, 46), Image.Resampling.NEAREST)
        ex, ey = (190, 70) if form in ("alvo", "marca") else (x + 25, y - 5)
        frame.alpha_composite(piece, (ex - piece.width // 2, ey - piece.height))
    draw = ImageDraw.Draw(frame)
    state = "EFEITO" if hit and (card.support or form in ("nenhum", "dinamico")) else "ACERTO" if hit else "AVISO" if ready else "REPOUSO"
    draw.rectangle((0, 0, 53, 13), fill="#171520")
    draw.text((5, 2), state, fill=INK)
    return frame.convert("RGB")


def label(pdf, text, x, y, size=10, font="Helvetica", color="#352b3e"):
    pdf.setFont(font, size)
    pdf.setFillColor(colors.HexColor(color))
    pdf.drawString(x, y, text)


def lines(pdf, text, x, y, width, font="Helvetica", size=10, lead=13):
    row = ""
    for word in text.split():
        candidate = (row + " " + word).strip()
        if row and pdf.stringWidth(candidate, font, size) > width:
            label(pdf, row, x, y, size, font)
            row, y = word, y - lead
        else:
            row = candidate
    if row:
        label(pdf, row, x, y, size, font)
    return y - lead


def page(pdf, section, number):
    pdf.setFillColor(colors.HexColor(PAPER))
    pdf.rect(0, 0, 595, 842, fill=1, stroke=0)
    label(pdf, "CASHA.SHA ADVENTURY  /  ATLAS DE COMBATE", 36, 804, 10, "Helvetica-Bold", "#6e4563")
    label(pdf, section, 36, 762, 31, "Helvetica-Bold")
    pdf.setStrokeColor(colors.HexColor("#dfcbb9"))
    pdf.line(36, 42, 559, 42)
    label(pdf, "MANGUEX DEVELOPMENT  /  REFERÊNCIA VISUAL", 36, 27, 8)
    label(pdf, f"{number:02d}", 542, 27, 8, "Helvetica-Bold")


LIVE = {
    "Retalho": ("retalho", "rei", 107, 144, 122, 133),
    "Dobradura": ("dobradura", "rei", 102, 161, 124, 136),
    "Caminhada e corrida": ("passos", "passos", 0, 55, 14, 43),
}


def live_frames(folder, name):
    dataset, prefix, start, end, warning, hit = LIVE[name]
    paths = sorted((folder / dataset).glob(f"{prefix}_*.jpg"))
    if len(paths) <= max(end - 1, warning, hit):
        raise ValueError(f"Captura incompleta de {name}: {len(paths)} quadros")

    def frame(i):
        with Image.open(paths[i]) as img:
            return img.convert("RGB").resize((384, 216), Image.Resampling.LANCZOS)

    return [frame(i) for i in range(start, end)], (frame(warning), frame(hit))


def write_gif(zipped, name, frames, durations):
    gif = BytesIO()
    frames[0].save(gif, format="GIF", save_all=True, append_images=frames[1:],
                   duration=durations, loop=0, disposal=2)
    zipped.writestr(f"gifs/{name}", gif.getvalue())


def walking_page(pdf, number, zipped, html, source):
    page(pdf, "Caminhar e correr", number)
    pdf.bookmarkPage("caminhar-correr")
    pdf.addOutlineEntry("Caminhar e correr", "caminhar-correr")
    y = lines(pdf, "A passada acompanha a distância percorrida. Ao virar, o pé mantém a fase do ciclo. "
              "Em movimento diagonal, a pose só muda de eixo quando a direção passa da margem.", 36, 718, 520, size=11)
    if source:
        frames, pair = live_frames(source, "Caminhada e corrida")
        write_gif(zipped, "caminhar-e-correr.gif", frames, 50)
        html.append("<h2>Movimento</h2><p>Caminhada e mudança para corrida no Godot.</p>"
                    "<img src='gifs/caminhar-e-correr.gif' alt='Caminhada e corrida reais'>")
        label(pdf, "Caminhada no Godot", 36, y - 22, 11, "Helvetica-Bold")
        label(pdf, "Corrida no Godot", 301, y - 22, 11, "Helvetica-Bold")
        for col, img in enumerate(pair):
            pdf.drawImage(ImageReader(img), 36 + col * 265, y - 181, 258, 145, preserveAspectRatio=True)
        y -= 219
    label(pdf, "O ciclo nas folhas de personagens", 36, y, 17, "Helvetica-Bold")
    y = lines(pdf, "Quatro quadros de perfil, ampliados. Criança, Mendigo e CLT também usam estas folhas quando aparecem como moradores.", 36, y - 22, 520)
    for actor in entries("lineages"):
        file = Path(f"assets/characters/{actor['id']}.png")
        if not file.exists():
            continue
        label(pdf, actor["name"], 36, y - 19, 10, "Helvetica-Bold")
        for i in range(4):
            sprite = pixels(file).crop(((i + 2) * 32, 64, (i + 3) * 32, 96))
            tile = Image.new("RGBA", (32, 32), "#30293c")
            tile.alpha_composite(sprite)
            pdf.drawImage(ImageReader(tile.convert("RGB")), 225 + i * 39, y - 30, 32, 32)
        y -= 37


def render(atlas, target, capture_source=None):
    target.mkdir(parents=True, exist_ok=True)
    buffer = BytesIO()
    pdf = canvas.Canvas(buffer, pagesize=(595, 842), pageCompression=1)
    pdf.setTitle("Casha.sha Adventury | Atlas de combate")
    pdf.setAuthor("Manguex Development")
    pdf.setSubject("Sprites, avisos e zonas de acerto")
    page(pdf, "Aviso, golpe e alcance", 1)
    top = lines(pdf, "Guia de leitura para revisar a antecipação dos ataques e o ponto em que cada efeito vale no jogo.", 36, 719, 482, size=14, lead=18)
    for caption, content in [
        ("Âmbar · Aviso", "O contorno aponta o espaço que o golpe ameaça."),
        ("Rosa · Acerto", "A área ou a trajetória mostra onde o golpe pode atingir."),
        ("Verde · Abrigo", "O recorte indica um exemplo de zona segura."),
        ("Azul · Efeito", "A área aponta cura, empurrão, invocação ou outra interação."),
        ("GIFs do atlas", "Abra o painel de anexos do PDF e extraia o ZIP. O índice dos GIFs fica em index.html. O ZIP também está disponível ao lado do PDF."),
        ("Como ler as medidas", "Sprites do projeto em diagramas animados. A escala varia por ficha. Valores aparecem quando há parâmetros de referência. Alvos e trajetórias variam com sala, direção, dificuldade e colisão. As fichas marcadas GODOT usam o jogo em execução."),
        ("Cobertura", "Todos os oito especiais e suas melhorias que constam dos dados, as sete expansões jogáveis e as duas dos chefes, e o elenco de criaturas com ataques. Bonecos de treino sem ataque foram excluídos."),
        ("Fontes", "Dados em data/powers.json, data/enemies.json, data/boss_moves.json, data/boss_domains.json e data/balance.json. Domínios em docs/design/DOMINIOS.md, com as folhas de arte em assets/."),
    ]:
        label(pdf, caption, 36, top - 20, 12, "Helvetica-Bold", "#6e4563")
        top = lines(pdf, content, 36, top - 38, 510, size=11, lead=15)
    pdf.showPage()
    zip_path = target / "casha-atlas-gifs.zip"
    html = ["<!doctype html><html lang='pt-BR'><meta charset='utf-8'><title>Atlas de combate</title>",
            "<style>body{font:16px system-ui;background:#242031;color:#f1dec5;max-width:920px;margin:32px auto;padding:16px}summary{padding:8px;cursor:pointer}img{image-rendering:pixelated;max-width:100%}h2{color:#ffc96b}</style>",
            "<h1>Casha.sha Adventury · Atlas de combate</h1><p>Âmbar: aviso. Rosa: acerto. Azul: efeito. Verde: área segura.</p>"]
    current, position, number = "", 4, 1
    with ZipFile(zip_path, "w", ZIP_DEFLATED) as zipped:
        for i, card in enumerate(atlas, 1):
            if position == 4 or card.group != current:
                if current:
                    pdf.showPage()
                if card.group != current:
                    html.append(f"<h2>{escape(card.group)}</h2>")
                current, position, number = card.group, 0, number + 1
                page(pdf, current, number)
                pdf.bookmarkPage(f"entrada-{i}")
                if not any(prev.group == current for prev in atlas[:i - 1]):
                    pdf.addOutlineEntry(current, f"entrada-{i}")
            y = 723 - position * 164
            position += 1
            name = f"{i:03d}.gif"
            is_live = capture_source and card.title in ("Retalho", "Dobradura") and card.actor == "Rei do Jokenpô"
            if is_live:
                frames, pair = live_frames(capture_source, card.title)
                durations = 50
            else:
                frames = [film_frame(card, step) for step in range(10)]
                durations = [160, 110, 110, 110, 160, 100, 100, 100, 150, 220]
                pair = (frames[3], frames[7])
            write_gif(zipped, name, frames, durations)
            title = f"{card.actor} · {card.title}"
            html.append(f"<details><summary>{i:03d} · {escape(title)}</summary>"
                        f"<img loading='lazy' src='gifs/{name}' alt='{escape(FORMS[card.form])}'>"
                        f"<p>{escape(card.text)}</p></details>")
            size = min(14, 439 / pdf.stringWidth(title, "Helvetica-Bold", 1))
            label(pdf, title, 36, y, size, "Helvetica-Bold")
            tag = f"GODOT · {name}" if is_live else f"GIF {name}"
            label(pdf, tag, 470, y, 9, "Helvetica-Bold", "#6e4563")
            for col, frame in enumerate(pair):
                start = 36 + col * 265
                pdf.drawImage(ImageReader(frame), start, y - 123, 258, 114, preserveAspectRatio=True)
                if is_live:
                    label(pdf, ("AVISO" if col == 0 else "ATAQUE"), start + 32, y - 23, 8, "Helvetica-Bold", "#fff0c5")
            facts = [FORMS[card.form]]
            if card.amount:
                facts.append(f"Medida de referência {card.amount:g} px")
            if card.seconds:
                facts.append(f"Aviso base {card.seconds:g} s")
            label(pdf, "  ·  ".join(facts), 36, y - 136, 9, "Helvetica-Bold")
            lines(pdf, card.text, 36, y - 148, 523, size=9, lead=10)
        pdf.showPage()
        number += 1
        walking_page(pdf, number, zipped, html, capture_source)
        zipped.writestr("index.html", "\n".join(html) + "</html>")
    pdf.save()
    buffer.seek(0)
    writer = PdfWriter(clone_from=buffer)
    writer.add_attachment(zip_path.name, zip_path.read_bytes())
    pdf_path = target / "casha-atlas-de-combate.pdf"
    with pdf_path.open("wb") as output:
        writer.write(output)
    with ZipFile(zip_path) as zipped:
        assert len(zipped.namelist()) == len(atlas) + (2 if capture_source else 1) and zipped.testzip() is None
    reader = PdfReader(pdf_path)
    assert len(reader.pages) == number and zip_path.name in reader.attachments
    print(f"{len(atlas)} fichas animadas; {number} páginas; {pdf_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capturas", type=Path, help="Pasta com as sequências do Godot em retalho, dobradura e passos")
    args = parser.parse_args()
    all_enemies = index("enemies")
    all_mobs = list(mobs(all_enemies))
    render([*specials(), *domains(all_enemies), *(c for c in all_mobs if c.group == "Mobs"),
            *(c for c in all_mobs if c.group == "Chefes e subchefes")], Path("output/pdf"), args.capturas)
