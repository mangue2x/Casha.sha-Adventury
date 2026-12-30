"""Os sete personagens fixos no corpo do Modelo 02, com o visual próprio de cada um.

    python tools/sprites/modelo02/herois.py

Rode na raiz do projeto. Escreve as folhas, os mesmos personagens como moradores e os
poderes que usam o corpo deles. Os retratos são os de antes do Modelo 02, lidos do git.
Cabeças: {linha: [(x inicial, trechos)]}, em que "3y2d" são 3 pixels da cor y e 2 da
cor d. As linhas com M são espelhadas para o outro lado.
"""
import re
import sys
from corpo import SOBE, partes
from gerar import PERSONAGENS, antigo
from tela import K, cor, deitar, dobrar, espelhar, folha, gravar, juntar, ler, mover, poligono, quadro, ret, reta

COLUNAS = [('mov', n) for n in range(6)] + [('acao', n) for n in range(3)] + [('esquiva', 0), ('esquiva', 1), ('acao', 3), ('acao', 5)]


def borda(q):
    """Contorno sem os cantos, para a cabeça ficar redonda."""
    return {(x + i, y + j): K for x, y in q for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + i, y + j) not in q}


def cheio(q):
    return {**borda(q), **q}


def ler_linhas(texto, pal):
    q = {}
    for item in texto.split('\n'):
        item = item.split()
        if not item:
            continue
        espelho = item[0] == 'M'
        y, x, trechos = item[-3:]
        x = int(x)
        for n, letra in re.findall(r'(\d+)(\D)', trechos):
            for _ in range(int(n)):
                if letra != '.':
                    q[x, int(y)] = pal[letra]
                    if espelho:
                        q[31 - x, int(y)] = pal[letra]
                x += 1
    return q


CRANIO = {2: (11, 20), 3: (8, 23), 4: (7, 24), 5: (6, 25), 6: (5, 26), 15: (6, 25), 16: (7, 24), 17: (9, 22), 18: (11, 20)}


def nuca(base, luz, sombra, de=2, ate=18, largo=0):
    """Cabeça vista de costas: luz em cima à esquerda e sombra embaixo."""
    q = {}
    for y in range(de, ate + 1):
        a, b = CRANIO.get(y, (5, 26)) if not largo or y < 7 or y > 15 and ate == 18 else (4, 27)
        for x in range(a, b + 1):
            q[x, y] = sombra if y >= ate - 2 or x >= b - 1 else luz if y < 7 and x + y < 17 and x - a > 0 else base
    return q


# --- Cabeças: paleta, de frente, de lado (virada para a direita)

PELE = {'k': K, 'p': cor('ffb97c'), 'r': cor('ce7048'), 'R': cor('ff787d'), 'w': cor('fff7dd')}

CLT = {**PELE, 'y': cor('e9c660'), 'Y': cor('fff1a6'), 'd': cor('ad783c'), 'p': cor('ffcf9f'), 'q': cor('ffb97c'),
    'g': cor('213846'), 'G': cor('b2f5ff'), 'a': cor('a8c6d8'), 'o': cor('826182'), 'b': cor('653039'), 't': cor('a49ba2')}
CLT_FRENTE = '''
2 11 4Y6y
3 8 3y5Y8y
4 7 2y4Y1d4Y7y
5 6 2y3Y2y1d10y2d
6 5 3y2Y2y1d7y7d
7 5 5y4d11p2d
8 5 4y1d15p2d
9 5 2y1d5b6p5b1p2d
10 5 22k
11 5 1p1k2g1a1G3g1k2p1k2g1a1G3g1k1p
12 5 1p1k1g1a1G4g1k2p1k1g1a1G4g1k1p
13 5 1p1k7g1k2p1k7g1k1p
14 5 2p7k4p7k2p
15 6 2p5o6p5o2p
16 7 1p2t3p6k3p2t1p
17 9 1q1t10p1t1q
18 11 10q
M 11 3 2q
M 12 3 2q
M 13 3 2q
'''
CLT_LADO = '''
2 11 4Y6y
3 8 3y6Y7y
4 7 3y6Y9y
5 6 3y5Y12y
6 5 3y3Y8y8d
7 5 9y3d10p
8 5 8y2d12p
9 5 8y2d5p5b2p
10 5 8y2d12k
11 5 6y2d3q2p1k2g1a1G2g1k1p
12 5 6y2d1q1r1q2p1k1g1a1G3g1k2p
13 5 6y2d3q2p1k6g1k2p
14 6 4y3d2q3p6k2p
15 7 4d2q5p5o3p
16 9 3q3t5p4k1p
17 10 2q10p1q
18 11 10q
'''

