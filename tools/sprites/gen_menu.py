"""Ícones de 16x16 do menu e das configurações, em uma folha só.

A ordem de ICONS é a de MenuKit.ICONS.
"""
from PIL import Image, ImageDraw
from sprite_utils import ROOT, OUTLINE, save_png, sheet

G, L, D, B, R, W = "#d9a441", "#ffe08a", "#8a5a2b", "#6fc3df", "#e0566b", "#f4e7c9"


def speaker(d):
    d.rectangle((2, 6, 4, 9), fill=G)
    d.polygon([(5, 6), (8, 3), (8, 12), (5, 9)], fill=L)


def language(d):
    d.ellipse((2, 2, 13, 13), fill=B)
    d.polygon([(4, 4), (8, 3), (7, 7), (4, 8)], fill=G)
    d.polygon([(9, 8), (12, 7), (11, 11), (8, 12)], fill=G)


def fullscreen(d):
    for x, y, i, j in [(2, 2, 1, 1), (13, 2, -1, 1), (2, 13, 1, -1), (13, 13, -1, -1)]:
        d.line((x, y, x + 3 * i, y), fill=L)
        d.line((x, y, x, y + 3 * j), fill=L)
    d.rectangle((6, 6, 9, 9), fill=G)


def pause_on_leave(d):
    d.rectangle((3, 3, 6, 12), fill=L)
    d.rectangle((9, 3, 12, 12), fill=G)


def master_volume(d):
    speaker(d)
    d.arc((6, 4, 11, 11), -60, 60, fill=G)
    d.arc((5, 2, 14, 13), -60, 60, fill=L)


def music_volume(d):
    d.rectangle((6, 2, 12, 4), fill=L)
    d.line((6, 2, 6, 11), fill=G)
    d.line((12, 2, 12, 10), fill=G)
    d.rectangle((3, 10, 6, 12), fill=G)
    d.rectangle((9, 9, 12, 11), fill=G)


def sfx_volume(d):
    d.polygon([(8, 1), (9, 5), (13, 3), (11, 7), (14, 9), (10, 10), (9, 14), (6, 10), (2, 12), (4, 8), (1, 5), (6, 5)], fill=G)
    d.rectangle((6, 6, 8, 8), fill=L)


def muted(d):
    speaker(d)
    d.line((10, 5, 14, 10), fill=R, width=2)
    d.line((14, 5, 10, 10), fill=R, width=2)


def particles(d):
    for x, y, r in [(5, 9, 3), (11, 4, 2), (12, 12, 1)]:
        d.line((x - r, y, x + r, y), fill=G)
        d.line((x, y - r, x, y + r), fill=L)


def lights(d):
    d.ellipse((4, 1, 11, 9), fill=L)
    d.rectangle((6, 8, 9, 10), fill=G)
    d.rectangle((6, 12, 9, 13), fill=D)


def fps_limit(d):
    d.rectangle((6, 1, 9, 2), fill=G)
    d.ellipse((2, 3, 13, 14), fill=G)
    d.ellipse((4, 5, 11, 12), fill=W)
    d.line((8, 6, 8, 9), fill=OUTLINE)
    d.line((8, 9, 10, 9), fill=OUTLINE)


def screen_shake(d):
    d.rectangle((5, 4, 10, 11), fill=G)
    d.rectangle((6, 5, 9, 8), fill=L)
    for x in (2, 13):
        d.line((x, 3, x, 6), fill=B)
        d.line((x, 9, x, 12), fill=B)


def button_size(d):
    d.ellipse((1, 7, 6, 12), fill=D)
    d.ellipse((6, 3, 14, 11), fill=G)
    d.ellipse((8, 5, 11, 8), fill=L)


def button_side(d):
    d.line((14, 2, 14, 13), fill=B)
    d.rectangle((5, 7, 9, 8), fill=G)
    d.polygon([(1, 7), (4, 4), (4, 11)], fill=L)
    d.polygon([(12, 7), (9, 4), (9, 11)], fill=L)


