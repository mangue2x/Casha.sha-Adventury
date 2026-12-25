"""Leva o elenco do pacote Modelo 02 para as folhas do jogo.

    python tools/sprites/modelo02/gerar.py C:/pasta/do/pacote/modelo02 [elenco inimigos mortos salao roupas]

As folhas têm o dobro dos pixels das antigas e ocupam o mesmo espaço (ver
scripts/ui/art/hd.gd). O que só existe no desenho antigo, como estampas, armas e
instrumentos, é lido da versão ANTES, no git: dá para rodar de novo quando quiser.
Só usa a biblioteca padrão do Python. Rode na raiz do projeto.
"""
import json
import subprocess
import sys
from collections import Counter

sys.stdout.reconfigure(encoding='utf-8')
import tela
from tela import K, contorno, cor, dobrar, espelhar, folha, girar, gravar, juntar, ler, mover, quadro, ret, reta, trocar
from roupas import Roupas

ANTES = '11c81b8'
PERSONAGENS = 'assets/characters/'
HEROIS = ['crianca', 'mendigo', 'clt', 'taroba', 'peludinho', 'mariapolus', 'ratao']
OURO, AZUL, BRANCO = cor('ffcb54'), cor('6fb7ee'), cor('fff5df')


def antigo(caminho):
    return tela.ler(subprocess.run(['git', 'show', f'{ANTES}:{caminho}'], capture_output=True, check=True).stdout)


class Elenco:
    def __init__(self, pacote):
        self.p = pacote
        self.fichas = {z['id']: z for z in json.load(open(pacote + '/elenco.json', encoding='utf8'))}
        self.lidas = {}

    def q(self, id, acao, col, lin):
        chave = f"{self.p}/{self.fichas[id]['prefixo']}_{acao}.png"
        if chave not in self.lidas:
            self.lidas[chave] = ler(chave)[2]
        return quadro(self.lidas[chave], col, lin)

    def linhas(self, id, colunas):
        """Folha de 4 direções com as colunas [(folha, coluna)] pedidas."""
        return folha({(c, l): self.q(id, a, n, l) for l in range(4) for c, (a, n) in enumerate(colunas)})


MOV = [('mov', n) for n in range(6)]
PROPRIA = MOV + [('acao', 0), ('acao', 1), ('acao', 2), ('extra', 1), ('extra', 2), ('acao', 3), ('acao', 5)]