MENDIGO = {**PELE, 'c': cor('53b49c'), 'C': cor('297273'), 'L': cor('9be3bb'), 'h': cor('653039'), 'H': cor('945537')}
GORRO = '''
1 11 3c7C
2 9 2L3c9C
3 8 2L3c5C3k3C
4 7 3c7C2k1h5C
5 7 4c14C
6 7 1C16c1C
7 6 1L1c1L1c1L1c1L1c1L1c1L1c1L1c1L1c1L1c1L1c
8 6 20C
'''
MENDIGO_FRENTE = GORRO + '''
9 6 4h12p4h
10 5 4h4h6p4h4h
11 5 5h2k8p2k5h
12 5 5h2k8p2k5h
13 5 5h2k8p2k5h
14 5 5h3R2p2r2p3R5h
15 5 3h1H5h4r5h1H3h
16 5 6h10k6h
17 6 5h1k3w1k3w1k6h
18 6 6h2k4R2k6h
19 7 3h1H10h1H3h
20 8 5h1H4h1H5h
21 10 12h
22 12 3h2.3h
M 9 1 1p
M 10 1 3p1r
M 11 2 1p2r
M 12 3 2r
'''
MENDIGO_LADO = GORRO + '''
9 6 10h10p
10 5 11h4p4h3p
11 5 11h6p2k3p
12 5 11h6p2k3p
13 5 11h6p2k3p1r
14 5 11h4p3R4p1r
15 5 3h1H12h1H5h
16 5 15h6k1h
17 6 7h1H7h3w1k1h
18 6 15h4R1h
19 7 3h1H14h
20 9 10h1H5h
21 12 12h
22 15 7h
9 8 1p
10 8 3p1r
11 9 1p3r
12 10 3r
'''

CRIANCA = {**PELE, 'v': cor('ed3646'), 'V': cor('ff7860'), 'd': cor('a51b38'), 'h': cor('653039')}
CRIANCA_FRENTE = '''
2 11 2v3V5v
3 8 2v5V7v2d
4 7 2v3V10v3d
5 6 2v3V1v8k3v3d
6 5 2v2V1v1k10h1k2v3d
7 5 4v1k5h2r5h1k1v3d
8 5 22d
9 4 24k
10 5 4h14p4h
11 5 3h16p3h
12 5 2h3p2k8p2k3p2h
13 5 2h3p2k8p2k3p2h
14 5 2h3p2k8p2k3p2h
15 6 1p3R12p3R1p
16 6 6p8k6p
17 7 5p1k3w2k1w1k5p
18 9 4p1k4R1k4p
19 11 3r4k3r
M 12 3 1p1r
M 13 3 1p1r
'''
CRIANCA_LADO = '''
2 11 2v3V5v
3 8 2v5V7v2v
4 7 2v4V10v2d
5 6 2v4V12v2d
6 5 3v3V14v2d
7 5 20v2d
8 1 26d
9 1 4d22k
10 5 10h12p
11 5 9h13p
12 5 6h1h3r7p2k3p
13 5 7h1p1r1p7p2k4p
14 5 7h2p1r7p2k3p
15 6 5h10p3R2p
16 7 3h11p4k
17 8 12p1k2w1k
18 10 9p3R
19 12 8r
'''

RATAO = {**PELE, 'g': cor('605970'), 'G': cor('928da5'), 'd': cor('40394d'), 'P': cor('ffacac'), 'Q': cor('b45572'),
    'v': cor('e42132'), 'V': cor('991934'), 'o': cor('ff7860'), 's': cor('c5d8ec'), 'w': cor('fff8ec'), 'y': cor('ffcc26')}
ORELHA = '''
M 3 4 4g
M 4 2 7g
M 5 1 2g4P2g
M 6 1 2g2P2Q3g
M 7 1 2g2P2Q3g
M 8 1 3g3Q3g
M 9 2 6g
M 10 3 3g
'''
RATAO_FRENTE = ORELHA + '''
0 18 3v
1 15 1o4v1V
2 13 2o4v2V
3 11 2o5v3V
4 9 2o9v3V
5 8 12v4V
6 8 16k
7 7 3g12d3g
8 6 2g3G10g3G2g
9 5 3g4G8g4G3g
10 5 22g
11 5 4g3k8g3k4g
12 5 4g1k1w1k8g1k1w1k4g
13 5 4g3k3g2G3g3k4g
14 5 2P3g3G6k3G3g2P
15 5 2P2g5s4k5s2g2P
16 6 3g14s3g
17 7 3d12k3d
18 8 3d1k3w2y3w1k3d
19 10 3d6R3d
20 12 8d
'''
RATAO_LADO = '''
0 8 3v
1 9 1o4v1V
2 9 2o5v2V
3 10 2o6v3V
4 9 2o9v3V
5 8 12v4V
6 8 16k
7 7 14g4d
8 6 17g3G
9 5 16g6G
10 5 22g
11 5 14g3k6g
12 5 14g1k1w1k6g1G
13 5 14g3k5g3k
14 5 13g3G6s3k
15 6 9g3P3g8s
16 6 9g12s
17 7 9d10k
18 8 9d1w2y2w1k
19 10 6d5R
20 12 8d
5 6 4d
6 4 2d4g2d
7 3 1d1g5P2g1d
8 3 1d1g3P2Q2g1d
9 3 1d1g3P2Q2g1d
10 3 1d2g3Q3g1d
11 4 2d4g2d
12 6 4d
'''

TAROBA = {**PELE, 'p': cor('422461'), 'P': cor('6e3aae'), 'd': cor('2b1a40'), 'b': cor('130f1d'), 'v': cor('b36bff'), 'V': cor('f4baff'),
    'y': cor('ffdb75'), 'o': cor('b46b2d'), 's': cor('563342'), 'S': cor('915054')}