def button_height(d):
    d.line((2, 14, 13, 14), fill=B)
    d.rectangle((7, 5, 8, 9), fill=G)
    d.polygon([(7, 1), (4, 4), (11, 4)], fill=L)
    d.polygon([(7, 12), (4, 9), (11, 9)], fill=L)


def button_opacity(d):
    d.ellipse((2, 2, 13, 13), fill=D)
    d.pieslice((2, 2, 13, 13), 90, 270, fill=L)


def compact_hud(d):
    d.polygon([(8, 13), (2, 7), (2, 4), (4, 2), (6, 2), (8, 4), (10, 2), (12, 2), (14, 4), (14, 7)], fill=R)
    d.rectangle((4, 4, 5, 5), fill="#ffd0d6")


def toast_size(d):
    d.rectangle((1, 2, 14, 10), fill=W)
    d.polygon([(4, 10), (8, 10), (4, 14)], fill=W)
    d.rectangle((7, 4, 8, 6), fill=R)
    d.point([(7, 8), (8, 8)], fill=R)


def controls(d):
    d.rounded_rectangle((1, 4, 14, 11), 3, fill=G)
    d.line((3, 7, 6, 7), fill=OUTLINE)
    d.line((4, 6, 4, 8), fill=OUTLINE)
    d.point([(10, 8), (12, 6)], fill=R)


def interface(d):
    d.rectangle((1, 2, 14, 12), fill=D)
    d.rectangle((2, 3, 13, 4), fill=L)
    d.rectangle((2, 6, 6, 11), fill=G)
    d.rectangle((8, 6, 13, 11), fill=B)


def graphics(d):
    d.rectangle((1, 2, 14, 11), fill=B)
    d.polygon([(2, 11), (6, 5), (10, 11)], fill=G)
    d.polygon([(7, 11), (11, 7), (14, 11)], fill=D)
    d.rectangle((11, 3, 12, 4), fill=L)
    d.rectangle((5, 13, 10, 13), fill=G)


def quit_game(d):
    d.arc((2, 3, 13, 14), -50, 230, fill=R, width=2)
    d.rectangle((7, 1, 8, 7), fill=L)


def book(d):
    d.rectangle((2, 2, 7, 12), fill=W)
    d.rectangle((8, 2, 13, 12), fill=L)
    for y in (4, 6, 8):
        d.line((3, y, 6, y), fill=D)
        d.line((9, y, 12, y), fill=D)
    d.line((2, 13, 13, 13), fill=R)


def place(d):
    d.ellipse((3, 1, 12, 10), fill=R)
    d.polygon([(4, 8), (11, 8), (8, 14), (7, 14)], fill=R)
    d.rectangle((6, 4, 9, 7), fill=W)


def spirit(d):
    d.polygon([(8, 1), (12, 7), (12, 11), (9, 14), (6, 14), (3, 11), (3, 8), (6, 6)], fill=B)
    d.rectangle((5, 9, 6, 10), fill=OUTLINE)
    d.rectangle((9, 9, 10, 10), fill=OUTLINE)


ICONS = [language, fullscreen, pause_on_leave, master_volume, music_volume, sfx_volume, muted, particles, lights,
         fps_limit, screen_shake, button_size, button_side, button_height, button_opacity, compact_hud, toast_size,
         controls, interface, graphics, quit_game, book, place, spirit]


def icon(paint):
    art = Image.new("RGBA", (16, 16))
    paint(ImageDraw.Draw(art))
    solid = art.getchannel("A")
    result = Image.new("RGBA", (16, 16))
    for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        result.paste(OUTLINE, (dx, dy), solid)
    result.paste(art, (0, 0), solid)
    return result


if __name__ == "__main__":
    save_png(sheet([icon(p) for p in ICONS], (16, 16), len(ICONS)), ROOT / "assets/ui/icones_menu.png")
