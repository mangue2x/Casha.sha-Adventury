"""Nove espíritos elementais. Rode da raiz com Python 3 e Pillow."""
import json
from pathlib import Path
from PIL import Image, ImageDraw
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/primordiais'
INK='#1b1424'
# base, sombra, luz
PALETTES=['ff7843 b93545 ffdf66','71cfff 4165b5 dbffff','e95755 9f3057 fff3ba','7358ad 493570 c9abff','fcca43 b87020 fff6bc','38c6cc 2071ac 9ffff1','b78b70 715259 f4cea0','ffe05d d98133 fffff0','ca60bb 73388b ffbbdb']
SHAPES=[
[(3,10),(3,6),(5,7),(6,4),(9,1),(9,5),(12,4),(11,7),(13,9),(11,12),(5,12)],
[(3,6),(7,1),(12,5),(13,9),(8,13),(4,11)],
[(2,8),(3,5),(6,3),(10,3),(13,6),(13,8)],
[(3,12),(3,7),(5,4),(9,3),(12,6),(12,11),(14,11),(11,13),(8,12),(6,13)],
[(3,10),(4,6),(7,4),(6,2),(10,3),(9,5),(12,6),(12,10),(9,12),(6,12)],
[(3,8),(5,5),(9,4),(12,7),(12,10),(10,12),(5,12)],
[(3,7),(5,4),(10,4),(12,6),(13,10),(11,12),(4,12),(2,10)],
[(7,2),(9,6),(14,6),(11,9),(12,13),(7,11),(3,13),(4,9),(1,6),(6,6)],
[(3,5),(2,2),(6,5),(9,5),(13,2),(12,7),(12,10),(8,13),(4,11)]]
def spirit(k,t):
    a=Image.new('RGBA',(16,16));d=ImageDraw.Draw(a)
    b,s,l=['#'+c for c in PALETTES[k].split()]
    y=[0,-1,0,1,1,-1,0][t]
    def shape(points,color):
        d.polygon(points,color)
    if k in (2,4,6):
        for x,step in [(5,t==1),(10,t==3)]:d.rectangle((x,11,x+1,13-int(step)),s)
    if k in (4,5,6):
        for x,sign in [(4,-1),(11,1)]:
            tip=[7,5,8,10,10,4,7][t]
            shape([(x,8),(x+sign*3,tip),(x+sign*2,11),(x,10)],s)
    if k==2:d.rounded_rectangle((4,7,11,12),2,'#ffe3a1')
    shape(SHAPES[k],b)
    for x in range(15):
        for r in range(14):
            if a.getpixel((x,r))[3] and r>5 and (not a.getpixel((x+1,r))[3] or not a.getpixel((x,r+1))[3]):d.point((x,r),s)
    if k==2:
        for x,r in [(4,6),(7,4),(10,6)]:d.rectangle((x,r,x+1,r+1),l)
    elif k==1:d.polygon([(7,2),(5,6),(9,5)],l)
    elif k==6:d.line([(4,6),(6,5),(8,5)],l);d.line([(10,4),(9,6),(11,7)],s)
    elif k==0:d.polygon([(5,8),(8,5),(8,7),(10,8),(9,11),(6,11)],l)
    elif k==8:d.polygon([(6,6),(8,4),(9,6),(8,7)],l)
    elif k==5:d.ellipse((5,2,7,5),l);d.point((9,3),l)
    else:d.line([(6,6),(7,5)],l)
    eye= l if k in (3,8) else INK
    for x in (6,9):
        r=9 if k==2 else 8
        d.rectangle((x,r,x,r+1),eye);d.point((x-1 if x==6 else x+1,r+2),'#f08aa8')
    if k==4:d.line((7,10,8,10),'#d95341')
    out=Image.new('RGBA',a.size)
    for dx,dy in [(0,-1),(0,1),(-1,0),(1,0)]:out.paste(INK,(dx,y+dy,16+dx,16+y+dy),a)
    out.alpha_composite(a,(0,y))
    d=ImageDraw.Draw(out)
    if t>=4:
        for x,r in [(2,5),(13,3)]:
            z=[0,1,0][t-4];r+=4-t
            d.line((x-z,r,x+z,r),l);d.line((x,r-z,x,r+z),l)
        if t==6:d.line((12,8,15,7),l);d.line((12,9,14,10),b)
    elif t==2:d.point((13,2),l)
    return out
if __name__=='__main__':
    OUT.mkdir(exist_ok=True);meta={};sheet=Image.new('RGB',(7*20,9*19),'#383056')
    for k,e in enumerate(json.loads((ROOT/'data/companions.json').read_text())['entries']):
        n=e['id'];im=Image.new('RGBA',(112,16))
        for t in range(7):
            f=spirit(k,t);im.alpha_composite(f,(16*t,0));sheet.paste(f,(20*t+2,19*k+1),f)
        im.save(OUT/(n+'.png'))
        meta[n]=dict(file=n+'.png',frame_size=[16,16],layers=['corpo','brilho'],palette=PALETTES[k].split(),animations={'andar':dict(columns=[0,1,2,3],fps=8,loop=True),'atacar':dict(columns=[4,5,6],fps=8,loop=False)})
    (OUT/'manifest.json').write_text(json.dumps(dict(sprites=meta),indent=2))
    sheet.resize((560,684),0).save(ROOT/'docs/img/primordiais_x4.png')