TAROBA_FRENTE = '''
2 12 8P
3 9 3P8p3P
4 7 2P2v10p2v2P
5 6 2P7p2y7p2P
6 5 2P7p1y2v1y7p2P
7 5 1P4p4d1y2v1y4d4p1P
8 4 1P4p3d3b2y3b3d4p1P
9 4 1P3p2d12b2d3p1P
10 4 1P3p1d14b1d3p1P
11 4 1P3p1d1b4v4b4v1b1d3p1P
12 4 1P3p1d2b4V2b4V2b1d3p1P
13 4 1P3p1d3b3v2b3v3b1d3p1P
14 4 1P3p1d3s2S4s2S3s1d3p1P
15 4 1P3p1d1s2v8s2v1s1d3p1P
16 5 1P3p2s10k2s3p1P
17 5 1P3p2s1k2w1k2w1k2w1k2s3p1P
18 6 1P3p12s3p1P
19 8 16p
M 0 4 2y
M 1 4 1w2y
M 2 4 1w2y
M 3 4 1w1y2o
M 4 5 3o
'''
TAROBA_LADO = '''
2 12 8P
3 9 4P10p
4 7 3P1v14p
5 6 3P14p2y1p
6 5 2P15p1y2v1y1p
7 5 2P11p4d1y2v1y1d
8 4 2P10p3d5b2y2b
9 4 2P9p2d11b
10 4 2P9p1d12b
11 4 2P9p1d4b5v3b
12 4 2P9p1d5b5V2b
13 4 2P9p1d6b4v2b
14 4 2P9p1d5s3S4s
15 4 2P9p1d3s3v6s
16 5 2P8p3s9k
17 5 2P8p3s1k2w1k2w1k2w
18 6 2P8p10s
19 8 16p
0 8 2y
1 8 1w2y
2 8 1w2y
3 8 1w1y2o
4 9 3o
0 20 2y
1 19 1w2y
2 19 1w2y
3 18 2o1y
'''

CACHORRO = {**PELE, 'o': cor('ee762c'), 'O': cor('ffa947'), 'd': cor('ad4726'), 'D': cor('7b3329'), 'f': cor('ffce85'), 'F': cor('ffe7ae'),
    'P': cor('ff787d'), 'w': cor('fffbdb'), 'r': cor('ed3646')}
CACHORRO_FRENTE = '''
M 1 12 1o
2 10 2o2O1d2D1d2O2o
3 8 3o2O2d2D2d2O3o
4 7 4o2O2d2D2d2O4o
5 6 5o3d4D3d5o
6 5 4o2d2f2d2D2d2f2d4o
7 4 4o2d3f1d4f1d3f2d4o
8 4 3o2d14f2d3o
9 3 4o1d2f3D6f3D2f1d4o
10 4 3o1d1f3k8f3k1f1d3o
11 4 3o1d1f1k1w1k8f1k1w1k1f1d3o
12 3 4o1d1f3k2f4k2f3k1f1d4o
13 4 3o1d1f3k1f6k1f3k1f1d3o
14 4 3o1d2P5f2D5f2P1d3o
15 5 2o1d2F12k2F1d2o
16 5 2o1d2F1k2w6D2w1k2F1d2o
17 6 2o1d2F10P2F1d2o
18 7 2o2d2f6r2f2d2o
19 9 3d8f3d
M 0 4 2o
M 1 4 3o
M 2 4 1o2P1d
M 3 4 1o2P2d
M 4 4 1o2P1d
'''
CACHORRO_LADO = '''
2 10 2o2O8o
3 8 4o3O9o
4 7 5o3O10o
5 6 6o3O11o
6 5 8o4d10o
7 4 10o4d9f
8 3 11o3d10f
9 4 9o3d5f3D3f
10 3 10o3d5f3k3f
11 4 9o3d5f1k1w1k3f
12 3 10o3d5f3k3f3k
13 4 9o3d5f3k3f3k
14 4 9o3d3P10F
15 5 8o3d4f9k
16 5 8o3d4F1k2w4D2w
17 6 7o3d3F9P
18 8 5o3d7f
19 10 4d8f
0 9 2o
1 9 3o
2 9 1o2P1o
3 9 1o2P2d
4 9 1o2P2d
0 19 1d
1 18 3d
'''

MARIA = {**PELE, 'w': cor('fffefa'), 'c': cor('c8eaff'), 'b': cor('5198e0'), 'n': cor('244687'), 'N': cor('203361'), 'p': cor('ffcca3'),
    'q': cor('ec916b'), 'P': cor('ff787d'), 'y': cor('ffdf62'), 't': cor('3adacf'), 'T': cor('a8fff1'), 'm': cor('863f1d')}
