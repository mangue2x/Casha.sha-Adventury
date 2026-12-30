"""Desenha as poses em repouso e a caminhada frontal dos jogáveis."""

from pathlib import Path

from PIL import Image, ImageDraw


CHARACTERS = Path(__file__).resolve().parents[2] / "assets/characters"
OUT = CHARACTERS / "jogaveis"
INK = "#251b31"
CREAM = "#fff2cd"

CAST = {
    "crianca": ("#2361ad", "#243254", "#6caee6", "#f3ae76", "#d54846"),
    "clt": ("#6fb9ed", "#3272a3", "#bee9f3", "#f8bd86", "#524154"),
    "mariapolus": ("#5198e0", "#35639f", "#c2ebee", "#f5b285", "#2d497c"),
    "mendigo": ("#53b49c", "#297273", "#9be3bb", "#e7a272", "#745143"),
    "peludinho": ("#4a2331", "#30263d", "#9f5a4a", "#d19152", "#a75c38"),
    "taroba": ("#422461", "#2b1a40", "#6e3aae", "#765184", "#4f3769"),
    "ratao": ("#e42132", "#991934", "#ff7860", "#b7a3bf", "#655875"),
    "jo": ("#1d8a86", "#0f4a50", "#4fd0b8", "#82c8b8", "#e4d4b2"),
}
STYLE_BOOTS = {
    "mariapolus": ("#5198e0", "#244687"),
    "mendigo": ("#ffb97c", "#53b49c"),
    "taroba": ("#422461", "#ffdb75"),
}

# Altura do corpo e adiantamento do pé de cada lado. Repouso e contato
# mantêm os pés retos. Na passagem, o outro pé sustenta o corpo.
STEPS = [(0, 0, 0), (-1, 0, 0), (0, 0, 2), (-1, 0, 1), (0, 2, 0), (-1, 1, 0)]


class Pixel:
    def __init__(self, art, y=0):
        self.art = art
        self.draw = ImageDraw.Draw(art)
        self.y = y

    def box(self, x, y, w, h, color):
        self.draw.rectangle((x, y + self.y, x + w - 1, y + self.y + h - 1), fill=color)

    def poly(self, points, color):
        self.draw.polygon([(x, y + self.y) for x, y in points], fill=color)

    def face(self, original, source, x, y):
        self.art.alpha_composite(original.crop(source), (x, y + self.y))


def cheek(p, skin, shade):
    p.poly([(9, 10), (11, 8), (22, 8), (25, 11), (25, 16), (23, 19),
            (13, 19), (10, 17), (8, 14)], INK)
    p.poly([(10, 11), (12, 9), (21, 9), (24, 12), (24, 16), (22, 18),
            (14, 18), (11, 16), (9, 14)], skin)
    p.box(10, 12, 3, 4, shade)
    p.box(15, 13, 1, 2, INK)
    p.box(22, 13, 2, 2, INK)
    p.box(19, 16, 3, 1, shade)


def crianca(p):
    p.poly([(8, 14), (10, 11), (22, 11), (25, 14), (25, 17), (23, 20),
            (13, 21), (10, 19), (8, 17)], INK)
    p.poly([(9, 15), (11, 12), (22, 12), (24, 14), (24, 17), (22, 19),
            (13, 20), (10, 18), (9, 17)], "#ffc48a")
    p.box(10, 16, 3, 2, "#ef9775")
    p.box(15, 14, 2, 3, "#473248")
    p.box(21, 14, 2, 3, "#473248")
    p.box(15, 14, 1, 1, CREAM)
    p.box(21, 14, 1, 1, CREAM)
    p.box(16, 18, 6, 1, "#a65352")
    p.box(17, 18, 3, 1, CREAM)
    p.poly([(6, 12), (9, 11), (10, 8), (13, 6), (20, 6), (24, 8),
            (25, 11), (24, 13), (7, 14), (5, 13)], INK)
    p.poly([(7, 12), (10, 12), (11, 9), (14, 7), (20, 7), (23, 9),
            (24, 11), (22, 12), (14, 11), (11, 13), (7, 13)], "#dc4c52")
    p.box(12, 9, 6, 1, "#ff8a71")
    p.box(20, 9, 3, 2, "#7e3250")
    p.box(12, 11, 9, 1, "#912e46")


