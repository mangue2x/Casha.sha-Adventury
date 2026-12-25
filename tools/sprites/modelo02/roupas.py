"""Camadas de roupa no corpo do Modelo 02: aparência do Personalizável, peças do
Ateliê e armaduras. Escreve por cima dos arquivos do jogo, com os mesmos nomes."""
import json
from tela import K, contorno, cor, espelhar, folha, gravar, juntar, ler, mover, poligono, quadro, ret, reta, trocar
from corpo import POSES, SOBE, camada, nu, partes, posar

CABELOS = {'curto': 1, 'longo': 10, 'espetado': 16, 'ondulado': 3, 'tranca': 7, 'coque': 11, 'moicano': 12, 'franja': 15, 'disfarce': 2,
    'Curto': 1, 'Cacheado': 4, 'Ondulado': 3, 'Degradê': 2, 'Longo': 10, 'Afro': 6, 'Moicano': 12, 'Franja': 15, 'Coque': 11, 'Tranças': 7}
BARBAS = {'Bigode': 1, 'Cavanhaque': 2, 'Cheia': 4, 'Bigode e cavanhaque': 6}
OCULOS = {'Escuros': (3, '181729'), 'Grau': (0, '30283d'), 'Esportivos': (6, '483988')}
CHAPEUS = {'Boné': 6, 'Aba larga': 3, 'Coroa': 8, 'Capuz': 1, 'capuz': 1, 'elmo': 7, 'chapeu': 3, 'chapeu_mago': 2}
EQUIP = [('667693', 'ffcb67'), ('347563', 'c6ef79'), ('73419d', 'ec9fff'), ('b96a34', 'ffca51'), ('493863', 'ec577c'),
    ('ede4cf', 'eeb341'), ('2756bb', 'e6f3ff'), ('233752', '41e7ff'), ('a82752', 'ffce60'), ('583c82', 'f1a460')]
# Armadura do jogo: [conjunto do pacote, cor, detalhe]. A cor é a da armadura de sempre.
ARMADURAS = {'couro': (3, 'a5663c', 'ffca51'), 'ferro': (0, '5f7fa8', 'ffcb67'), 'aratu': (4, 'c9493c', 'ff9d5c'),
    'cacto': (1, '4a8a3e', 'c6ef79'), 'nevoa': (2, '5d4f98', 'cfc6ff'), 'tranca': (0, 'a11f3f', 'ffb52e'),
    'rainha': (8, 'c77f2a', '9cff7a'), 'mata': (1, '2a766d', '8fe0c0'), 'templo': (5, 'd9cfee', 'eeb341'), 'zero': (7, '233752', '41e7ff')}
SLOTS = ['capacete', 'peitoral', 'luvas', 'calca', 'sapatos']