MARIA_FRENTE = '''
2 11 10w
3 8 16w
4 7 5w8c5w
5 6 4w2c8b2c4w
6 5 4w1c2b3n2y3n2b1c4w
7 5 3w1c2b3n1y2w1y3n2b1c3w
8 4 3w1c1b5n1N2y1N5n1b1c3w
9 4 3w1c1b3N8p3N1b1c3w
10 4 3w1c1b2N10p2N1b1c3w
11 4 3w1b1N14p1N1b3w
12 4 3w1b1N4k6p4k1N1b3w
13 4 3w1b1N1p3k6p3k1p1N1b3w
14 4 3w1b1N1p1k1n8p1n1k1p1N1b3w
15 4 3w1b1N3P8p3P1N1b3w
16 4 3w2b1N5p2m5p1N2b3w
17 4 3w2b1n12p1n2b3w
18 4 3w2b3n8q3n2b3w
19 4 3w2b14n2b3w
M 7 1 1T
M 8 1 1T1t
M 9 1 2T1t
M 10 1 2T1t
M 11 2 1T1t
M 12 3 1t
'''
MARIA_LADO = '''
2 11 10w
3 8 16w
4 7 12w6c
5 6 10w4c6b
6 5 10w2c3b5n2y
7 5 9w2c3b5n1y2w
8 4 9w2c3b8n1y
9 4 8w2c3b3N7p
10 4 8w2c3b2N8p
11 4 7w3c3b2N8p
12 4 7w3c3b1N5p4k
13 4 7w3c3b1N6p3k1p
14 4 7w3c3b1N6p2k2p
15 4 7w3c3b1N4p3P2p
16 4 7w3c3b2N6p2m
17 4 7w3c3b3n6p
18 4 6w3c4b4n5q
19 4 6w3c4b7n
8 12 1T
9 12 2T1t
10 12 2T2t
11 13 1T2t
12 14 2t
'''


def nuca_clt():
    q = nuca(CLT['y'], CLT['Y'], CLT['d'])
    for y in (11, 12, 13):
        for x in (3, 4, 27, 28):
            q[x, y] = CLT['q']
    ret(q, 12, 17, 19, 18, CLT['q'])
    return q


def nuca_mendigo():
    q = {o: v for o, v in ler_linhas(MENDIGO_FRENTE, MENDIGO).items() if o[1] < 9 or o[0] < 5 or o[0] > 26}
    for x, y in nuca(1, 1, 1, 9, 18):
        q[x, y] = MENDIGO['H'] if (x * 5 + y * 3) % 17 == 0 else MENDIGO['h']
    return q


def nuca_crianca():
    q = nuca(CRIANCA['h'], CRIANCA['h'], CRIANCA['h'])
    q.update({o: v for o, v in nuca(CRIANCA['v'], CRIANCA['V'], CRIANCA['v']).items() if o[1] < 9})
    ret(q, 6, 8, 25, 10, CRIANCA['d'])  # a aba, virada para trás
    ret(q, 8, 11, 23, 11, CRIANCA['d'])
    ret(q, 7, 8, 24, 8, CRIANCA['v'])
    ret(q, 12, 17, 19, 18, CRIANCA['r'])
    for y in (12, 13):
        q[3, y] = q[4, y] = q[27, y] = q[28, y] = CRIANCA['p']
    return q


def nuca_ratao():
    q = nuca(RATAO['g'], RATAO['G'], RATAO['d'])
    q.update({o: RATAO['d'] for o in ler_linhas(ORELHA, RATAO)})
    q.update({o: v for o, v in ler_linhas(RATAO_FRENTE, RATAO).items() if o[1] < 7 and 7 < o[0] < 24})
    ret(q, 14, 7, 17, 9, RATAO['v'])  # o nó e as pontas
    reta(q, 14, 10, 12, 14, RATAO['V'], 2)
    reta(q, 17, 10, 18, 15, RATAO['v'], 2)
    return q


def nuca_taroba():
    q = nuca(TAROBA['p'], TAROBA['P'], TAROBA['d'], largo=1)
    q.update({o: v for o, v in ler_linhas(TAROBA_FRENTE, TAROBA).items() if o[1] < 5 and v not in (TAROBA['P'], TAROBA['p'], TAROBA['v'])})
    for x, y in ((15, 8), (14, 9), (17, 9), (13, 10), (18, 10), (14, 11), (17, 11), (15, 12), (16, 12), (16, 8), (15, 14), (16, 14)):
        q[x, y] = TAROBA['P']
    return q


def nuca_cachorro():
    q = nuca(CACHORRO['o'], CACHORRO['O'], CACHORRO['d'], largo=1)
    for o, v in ler_linhas(CACHORRO_FRENTE, CACHORRO).items():
        if o[1] < 5 and (o[0] < 9 or o[0] > 22 or o[1] < 2):
            q[o] = CACHORRO['d'] if v == CACHORRO['P'] else v
    for x, y in ((9, 7), (15, 6), (21, 8), (12, 11), (18, 12), (7, 13), (24, 13), (15, 15)):
        reta(q, x, y, x + 1, y + 2, CACHORRO['d'])
    return q


def nuca_maria():
    q = nuca(MARIA['w'], MARIA['w'], MARIA['c'], ate=19, largo=1)
    for x in range(4, 28):
        q[x, 18] = q[x, 19] = MARIA['c'] if x % 5 else MARIA['b']
    for x in (9, 15, 21):
        reta(q, x, 8, x - 1, 17, MARIA['c'])
    ret(q, 12, 6, 19, 6, MARIA['y'])
    q.update({o: v for o, v in ler_linhas(MARIA_FRENTE, MARIA).items() if o[0] < 4 or o[0] > 27})
    return q