def centrar(q, lado):
    """Quadro de 32 no meio de um maior, com os pés embaixo."""
    return mover(q, (lado - 32) // 2, lado - 32)


def elenco(e):
    for id in HEROIS:
        gravar(PERSONAGENS + id + '.png', 416, 128, e.linhas(id, PROPRIA))
        gravar(PERSONAGENS + id + '_retrato.png', 32, 32, e.q(id, 'mov', 0, 0))
    gravar('assets/ui/ratao_detalhe.png', 48, 48, centrar(mover(e.q('ratao', 'mov', 0, 0), 0, -8), 48))
    gravar(PERSONAGENS + 'aprendiz_ardor.png', 192, 128, e.linhas('aprendiz_ardor', MOV))
    gente = Fregueses(e.p)
    for z in json.load(open('data/npcs.json', encoding='utf8'))['entries']:
        gravar(f"{PERSONAGENS}npcs/{z['id']}.png", 192, 128, (gente if z['id'] in FREGUESES else e).linhas(z['id'], MOV))
    for id in ('ronaldo', 'cleitinho', 'jose_delivery'):
        if id != 'jose_delivery':
            gravar(f'{PERSONAGENS}npcs/{id}.png', 192, 128, e.linhas(id, MOV))
        cara = e.q(id, 'mov', 0, 0)
        gravar(f'assets/bora_bora/npcs/32/{id}.png', 32, 32, cara)
        gravar(f'assets/bora_bora/npcs/48/{id}.png', 48, 48, centrar(mover(cara, 0, -8), 48))
        gravar(f'assets/bora_bora/npcs/64/{id}.png', 64, 64, dobrar(cara))
    for id in ('davi', 'irma_luzia', 'irmao_bento', 'padre_amaro'):
        gravar(f'{PERSONAGENS}npcs/{id}_retrato.png', 32, 32, e.q(id, 'mov', 0, 0))
    for z in json.load(open('data/friends.json', encoding='utf8'))['entries']:
        quem = gente if z['id'] in AMIGOS_FIXOS else e
        gravar(f"assets/lobby/amigos/{z['id']}.png", 192, 128, quem.linhas(z['id'], MOV))
        # O aceno do pacote, no quadro de 24x20 dos gestos.
        gravar(f"assets/lobby/amigos/{z['id']}_gesto.png", 192, 40,
            folha({(c, 0): mover(quem.q(z['id'], 'extra', 4 + c, 0), 8, 8) for c in range(4)}, 48, 40))
    gestos(e)
    poderes(e)


def desenho(texto, cores):
    """Pecinha desenhada em letras: cada letra é uma cor de `cores`, e k é o contorno."""
    return {(x, y): K if c == 'k' else cores[c] for y, linha in enumerate(texto) for x, c in enumerate(linha) if c != ' '}


def gestos(e):
    """O que cada um toca, lê ou balança, na mão do corpo novo."""
    tons = {'o': OURO, 'O': cor('c98a2b'), 'b': BRANCO, 'c': cor('e8d3a4'), 'r': cor('c9403f'), 'a': cor('3f6fd0'), 'v': cor('8fd66a'),
        'V': cor('3f9150'), 'm': cor('8a5a34'), 'p': cor('c9ced8')}
    triangulo = ['   k   ', '  kpk  ', '  kpk  ', ' kpkpk ', ' kpkpk ', 'kpk kpk', 'kpppppk', ' kkkkk ']
    sino = ['  k  ', ' kmk ', ' kmk ', ' kok ', 'kobok', 'kobok', 'kooOk', 'koooOk', ' kkkk']
    ramo = [' kk kk ', 'kvkkvk ', 'kvvVvvk', ' kvVvk ', 'kvkVkvk', ' kvVvk ', '  kVk  ', '  kVk  ', '   k   ']
    livro = ['kkkkkkkkkkkkk', 'kabbbbkbbbbak', 'kabccbkbccbak', 'kabbbbkbbbbak', 'kabccbkbccbak', 'kaaaaakaaaaak', ' kkkkkkkkkkk ']
    aberta = ['kkkkkkkkkkkkkkkk', 'krrkbkbkbkbkkrrk', 'krokbkbkbkbkkork', 'krrkbkbkbkbkkrrk', 'krokbkbkbkbkkork', 'krrkbkbkbkbkkrrk', 'kkkkkkkkkkkkkkkk']
    fechada = ['kkkkkkkkkkkk', 'krrkbkbkkrrk', 'krokbkbkkork', 'krrkbkbkkrrk', 'krokbkbkkork', 'krrkbkbkkrrk', 'kkkkkkkkkkkk']
    zabumba = ['  kkkkkkkk  ', ' krrrrrrrrk ', 'krrccccccrrk', 'krccccccccrk', 'krccbbccccrk', 'krccccccccrk', 'krrccccccrrk', ' krrrrrrrrk ', '  kkkkkkkk  ']
    # Quem: [(desenho, onde de frente, onde de lado)] nos dois tempos.
    coisas = {'chico_triangulo': [(triangulo, (21, 15), (22, 15)), (triangulo, (21, 16), (22, 16))],
        'padre_amaro': [(sino, (23, 11), (24, 11)), (sino, (24, 13), (25, 13))],
        'irma_luzia': [(ramo, (23, 9), (24, 9)), (ramo, (24, 11), (25, 11))],
        'irmao_bento': [(livro, (10, 20), (16, 20)), (livro, (10, 21), (16, 21))],
        'mestre_sanfona': [(aberta, (8, 20), (12, 20)), (fechada, (10, 21), (14, 21))],
        'ze_zabumba': [(zabumba, (10, 19), (15, 19)), (zabumba, (10, 19), (15, 19))], 'davi': [None, None]}
    for id, tempos in coisas.items():
        q = {}
        for l in range(4):
            for c, tempo in enumerate(tempos):
                if tempo is None:  # Davi só acena
                    q[c, l] = e.q(id, 'extra', 4 + c, l)
                    continue
                na_mao = id in ('chico_triangulo', 'padre_amaro', 'irma_luzia')
                corpo_ = e.q(id, 'acao' if na_mao else 'mov', 6 + c if na_mao else c, 2 if l == 3 else l)
                coisa = mover(desenho(tempo[0], tons), *(tempo[2] if l > 1 else tempo[1]))
                if id == 'chico_triangulo':
                    reta(coisa, 27 - c * 2, 23, 30 - c, 20, cor('e8edf5'))
                if id == 'ze_zabumba':
                    reta(coisa, 22, 21 + c, 26, 16 + c * 5, tons['m'])
                    ret(coisa, 21, 20 + c, 22, 21 + c, BRANCO)
                pronto = juntar(coisa, corpo_) if l == 1 else juntar(corpo_, coisa)
                q[c, l] = espelhar(pronto, 32) if l == 3 else pronto
        gravar(f'{PERSONAGENS}npcs/{id}_gesto.png', 64, 128, folha(q))


def poderes(e):
    """Hora Extra, ressaca do Hexu, ligação e Invocação: o brilho é o de antes, em
    volta do corpo novo."""
    def azulado(v):
        return v[2] > v[0] + 40 and v[2] > 90
    for depois in (False, True):
        nome = f"{PERSONAGENS}formas/clt_hora_extra{'_depois' if depois else ''}.png"
        velha, q = antigo(nome)[2], {}
        for l in range(4):
            for c, (a, n) in enumerate(PROPRIA):
                efeito = quadro(velha, c, l, 24)
                efeito = {p: v for p, v in efeito.items() if (p[1] < 6 if depois else azulado(v))}
                boneco = mover(e.q('clt', a, n, l), 8, 14)
                if depois:  # cansado: a cor cai
                    boneco = {p: v if v == K else tuple(int(i * .82) for i in v[:2]) + (int(v[2] * .95), 255) for p, v in boneco.items()}
                q[c, l] = juntar(dobrar(efeito), boneco)
        gravar(nome, 624, 192, folha(q, 48))
    velha, q = antigo(PERSONAGENS + 'formas/taroba_hexu_depois.png')[2], {}
    for l in range(4):
        for c in range(2):
            aureola = {p: v for p, v in quadro(velha, c, l, 16).items() if v[0] > 180 and v[1] > 140 and v[2] < 130 and p[1] < 5}
            cinza = {p: v if v == K else (int(sum(v[:3]) / 3.4),) * 2 + (int(sum(v[:3]) / 2.9), 255)
                for p, v in e.q('taroba', 'mov', c, l).items()}
            q[c, l] = juntar(cinza, dobrar(aureola))
    gravar(PERSONAGENS + 'formas/taroba_hexu_depois.png', 64, 128, folha(q))
    larg, alt, velha = antigo('assets/effects/ligacao.png')
    poses = [('acao', 6), ('acao', 6), ('acao', 7), ('acao', 7), ('acao', 7), ('acao', 7), ('acao', 1), ('acao', 1)]
    q = {}
    for c, (a, n) in enumerate(poses):
        efeito = {p: v for p, v in quadro(velha, c, 0, 24).items() if p[1] < 6 or (c > 5 and azulado(v))}
        boneco = mover(e.q('clt', a, n, 0), 8, 14)
        if 0 < c < 6:  # o celular na orelha
            ret(boneco, 30, 30, 33, 37, K)
            ret(boneco, 31, 31, 32, 35, AZUL)
        q[c, 0] = juntar(dobrar(efeito), boneco)
    gravar('assets/effects/ligacao.png', larg * 2, alt * 2, folha(q, 48))
    larg, alt, _ = antigo('assets/effects/invocacao.png')
    q = {}
    for c in range(4):
        boneco = e.q('mariapolus', 'acao', 7 if c else 6, 0)
        x, y = (23, 13) if c else (24, 17)
        ret(boneco, x - 3, y - 6, x + 3, y - 2, K)
        ret(boneco, x - 2, y - 6, x + 2, y - 3, OURO)
        ret(boneco, x - 1, y - 6, x + 1, y - 6, cor('8f2f4c'))
        ret(boneco, x - 1, y - 2, x + 1, y, K)
        boneco[x, y - 1] = OURO
        if c > 1:
            for i, j in ((-5, -8), (5, -7), (0, -10)) if c == 2 else ((-6, -5), (6, -9), (1, -11), (-3, -9)):
                boneco[x + i, y + j] = BRANCO
        q[c, 0] = boneco
    gravar('assets/effects/invocacao.png', larg * 2, alt * 2, folha(q))


def chefes(e):
    """Sete quadros virados para a direita: quatro de andar e três de golpe."""
    ordem = [('mov', n) for n in (0, 3, 2, 5)] + [('acao', n) for n in range(3)]

    def tira(id, arquivo, pal=None):
        gravar(f'assets/creatures/{arquivo}.png', 224, 32,
            folha({(c, 0): trocar(e.q(id, a, n, 2), pal or {}) for c, (a, n) in enumerate(ordem)}))
    for id in ('renato', 'rita', 'mago', 'malucaca', 'seu_neblino', 'dona_trancuda'):
        tira(id, id)

    def outra(id, i, nova):
        c = e.fichas[id]['cores'][i]
        return {cor(c, t): cor(nova, t) for t in (1, .56, .69, 1.32, 1.5)}
    tira('rita', 'rita_fase_2', {**outra('rita', 2, 'e8622c'), **outra('rita', 1, '7a1838')})
    tira('mendigo', 'mendigo', {**outra('mendigo', 2, '2f8f86'), **outra('mendigo', 1, '3b2a2c')})


# --- Inimigos humanos

# Ação: [(folha, colunas)], e o giro da arma do começo ao fim, em graus.
ACOES = {'repouso': ('mov', [0, 0, 0, 0, 1, 1, 1, 1], [35]), 'andar': ('mov', [2, 2, 3, 3, 4, 4, 5, 5], [35]),
    'correr': ('mov', [2, 2, 3, 3, 3, 4, 4, 5, 5, 5], [55]), 'preparar': ('acao', [0, 0, 0, 0, 0, 0], [25, 10, -5, -20, -30, -35]),
    'ataque': ('acao', [0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 0], [-35, -40, -40, -15, 20, 55, 85, 110, 125, 125, 90, 45]),
    'especial': ('acao', [0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 0], [-35, -40, -45, 0, 60, 120, 180, 240, 300, 330, 370, 395]),
    'recuperar': ('acao', [2, 2, 2, 0, 0, 0], [120, 110, 90, 70, 50, 40]), 'dano': ('acao', [3, 3, 3, 3, 3], [60]),
    'atordoado': ('extra', [0, 0, 0, 0, 0, 0], [110]), 'esquiva': ('extra', [0, 1, 1, 2, 2, 3, 3, 3], [80]),
    'derrota': ('cine', [20, 20, 21, 21, 21, 22, 22, 22, 23, 23, 23, 23], [80, 100]), 'surgir': ('mov', [0] * 8, [35])}
GRUPOS = {'renato': ['espadachim_da_bruma', 'vigia_da_chamine', 'besteira_de_fuligem', 'incensario_errante', 'carrasco_do_breu'],
    'rita': ['duelista_de_cetim', 'punho_de_granada', 'trancista_rubra', 'guarda_da_juba', 'quebra_lajes'],
    'malucaca': ['batedor_da_casca', 'arremessador_real', 'lanceira_do_cacho', 'guarda_da_coroa', 'xama_do_sebo'],
    'mago': ['discipulo_zero', 'vigia_um', 'escriba_binaria', 'domador_de_ecos', 'sentinela_01']}


def arma(id):
    q = ler(f'assets/enemies/weapons/{id}.png')[2]
    xs, ys = [p[0] for p in q], [p[1] for p in q]
    cabo = [p[0] for p in q if p[1] == max(ys)]
    comprida = max(ys) - min(ys) > 18 or 'domador' in id or 'trancista' in id
    eixo = ((min(cabo) + max(cabo)) // 2, max(ys) - 3) if comprida else ((min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2)
    if id in ('vigia_um', 'besteira_de_fuligem'):  # arcos: a mão fica no meio
        eixo = ((min(xs) + max(xs)) // 2 + 2, (min(ys) + max(ys)) // 2)
    claras = Counter(v for v in q.values() if v != K and sum(v[:3]) > 380)
    return q, eixo, comprida, claras.most_common(1)[0][0] if claras else BRANCO


# Sem pose de queda no pacote: onde ficam os olhos no desenho parado, e se cai de
# lado (0) ou de barriga para cima (1).
BICHOS = {'bananildo': ([(6, 5), (9, 5)], 0), 'cabeludo': ([(5, 7), (10, 7)], 0), 'carvoaldo': ([(5, 5), (10, 5)], 0),
    'cipoaldo': ([(5, 8), (10, 8)], 0), 'corvo_nebuloso': ([(9, 6)], 1), 'fumacito': ([(5, 8), (10, 8)], 0), 'jacarelho': ([(6, 5)], 1),
    'lobo': ([(12, 5)], 1), 'marionete_rita': ([(6, 5), (9, 5)], 0), 'morcego': ([(6, 8), (9, 8)], 1), 'mucacao': ([(6, 5), (9, 5)], 0),
    'mutucao': ([(5, 6), (10, 6)], 1), 'rato': ([(11, 7)], 1), 'seboso': ([(5, 10), (10, 10)], 0), 'slime': ([(8, 9)], 1),
    'tapaldo': ([(5, 6), (10, 6)], 0), 'umbelino': ([(5, 6), (8, 6)], 0), 'zerildo': ([(6, 7), (9, 7)], 0),
    'macaco_binario': ([(9, 11), (14, 11)], 0), 'chefe_obelisco': ([(16, 12), (20, 12)], 0), 'golem_pedra': ([(16, 12), (20, 12)], 0),
    'gorilson': ([(12, 10), (19, 10)], 0), 'seu_bugio': ([(12, 9), (18, 9)], 0), 'guardiao': ([(20, 17), (28, 17)], 0),
    # Os que anunciam os chefes (gen_mobs_chefes.py).
    'cigarrito': ([(7, 6), (10, 6)], 0), 'beque_lerdo': ([(6, 7), (10, 7)], 0), 'fumacinha': ([(7, 7), (10, 7)], 0),
    'isqueirinho': ([(6, 8), (10, 8)], 0), 'pente_fino': ([(6, 6), (10, 6)], 0), 'bobe_doido': ([(6, 6), (10, 6)], 0),
    'secadorzinho': ([(5, 7), (8, 7)], 0), 'casca_grossa': ([(7, 7), (10, 7)], 0), 'cacho_doido': ([(6, 7), (10, 7)], 0),
    'picolezinho': ([(6, 6), (9, 6)], 0), 'despertaldo': ([(6, 7), (10, 7)], 0), 'cotoco': ([(6, 5), (10, 5)], 0),
    'gelo_baiano': ([(6, 6), (9, 6)], 0), 'chifrinho': ([(5, 7), (10, 7)], 0), 'mao_boba': ([(6, 7), (10, 7)], 0),
    'cadeado_zangado': ([(5, 7), (10, 7)], 0), 'extintor_vencido': ([(6, 6), (9, 6)], 0), 'zero': ([(5, 4), (11, 4)], 0), 'um': ([(6, 5), (9, 5)], 0),
    'zero_um': ([(4, 6), (10, 5)], 0), 'moletom_de_barro': ([(6, 3), (10, 3)], 0), 'narguilson': ([(6, 9), (9, 9)], 0),
    'chapinha_quente': ([(4, 4), (6, 8)], 0), 'caixote_suspeito': ([(5, 5), (11, 5)], 0), 'paredaozinho': ([(6, 3), (10, 3)], 0),
    'porquinho_rachado': ([(5, 8), (12, 5)], 0)}
MORTOS = 'assets/creatures/mortos/'


def cinza(q):
    """Cinza escuro, com o contorno no lugar."""
    luz = {p: (v[0] * 3 + v[1] * 6 + v[2]) / 2550 for p, v in q.items()}
    return {p: v if v == K else tuple(int(i * (.3 + .7 * luz[p])) for i in (124, 124, 134)) + (255,) for p, v in q.items()}


def baixar(q, lado):
    xs, fundo = [p[0] for p in q], max(p[1] for p in q)
    return mover(q, (lado - min(xs) - max(xs)) // 2, lado - 1 - fundo)


def bichos_mortos():
    """Um quadro caído por criatura: cinza, com X nos olhos e encostado no pé do quadro."""
    for id, (olhos, virado) in BICHOS.items():
        larg, _, tudo = ler(f'assets/creatures/{id}.png')
        lado = larg // 7
        q = cinza(quadro(tudo, 0, 0, lado))
        for x, y in olhos:
            ret(q, x - 1, y - 1, x + 1, y + 1, cor('8d8d98'))
            for i, j in ((0, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                q[x + i, y + j] = K
        q = {(x, lado - 1 - y): v for (x, y), v in q.items()} if virado else {(y, lado - 1 - x): v for (x, y), v in q.items()}
        gravar(f'{MORTOS}{id}.png', lado, lado, baixar(q, lado))


def mortos(e):
    bichos_mortos()
    for id in ('renato', 'rita', 'mago', 'malucaca', 'seu_neblino', 'dona_trancuda', 'mendigo') + tuple(i for g in GRUPOS.values() for i in g):
        gravar(f'{MORTOS}{id}.png', 32, 32, baixar(cinza(e.q(id, 'cine', 22, 0)), 32))
    gravar(f'{MORTOS}rita_fase_2.png', 32, 32, ler(f'{MORTOS}rita.png')[2])


def inimigos(e):
    chefes(e)
    from math import cos, radians, sin
    for grupo, ids in GRUPOS.items():
        for id in ids:
            coisa, eixo, comprida, brilho = arma(id)
            arco = id in ('vigia_um', 'besteira_de_fuligem')
            giros, q = {}, {}
            for n, (nome, (a, cols, voltas)) in enumerate(ACOES.items()):
                for l in range(4):
                    for c, col in enumerate(cols):
                        # Desenha virado para a direita e espelha o quadro pronto na outra linha.
                        lin = 2 if l == 3 else l
                        if nome == 'derrota' and l == 1 and c > 4:
                            lin = 0  # caído, sempre se vê o rosto
                        boneco = e.q(id, a, col, lin)
                        volta = voltas[min(c, len(voltas) - 1)]
                        golpe = nome in ('ataque', 'especial') and 3 <= c <= 8
                        if not comprida:
                            volta = 0
                        elif arco:
                            volta = {0: 90, 1: -90}.get(l, 0) if nome in ('preparar', 'ataque', 'especial', 'recuperar') else 0
                        elif l == 0 and nome in ('ataque', 'especial'):
                            volta += 60
                        elif l == 1 and nome in ('ataque', 'especial'):
                            volta -= 60
                        if volta not in giros:
                            giros[volta] = girar(coisa, volta, eixo)
                        mao = {0: (27, 22), 1: (26, 21), 2: (25, 22)}[lin]
                        if golpe:
                            mao = {0: (26, 25), 1: (25, 15), 2: (28, 20)}[lin]
                            if not comprida or arco:
                                mao = {0: (18, 27), 1: (17, 8), 2: (30, 19)}[lin]
                        elif nome == 'preparar':
                            mao = (mao[0] - 1, mao[1] - 2)
                        if a == 'mov':
                            mao = (mao[0], mao[1] + [0, 1, 0, -1, 0, 1][col])
                        na_mao = mover(giros[volta], *mao)
                        if nome == 'derrota' and c > 1:  # a arma cai no chão
                            na_mao = mover(girar(coisa, 90, eixo), 14, 30) if comprida else mover(giros[volta], 28, 28)
                        rastro = {}
                        if golpe and comprida and not arco and c > 3:
                            for passo in range(0, 60, 3):
                                r = radians(volta - 90 - passo)
                                for raio in (16, 17, 18):
                                    rastro[round(mao[0] + raio * cos(r)), round(mao[1] + raio * sin(r))] = brilho[:3] + (255 - passo * 4,)
                        elif nome == 'especial' and golpe:
                            for passo in range(0, 360, 45):
                                r = radians(passo + c * 20)
                                rastro[round(16 + 19 * cos(r)), round(17 + 15 * sin(r))] = brilho
                        pecas = [na_mao, boneco] if lin == 1 and not golpe else [rastro, boneco, na_mao]
                        final = mover(juntar(*pecas), 8, 4)
                        if nome == 'atordoado':
                            for i in range(3):
                                r = radians(c * 60 + i * 120)
                                final[round(24 + 9 * cos(r)), round(4 + 2 * sin(r))] = OURO
                        if nome == 'surgir' and c < 5:
                            final = {p: v[:3] + (60 + c * 40,) for p, v in final.items()}
                        q[c, n * 4 + l] = espelhar(final, 48) if l == 3 else final
            gravar(f'assets/enemies/humanoids/{grupo}/{id}.png', 576, 2304, folha(q, 48))
            print(id)


# --- Salão do Bora Bora e motorista

def balao(q, x, y, texto):
    ret(q, x - 1, y - 1, x + len(texto[0]), y + len(texto), K)
    for j, linha in enumerate(texto):
        for i, letra in enumerate(linha):
            if letra != ' ':
                q[x + i, y + j] = {'b': BRANCO, 'a': AZUL, 'o': OURO, 'p': cor('9a6a3a')}[letra]


# O pacote traz os fregueses todos iguais, à espera de escolha. Aqui cada um volta a
# ter o rosto e a roupa de sempre, com as peças do Modelo 02: [(categoria, tipo, cor,
# outra cor)], de baixo para cima. A outra cor da camisa pode trazer a estampa.
FREGUESES = {
    'seu_ednaldo': [('Pele', '', 'b87447', ''), ('Pernas', 'Calça', '3a3348', ''), ('Pés', 'Sapato', '30283d', ''), ('Camisa', 'Camiseta', 'a9d3ee', 'gola:fff5df'),
        ('Barba', 'Bigode', '2b2233', ''), ('Cabelo', 'Curto', '2b2233', '')],
    'jailson': [('Pele', '', '9a5a38', ''), ('Pernas', 'Bermuda', 'd0453f', ''), ('Pés', 'Chinelo', '3f6fd0', ''), ('Camisa', 'Camiseta', '3f6fd0', 'pe:fff5df,ffcb54'),
        ('Cabelo', 'Degradê', '241c2c', '')],
    'outro_jailson': [('Pele', '', '9a5a38', ''), ('Pernas', 'Bermuda', '5d3f8f', ''), ('Pés', 'Chinelo', '3f6fd0', ''), ('Camisa', 'Camiseta', '7a4fc0', 'pe:cfc6ff,70f7d6'),
        ('Cabelo', 'Degradê', '241c2c', '')],
    'robson': [('Pele', '', 'b87447', ''), ('Pernas', 'Calça', '4b4a5e', ''), ('Pés', 'Bota', '3a2c2a', ''), ('Camisa', 'Camiseta', '8a5a34', 'gola:c98a4b'),
        ('Barba', 'Cheia', '8f90a0', ''), ('Cabelo', 'Curto', '8f90a0', ''), ('Chapéu', 'Boné', 'c9403f', '8a2c33')],
    'dona_creuza': [('Pele', '', 'a9653f', ''), ('Pernas', 'Saia', 'c93f7f', ''), ('Pés', 'Sapato', '6b3a5a', ''), ('Camisa', 'Túnica', 'c93f7f', 'bola:ffcb54'),
        ('Cabelo', 'Coque', 'b9bccb', ''), ('Óculos', 'Grau', '6a3f9a', ''), ('Acessório', 'Brinco', 'ffcb54', '')],
    'valdir': [('Pele', '', 'e0a878', ''), ('Pernas', 'Calça', '3a3348', ''), ('Pés', 'Sapato', '30283d', ''), ('Camisa', 'Camiseta', 'f4ecdc', 'gola:c9403f'),
        ('Cabelo', 'Ondulado', '6b4127', '')],
    'betinho': [('Pele', '', 'eab98d', ''), ('Pernas', 'Calça', '7a6248', ''), ('Pés', 'Sapato', '4b3a30', ''), ('Camisa', 'Camiseta', '3f7a4a', 'gola:fff5df'),
        ('Barba', 'Cheia', 'e9e6e0', ''), ('Óculos', 'Grau', '4a6fa8', '')],
    'gilvan': [('Pele', '', '7d4a30', ''), ('Pernas', 'Bermuda', '3f6fb0', ''), ('Pés', 'Chinelo', '8a5a34', ''), ('Camisa', 'Camiseta', 'f0b93a', 'gola:4f9a50'),
        ('Cabelo', 'Curto', '241c2c', ''), ('Chapéu', 'Aba larga', 'ecd08a', 'c9403f')],
    'dona_iraci': [('Pele', '', '8a4f33', ''), ('Pernas', 'Saia', '2f8a5a', ''), ('Pés', 'Sapato', '5a3a2c', ''), ('Camisa', 'Túnica', '2f8a5a', 'faixa:c9403f'),
        ('Cabelo', 'Longo', '241c2c', ''), ('Flor', '', 'f58ab0', 'ffcb54')],
    'biu_canoeiro': [('Pele', '', '8a4f33', ''), ('Pernas', 'Calça', '3f6fb0', ''), ('Pés', 'Chinelo', '8a5a34', ''), ('Camisa', 'Camiseta', 'f4ecdc', 'faixa:3f6fb0'),
        ('Barba', 'Cavanhaque', 'e9e6e0', ''), ('Chapéu', 'Aba larga', '6f9a45', '3f5f2c')],
    'wellington': [('Pele', '', 'c98a5c', ''), ('Pernas', 'Calça', '2f3554', ''), ('Pés', 'Tênis', 'f4ecdc', 'b9bccb'), ('Camisa', 'Camiseta', '2f3554', 'gola:f4ecdc'),
        ('Cabelo', 'Franja', '241c2c', ''), ('Óculos', 'Grau', '6fb7ee', ''), ('Acessório', 'Fone', '3fc0b0', '')],
    # Moradores que chegaram depois do pacote.
    'ze_latinha': [('Pele', '', '9a5a38', ''), ('Pernas', 'Bermuda', '6b4f3a', ''), ('Pés', 'Chinelo', 'd0453f', ''), ('Camisa', 'Camiseta', '3f8f4f', 'gola:ffcb54'),
        ('Barba', 'Cheia', 'e9e6e0', ''), ('Cabelo', 'Curto', 'e9e6e0', '')],
    'damiao': [('Pele', '', '8a4f33', ''), ('Pernas', 'Calça', '3a3348', ''), ('Pés', 'Bota', '3a2c2a', ''), ('Camisa', 'Camiseta', 'c23b3b', 'faixa:8a2c33'),
        ('Barba', 'Bigode', '241c2c', ''), ('Cabelo', 'Curto', '241c2c', '')],
}


# Amigos com o visual que a pessoa mandou: não é o do pacote, e nenhuma troca de
# bonecos passa por cima. São as peças do Ateliê, de baixo para cima.
AMIGOS_FIXOS = {
    'julio': ['look_000', 'look_116', 'look_165', 'look_008', 'look_258', 'look_214'],
}


def estampa(base, outra):
    """Camisa de 10x3 nos três lados, na medida que Roupas.camisa espera."""
    jeito, _, tons = outra.partition(':')
    tons = [cor(c) for c in tons.split(',') if c]

    def tom(x, y, l):
        if jeito == 'pe':
            return [base, tons[0], base, tons[-1]][x % 4]
        if jeito == 'bola':
            return tons[0] if (x + y * 2) % 4 == 1 else base
        if jeito == 'faixa':
            return tons[0] if y == 1 else base
        return tons[0] if jeito == 'gola' and y == 0 and l != 1 and x in ((8, 9) if l == 2 else (7, 8)) else base
    return {(x, l * 16 + 10 + y): tom(x, y, l) for l in range(3) for y in range(3) for x in range(3, 13)}


class Fregueses:
    """Cada um montado peça por peça, em todas as poses."""

    def __init__(self, pacote):
        self.r = Roupas(pacote)
        self.pecas, self.prontos = {}, {}
        for id, lista in FREGUESES.items():
            feitas = []
            for cat, tipo, c, b in lista:
                if cat == 'Flor':
                    feitas.append(self.flor(cor(c), cor(b)))
                    continue
                z = {'id': id, 'cat': cat, 'c': c, 'b': b if len(b) == 6 else c}
                feitas.append(self.r.peca(z, tipo, {id: estampa(cor(c), b)}))
            self.pecas[id] = feitas
        catalogo = {z['id']: z for z in json.load(open('vestuario/catalogo.json', encoding='utf8'))}
        for id, lista in AMIGOS_FIXOS.items():
            self.pecas[id] = [self.r.peca(z, z['name'].split(' • ')[0], {z['id']: antigo(f"vestuario/{z['id']}_mov.png")[2]})
                for z in map(catalogo.get, lista)]

    linhas = Elenco.linhas

    def flor(self, c, meio):
        def pinta(q, l):
            x = 8 if l == 2 else 23
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                q[x + dx, 6 + dy] = c
            q[x, 6] = meio
        return self.r.desenho(pinta)

    def q(self, id, a, n, l):
        if a == 'cine':     # conversa: a cabeça sobe e desce, e a mão ajuda
            a, n = [('mov', 0), ('mov', 1), ('acao', 7), ('mov', 1)][n % 4]
        elif a == 'extra':  # aceno
            a, n = [('acao', 0), ('acao', 1), ('acao', 2), ('acao', 1)][n % 4]
        chave = (id, a, n, l)
        if chave not in self.prontos:
            q = {}
            for feita in self.pecas[id]:
                q = juntar(q, feita(a, l, n))
            self.prontos[chave] = q
        return self.prontos[chave]


def salao(e):
    """As 16 animações de scripts/bora/patrons.gd, na mesma ordem, em quadros de 64."""
    gente = Fregueses(e.p)

    def f(id, a, n, l=2, dx=0, dy=0, corta=0):
        q = mover((gente if id in FREGUESES else e).q(id, a, n, l), dx, dy)
        return {p: v for p, v in q.items() if p[1] < 32 - corta}

    def sentar(q):  # as pernas somem atrás do banco
        return {(x, y + 3): v for (x, y), v in q.items() if y < 27} | {(x, 30): K for x in range(10, 23)}
    for id in ('betinho', 'biu_canoeiro', 'dona_creuza', 'dona_iraci', 'gilvan', 'jailson', 'outro_jailson', 'robson', 'seu_ednaldo', 'valdir', 'wellington'):
        calmo, fala = [0, 0, 0, 1, 1, 1], [8, 9, 10, 11, 8, 9, 10, 11]
        linhas = [[f(id, 'mov', n, 0) for n in calmo], [sentar(f(id, 'mov', n, 2)) for n in calmo], [sentar(f(id, 'cine', n, 2)) for n in fala]]
        choro, limpa, foto, suspira, mesa = [], [], [], [], []
        for i in range(8):
            q = sentar(f(id, 'cine', 8 + 2 * (i % 2), 2))
            for k in (0, 4):
                q[21, 18 + (i + k) % 8] = q[21, 19 + (i + k) % 8] = AZUL
            choro.append(q)
            q = sentar(f(id, 'acao', 6 + i // 2 % 2, 2))
            ret(q, 21, 17 + i // 2 % 2 * 2, 26, 22 + i // 2 % 2 * 2, K)
            ret(q, 22, 18 + i // 2 % 2 * 2, 25, 21 + i // 2 % 2 * 2, BRANCO)
            limpa.append(q)
            q = sentar(f(id, 'acao', 6, 2))
            balao(q, 25, 18 + i // 4, ['pppppp', 'pbbbbp', 'pbaabp', 'pbbbbp', 'pppppp'])
            foto.append(q)
            corpo_ = sentar(f(id, 'mov', 0, 2))
            mesa.append({(x + int(y < 24) * 2, y + (3 if y < 24 else 0)): v for (x, y), v in corpo_.items()
                if y >= 24 or y < 21 + i // 4})
        for i in range(10):
            q = sentar(f(id, 'mov', int(3 <= i < 8), 2))
            if 6 <= i < 9:
                ret(q, 27 + (i - 6) * 2, 19, 28 + (i - 6) * 2, 19, BRANCO)
            suspira.append(q)
        linhas += [choro, limpa, foto, suspira, mesa]
        linhas.append([mover(sentar(f(id, 'mov', 0, 2)), [0, 1, 1, 1, 0, -1, -1, -1][i], 0) for i in range(8)])
        linhas.append([f(id, 'cine', 8 + i % 4, 0, dy=0) if i % 4 < 2 else f(id, 'extra', 4 + i % 4, 0) for i in range(8)])
        linhas.append([f(id, 'cine', [0, 9][i % 2], 0) for i in range(8)])
        linhas.append([f(id, 'acao', 2 if i in (0, 7) else 1, 2) for i in range(8)])
        domino = []
        for i in range(10):
            q = sentar(f(id, 'acao', 6 if 2 < i < 7 else 7, 2))
            balao(q, 23, 20 if 2 < i < 7 else 15, ['bbb', 'bpb', 'bbb', 'ppp', 'bpb', 'bbb'])
            domino.append(q)
        linhas.append(domino)
        linhas.append([sentar(f(id, 'mov', 0, 2)), sentar(f(id, 'mov', 1, 2)), f(id, 'mov', 1, 2, dy=2, corta=2), f(id, 'mov', 1, 2, dy=1, corta=1), f(id, 'mov', 1, 2), f(id, 'mov', 0, 2)])
        linhas.append([f(id, 'mov', 2 + i // 2, 2) for i in range(8)])
        linhas.append([f(id, 'extra', 4 + i % 4, 0) for i in range(8)])
        # Pés na linha 29 do quadro antigo de 32: 59 no de 64.
        pecas = {(c, l): mover(q, 16, 28) for l, lista in enumerate(linhas) for c, q in enumerate(lista)}
        gravar(f'assets/bora_bora/salao/{id}.png', 640, 1024, folha(pecas, 64))
    s, linhas = 'silvestre', []
    linhas.append([f(s, 'mov', i // 4, 0) for i in range(8)])
    linhas.append([f(s, 'mov', 2 + i // 2, 2) for i in range(8)])
    linhas.append([f(s, 'extra', 4 + i % 4, 0) for i in range(8)])
    linhas.append([f(s, 'cine', 28 + i % 4, 0) if 0 < i < 6 else f(s, 'mov', 0, 0) for i in range(8)])
    linhas.append([f(s, 'extra', 0, 0, dy=i // 4) for i in range(8)])
    for i in range(1, 6):
        ret(linhas[3][i], 29, -8, 30, -3, OURO)
        ret(linhas[3][i], 29, -1, 30, 0, OURO)
    for i in range(3, 8):
        z = linhas[4][i]
        reta(z, 28, -1 - i, 32, -1 - i, BRANCO)
        reta(z, 32, -1 - i, 28, 3 - i, BRANCO)
        reta(z, 28, 3 - i, 32, 3 - i, BRANCO)
    gravar('assets/viagem/silvestre.png', 512, 320, folha({(c, l): mover(q, 16, 24) for l, lista in enumerate(linhas) for c, q in enumerate(lista)}, 64))


def main():
    pacote, partes_ = sys.argv[1], sys.argv[2:] or ['elenco', 'inimigos', 'mortos', 'salao', 'roupas']
    e = Elenco(pacote)
    if 'elenco' in partes_:
        elenco(e)
    if 'inimigos' in partes_:
        inimigos(e)
    if 'mortos' in partes_:
        mortos(e)
    if 'salao' in partes_:
        salao(e)
    if 'roupas' in partes_:
        r = Roupas(pacote)
        r.modular()
        r.armaduras()
        catalogo = json.load(open('vestuario/catalogo.json', encoding='utf8'))
        r.casual({z['id']: antigo(f"vestuario/{z['id']}_mov.png")[2] for z in catalogo if z['cat'] == 'Camisa'})


main()