def clt(p):
    cheek(p, "#fac590", "#d29368")
    p.poly([(8, 12), (7, 9), (9, 6), (13, 4), (21, 4), (25, 7),
            (25, 11), (21, 10), (18, 11), (12, 13)], INK)
    p.poly([(8, 9), (10, 7), (14, 5), (21, 5), (24, 7), (24, 9),
            (20, 9), (17, 10), (13, 10), (10, 12)], "#e9c660")
    p.box(13, 6, 7, 1, "#fff1a6")
    p.box(10, 8, 5, 1, "#ad783c")
    p.box(12, 12, 13, 1, INK)
    p.box(13, 13, 5, 4, "#213846")
    p.box(20, 13, 5, 4, "#213846")
    p.box(14, 14, 2, 1, "#b2f5ff")
    p.box(21, 14, 2, 1, "#b2f5ff")


def ouvido(p):
    p.poly([(7, 13), (6, 6), (7, 4), (12, 7), (17, 7), (19, 5), (20, 7),
            (25, 4), (27, 6), (26, 13), (27, 16), (24, 20), (12, 20),
            (8, 18)], INK)
    p.poly([(8, 12), (7, 6), (12, 9), (17, 8), (20, 9), (25, 6), (26, 7),
            (25, 13), (26, 16), (23, 19), (13, 19), (9, 17)], "#d88945")
    p.box(9, 8, 2, 2, "#a75c38")
    p.box(23, 8, 2, 2, "#eaa87c")
    p.poly([(12, 13), (15, 12), (17, 14), (21, 12), (24, 14),
            (24, 17), (21, 19), (15, 19), (12, 17)], "#f8d29b")
    p.box(14, 12, 2, 2, INK)
    p.box(22, 12, 2, 2, INK)
    p.box(18, 14, 3, 2, INK)
    p.box(17, 17, 5, 2, "#713947")
    p.box(18, 17, 3, 1, "#fff2cd")


def ratao(p):
    for x in (4, 23):
        p.poly([(x, 10), (x+1, 8), (x+5, 7), (x+7, 9), (x+7, 13),
                (x+5, 15), (x+1, 14), (x, 12)], INK)
        p.box(x+2, 9, 4, 5, "#ac92ac")
        p.box(x+3, 10, 3, 3, "#df90a3")
        p.box(x+2, 9, 2, 1, "#ecb8bc")
    p.poly([(7, 13), (10, 10), (22, 9), (27, 12), (29, 16), (28, 18),
            (23, 21), (14, 21), (10, 19), (7, 16)], INK)
    p.poly([(8, 13), (12, 11), (22, 10), (26, 12), (28, 16), (27, 18),
            (23, 20), (14, 20), (11, 18), (8, 16)], "#9887a5")
    p.box(9, 14, 3, 3, "#715d83")
    p.poly([(16, 16), (21, 15), (26, 15), (28, 16), (27, 18),
            (23, 20), (17, 19)], "#d1b9bd")
    p.box(26, 15, 3, 2, "#bb6a85")
    p.box(21, 18, 3, 1, CREAM)
    p.box(19, 17, 2, 1, "#67465d")
    p.poly([(12, 12), (24, 12), (25, 13), (23, 15), (20, 15),
            (19, 13), (17, 13), (16, 14), (13, 14), (11, 13)], "#211e30")
    p.box(13, 12, 2, 1, "#64848d")
    p.box(21, 13, 2, 1, "#59747f")
    p.box(11, 12, 1, 1, "#e3b36a")
    p.poly([(8, 9), (11, 6), (14, 5), (21, 4), (25, 6), (26, 9),
            (28, 10), (27, 12), (20, 11), (10, 11)], INK)
    p.poly([(10, 9), (12, 7), (15, 6), (21, 5), (24, 6), (25, 9),
            (27, 10), (22, 10), (18, 9)], "#b73354")
    p.box(14, 7, 5, 1, "#f07874")
    p.box(18, 9, 7, 1, "#e42132")
    p.box(21, 7, 2, 1, "#ffcd84")