CABECAS = {'clt': (CLT, CLT_FRENTE, nuca_clt, CLT_LADO), 'mendigo': (MENDIGO, MENDIGO_FRENTE, nuca_mendigo, MENDIGO_LADO),
    'crianca': (CRIANCA, CRIANCA_FRENTE, nuca_crianca, CRIANCA_LADO), 'ratao': (RATAO, RATAO_FRENTE, nuca_ratao, RATAO_LADO),
    'taroba': (TAROBA, TAROBA_FRENTE, nuca_taroba, TAROBA_LADO), 'peludinho': (CACHORRO, CACHORRO_FRENTE, nuca_cachorro, CACHORRO_LADO),
    'mariapolus': (MARIA, MARIA_FRENTE, nuca_maria, MARIA_LADO)}


def cabeca(id, l):
    pal, frente, costas, lado = CABECAS[id]
    return cheio(costas() if l == 1 else ler_linhas(lado if l == 2 else frente, pal))


# --- Corpos: cada um devolve (o que fica atrás, o corpo, o que fica na frente)

def vestir(p, cores):
    q = {}
    for nome, c in cores:
        for o in p[nome] if isinstance(nome, str) else nome:
            v = c(*o) if callable(c) else c
            if v:
                q[o] = v
    return q


def mao(p, lado):
    """O meio da mão da direita (1) ou da esquerda (-1) do desenho."""
    xs = sorted({x for x, _ in p['mao']})
    fim = [x for x in xs if (x > xs[-1] - 3 if lado > 0 else x < xs[0] + 3)]
    ys = [y for x, y in p['mao'] if x in fim]
    return fim[1], max(ys)


def sapato(c, sola):
    def pinta(p):
        base = {}
        for x, y in p['pe']:
            base[x] = max(base.get(x, 0), y)
        return lambda x, y: sola if y == base[x] else c
    return pinta


def corpo_clt(p, l):
    azul, luz, sombra, calca = cor('6fb9ed'), cor('a9dcff'), cor('3272a3'), cor('614332')
    q = vestir(p, [('perna', calca), ('pe', sapato(cor('3a2c36'), cor('1b1424'))(p)),
        ('peito', lambda x, y: calca if y >= 25 else sombra if y == 24 or x > 19 else luz if x < 12 else azul), ('braco', azul), ('mao', cor('ffcf9f')), ('anel', luz)])
    tira = cor('653039')
    if l == 1:
        reta(q, 12, 20, 18, 24, tira)
        reta(q, 19, 20, 13, 24, tira)
    else:
        for x in ((13,) if l == 2 else (12, 19)):
            ret(q, x, 19, x, 24, tira)
        m = 18 if l == 2 else 15
        ret(q, m, 19, m + 1, 21, cor('ffd338'))
        ret(q, m - 1 if l == 0 else m, 22, m, 24, cor('ffd338'))
        q[m + 1, 20] = q[m, 22] = q[m, 24] = cor('f79d20')
        if l == 0:
            ret(q, 17, 22, 18, 23, cor('fffbf0'))  # o crachá
            q[17, 22] = cor('ed3646')
    x, y = mao(p, 1)
    caneca = {}
    ret(caneca, x, y - 3, x + 3, y, cor('f4f7fb'))
    ret(caneca, x, y - 3, x + 3, y - 3, cor('653039'))
    ret(caneca, x + 3, y - 2, x + 3, y, cor('a8c6d8'))
    ret(caneca, x + 1, y - 1, x + 1, y - 1, cor('ed3646'))
    return {}, q, cheio(caneca)


def corpo_mendigo(p, l):
    casaco, luz, sombra = cor('945537'), cor('ba7844'), cor('684239')
    remendos = {(12, 22): 'ed3646', (13, 22): 'ed3646', (12, 23): 'ed3646', (13, 23): 'a51b38', (18, 24): '2361ad', (19, 24): '2361ad', (18, 25): '2361ad',
        (19, 25): '53b49c', (17, 20): 'f79d20', (18, 20): 'f79d20'}
    q = vestir(p, [('perna', cor('ffb97c')), ('pe', sapato(cor('ffb97c'), cor('53b49c'))(p)), ('braco', casaco),
        ('peito', lambda x, y: cor(remendos[x, y]) if (x, y) in remendos else sombra if y >= 25 else luz if x < 12 else casaco), ('anel', sombra), ('mao', cor('ffb97c'))])
    ret(q, 11, 26, 20, 26, sombra)
    saco = {}
    cx, cy = {0: (6, 22), 1: (15, 22), 2: (6, 22)}[l]
    for x in range(-5, 6):
        for y in range(-5, 6):
            if x * x + y * y <= 23:
                saco[cx + x, cy + y] = cor('ffdda0') if x + y < -4 else cor('ba7844') if x + y > 3 else cor('e5aa61')
    ret(saco, cx - 1, cy - 6, cx + 1, cy - 6, cor('ba7844'))
    saco[cx + 1, cy + 1] = saco[cx + 2, cy + 1] = saco[cx + 1, cy + 2] = cor('53b49c')
    garrafa = {}
    if l != 1:
        x = 19 if l == 0 else 15
        ret(garrafa, x, 25, x + 2, 27, cor('99ff43'))
        ret(garrafa, x + 1, 23, x + 1, 24, cor('d6ecde'))
        garrafa[x, 25] = cor('f0ffd0')
        garrafa = cheio(garrafa)
        return cheio(saco), q, garrafa
    return {}, q, cheio(saco)