class Roupas:
    def __init__(self, pacote):
        self.p = pacote
        self.lidos = {}
        self.partes = {(a, l, f): partes(a, l, f) for a in POSES for l in range(4) for f in range(POSES[a])}

    def ler(self, caminho):
        if caminho not in self.lidos:
            self.lidos[caminho] = ler(f'{self.p}/{caminho}')[2]
        return self.lidos[caminho]

    def gravar(self, caminho, acao, feito):
        """`feito(acao, linha, f)` devolve o quadro já na pose final."""
        n = POSES[acao]
        gravar(caminho, n * 32, 128, folha({(f, l): feito(acao, l, f) for l in range(4) for f in range(n)}))

    def cabeca(self, a, l, f):
        return quadro(self.ler(f'base/herois/personalizavel_{a}.png'), f, l)

    def bloco(self, arquivo, i, a, l, f):
        return quadro(self.ler(f'{arquivo}_{a}.png' if 'equip' in arquivo else f'{arquivo}/{a}.png'), f, l + 4 * i)

    def desenho(self, pinta):
        """Desenho feito na cabeça parada, levado para cada pose."""
        def feito(a, l, f):
            q = {}
            pinta(q, min(l, 2))
            return posar(mover(q, 0, SOBE[a][f]), a, l, f)
        return feito

    def cabelo(self, i, tons):
        if i is None:
            return lambda a, l, f: {}
        base = cor('392636')
        de = [tuple(min(255, int(v * t)) for v in base[:3]) + (255,) for t in (1, .69, 1.5)]
        pal = dict(zip(de, tons))
        return lambda a, l, f: trocar(self.bloco('cabelo/normal', i, a, l, f), pal)

    def chapeu(self, i, tons, detalhe, fundo=False):
        """Chapéu do pacote com outras cores: [cor, sombra, luz] e o detalhe."""
        c, d = EQUIP[i]
        pal = {cor(c): tons[0], cor(c, .6): tons[1], cor(c, 1.35): tons[2], cor(d): detalhe}
        if i == 8:  # a coroa é toda do detalhe
            pal[cor(d)] = tons[0]
        if i == 3:
            pal = {cor(d): tons[0], cor(c, .6): detalhe, cor(c): tons[0]}
        if i == 7:
            pal[cor('41e7ff')] = detalhe

        def feito(a, l, f):
            q = trocar(self.bloco(f'equip/normal/{i}', 0, a, l, f), pal)
            if fundo and l == 1:  # de costas, capuz e elmo cobrem a cabeça toda
                nuca = {o: v for o, v in self.cabeca(a, l, f).items() if v != K}
                q = juntar({o: tons[1] for o in nuca}, q)
            return q
        return feito

    # --- Personalizável

    def modular(self, pasta='assets/characters/modular/'):
        man = json.load(open(pasta + 'manifest.json', encoding='utf8'))
        pal = {g: {n: [cor(c) for c in v] for n, v in man['palettes'][g].items()} for g in ('skin', 'hair', 'cloth', 'gear')}
        calca, sapato = cor('533043'), cor('70412f')
        pano, ferro, castanho = pal['cloth']['vermelho'], pal['gear']['ferro'], pal['hair']['castanho']

        def por(camadas, chave, feito):
            for folha_, a in (('base', 'mov'), ('actions', 'acao')):
                if folha_ in camadas.get(chave, {}):
                    self.gravar(camadas[chave][folha_], a, feito)
        nada = lambda a, l, f: {}
        for grupo, qual in (('corpo', None), ('pele', 'humano')):
            for nome, camadas in man['options'][grupo].items():
                pele = pal['skin'].get(nome, pal['skin']['humano_claro'])
                raca = qual or nome
                troca = {cor('f7c18b'): pele[0], cor('f7c18b', .8): pele[1], cor('f7c18b', .85): pele[1],
                    cor('f7c18b', 1.1): tuple(min(255, int(v * 1.08)) for v in pele[0][:3]) + (255,)}

                def corpo(a, l, f, troca=troca, pele=pele):
                    rosto = trocar(self.sem_olhos(a, l, f), troca)
                    return juntar(posar(nu(self.partes[a, l, f], pele[0], calca, sapato), a, l, f), rosto)
                por(camadas, 'corpo', corpo)
                por(camadas, 'rosto', self.rosto(cor('f2e24a') if raca == 'umbrano' else K))
                por(camadas, 'raca', self.raca(raca, pele))
                por(camadas, 'gesto', nada)
        for nome, camadas in man['options']['cabelo'].items():
            por(camadas, 'cabelo', self.cabelo(CABELOS.get(nome), castanho))
            por(camadas, 'gesto', nada)
        for nome, camadas in man['options']['roupa'].items():
            por(camadas, 'roupa', self.traje(nome, pano))
            por(camadas, 'gesto', nada)
        for nome, camadas in man['options']['chapeu'].items():
            tons = pano if nome == 'capuz' else ferro
            por(camadas, 'chapeu', self.chapeu(CHAPEUS[nome], tons, pano[3], nome in ('capuz', 'elmo')))
            por(camadas, 'gesto', nada)
        for nome, camadas in man['options']['acessorio'].items():
            por(camadas, 'acessorio_tras', self.capa(nome, ferro))
            por(camadas, 'acessorio_frente', self.gola(nome, ferro))
            por(camadas, 'gesto', nada)

    def olhos(self, a, l, f):
        """Pixels dos olhos na folha de cabeça do pacote."""
        if l == 1 or (a == 'acao' and f == 5):
            q = {}
            if l != 1:
                for x in ([22] if l > 1 else [10, 20]):
                    ret(q, x, 12, x + 1, 15, 1)
            return posar(q, a, l, f)
        q = {}
        for x in ([22] if l > 1 else [10, 20]):
            ret(q, x, 12 + SOBE[a][f], x + 1, 15 + SOBE[a][f], 1)
        return posar(q, a, l, f)

    def sem_olhos(self, a, l, f):
        q = self.cabeca(a, l, f)
        for o in self.olhos(a, l, f):
            q[o] = cor('f7c18b')
        return q

    def rosto(self, tom):
        return lambda a, l, f: {o: tom for o in self.olhos(a, l, f)}

    def raca(self, raca, pele):
        def pinta(q, l):
            xs = (1,) if l == 2 else (0, 1)
            if raca == 'sylvan':
                for lado in xs if l != 2 else (0,):
                    dentro = {}
                    poligono(dentro, [(12, 12), (6, 9), (10, 16)] if l == 2 else [(6, 12), (1, 10), (5, 16)], pele[0])
                    q.update(espelhar(dentro, 32) if lado else dentro)
                    q[(9, 12) if l == 2 else (4, 12) if not lado else (27, 12)] = pele[1]
            elif raca == 'feral':
                for x in ((10,) if l == 2 else (7, 24)):
                    poligono(q, [(x - 3, 6), (x, 0), (x + 3, 6)], cor('6b4127'))
                    if l != 1:
                        ret(q, x, 4, x, 6, cor('ea8a85'))
            elif raca == 'aquaris':
                for x in ((9,) if l == 2 else (4, 27)):
                    d = {}
                    poligono(d, [(x - 1, 10), (x + 1, 10), (x + 1, 16), (x - 1, 16)], cor('f2d04a'))
                    d[x, 12] = d[x, 14] = cor('c79a2c')
                    q.update(d)
            elif raca == 'umbrano':
                for x in ((14,) if l == 2 else (11, 20)):
                    poligono(q, [(x - 1, 4), (x, 0), (x + 1, 4)], cor('e4e0ee'))
            elif raca == 'terrano' and l != 1:
                for x, y in ([(24, 16), (19, 17)] if l == 2 else [(8, 16), (13, 17), (18, 17), (23, 16)]):
                    q[x, y] = pele[1]
                return
            q.update({o: v for o, v in contorno(q).items()})
        return self.desenho(pinta)

    def traje(self, nome, p):
        base, sombra, luz, detalhe = p[:4]

        def feito(a, l, f):
            z = self.partes[a, l, f]
            peito = lambda x, y: sombra if y >= 25 else detalhe if y == 24 else luz if x == 11 and y > 20 else base
            pinta = [('peito', peito), ('braco', base)]
            frente = l != 1
            meio = 18 if l > 1 else 15
            extra = {}
            if nome == 'manto':
                barra = {}
                ret(barra, 10, 23, 21, 27, 1)
                pinta = [('braco', sombra), ('peito', base), (barra, lambda x, y: detalhe if y == 27 else base)]
                if frente:
                    ret(extra, meio, 20, meio + 1, 27, detalhe)
            elif nome == 'armadura':
                pinta = [('peito', lambda x, y: detalhe if y == 24 else sombra if y >= 25 else luz if y == 20 else base), ('braco', sombra)]
                ret(extra, 9, 19, 11, 20, detalhe)
                ret(extra, 20, 19, 22, 20, detalhe)
                if frente:
                    ret(extra, meio, 22, meio + 1, 23, luz)
            elif nome == 'colete':
                pinta = [('peito', lambda x, y: detalhe if y == 24 else sombra if y >= 25 else luz if x in (11, 20) else base)]
                if frente:
                    ret(extra, meio - 1, 19, meio + 2, 23, None)
            q = camada(z, pinta)
            for o, v in extra.items():
                if v is None:
                    q.pop(o, None)
                elif o not in z['mao'] and o not in z['anel']:
                    q[o] = v
            return posar(q, a, l, f)
        return feito

    def gola(self, nome, p):
        def feito(a, l, f):
            q = {}
            if nome == 'cachecol':
                ret(q, 10, 19, 21, 20, p[0])
                ret(q, 11, 19, 18, 19, p[2])
            elif l != 1:
                for x in ((11, 19) if l == 0 else (12,)):
                    ret(q, x, 19, x + 1, 20, p[2])
            else:
                poligono(q, [(11, 19), (20, 19), (22, 27), (9, 27)], p[0])
                reta(q, 13, 21, 12, 27, p[1])
                reta(q, 18, 21, 19, 27, p[1])
                q.update(contorno(q))
            return posar({o: v for o, v in q.items() if o not in self.partes[a, l, f]['mao']}, a, l, f)
        return feito

    def capa(self, nome, p):
        def feito(a, l, f):
            q, k = {}, f % 3
            if l == 1 and nome == 'capa':
                return {}
            if nome == 'cachecol':
                poligono(q, [(13, 19), (7, 18), (3, 17 + k), (4, 21 + k), (9, 22)], p[1])
                reta(q, 4, 18 + k, 11, 19, p[2])
            else:
                poligono(q, [(12, 19), (7, 20), (5, 26 + k // 2), (13, 27)], p[1])
                if l == 0:
                    poligono(q, [(19, 19), (24, 20), (26, 26 + k // 2), (18, 27)], p[1])
                reta(q, 7, 21, 6, 26, p[0])
            q.update(contorno(q))
            return posar(q, a, l, f)
        return feito

    # --- Ateliê

    def casual(self, antigas, pasta='vestuario/'):
        for z in json.load(open(pasta + 'catalogo.json', encoding='utf8')):
            tipo = z['name'].split(' • ')[0]
            feito = self.peca(z, tipo, antigas)
            for a in POSES:
                self.gravar(f"{pasta}{z['id']}_{a}.png", a, feito)

    def peca(self, z, tipo, antigas):
        c, b = cor(z['c']), cor(z['b'])
        sombra, luz = cor(z['c'], .62), tuple(min(255, int(v * 1.3) + 12) for v in c[:3]) + (255,)
        cat = z['cat']
        if tipo == 'Nenhum':
            return lambda a, l, f: {}
        if cat == 'Pele':
            troca = {cor('f7c18b'): c, cor('f7c18b', .8): cor(z['c'], .8), cor('f7c18b', .85): cor(z['c'], .85), cor('f7c18b', 1.1): cor(z['c'], 1.1)}
            return lambda a, l, f: juntar(posar(nu(self.partes[a, l, f], c), a, l, f), trocar(self.cabeca(a, l, f), troca))
        if cat == 'Cabelo':
            return self.cabelo(CABELOS[tipo], [c, cor(z['c'], .69), cor(z['c'], 1.5) if max(c[:3]) < 150 else luz])
        if cat == 'Barba':
            base = cor('392636')
            pal = {base: c, tuple(int(v * .69) for v in base[:3]) + (255,): cor(z['c'], .69)}
            return lambda a, l, f: trocar(self.bloco('barba/normal', BARBAS[tipo], a, l, f), pal)
        if cat == 'Óculos':
            i, aro = OCULOS[tipo]
            pal = {cor(aro): c}
            if tipo == 'Escuros':  # o brilho da lente é azul, como sempre foi
                pal[cor('ffefd9')] = cor('a9d5ff')
            return lambda a, l, f: trocar(self.bloco('oculos/normal', i, a, l, f), pal)
        if cat == 'Chapéu':
            if tipo == 'Gorro':
                def gorro(q, l):
                    poligono(q, [(6, 9), (8, 5), (12, 3), (19, 3), (23, 5), (25, 9)], c)
                    ret(q, 6, 9, 25, 11, sombra)
                    ret(q, 14, 1, 17, 2, b)
                    reta(q, 10, 6, 13, 5, luz)
                    q.update(contorno(q))
                return self.desenho(gorro)
            return self.chapeu(CHAPEUS[tipo], [c, sombra, luz], b, tipo == 'Capuz')
        if cat == 'Acessório':
            return self.acessorio(tipo, c, b, sombra, luz)
        if cat == 'Camisa':
            return self.camisa(z, tipo, antigas[z['id']], c, sombra)
        if cat == 'Pernas':
            return self.pernas(tipo, c, b, sombra)
        return self.calcado(tipo, c, b, sombra)

    def camisa(self, z, tipo, antiga, c, sombra):
        """A estampa é a da peça antiga, com cada pixel dobrado sobre o peito novo."""
        def feito(a, l, f):
            velha = quadro(antiga, 0, min(l, 2), 16)
            topo = min((y for _, y in velha), default=10)

            def pano(x, y):
                return velha.get((x // 2, topo + min(2, (y - 19) // 2)), c)
            pinta = [('peito', lambda x, y: sombra if y >= 25 else pano(x, y))]
            if tipo != 'Regata':
                manga = velha.get((min((x for x, _ in velha), default=3), topo), c)
                pinta.insert(0, ('braco', manga))
            if tipo == 'Túnica':
                barra = {}
                ret(barra, 9, 25, 22, 27, 1)
                pinta.append((barra, lambda x, y: cor(z['b']) if y == 27 else sombra))
            return posar(camada(self.partes[a, l, f], pinta), a, l, f)
        return feito

    def pernas(self, tipo, c, b, sombra):
        def feito(a, l, f):
            z = self.partes[a, l, f]
            fim = 27 if tipo == 'Bermuda' else 40
            pinta = [('perna', lambda x, y: c if y <= fim else None), ([o for o in z['peito'] if o[1] >= 24], sombra)]
            if tipo == 'Saia':
                barra = {}
                ret(barra, 10, 25, 21, 26, 1)
                ret(barra, 9, 27, 22, 27, 1)
                pinta = [(barra, lambda x, y: sombra if y == 27 else c)]
            q = camada(z, pinta)
            if tipo == 'Cargo':
                for x, y in list(q):
                    if y == 26 and (x, y) in z['perna'] and x in (11, 20):
                        q[x, y] = b
            return posar(q, a, l, f)
        return feito

    def calcado(self, tipo, c, b, sombra):
        def feito(a, l, f):
            z = self.partes[a, l, f]
            pe = dict(z['pe'])
            sola = {}
            for x, y in pe:
                sola[x] = max(sola.get(x, 0), y)
            pinta = [(pe, lambda x, y: (b if tipo == 'Tênis' else sombra) if y == sola[x] else c)]
            if tipo == 'Bota':
                cano = {(x, y - 1): 1 for x, y in pe if (x, y - 1) in z['perna']}
                pinta.insert(0, (cano, c))
            if tipo == 'Chinelo':
                pinta = [([o for o in pe if o[1] == sola[o[0]]], c)]
            return posar(camada(z, pinta), a, l, f)
        return feito

    def acessorio(self, tipo, c, b, sombra, luz):
        if tipo in ('Fone', 'Brinco'):
            def pinta(q, l):
                if tipo == 'Fone':
                    if l != 2:
                        reta(q, 7, 4, 12, 1, c)
                        reta(q, 12, 1, 19, 1, c)
                        reta(q, 19, 1, 24, 4, c)
                        ret(q, 4, 10, 6, 15, c)
                        ret(q, 25, 10, 27, 15, c)
                        q[5, 11] = q[26, 11] = luz
                    else:
                        ret(q, 14, 1, 15, 9, c)
                        ret(q, 11, 10, 15, 15, c)
                        q[12, 11] = luz
                    q.update(contorno(q))
                else:
                    for x in ((10,) if l == 2 else (5, 26)):
                        ret(q, x, 17, x, 18, c)
                        q[x, 17] = luz
            return self.desenho(pinta)

        def feito(a, l, f):
            q, z = {}, self.partes[a, l, f]
            if tipo == 'Corrente' and l != 1:
                m = 18 if l > 1 else 15
                reta(q, m - 4, 19, m, 22, c)
                reta(q, m + 5, 19, m + 1, 22, c)
                ret(q, m, 22, m + 1, 23, luz)
            elif tipo == 'Bolsa':
                reta(q, 11, 19, 20, 25, c, 2)
                d = {}
                ret(d, 18, 23, 23, 27, c)
                ret(d, 20, 24, 21, 24, b)
                q.update(contorno(d))
                q.update(d)
            elif tipo == 'Cachecol':
                ret(q, 9, 19, 22, 20, c)
                ret(q, 10, 19, 21, 19, luz)
                d = {}
                ret(d, 11, 21, 13, 25, sombra)
                q.update(d)
                q.update({o: v for o, v in contorno(q).items() if o not in z['corpo']})
            return posar({o: v for o, v in q.items() if o not in z['mao']}, a, l, f)
        return feito

    # --- Armaduras

    def armaduras(self, pasta='armaduras/'):
        for nome, (i, c, d) in ARMADURAS.items():
            tons = [cor(c), cor(c, .6), cor(c, 1.35)]
            de = EQUIP[i]
            pal = {cor(de[0]): tons[0], cor(de[0], .6): tons[1], cor(de[0], 1.35): tons[2], cor(de[1]): cor(d)}
            elmo = self.chapeu(i, tons, cor(d), i in (0, 1, 4, 7)) if i not in (3, 8) else None
            for n, slot in enumerate(SLOTS):
                feito = elmo if n == 0 and elmo else lambda a, l, f, n=n: trocar(self.bloco(f'equip/normal/{i}', n, a, l, f), pal)
                for a in POSES:
                    self.gravar(f'{pasta}{nome}/{slot}_{a}.png', a, feito)