def jo(p):
    p.poly([(7, 16), (7, 11), (9, 7), (13, 4), (20, 4), (24, 7),
            (27, 12), (27, 17), (24, 20), (12, 20), (8, 18)], INK)
    p.poly([(8, 16), (8, 11), (10, 8), (14, 5), (20, 5), (23, 8),
            (26, 12), (26, 17), (23, 19), (12, 19), (9, 17)], "#1d8a86")
    p.poly([(11, 10), (14, 7), (20, 7), (23, 10), (25, 13), (25, 17),
            (22, 18), (14, 18), (11, 16)], "#0f4a50")
    p.poly([(14, 12), (17, 10), (22, 10), (24, 13), (24, 16),
            (22, 18), (15, 17)], "#242037")
    p.box(16, 13, 2, 2, "#71f0e1")
    p.box(22, 13, 2, 2, "#71f0e1")
    p.box(11, 8, 3, 1, "#4fd0b8")
    p.box(12, 7, 5, 1, "#7ee1c6")
    p.box(15, 9, 7, 1, "#735291")
    p.box(24, 16, 2, 2, "#297783")


HEADS = {
    "crianca": crianca, "clt": clt, "peludinho": ouvido, "ratao": ratao, "jo": jo,
}


def child_body(p, left_lift, right_lift):
    p.poly([(12, 19), (21, 19), (24, 21), (25, 23), (22, 25),
            (21, 27), (12, 27), (11, 25), (9, 24), (9, 22)], INK)
    p.poly([(12, 20), (21, 20), (23, 22), (22, 24), (12, 24), (10, 22)], "#2361ad")
    p.box(11, 21, 12, 1, "#ffcb54")
    p.box(12, 23, 10, 1, "#ffd87b")
    p.box(13, 24, 8, 2, "#243254")
    p.box(14, 25, 1, 1, "#6caee6")
    p.box(10, 23 - int(right_lift == 2), 2, 2, "#f3ae76")
    p.box(23, 22 - int(left_lift == 2), 2, 2, "#ffc48a")
    p.box(11, 20, 2, 1, "#ff866a")


def rat_body(p, left_lift, right_lift):
    p.poly([(10, 18), (22, 18), (27, 20), (29, 24), (27, 27),
            (22, 28), (12, 28), (7, 26), (6, 24), (7, 21)], INK)
    p.poly([(11, 19), (22, 19), (26, 21), (28, 24), (26, 26),
            (22, 27), (12, 27), (8, 25), (7, 24), (8, 22)], "#8d7b9d")
    p.poly([(11, 21), (14, 20), (21, 20), (24, 22), (25, 24),
            (23, 26), (14, 26), (11, 24)], "#d4a88f")
    p.box(12, 25, 4, 1, "#a9767e")
    p.box(18, 25, 2, 1, "#a9767e")
    p.box(12, 26, 12, 2, "#991934")
    p.box(14, 26, 8, 1, "#e42132")
    p.box(8, 23 - int(right_lift == 2), 3, 2, "#b7a3bf")
    p.box(26, 23 - int(left_lift == 2), 3, 2, "#b7a3bf")
    p.poly([(11, 19), (14, 21), (18, 23), (21, 23), (25, 20),
            (25, 21), (22, 24), (18, 24), (14, 22), (11, 20)], "#d78b43")
    p.box(14, 21, 2, 1, "#ffdb78")
    p.box(19, 23, 3, 1, "#fff0ad")
    p.box(24, 20, 2, 1, "#f5ca66")
    p.box(19, 24, 3, 2, "#874343")
    p.box(20, 24, 2, 1, "#ffca5e")
    p.box(20, 25, 1, 1, "#fff0ad")
    p.box(26, 24, 2, 1, "#ffdb78")


SPECIAL_BODIES = {
    "crianca": child_body,
    "ratao": rat_body,
}