def corpo_crianca(p, l):
    am, az, laranja = cor('ffd338'), cor('2361ad'), cor('f79d20')
    pele = cor('ffb97c')
    q = vestir(p, [('perna', lambda x, y: cor('2b3f86') if y < 27 else pele), ('pe', sapato(cor('ed3646'), cor('fff7dd'))(p)), ('braco', am),
        ('peito', lambda x, y: cor('2b3f86') if y >= 25 else az if y in (22, 23) else laranja if x > 19 else am), ('mao', pele), ('anel', pele)])
    if l != 1:
        for x in (11, 12):
            if (x, 27) in q:
                q[x, 27] = cor('fff7dd')  # o curativo
    x, y = mao(p, 1)
    est = {}
    pau = cor('945537')
    ret(est, x + 2, y, x + 2, y + 3, pau)
    for dx, dy in ((1, -1), (0, -2), (3, -1), (4, -2)):
        est[x + dx, y + dy] = pau
    est[x + 1, y - 2] = est[x + 2, y - 2] = est[x + 3, y - 2] = cor('ffacac')
    return {}, q, cheio(est)


def corpo_ratao(p, l):
    branco, pelo, escuro, ouro = cor('fff8ec'), cor('605970'), cor('40394d'), cor('ffcc26')
    barriga = {}
    ret(barriga, 9, 21, 22, 25, 1)
    ret(barriga, 10, 26, 21, 26, 1)
    tactel = lambda x, y: ouro if x in (10, 19) else cor('e42132') if x in (11, 18) else escuro
    q = vestir(p, [('perna', tactel), ('pe', sapato(cor('e42132'), cor('fff8ec'))(p)), ('peito', branco),
        (barriga, lambda x, y: escuro if y >= 25 else cor('c5d8ec') if x > 19 or y == 24 else branco), ('braco', pelo), ('anel', ouro), ('mao', cor('ffacac'))])
    if l != 1:
        m = 18 if l == 2 else 15
        for i, y in ((-5, 20), (-4, 21), (-3, 22), (-2, 23), (-1, 23), (0, 24), (1, 24), (2, 23), (3, 23), (4, 22), (5, 21), (6, 20)):
            if 9 <= m + i <= 22:
                q[m + i, y] = ouro if i % 2 else cor('fff29c')
                q[m + i, y - 1] = q.get((m + i, y - 1), branco) if i % 2 else cor('b26217')
        ret(q, m, 23, m + 1, 24, ouro)
    rabo = {}
    if l != 1:
        for o in ((8, 26), (7, 27), (6, 27), (5, 27), (4, 26), (3, 25), (3, 24), (2, 23), (2, 22), (3, 21)):
            ret(rabo, o[0], o[1], o[0], o[1] + 1, cor('ffacac'))
            rabo[o[0], o[1] + 1] = cor('b45572')
    x, y = mao(p, -1 if l == 0 else 1)
    saco = {}
    if l != 1:
        x -= 1 if l == 0 else -1
        ret(saco, x - 1, y + 1, x + 2, y + 4, cor('e0a13a'))
        ret(saco, x, y, x + 1, y, cor('b26217'))
        ret(saco, x, y + 2, x + 1, y + 3, ouro)
        saco[x + 2, y + 4] = saco[x + 2, y + 3] = cor('b26217')
    else:
        for o in ((16, 25), (17, 26), (18, 27), (20, 27), (22, 26), (24, 25), (25, 23)):
            ret(saco, o[0], o[1], o[0] + 1, o[1] + 1, cor('ffacac'))
    return cheio(rabo), q, cheio(saco)


def corpo_taroba(p, l):
    roxo, luz, sombra, ouro = cor('422461'), cor('6e3aae'), cor('2b1a40'), cor('ffdb75')
    manto = {}
    ret(manto, 10, 20, 21, 24, 1)
    ret(manto, 9, 25, 22, 28, 1)
    q = vestir(p, [('pe', cor('1b1424')), (manto, lambda x, y: (ouro if x % 3 else cor('b46b2d')) if y == 28 else sombra if x > 18 or y < 21 else luz if x < 11 else roxo),
        ('braco', roxo), ('anel', ouro), ('mao', cor('563342'))])
    if l != 1:
        m = 18 if l == 2 else 15
        ret(q, m, 22, m + 1, 27, sombra)
        q[m, 25] = q[m + 1, 26] = cor('b36bff')
        for i in range(-3, 5):
            if 10 <= m + i <= 21:
                q[m + i, 20] = ouro
                if i % 2:
                    q[m + i, 21] = cor('fff7dd')
        ret(q, m, 21, m + 1, 22, cor('b36bff'))
    else:
        for o in ((15, 22), (16, 22), (14, 23), (17, 23), (15, 24), (16, 24)):
            q[o] = luz
    x, y = mao(p, 1)
    caj, manga = {}, {}
    ret(manga, x, y - 1, 26, y, roxo)
    ret(manga, 27, y - 1, 28, y, cor('563342'))
    x = 29
    ret(caj, x, y - 11, x, min(29, y + 6), cor('b46b2d'))
    caj[x, y - 3] = caj[x, y + 2] = cor('e0913f')
    ret(caj, x - 1, y - 14, x + 1, y - 12, cor('fff7dd'))
    caj[x + 2, y - 12] = caj[x + 1, y - 11] = cor('d8d3e1')
    caj[x, y - 13] = K
    q = {**manga, **q}
    return cheio(caj), q, {}


