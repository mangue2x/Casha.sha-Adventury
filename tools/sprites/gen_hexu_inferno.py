"""Hexu do Inferno Baiano. Execute com Pillow para gravar apenas as duas folhas."""
from pathlib import Path
from PIL import Image, ImageDraw

PALETTE = (
    "#090610", "#171121", "#35233b", "#765069", "#740e29",
    "#d51232", "#ff4033", "#ff9b56", "#fff6c2")


INK, BLACK, ROCK, EDGE, WINE, RED, FIRE, GOLD, WHITE = PALETTE


def cell(i, armed=True):
    row, col = divmod(i, 9)
    if row == 3:
        return cell(18 + col, armed).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    back, side = row == 1, row == 2
    bob = [0, 1, 0, 1, 0, 1, 1, 2, 1][col]
    flap = [0, 2, -2, 1, 4, 1, 4, -4, -1][col]
    step = [0, 0, 3, 0, -3, 0, 1, -2, -1][col]
    x = 23 + ([-1, -1, -1, -1, -1, -1, -3, 1, 0][col] if side else 0)
    im = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(im)

    def wing(s):
        span = (18 if side else 21) - max(0, flap)
        h = 16 + flap + bob
        tip = 36 + flap
        def web(color, *points):
            d.polygon([(x + s*a, b) for a, b in points], color)
        web(RED, (3,24),(span-4,h),(span,h-3),(span-2,h+5),(span+1,tip+2),
            (span-5,tip-3),(span-7,tip+1),(10,tip-5),(5,tip))
        web(INK, (4,24),(span-2,h),(span-3,h+5),(span,tip-1),
            (span-6,tip-5),(span-7,tip-1),(10,tip-7),(6,tip-3))
        web(WINE, (span-3,h+4),(span-2,tip-5),(span-6,tip-7))
        web(ROCK, (4,25),(span-4,h+1),(span-6,h+6),(span-7,tip-3),(span-9,h+7))
        web(FIRE, (span-5,h+1),(span,h-3),(span-2,h+1))
    if side:
        wing(-1)
    elif not back:
        wing(-1)
        wing(1)

    for s in (-1, 1):
        foot = x + s*(5 + step if side else 6)
        y = 45 - max(0, s*step)
        toe = 1 if side else s
        d.line((x+s*3,31+bob,foot,37,foot,y), INK, 8)
        d.line((foot,37,foot,y-2), ROCK, 5)
        d.polygon([(foot-3*toe,y),(foot+6*toe,y),(foot+2*toe,y-5),(foot-2*toe,y-4)], INK)
        d.line((foot-2,38,foot+2,37,foot+toe,40), RED)
        d.line((foot+toe,y-2,foot+4*toe,y-1), EDGE)
    for s in (-1, 1):
        def plate(color,*points):
            d.polygon([(x+s*a, b+bob) for a,b in points],color)
        plate(INK,(-1,15),(12,17),(10,26),(5,35),(-1,35))
        plate(WINE,(0,19),(10,19),(7,25),(1,28))
        plate(RED,(1,21),(9,19),(6,23),(1,25))
        plate(FIRE,(1,23),(6,22),(1,25))
        for y in (24,28):
            plate(ROCK,(0,y+3),(8,y-1),(5,y+3),(0,y+6))
            plate(RED,(0,y+3),(6,y),(3,y+3))
        plate(INK,(5,17),(14,14),(11,19),(15,23),(9,22),(6,20))
        plate(EDGE,(6,17),(13,15),(9,19))
        plate(RED,(9,19),(12,18),(11,20),(14,22))
    if back:
        wing(-1)
        wing(1)
        d.line((x,18+bob,x,31+bob), INK, 5)
        for y in range(20,32,4):
            d.line((x-2,y+bob,x,y+2+bob,x+2,y+bob), RED)
    x += 4 if side else 0
    for s in (-1,1):
        if not side or s == -1:
            plate(INK,(2,10),(10,8),(16,2),(15,9),(10,14),(3,16))
            plate(RED,(4,10),(11,8),(16,1),(13,9),(8,12))
            plate(WINE,(4,12),(10,11),(15,6),(12,11),(5,15))
            plate(FIRE,(12,8),(16,1),(15,6))
        plate(INK,(-1,7),(4,8),(7,13),(4,18),(0,21),(-1,20))
        plate(ROCK,(0,8),(4,9),(6,13),(1,12))
        plate(RED,(1,10),(4,5),(4,10),(6,12))
        if not back and (not side or s == 1):
            plate(FIRE,(1,13),(7,12),(4,16),(1,17))
            plate(WHITE,(1,13),(6,13),(3,15),(1,15))
            plate(EDGE,(1,17),(5,16),(1,19))
    if side:
        plate(INK,(3,16),(8,15),(6,19),(2,20))
        plate(GOLD,(4,17),(7,16),(5,18))
        x -= 4
    for s in (-1,1):
        if side and s == -1:
            continue
        sword = s == (1 if side or back else -1) and armed
        a = x + s*(7 if side else 12)
        b = 30 + bob + s*step
        if sword and col >= 6:
            a,b = ([(16,23),(32,27),(32,31)] if side else
                   [(x+s*12,24),(x+s*5,26),(x-s*6,29)])[col-6]
        shoulder = x+s*(2 if side else 9)
        d.line((shoulder,21+bob,a-s*2,b-3,a,b),INK,8)
        d.line((shoulder,21+bob,a-s*2,b-3),WINE,5)
        d.line((shoulder,20+bob,a-s*2,b-5),FIRE,2)
        d.polygon([(a-4,b-5),(a+3,b-7),(a+3,b),(a-3,b)],BLACK)
        d.line((a-3,b-5,a+1,b-4,a,b-2),RED)
        if sword:
            # O punho é a origem da lâmina em todas as poses.
            u,v = ((-0.23 if s < 0 else 0.23), -1)
            if col == 6:
                u,v = (-0.6 if side else s*0.35),-1
            if col == 7:
                u,v = (0.76,0.12) if side else (0.16,-1 if back else 1)
            if col == 8:
                u,v = (0.72,0.67) if side else (-s*0.83,-0.55 if back else 0.55)
            length = 24 if col < 6 else (20 if col == 6 else 18)
            def blade(color,*pts):
                d.polygon([(round(a+u*t-v*w),round(b+v*t+u*w)) for t,w in pts],color)
            blade(RED,(-5,-1),(2,-1),(4,-6),(6,-3),(length-5,-3),(length,0),
                  (length-5,3),(6,3),(4,6),(2,1),(-5,1))
            blade(INK,(3,-4),(6,-2),(length-5,-2),(length-2,0),(length-5,2),(6,2),(3,4))
            blade(FIRE,(5,0),(10,-1),(9,0),(length-2,0),(11,1))
            blade(GOLD,(2,0),(4,-2),(6,0),(4,2))
            blade(WHITE,(3,0),(4,-1),(5,0),(4,1))
        d.rectangle((a-2,b-2,a+2,b+1), INK)
        for k in (-2,0,2):
            d.line((a+k,b-1,a+k,b+1),EDGE)
            d.point((a+k,b+2),GOLD)
    l,t,r,b = im.getbbox()
    assert l > 0 and t > 0 and r < 48 and b < 48, (i, im.getbbox())
    return im


if __name__ == "__main__":
    folder = Path(__file__).resolve().parents[2] / "assets/characters/formas"
    for armed in (False, True):
        sheet = Image.new("RGBA", (432, 192))
        for i in range(36):
            sheet.paste(cell(i, armed), (48*(i%9), 48*(i//9)))
        sheet.save(folder / ("hexu_inferno.png" if armed else "hexu_inferno_sem_espada.png"))
