"""Criaturas originais com caminhada e ataque em sete quadros."""
from PIL import Image, ImageColor, ImageDraw
from sprite_utils import ROOT, OUTLINE, save_png, write_json, preview, sheet

PALETTES={
 "slime":("#69ad83","#397a69","#ace0a0"),
 "rato":("#987d83","#66556e","#ccb09f"),
 "morcego":("#8065a1","#514574","#bc94c9"),
 "lobo":("#75899e","#495b76","#b5c6c2"),
 "golem_pedra":("#788693","#495365","#a6b3af"),
 "chefe_obelisco":("#965b75","#593c60","#d18c89"),
}


# Rato e lobo são desenhados pixel a pixel, de perfil, olhando para a direita.
# b base, s sombra, l luz, p rosado, o contorno/olho.
BEASTS={
 "rato":{"body":["................","................","................","................",
   ".........pp.....","........bppb....","....bbb.bbbbb...","...bllbbbbbobb..",
   "...blbbbbbbbbbp.","...bbbbbbbbbss..","...sbbbbbbss....","....ssssss......"],
   "tail":[[(2,10),(1,9),(1,8),(1,7)],[(2,10),(1,10),(0,9),(0,8)]],
   "legs":[(4,"p"),(9,"p")],"leg_top":12,"leg_h":1,"mouth":(12,9)},
 "lobo":{"body":["................","................","..........b.b...","..........bsbb..",
   "..........bbbb..",".........bbbobb.",".........bbbbbbo","....bbbbbbbbll..",
   "...bllbbbbbll...","...bbbbbbbbl....","...bbsssbbbs...."],
   "tail":[[(2,8),(1,8),(2,9),(1,9),(1,10),(1,7)],[(2,8),(1,8),(2,7),(1,7),(1,6),(1,9)]],
   "legs":[(3,"b"),(9,"b")],"leg_top":11,"leg_h":3,"mouth":(13,7)},
}


def beast(kind,frame):
    b,s,l=PALETTES[kind]; spec=BEASTS[kind]
    col={"b":b,"s":s,"l":l,"p":"#d79a9c","o":OUTLINE}
    attack=frame>=4; phase=frame-4 if attack else frame
    fill=Image.new("RGBA",(16,16)); px=fill.load()
    def put(x,y,color):
        if 0<=x<16 and 0<=y<16: px[x,y]=ImageColor.getrgb(color)+(255,)
    dx=[-1,0,0][phase] if attack else 0
    bob=1 if (not attack and phase%2) else 0
    top,height=spec["leg_top"],spec["leg_h"]
    # Pernas de trás em sombra, pernas da frente na cor base.
    stride=[1,0,-1,0][phase] if not attack else [0,1,0][phase]
    for x,c in spec["legs"]:
        for y in range(top,top+height):
            reach=stride if y>=top+height-2 else 0
            put(x+2+dx-reach,y,s)
            put(x+dx+reach,y,col[c])
    for x,y in spec["tail"][phase%2]: put(x,y+bob,"#d79a9c" if kind=="rato" else s)
    for y,row in enumerate(spec["body"]):
        for x,c in enumerate(row):
            if c!=".": put(x+dx,y+bob,col[c])
    if attack and phase==1:
        x,y=spec["mouth"]; put(x,y,"#cf4965"); put(x-1,y,"#cf4965"); put(x,y+1,l); put(x-1,y+1,b)
    out=Image.new("RGBA",(16,16)); po=out.load(); edge=ImageColor.getrgb(OUTLINE)+(255,)
    for y in range(16):
        for x in range(16):
            if px[x,y][3]: po[x,y]=px[x,y]
            elif any(0<=x+i<16 and 0<=y+j<16 and px[x+i,y+j][3] for i,j in ((1,0),(-1,0),(0,1),(0,-1))):
                po[x,y]=edge
    return out