def corpo_cachorro(p, l):
    pelo, luz, sombra, couro, creme = cor('ee762c'), cor('ffa947'), cor('ad4726'), cor('4a2331'), cor('ffce85')
    q = vestir(p, [('perna', sombra), ('pe', sapato(pelo, cor('fffbdb'))(p)), ('braco', pelo), ('peito', couro), ('anel', cor('fffbdb')), ('mao', pelo)])
    if l != 1:
        a, b = (13, 18) if l == 0 else (16, 20)
        ret(q, a, 19, b, 25, creme)
        ret(q, a, 24, b, 25, cor('ffe7ae'))
        ret(q, a - 1, 19, a - 1, 21, cor('c48b54'))
        ret(q, b + 1, 19, b + 1, 21, cor('c48b54'))
        q[a - 2, 23] = cor('fffbdb')
    else:
        ret(q, 11, 19, 20, 19, cor('c48b54'))
        ret(q, 15, 21, 16, 24, cor('7b3329'))
    ret(q, 11, 26, 20, 26, sombra)
    rabo = {}
    poligono(rabo, [(10, 26), (4, 26), (1, 21), (3, 17), (6, 19), (9, 23)], pelo)
    for x, y in list(rabo):
        if y < 20:
            rabo[x, y] = cor('fffbdb')
        elif x + y > 30:
            rabo[x, y] = sombra
        elif x < 4:
            rabo[x, y] = luz
    if l == 1:
        return {}, q, cheio(mover(rabo, 6, 1))
    return cheio(rabo), q, {}


def corpo_maria(p, l):
    branco, claro, azul, marinho, ouro = cor('fffefa'), cor('c8eaff'), cor('5198e0'), cor('244687'), cor('ffdf62')
    manto = {}
    ret(manto, 10, 20, 21, 24, 1)
    ret(manto, 9, 25, 22, 28, 1)
    q = vestir(p, [('pe', marinho), (manto, lambda x, y: azul if y == 28 else ouro if y == 24 else claro if x > 18 or x % 4 == 0 and y > 24 else branco),
        ('braco', branco), ('anel', azul), ('mao', cor('ffcca3'))])
    if l != 1:
        m = 18 if l == 2 else 15
        ret(q, m, 25, m + 1, 28, azul)
        for i in (-3, 4):
            if m + i < 21:
                ret(q, m + i, 20, m + i, 23, azul)
        ret(q, m, 21, m + 1, 22, cor('3adacf'))
        q[m, 21] = cor('a8fff1')
        q[m, 25] = q[m, 26] = ouro
    veu = {}
    for x in ((5, 23) if l != 2 else (5, 8)):
        ret(veu, x, 19, x + 3, 24, branco)
        ret(veu, x, 23, x + 3, 24, claro)
        ret(veu, x + 3, 19, x + 3, 24, claro)
    if l == 1:
        ret(veu, 6, 19, 25, 24, branco)
        for x in range(6, 26):
            veu[x, 24] = azul if x % 2 else claro
        for x in (10, 15, 20):
            ret(veu, x, 19, x, 23, claro)
        return {}, q, cheio(veu)
    x, y = mao(p, 1)
    cal = {}
    ret(cal, x - 1, y - 5, x + 3, y - 3, ouro)
    ret(cal, x, y - 2, x + 2, y - 2, ouro)
    ret(cal, x + 1, y - 1, x + 1, y, cor('f79d20'))
    ret(cal, x, y + 1, x + 2, y + 1, ouro)
    ret(cal, x + 3, y - 5, x + 3, y - 3, cor('c98a2b'))
    ret(cal, x, y - 5, x + 2, y - 5, cor('8f2f4c'))
    cal[x, y - 4] = cor('fffbdb')
    return cheio(veu), q, cheio(cal)


CORPOS = {'clt': corpo_clt, 'mendigo': corpo_mendigo, 'crianca': corpo_crianca, 'ratao': corpo_ratao, 'taroba': corpo_taroba,
    'peludinho': corpo_cachorro, 'mariapolus': corpo_maria}
BAIXO = {'crianca': 1, 'ratao': 1, 'taroba': 1, 'peludinho': 1}  # a menor de todos, e quem tem orelha, chifre ou gorro alto


def boneco(id, acao, linha, f, livre=False):
    """Um quadro de 32x32. Com `livre`, sem o que ele leva na mão."""
    l = min(linha, 2)
    torta = acao == 'esquiva'
    a, n = ('mov', 2 + f) if torta else (acao, f)
    atras, meio, frente = CORPOS[id](partes(a, l, n), l)
    if livre:
        frente = {}
    dx, dy = ((-2, 1), (-3, 2))[f] if torta else (0, SOBE[a][n])
    alto = cabeca(id, l)
    if id in BAIXO:
        alto = mover(alto, 0, BAIXO[id])
    q = juntar(atras, cheio(meio), *((mover(alto, dx, dy), frente) if l != 1 or id not in ('clt', 'crianca') else (frente, mover(alto, dx, dy))))
    if acao == 'acao' and f == 5:
        q = mover(deitar(q), 0, -1)
    return espelhar(q) if linha == 3 else q


