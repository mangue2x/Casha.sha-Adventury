"""Arte da Fusão Alcoólica: 34 armas (mão, ataque e projéteis), materiais e ícones de habilidade.

Uso: python tools/sprites/gen_fusao.py. O desenho é em texto, um caractere por pixel, aponta
para a direita e tem até 14 pixels de lado; o contorno sai sozinho.
"""
import math
from PIL import Image
from sprite_utils import ROOT, save_png, preview
from fusao_desenhos import COLORS, WEAPONS, SHOTS, MATERIALS, SKILLS
from golpe_desenhos import W as MELEE

ANGLES=[0,-30,-70,-95,-50,0,42,60,52,32,12,0]
THRUST=[0,-1,-2,-2,1,5,4,2,1,0,0,0]
OUT=ROOT/"assets"


def ink(ch):
    return tuple(bytes.fromhex(COLORS[ch]))+(255,)


def outline(im):
    a=im.getchannel("A").load(); out=im.copy(); p=out.load()
    for y in range(im.height):
        for x in range(im.width):
            if not a[x,y] and any(0<=x+i<im.width and 0<=y+j<im.height and a[x+i,y+j]
                                  for i,j in ((1,0),(-1,0),(0,1),(0,-1))): p[x,y]=ink("O")
    return out


def draw(rows, left=1, top=None, edge=True, swap=""):
    """Desenho em 16x16. Sem `top`, fica no meio. `swap` troca letras aos pares, para animar."""
    pairs={a:b for x,y in zip(swap[::2],swap[1::2]) for a,b in ((x,y),(y,x))}
    im=Image.new("RGBA",(16,16)); wide=max(map(len,rows))
    if top is None: left,top=(16-wide)//2,(16-len(rows))//2
    for y,row in enumerate(rows):
        for x,ch in enumerate(row):
            if ch!=".": im.putpixel((x+left,y+top),ink(pairs.get(ch,ch)))
    return outline(im) if edge else im


def held(d, swap=""):
    return draw(d["art"],1,7-d["mid"],swap=swap)


def attack(d):
    """12 quadros de 32x32, com o cabo em (10, 16) e o golpe no quadro 5."""
    sheet=Image.new("RGBA",(384,32)); rest=held(d); tip=rest.getbbox()[2]-3
    main,pale=ink(d["trail"][0]),ink(d["trail"][1])
    for f in range(12):
        im=Image.new("RGBA",(32,32)); p=im.load()
        def dot(x,y,c):
            x,y=round(x),round(y)
            if 0<=x<32 and 0<=y<32: p[x,y]=c
        move=d["move"]; turn=math.radians(ANGLES[f]) if move=="corte" else 0
        shift=THRUST[f] if move in ("estocada","chicote") else -1 if move=="tiro" and f==5 else 0
        long=[1,1,.8,.7,1.1,1.5,1.4,1.2,1,1,1,1][f] if move=="chicote" else 1
        if move=="corte" and 4<=f<=8:
            start=-1.9 if f==4 else math.radians(ANGLES[max(3,f-2)]); a=start
            while a<=turn:
                fresh=a>turn-.6 and f<8
                for r in (tip-1,tip,tip+1): dot(10+math.cos(a)*r,16+math.sin(a)*r,(pale if r==tip else main) if fresh else ink("s"))
                a+=.04
        if move in ("estocada","chicote") and f in (5,6):
            for y in (12,20):
                for x in range(13,25-(f-5)*3): dot(x,y,pale if x>20 else main)
            if f==5:
                for x,y in ((11+tip+shift,13),(12+tip+shift,16),(11+tip+shift,19)): dot(x,y,pale)
        base=held(d,d["swap"]) if d.get("swap") and f%2 else rest
        for y in range(32):
            for x in range(32):
                dx,dy=(x-10-shift)/long,y-16
                sx=math.floor(dx*math.cos(turn)+dy*math.sin(turn)+2.5); sy=math.floor(-dx*math.sin(turn)+dy*math.cos(turn)+7.5)
                if 0<=sx<16 and 0<=sy<16 and base.getpixel((sx,sy))[3]: p[x,y]=base.getpixel((sx,sy))
        if move=="magia" and f in (1,2,3):                       # a energia junta antes do disparo
            for k in range(5):
                a=k*1.26+f*.9; dot(6+tip+math.cos(a)*(10-f*2),16+math.sin(a)*(10-f*2),pale if k%2 else main)
        if move in ("tiro","magia") and 4<=f<=6:
            r=f-3; ends=[(1,0),(0,1),(0,-1),(.7,.7),(.7,-.7)]
            for k in range(r*2+1):
                for a,b in ends: dot(11+tip+a*k,16+b*k,pale if k<r else main)
        sheet.paste(im,(f*32,0))
    return sheet


def shot(d):
    """6 quadros de 16x16. O rastro fica atrás do projétil, à esquerda."""
    sheet=Image.new("RGBA",(96,16))
    for f in range(6):
        im=draw(d["art"][f%len(d["art"])],edge=d.get("edge",True)); left=im.getbbox()[0]
        for k,ch in enumerate(d.get("tail","")):
            x,y=left-1-(f*2+k*3)%5,8+[-3,2,-1,3][(k+f)%4]
            if x>=0 and not im.getpixel((x,y))[3]: im.putpixel((x,y),ink(ch))
        sheet.paste(im,(f*16,0))
    return sheet


def main():
    shown=[]
    for name,d in WEAPONS.items():
        if name in MELEE: continue                               # corpo a corpo: gen_golpe.py
        save_png(held(d),OUT/f"weapons/mao/{name}.png"); save_png(attack(d),OUT/f"weapons/ataque/{name}.png")
        shown.append((name,held(d)))
    for name,d in SHOTS.items(): save_png(shot(d),OUT/f"weapons/projeteis/{name}.png")
    preview(shown,ROOT/"docs/img/armas_fusao_x4.png",9)
    for folder,group,sheet in (("materials",MATERIALS,"materiais_x4"),("weapons/habilidades",SKILLS,"habilidades_armas_x4")):
        icons=[(name,draw(rows)) for name,rows in group.items()]
        for name,im in icons: save_png(im,OUT/folder/f"{name}.png")
        if icons: preview(icons,ROOT/f"docs/img/{sheet}.png",9)


if __name__=="__main__": main()
