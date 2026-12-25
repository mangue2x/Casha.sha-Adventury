"""Leitura, escrita e desenho de PNG sem dependências. Um quadro é um dicionário
{(x, y): (r, g, b, a)}, só com os pixels pintados."""
import struct
import zlib
from math import cos, radians, sin

K = (27, 20, 36, 255)


def cor(texto, tom=1.0):
    texto = texto.lstrip('#')
    return tuple(min(255, int(int(texto[i:i + 2], 16) * tom)) for i in (0, 2, 4)) + (255,)


def ler(caminho):
    """(largura, altura, pixels) de um PNG sem entrelaçamento, por caminho ou bytes."""
    dados = caminho if isinstance(caminho, bytes) else open(caminho, 'rb').read()
    pos, idat, plte, trns = 8, b'', b'', b''
    while pos < len(dados):
        tam, tipo = struct.unpack('>I4s', dados[pos:pos + 8])
        corpo = dados[pos + 8:pos + 8 + tam]
        if tipo == b'IHDR':
            larg, alt, bits, modo, _, _, entre = struct.unpack('>IIBBBBB', corpo)
        elif tipo == b'IDAT':
            idat += corpo
        elif tipo == b'PLTE':
            plte = corpo
        elif tipo == b'tRNS':
            trns = corpo
        pos += tam + 12
    assert entre == 0 and (bits == 8 or modo == 3), 'PNG fora do padrão'
    canais = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[modo]
    linha = (larg * canais * bits + 7) // 8
    bpp = max(1, canais * bits // 8)
    cru, ant, pix, p = zlib.decompress(idat), bytearray(linha), {}, 0
    for y in range(alt):
        filtro, atual = cru[p], bytearray(cru[p + 1:p + 1 + linha])
        p += linha + 1
        for i in range(linha if filtro else 0):
            a = atual[i - bpp] if i >= bpp else 0
            b = ant[i]
            c = ant[i - bpp] if i >= bpp else 0
            if filtro == 1:
                atual[i] = (atual[i] + a) & 255
            elif filtro == 2:
                atual[i] = (atual[i] + b) & 255
            elif filtro == 3:
                atual[i] = (atual[i] + (a + b) // 2) & 255
            else:
                q = a + b - c
                pa, pb, pc = abs(q - a), abs(q - b), abs(q - c)
                atual[i] = (atual[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        for x in range(larg):
            if modo == 6:
                v = tuple(atual[x * 4:x * 4 + 4])
            elif modo == 2:
                v = tuple(atual[x * 3:x * 3 + 3]) + (255,)
            elif modo == 3:
                n = (atual[x * bits // 8] >> (8 - bits - (x * bits) % 8)) & ((1 << bits) - 1)
                v = tuple(plte[n * 3:n * 3 + 3]) + (trns[n] if n < len(trns) else 255,)
            else:
                v = (atual[x * canais],) * 3 + (atual[x * canais + 1] if modo == 4 else 255,)
            if v[3]:
                pix[x, y] = v
        ant = atual
    return larg, alt, pix


def gravar(caminho, larg, alt, pix):
    linhas = bytearray()
    for y in range(alt):
        linhas.append(0)
        for x in range(larg):
            linhas += bytes(pix.get((x, y), (0, 0, 0, 0)))

    def bloco(tipo, corpo):
        return struct.pack('>I', len(corpo)) + tipo + corpo + struct.pack('>I', zlib.crc32(tipo + corpo))
    with open(caminho, 'wb') as saida:
        saida.write(b'\x89PNG\r\n\x1a\n' + bloco(b'IHDR', struct.pack('>IIBBBBB', larg, alt, 8, 6, 0, 0, 0))
            + bloco(b'IDAT', zlib.compress(bytes(linhas), 9)) + bloco(b'IEND', b''))


def quadro(pix, col, lin, lado=32, alto=0):
    alto = alto or lado
    return {(x, y): pix[col * lado + x, lin * alto + y] for y in range(alto) for x in range(lado)
        if (col * lado + x, lin * alto + y) in pix}


def folha(quadros, lado=32, alto=0):
    """Junta {(coluna, linha): quadro} numa imagem; o que sai do quadro é cortado."""
    alto = alto or lado
    return {(c * lado + x, l * alto + y): v for (c, l), q in quadros.items() for (x, y), v in q.items()
        if 0 <= x < lado and 0 <= y < alto}


def mover(q, dx, dy):
    return {(x + dx, y + dy): v for (x, y), v in q.items()}


def espelhar(q, lado=32):
    return {(lado - 1 - x, y): v for (x, y), v in q.items()}


def deitar(q):
    """A rotação que o pacote usa em quem cai."""
    return {(y, 31 - x + 2): v for (x, y), v in q.items()}


def girar(q, graus, eixo=(0, 0)):
    """Gira em volta do eixo, que vai parar em (0, 0)."""
    a, out = radians(-graus), {}
    for y in range(-34, 35):
        for x in range(-34, 35):
            de = (round(x * cos(a) - y * sin(a)) + eixo[0], round(x * sin(a) + y * cos(a)) + eixo[1])
            if de in q:
                out[x, y] = q[de]
    return out


def juntar(*camadas):
    out = {}
    for c in camadas:
        for p, v in c.items():
            if v[3] == 255 or p not in out:
                out[p] = v
            else:
                a, f = v[3] / 255, out[p]
                out[p] = tuple(round(v[i] * a + f[i] * (1 - a)) for i in range(3)) + (max(v[3], f[3]),)
    return out


def trocar(q, paleta):
    return {p: paleta.get(v, v) for p, v in q.items()}


def dobrar(q):
    return {(x * 2 + i, y * 2 + j): v for (x, y), v in q.items() for i in (0, 1) for j in (0, 1)}


def ret(q, x, y, u, v, c):
    for j in range(y, v + 1):
        for i in range(x, u + 1):
            q[i, j] = c


def reta(q, x, y, u, v, c, grossura=1):
    n = max(abs(u - x), abs(v - y), 1)
    m = grossura // 2
    for i in range(n + 1):
        a, b = round(x + (u - x) * i / n), round(y + (v - y) * i / n)
        ret(q, a - m, b - m, a - m + grossura - 1, b - m + grossura - 1, c)


def poligono(q, pontos, c):
    n = len(pontos)
    for y in range(-2, 36):
        for x in range(-2, 36):
            dentro = False
            for i in range(n):
                (a, b), (d, e) = pontos[i], pontos[(i + 1) % n]
                if (b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a:
                    dentro = not dentro
            if dentro:
                q[x, y] = c
    for i in range(n):
        reta(q, *pontos[i], *pontos[(i + 1) % n], c)


def contorno(q):
    """Anel escuro de 1 pixel em volta do desenho, sem o desenho."""
    return {(x + i, y + j): K for (x, y) in q for i in (-1, 0, 1) for j in (-1, 0, 1) if (x + i, y + j) not in q}