def mariapolus_style(p, original, left_lift, right_lift):
    # Capa assimétrica de feltro e o cajado dourado da folha antiga.
    p.poly([(10, 18), (21, 18), (25, 22), (23, 26), (12, 27),
            (8, 25), (9, 21)], INK)
    p.poly([(10, 21), (14, 19), (21, 19), (24, 22), (22, 25), (12, 26), (9, 24)], "#5198e0")
    p.poly([(11, 19), (16, 20), (16, 23), (13, 25), (10, 25), (9, 23)], "#edf1eb")
    p.box(17, 24, 5, 1, "#a9daf0")
    p.box(18, 21, 3, 2, "#e5ac54")
    p.box(19, 21, 1, 1, CREAM)
    p.box(10, 23 - int(right_lift == 2), 2, 2, "#ffcca3")
    staff_y = 18 - int(left_lift == 2)
    p.box(27, staff_y, 2, 9, INK)
    p.box(27, staff_y + 3, 1, 5, "#bd7948")
    p.poly([(27, staff_y-2), (30, staff_y-1), (30, staff_y+2),
            (28, staff_y+4), (25, staff_y+2), (25, staff_y)], INK)
    p.box(26, staff_y, 3, 2, "#f4bd63")
    p.box(27, staff_y - 1, 1, 3, "#ffefb9")
    # As duas aletas são separadas do capuz branco.
    p.poly([(8, 12), (4, 11), (2, 9), (3, 13), (6, 16), (9, 16)], INK)
    p.poly([(3, 10), (6, 12), (8, 15), (5, 14)], "#6cdecf")
    p.poly([(24, 12), (28, 10), (30, 8), (29, 12), (26, 15), (24, 15)], INK)
    p.poly([(25, 12), (28, 11), (29, 9), (28, 12), (26, 14)], "#9ae9db")
    p.poly([(6, 16), (7, 10), (10, 6), (14, 4), (21, 4), (25, 7),
            (27, 11), (27, 17), (24, 20), (12, 20), (7, 21)], INK)
    p.poly([(7, 16), (8, 10), (11, 7), (14, 5), (20, 5), (24, 7),
            (26, 11), (26, 17), (23, 19), (12, 19), (8, 20)], "#fff3dd")
    p.poly([(10, 12), (13, 8), (20, 8), (24, 11), (25, 16), (22, 18),
            (12, 18), (10, 19)], "#244687")
    p.box(11, 10, 3, 2, "#5198e0")
    p.face(original, (10, 12, 23, 18), 12, 12)
    p.box(17, 8, 5, 1, "#5198e0")
    p.box(19, 8, 2, 2, "#ffcb5e")
    p.box(19, 8, 1, 1, CREAM)


def mendigo_style(p, original, left_lift, right_lift):
    p.poly([(11, 17), (21, 17), (23, 20), (24, 24), (21, 26),
            (19, 27), (17, 25), (14, 27), (10, 25), (10, 21)], INK)
    p.poly([(12, 19), (21, 19), (22, 21), (22, 24), (19, 25),
            (16, 24), (14, 26), (11, 24)], "#81604e")
    p.box(12, 21, 3, 3, "#5f433d")
    p.box(16, 23, 4, 1, "#c49871")
    p.box(20, 22, 2, 2, "#9a7055")
    p.box(10, 22 - int(right_lift == 2), 2, 2, "#ce7048")
    p.box(23, 23 - int(left_lift == 2), 2, 2, "#ffb97c")
    p.poly([(8, 18), (9, 20), (8, 22), (10, 24), (8, 27),
            (5, 27), (3, 24), (4, 22), (6, 20), (6, 18)], INK)
    p.poly([(7, 19), (7, 21), (9, 24), (8, 26), (5, 26),
            (4, 24), (6, 22)], "#dbae70")
    p.box(6, 24, 2, 1, "#f5cc87")
    p.box(24, 22, 2, 2, "#297273")
    p.box(24, 24, 3, 2, "#53b49c")
    p.box(25, 24, 1, 1, "#9be3bb")
    p.poly([(8, 12), (3, 9), (4, 13), (7, 16), (10, 16),
            (23, 16), (29, 12), (29, 10), (25, 12)], INK)
    p.poly([(4, 10), (8, 13), (8, 15), (6, 14)], "#ffb97c")
    p.poly([(25, 13), (28, 11), (27, 13), (24, 15)], "#f2a576")
    p.poly([(8, 11), (10, 8), (22, 8), (25, 11), (25, 15), (23, 19),
            (19, 21), (13, 20), (10, 18), (8, 15)], INK)
    p.poly([(9, 12), (11, 9), (21, 9), (24, 12), (24, 16), (22, 19),
            (18, 20), (13, 19), (10, 17)], "#653039")
    p.face(original, (10, 11, 22, 19), 11, 11)
    p.box(10, 16, 2, 2, "#945537")
    p.box(21, 18, 2, 1, "#945537")
    cap = Pixel(p.art, p.y - 1)
    cap.poly([(7, 10), (8, 7), (10, 5), (14, 3), (20, 3), (24, 5),
              (26, 8), (26, 10), (22, 12), (10, 12)], INK)
    cap.poly([(8, 10), (9, 7), (12, 5), (15, 4), (20, 4), (23, 6),
              (25, 8), (25, 10), (22, 11), (10, 11)], "#297273")
    cap.box(11, 9, 13, 1, "#53b49c")
    cap.box(12, 7, 5, 1, "#9be3bb")
    cap.box(19, 6, 3, 1, "#493448")