MORADORES = ('clt', 'crianca', 'mendigo', 'taroba', 'peludinho', 'mariapolus', 'ratao')


def elenco():
    for id in CABECAS:
        q = {(c, l): boneco(id, a, l, n) for l in range(4) for c, (a, n) in enumerate(COLUNAS)}
        gravar(f'{PERSONAGENS}{id}.png', 416, 128, folha(q))
        if id in MORADORES:  # também aparecem como moradores
            gravar(f'{PERSONAGENS}npcs/{id}.png', 192, 128, folha({p: v for p, v in q.items() if p[0] < 6}))
        gravar(f'{PERSONAGENS}{id}_retrato.png', *antigo(f'{PERSONAGENS}{id}_retrato.png'))
    gravar('assets/ui/ratao_detalhe.png', *antigo('assets/ui/ratao_detalhe.png'))


def poderes():
    """Hora Extra, ressaca do Hexu, ligação e Invocação: o brilho é o de antes, em
    volta do corpo novo."""
    def azulado(v):
        return v[2] > v[0] + 40 and v[2] > 90
    for depois in (False, True):
        nome = f"{PERSONAGENS}formas/clt_hora_extra{'_depois' if depois else ''}.png"
        velha, q = antigo(nome)[2], {}
        for l in range(4):
            for c, (a, n) in enumerate(COLUNAS):
                efeito = quadro(velha, c, l, 24)
                efeito = {p: v for p, v in efeito.items() if (p[1] < 6 if depois else azulado(v))}
                corpo = mover(boneco('clt', a, l, n), 8, 14)
                if depois:  # cansado: a cor cai
                    corpo = {p: v if v == K else tuple(int(i * .82) for i in v[:2]) + (int(v[2] * .95), 255) for p, v in corpo.items()}
                q[c, l] = juntar(dobrar(efeito), corpo)
        gravar(nome, 624, 192, folha(q, 48))
    velha, q = antigo(PERSONAGENS + 'formas/taroba_hexu_depois.png')[2], {}
    for l in range(4):
        for c in range(2):
            aureola = {p: v for p, v in quadro(velha, c, l, 16).items() if v[0] > 180 and v[1] > 140 and v[2] < 130 and p[1] < 5}
            cinza = {p: v if v == K else (int(sum(v[:3]) / 3.4),) * 2 + (int(sum(v[:3]) / 2.9), 255)
                for p, v in boneco('taroba', 'mov', l, c).items()}
            q[c, l] = juntar(cinza, dobrar(aureola))
    gravar(PERSONAGENS + 'formas/taroba_hexu_depois.png', 64, 128, folha(q))
    larg, alt, velha = antigo('assets/effects/ligacao.png')
    poses = [('acao', 6), ('acao', 6), ('acao', 7), ('acao', 7), ('acao', 7), ('acao', 7), ('acao', 1), ('acao', 1)]
    q = {}
    for c, (a, n) in enumerate(poses):
        efeito = {p: v for p, v in quadro(velha, c, 0, 24).items() if p[1] < 6 or (c > 5 and azulado(v))}
        corpo = mover(boneco('clt', a, 0, n, 0 < c < 6), 8, 14)
        if 0 < c < 6:  # o celular na orelha
            ret(corpo, 33, 27, 36, 34, K)
            ret(corpo, 34, 28, 35, 32, cor('6fb7ee'))
        q[c, 0] = juntar(dobrar(efeito), corpo)
    gravar('assets/effects/ligacao.png', larg * 2, alt * 2, folha(q, 48))
    larg, alt, _ = antigo('assets/effects/invocacao.png')
    q = {}
    for c in range(4):
        corpo = boneco('mariapolus', 'acao', 0, 7 if c else 6)
        x, y = (24, 13) if c else (24, 17)
        if c > 1:
            for i, j in ((-5, -8), (5, -7), (0, -10)) if c == 2 else ((-6, -5), (6, -9), (1, -11), (-3, -9)):
                corpo[x + i, y + j] = cor('fff5df')
        q[c, 0] = corpo
    gravar('assets/effects/invocacao.png', larg * 2, alt * 2, folha(q))


def movimento():
    """Atualiza os quatro quadros de passo do elenco, mantendo as poses de ação."""
    for id in CABECAS:
        caminhos = [f'{PERSONAGENS}{id}.png']
        if id in MORADORES:
            caminhos.append(f'{PERSONAGENS}npcs/{id}.png')
        for caminho in caminhos:
            larg, alt, pixels = ler(caminho)
            outras_poses = {p: v for p, v in pixels.items() if p[0] // 32 not in range(2, 6)}
            passos = {(c, l): boneco(id, 'mov', l, c) for l in range(4) for c in range(2, 6)}
            gravar(caminho, larg, alt, juntar(outras_poses, folha(passos)))


if __name__ == '__main__':
    if sys.argv[1:] == ['movimento']:
        movimento()
    else:
        elenco()
        poderes()
