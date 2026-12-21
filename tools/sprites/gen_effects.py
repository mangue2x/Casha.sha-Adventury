"""Efeitos de quatro quadros em pixel art."""
import math, random
from PIL import Image, ImageDraw
from pixel_motifs import ELEMENTS, GOLD, STEEL
from sprite_utils import ROOT, save_png, write_json, preview, sheet

EFFECTS={"impacto":GOLD,"cura":ELEMENTS["natureza"],"fumaca":STEEL,
         "brilho_item":ELEMENTS["luz"],**ELEMENTS}

DRAWN=("gelo","eletricidade","caos")


def effect(name,colors,frame):
    b,s,l=colors; im=Image.new("RGBA",(16,16)); d=ImageDraw.Draw(im)
    rng=random.Random(197+list(EFFECTS).index(name))
    def star(x,y,r,col):
        if r<=0: d.point((x,y),fill=col); return
        if r==1:
            d.line((x-1,y,x+1,y),fill=col); d.line((x,y-1,x,y+1),fill=col); return
        d.polygon([(x,y-r),(x+1,y-1),(x+r,y),(x+1,y+1),(x,y+r),
                   (x-1,y+1),(x-r,y),(x-1,y-1)],fill=col)
    if name=="impacto":
        star(8,8,[3,6,5,2][frame],b); star(7,7,[1,3,2,0][frame],l)
        for x,y in [(2,3),(13,2),(14,12),(2,12)]:
            d.point((x,y),fill=l)
    elif name=="cura":
        for i in range(4):
            x=3+i*3; y=14-((frame*3+i*3)%12)
            d.line((x-1,y,x+1,y),fill=b); d.line((x,y-1,x,y+1),fill=l)
        d.arc((2,9,13,15),0,180,fill=s)
    elif name=="fumaca":
        for i in range(5):
            x=4+rng.randrange(8); y=12-((frame*2+i*2)%10)
            r=1+(i%2)
            d.ellipse((x-r,y-r,x+r,y+r),fill=s)
            d.point((x-1,y-1),fill=b)
    elif name=="brilho_item":
        star(8,7,[2,5,4,1][frame],b); star(8,7,[1,3,2,0][frame],l)
        # Faíscas menores piscam alternadas.
        star(3,11,[0,1,1,0][frame],l)
        star(13,3,[1,0,0,1][frame],l)
    elif name=="fogo":
        for i in range(4):
            x=3+i*3; top=3+((frame+i*2)%5)
            d.polygon([(x,top),(x+2,10),(x+1,13),(x-1,12),(x-2,9)],fill=s)
            d.line((x,top+3,x,11),fill=b); d.point((x,10),fill=l)
    elif name=="agua":
        for i in range(3):
            y=4+i*4; x=(frame*2+i*3)%5
            d.line([(1+x,y),(4+x,y-1),(7+x,y),(10+x,y-1),(13+x//2,y)],fill=b)
            d.point((4+x,y-1),fill=l)
    elif name=="natureza":
        for i in range(4):
            x=3+i*3; y=13-((frame+i*2)%6)
            d.polygon([(x,y),(x-2,y-3),(x+1,y-5),(x+2,y-2)],fill=b)
            d.point((x,y-3),fill=l)
    elif name=="sombra":
        for i in range(5):
            x=2+rng.randrange(12); y=2+rng.randrange(12)
            y=(y+frame*2)%14+1
            d.polygon([(x,y-1),(x+1,y),(x,y+1),(x-1,y)],fill=b if i%2 else s)
            d.point((x,y),fill=l)
    elif name=="terra":
        for i in range(4):
            x=2+i*4; y=12-([0,2,3,1][frame]+i%2)
            d.polygon([(x-1,y),(x,y-3),(x+2,y-2),(x+2,y)],fill=b)
            d.point((x,y-2),fill=l)
        d.line((2,14,13,14),fill=s)
    elif name=="ar":
        for i in range(3):
            y=4+i*4; off=(frame+i)%3
            d.line([(1+off,y),(9+off,y),(12+off,y-2),(10+off,y-3)],fill=b)
            d.point((4+off,y),fill=l)
    elif name=="luz":
        star(8,8,[2,5,6,3][frame],b); star(8,8,[1,3,4,1][frame],l)
        for x,y in [(3,3),(13,3),(3,13),(13,13)]: d.point((x,y),fill=l)
    return im


def main():
    out=ROOT/"assets/effects"; out.mkdir(parents=True,exist_ok=True)
    records={}; previews=[]
    for name,colors in EFFECTS.items():
        im=sheet([effect(name,colors,i) for i in range(4)],(16,16),4)
        save_png(im,out/(name+".png")); previews.append((name,im))
        records[name]={"file":name+".png","frames":[[i*16,0,16,16] for i in range(4)],
                       "fps":8,"loop":False}
    # Tiras desenhadas à parte; o gerador só as cataloga.
    for name in DRAWN:
        with Image.open(out/(name+".png")) as im: previews.append((name,im.convert("RGBA")))
        records[name]=dict(records["fogo"],file=name+".png")
    write_json(out/"manifest.json",{"frame_size":[16,16],"effects":records})
    preview(previews,ROOT/"docs/img/efeitos_x4.png",3)


if __name__=="__main__": main()