def creature(kind,frame):
    if kind in BEASTS: return beast(kind,frame)
    big=kind in ("golem_pedra","chefe_obelisco"); size=32 if big else 16
    im=Image.new("RGBA",(size,size)); d=ImageDraw.Draw(im); m=2 if big else 1
    b,s,l=PALETTES[kind]; attack=frame>=4; phase=frame-4 if attack else frame
    step=[0,1,0,-1][frame%4]; lunge=[0,1,0][phase] if attack else 0
    def pt(x,y): return (min(size-1,max(0,x*m)),min(size-1,max(0,y*m)))
    def poly(points,col=b):
        d.polygon([pt(x,y) for x,y in points],fill=col,outline=OUTLINE,width=1)
    def ellipse(box,col=b):
        a,c,e,f=box; d.ellipse((*pt(a,c),*pt(e,f)),fill=col,outline=OUTLINE,width=1)
    def line(points,col=l):
        d.line([pt(x,y) for x,y in points],fill=col,width=1)
    def dot(x,y,col): d.point(pt(x,y),fill=col)
    if kind=="slime":
        top=4+(step if not attack else 1-lunge*2)
        poly([(2,12),(3,top+3),(6,top),(10,top),(13,top+3),(14,12),(12,14),(3,14)],s)
        poly([(3,11),(4,top+3),(7,top),(10,top+1),(12,top+4),(11,12),(5,13)])
        line([(5,top+3),(7,top+1),(9,top+1)])
        dot(8,9,OUTLINE); dot(11,9,OUTLINE)
        if attack and phase==1: ellipse((8,10,12,13),s)
    elif kind=="morcego":
        wing=step if not attack else lunge*2
        poly([(7,7),(3,3+wing),(1,4+wing),(0,10),(3,9),(5,12),(8,10)],s)
        poly([(8,7),(12,3+wing),(14,4+wing),(15,10),(12,9),(10,12),(7,10)],s)
        line([(2,7),(4,6),(6,9)]); line([(10,9),(12,6),(14,7)])
        poly([(5,7),(5,4),(7,6),(9,6),(11,4),(11,9),(9,13),(6,12)])
        dot(7,8,"#f2d46e"); dot(9,8,"#f2d46e")
    else:
        boss=kind=="chefe_obelisco"
        lift=[0,-4,1][phase] if attack else step
        bob=1 if not attack and step else 0
        poly([(2,8+bob),(5,6+bob),(10,6+bob),(13,8+bob),(14,12),
              (12,14),(10,12),(9-step,15),(6-step,15),(5,12),(3+step,14),(1,12)],s)
        poly([(5,7+bob),(6,3+bob),(9,2+bob),(11,4+bob),(11,7+bob),(9,9+bob),(6,9+bob)])
        poly([(4,8+bob),(7,7+bob),(10,8+bob),(11,11),(8,13),(5,11)])
        poly([(2,8+lift),(4,8+lift),(5,11+lift),(2,12+lift),(1,10+lift)])
        poly([(11,8-lift),(14,7-lift),(15,10-lift),(13,12-lift),(11,11-lift)])
        line([(6,5),(8,3),(9,4)]); line([(5,9),(7,8)])
        dot(8,6,"#f3d77a"); dot(10,6,"#f3d77a")
        if boss:
            poly([(5,3),(6,0),(8,2),(10,0),(11,4),(8,5)],"#c49a53")
            poly([(7,9),(9,10),(8,12),(6,10)],"#e3a06f")
        # Facetas pequenas no tamanho nativo.
        d.point((size//2-1,size//2+2),fill=l)
    return im


def main():
    out=ROOT/"assets/creatures"; out.mkdir(parents=True,exist_ok=True)
    records={}; previews=[]
    for kind in PALETTES:
        frames=[creature(kind,i) for i in range(7)]; size=frames[0].size
        im=sheet(frames,size,7); save_png(im,out/(kind+".png"))
        records[kind]={"file":kind+".png","frame_size":list(size),
            "animations":{"andar":{"columns":[0,1,2,3],"fps":8,"loop":True},
                          "atacar":{"columns":[4,5,6],"fps":8,"loop":False}}}
        previews.append((kind,im))
    write_json(out/"manifest.json",{"sprites":records})
    preview(previews,ROOT/"docs/img/criaturas_x4.png",2)


if __name__=="__main__": main()