def taroba_style(p, original, left_lift, right_lift):
    p.poly([(10, 18), (22, 18), (25, 22), (24, 26), (10, 27),
            (8, 25), (9, 21)], INK)
    p.poly([(11, 20), (21, 19), (24, 22), (23, 25), (11, 26), (10, 24)], "#422461")
    p.box(11, 21, 3, 4, "#2b1a40")
    p.box(20, 20, 3, 2, "#6e3aae")
    p.box(12, 25, 11, 1, "#cc915a")
    p.box(16, 23, 3, 2, "#ffdb75")
    p.box(10, 23 - int(right_lift == 2), 2, 2, "#af6b57")
    p.box(24, 22 - int(left_lift == 2), 2, 2, "#af6b57")
    staff_y = 12 - int(left_lift == 2)
    p.box(28, staff_y, 2, 17, INK)
    p.box(28, staff_y + 3, 1, 13, "#bf874f")
    p.poly([(28, staff_y - 1), (29, staff_y), (31, staff_y + 1), (30, staff_y + 3),
            (28, staff_y + 4), (26, staff_y + 2), (26, staff_y)], INK)
    p.box(27, staff_y + 1, 3, 2, "#fbe4ae")
    p.box(28, staff_y, 1, 2, "#fff2cd")
    # Chifres dourados, capuz roxo e as feições brilhantes.
    p.poly([(8, 10), (6, 8), (5, 3), (7, 3), (10, 7), (11, 10),
            (21, 9), (24, 5), (27, 3), (28, 4), (26, 9), (23, 11)], INK)
    p.poly([(6, 4), (8, 6), (9, 9), (7, 8)], "#ffcf7d")
    p.poly([(26, 4), (26, 7), (23, 10), (24, 7)], "#ffcf7d")
    p.poly([(7, 14), (8, 10), (11, 7), (15, 5), (21, 5), (25, 8),
            (27, 12), (27, 17), (24, 20), (13, 21), (9, 19)], INK)
    p.poly([(8, 14), (9, 10), (12, 8), (15, 6), (20, 6), (24, 8),
            (26, 12), (26, 17), (23, 19), (13, 20), (10, 18)], "#422461")
    p.poly([(9, 13), (12, 9), (16, 7), (20, 7), (23, 8), (25, 11),
            (23, 10), (18, 9), (13, 12), (11, 15)], "#6e3aae")
    p.poly([(11, 14), (14, 11), (21, 10), (24, 13), (24, 17),
            (21, 19), (15, 19), (12, 17)], "#2b1a40")
    p.face(original, (10, 12, 22, 19), 12, 12)
    p.box(18, 8, 3, 1, "#f6b461")
    p.box(19, 8, 1, 2, "#ffdb75")
    p.box(10, 16, 1, 2, "#a45787")


STYLES = {"mariapolus": mariapolus_style, "mendigo": mendigo_style, "taroba": taroba_style}


