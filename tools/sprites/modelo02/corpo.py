"""O corpo do Modelo 02, parte por parte, nas mesmas poses das folhas do pacote:
serve para vestir as roupas do jogo sem perder o que cada pessoa escolheu."""
from tela import K, contorno, deitar, espelhar, ret, reta

POSES = {'mov': 6, 'acao': 10}
SOBE = {'mov': [0, 1, 0, -1, 0, -1], 'acao': [0, -1, 0, 1, 2, 0, 0, -1, 0, 0]}  # altura da cabeça


def partes(acao, linha, f):
    """{parte: pixels} de pé e virado para a direita nas linhas 2 e 3."""
    lado = linha > 1
    passo = [0, -1, 0, 1][f - 2] if acao == 'mov' and f >= 2 else 0
    p = {n: {} for n in ('perna', 'pe', 'peito', 'braco', 'mao', 'anel')}
    for s in (-1, 1):
        x = 14 + s * 3 + (passo * s * 2 if lado else 0)
        y = 29 - int(passo == s) - int(acao == 'acao' and f == 4)
        if acao == 'mov' and f >= 2:
            # Os dois apoios passam pela linha do chão. Só o pé que avança sobe.
            apoio = (1, -1, -1, 1)[f - 2]
            alcance = (0, 2, 0, -2)[f - 2]
            x = 15 + s * 2 + (alcance * s if lado else s)
            y = 29 - (2 if s != apoio else 0)
            reta(p['perna'], 15 + s * 2, 24, x, y - 1, 1, 3)
            ret(p['pe'], x - 1, y - 1, x + (2 if lado else 1), y, 1)
        else:
            ret(p['perna'], x - 1, 25, x + 2, y, 1)
            ret(p['pe'], x - 2, y - 1, x + 2, y, 1)
    ret(p['peito'], 11, 19, 20, 25, 1)
    ret(p['peito'], 10, 19, 21, 24, 1)
    for s in (-1, 1):
        x, y = 14 + s * (4 if lado else 6), 24 + s * passo
        if acao == 'acao' and s == 1:
            if f < 3:
                x, y = [(19, 23), (26, 18), (24, 23)][f]
            if f >= 6:
                x, y = [(22, 21), (20, 18)][f % 2]
        reta(p['braco'], 15 + s * 4, 21, x + 1, y, 1, 3)
        ret(p['anel'], x, y + 1, x + 2, y + 1, 1)
        ret(p['mao'], x, y - 1, x + 2, y, 1)
    p['corpo'] = {q: 1 for n in list(p) for q in p[n]}
    return p


def posar(q, acao, linha, f):
    """Deita quem cai e espelha quem olha para a esquerda."""
    if acao == 'acao' and f == 5:
        q = deitar(q)
    return espelhar(q) if linha == 3 else q


def pintar(p, cores, inteiro=True):
    """Pinta [(parte, cor)]. Numa roupa, o contorno só aparece fora do corpo."""
    q = {}
    for nome, c in cores:
        for ponto in p[nome] if isinstance(nome, str) else nome:
            q[ponto] = c(*ponto) if callable(c) else c
    q = {ponto: v for ponto, v in q.items() if v}
    return {**{o: v for o, v in contorno(q).items() if inteiro or o not in p['corpo']}, **q}


def nu(p, pele, calca=None, pe=None):
    """Corpo sem cabeça: pele em toda parte ou, com calça e sapato, o corpo de base."""
    tom = tuple(int(v * .8) for v in pele[:3]) + (255,)
    q = pintar(p, [('perna', calca or pele), ('pe', pe or pele), ('peito', pele), ('braco', pele), ('anel', K), ('mao', pele)])
    for x in range(12, 20):
        q[x, 19] = tom  # sombra do queixo
    return q


def camada(p, pinta):
    """Roupa por cima do corpo, sem cobrir as mãos."""
    return {o: v for o, v in pintar(p, pinta, False).items() if o not in p['mao'] and o not in p['anel']}