def styled_look(hero, original, frame):
    """Redesenha as silhuetas e conserva as feições e detalhes reconhecíveis."""
    rise, left_lift, right_lift = STEPS[frame]
    art = Image.new("RGBA", original.size)
    color, light = STYLE_BOOTS[hero]
    ground = Pixel(art)
    for x, lift in ((11, left_lift), (18, right_lift)):
        ground.box(x, 24 + rise, 5, 7 - rise - lift, INK)
        ground.box(x + 1, 26 + rise, 3, 4 - rise - lift, color)
        ground.box(x + 1, 29 - lift, 3, 1, light)
    STYLES[hero](Pixel(art, rise), original, left_lift, right_lift)
    return art


def pose(hero, mask, frame):
    cloth, shade, light, skin, boots = CAST[hero]
    art = Image.new("RGBA", (32, 32))
    rise, left_lift, right_lift = STEPS[frame]
    ground = Pixel(art)
    body = Pixel(art, rise)
    # Acessórios de silhueta passam por trás do tronco.
    if hero == "peludinho":
        body.poly([(10, 22), (6, 20), (4, 19), (2, 20), (3, 24), (7, 26), (10, 25)], INK)
        body.poly([(9, 23), (5, 20), (3, 21), (5, 24), (8, 25)], "#d88945")
    elif hero == "ratao":
        body.poly([(11, 24), (6, 26), (3, 24), (2, 22), (3, 22), (5, 24),
                   (8, 24), (11, 22)], INK)
        body.poly([(10, 24), (6, 25), (4, 24), (3, 22), (5, 24), (8, 24)], "#ce839c")
    # Dois apoios do mesmo tamanho e alinhados aos quadris.
    for x, lift in ((11, left_lift), (18, right_lift)):
        ground.box(x, 24 + rise, 5, 7 - rise - lift, INK)
        ground.box(x + 1, 26 + rise, 3, 4 - rise - lift, boots)
        ground.box(x + 1, 29 - lift, 3, 1, CREAM if hero in {"crianca", "jo", "ratao"} else "#a87965")
    if hero in SPECIAL_BODIES:
        SPECIAL_BODIES[hero](body, left_lift, right_lift)
        mask(body)
        return art
    body.poly([(11, 18), (22, 18), (25, 21), (25, 24), (23, 26), (10, 26),
               (8, 24), (9, 21)], INK)
    body.poly([(12, 19), (22, 19), (24, 21), (24, 23), (22, 25), (11, 25),
               (10, 23), (10, 21)], cloth)
    body.box(11, 21, 2, 3, shade)
    body.box(21, 20, 2, 3, light)
    body.box(9, 23 - int(right_lift == 2), 2, 2, skin)
    body.box(24, 22 - int(left_lift == 2), 2, 2, skin)
    if hero == "clt":
        body.box(15, 20, 6, 4, "#ecf3df")
        body.box(18, 20, 2, 4, "#db9e43")
        body.box(24, 22, 4, 3, INK)
        body.box(25, 22, 2, 1, "#f9ead5")
    elif hero == "peludinho":
        body.box(14, 20, 7, 4, "#efc796")
        body.box(17, 23, 2, 2, "#a65245")
    elif hero == "jo":
        body.box(13, 20, 10, 2, "#0f4a50")
        body.box(16, 21, 1, 3, "#e4bb59")
        body.box(20, 21, 1, 3, "#e4bb59")
        body.box(12, 22, 3, 1, "#4fd0b8")
        body.box(21, 24, 3, 1, "#4fd0b8")
        body.box(18, 23, 1, 1, "#d9a4c6")
    mask(body)
    return art


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (32 * len(STEPS), 32 * len(CAST)))
    for row, hero in enumerate(CAST):
        original = None
        if hero in STYLES:
            with Image.open(CHARACTERS / f"{hero}.png") as source:
                original = source.convert("RGBA").crop((0, 0, 32, 32))
        for col in range(len(STEPS)):
            sprite = styled_look(hero, original, col) if original is not None else pose(hero, HEADS[hero], col)
            atlas.paste(sprite, (col * 32, row * 32))
    atlas.save(OUT / "repouso_e_andar.png", optimize=True)


if __name__ == "__main__":
    main()
