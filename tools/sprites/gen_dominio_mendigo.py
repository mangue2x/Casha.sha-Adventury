"""Feijão com Farinha. Execute na raiz do jogo com Python 3 e Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
import random, math, sys

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/dominios/mendigo'
OUT.mkdir(parents=True, exist_ok=True)
K='#1b1424'
P=[K,'#292539','#39364a','#4f5060','#777882','#b2b5ad','#ede9cc',
   '#512b32','#893e31','#bf5e34','#f39243','#ffcf59','#fff0a3',
   '#184339','#298650','#77d937','#c4ff49','#f4ffb5','#de4736','#91e5d1']
assets={}
def start(w=16,h=16):
    global im,d
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
def b(x,y,X,Y,c):
    d.rectangle((x,y,X,Y),P[c])
def line(c,*coords):
    d.line(coords,P[c])
def dot(x,y,c):
    d.point((x,y),P[c])
def rect(x,y,X,Y,c,hi):
    b(x,y,X,Y,0);b(x+1,y+1,X-1,Y-1,c)
    line(hi,x+1,Y-2,x+1,y+1,X-2,y+1)
def save(name,frames,cols=0):
    w,h=frames[0].size
    cols=cols or len(frames)
    sheet=Image.new('RGBA',(w*cols,h*((len(frames)+cols-1)//cols)))
    for i,f in enumerate(frames):
        sheet.paste(f,(w*(i%cols),h*(i//cols)))
    sheet.save(OUT/(name+'.png'))
    assets[name]=frames
def band(x,y,w):
    for j in range(4):
        for i in range(w):
            dot(x+i,y+j,(11 if j==0 else 10) if (i+j)%8<4 else 0)
def drum(x,y):
    rect(x,y,x+10,y+13,8,10)
    for j in (1,10):
        b(x,y+j,x+10,y+j+1,0);line(4,x+1,y+j,x+9,y+j)
    b(x+3,y+4,x+7,y+8,11);line(0,x+5,y+4,x+5,y+6);dot(x+5,y+8,0)
def tire(x,y):
    for i,c in enumerate((0,2,3,0,1)):
        d.ellipse((x+i,y+i,x+10-i,y+10-i),P[c])
    line(4,x+2,y+3,x+4,y+1)
def tile(i):
    start()
    rng=random.Random(123+i)
    b(0,0,15,15,1);b(0,0,14,14,2)
    line(3,0,13,0,0,13,0)
    for x in (2,12):
        for y in (2,12):
            dot(x,y,1);dot(x,y+1,3)
    for _ in range(3):
        x=rng.randrange(2,13);y=rng.randrange(3,13)
        line(rng.choice([1,3]),x,y,x+1,y)
    if i%9==4:
        b(3,3,11,11,1)
        for y in range(4,12,2):
            line(3,3,y,11,y)
    if i%7==2:
        for x,y in [(0,8),(1,7),(1,9),(2,9),(2,10),(3,9),(1,11),(0,12),(3,12),(4,11)]:
            dot(x,y,7)
    if i%4:
        for x in range(16):
            for y in range(16):
                if im.getpixel((x,y))==(79,80,96,255):
                    d.point((x,y),'#424052')
    return im
save('piso',[tile(i) for i in range(56)],8)
save('kit_piso',assets['piso'][:9],3)
for i,name in enumerate(['parede_frente','parede_frente_2','parede_topo','parede_topo_2','parede_secreta']):
    start();b(0,0,15,15,0)
    if i<2 or i==4:
        for x in range(0,16,4):
            b(x,0,x+2,14,7);line(8,x,3,x,12)
        for y in (3,11):
            b(0,y,15,y+2,1);line(4,0,y,15,y)
        if i==1:
            rect(2,0,13,15,2,4);band(3,5,10)
            for x in (4,11):dot(x,2,5);dot(x,12,4)
        if i==4:line(15,8,5,7,7,9,8,7,10)
    else:
        rect(-1,0,16,15,3,5);rect(1,2,14,12,2,4)
        if i==2:band(0,6,16)
        else:
            for x in range(3,14,3):b(x,4,x+1,10,1)
        for x in (2,13):dot(x,13,5)
    save(name,[im])
for name in ['sucata','barris','tv','vazamento','fumaca','rato','ima','placa','portao']:
    frames=[]
    for f in range(8):
        start(48 if name in ['ima','placa','portao'] else 32,48 if name in ['ima','portao'] else 32)
        if name=='sucata':
            tire(4,5);rect(11,7,26,25,8,9);rect(1,14,18,26,3,5)
            for j in range(4):line(1,5,17+2*j,14,17+2*j)
            band(16,13,12);drum(20,17);tire(9,20)
            line(0,0,29,20,11);line(5,0,28,20,10)
            dot(25,10,11 if f==1 else 9)
        if name=='barris':
            drum(10,3);drum(4,15);drum(16,16)
            b(7,15,13,16,15);line(16,9,16,9,18+f%4)
        if name=='tv':
            line(4,7,3,14,10,21,1);rect(1,9,30,28,3,5)
            rect(3,11,23,26,13,0);b(6,13,21,23,14)
            for y in range(13,24,3):line(13,6,y,21,y)
            if f not in (2,6):
                for x in (9,17):b(x,15,x+1,17,16)
                line(16,10,20,12,22,15,22,17,20)
            else:
                for j in range(8):line(15,6,13+j,9+(j*f)%12,13+j)
            b(26,14,27,16,11);dot(26,23,16)
            for x in (5,24):b(x,29,x+3,30,0)
        if name=='vazamento':
            for x,y,w,h in [(1,15,22,10),(12,11,18,11),(8,20,20,7)]:
                for j,c in enumerate((13,14,15)):
                    d.ellipse((x+j,y+j,x+w-j,y+h-j),P[c])
            for j in range(4):
                x=6+j*6;y=18+(j*5)%6-(f+j*3)%8
                d.ellipse((x,y,x+2,y+2),P[16]);dot(x+1,y,17)
            line(16,6,20,10,20);line(16,17,24,22,24)
        if name=='fumaca':
            for j in range(6):
                y=(f*2+j*5)%29;x=11+round(4*math.sin(y*.3))+j%3
                r=2+y//7;d.ellipse((x-r,30-y-r,x+r,30-y+r),P[2+j%2])
        if name=='rato':
            y=20+f%2;line(9,0,y-2,3,y,9,y-2)
            rect(8,y-6,22,y+1,3,4);b(20,y-4,25,y,3);dot(26,y,10)
            b(18,y-8,20,y-5,8);dot(22,y-3,16)
            for x in (11,20):line(0,x,y+1,x+f%3-1,y+2)
        if name=='ima':
            x=24+round(4*math.sin(f*.785));y=25+round(4*math.cos(f*.785))
            for j in (-1,1):
                line(0,24+j*3,0,x+j*2,y);line(4,25+j*3,0,x+1+j*2,y)
                rect(x+j*8-3,y,x+j*8+3,y+13,18,10)
                b(x+j*8-2,y+10,x+j*8+2,y+12,5)
            rect(x-11,y-3,x+11,y+5,9,11);band(x-9,y-2,19)
            for j in range(4):
                xx=x-9+j*5;yy=y+16+(f+j)%3
                line(5,xx,yy,xx+3,yy-1)
        if name=='placa':
            rect(0,4,47,28,7,9);rect(2,6,45,26,1,2)
            band(4,8,8);band(36,8,8);band(4,21,8);band(36,21,8)
            for j in range(3):
                a=j*math.pi*2/3
                d.pieslice((15,7,33,25),j*120+30,j*120+90,P[16 if f!=6 else 14])
            d.ellipse((21,13,27,19),P[1]);d.ellipse((23,15,25,17),P[16])
        if name=='portao':
            rect(0,5,47,47,2,4);b(6,10,41,47,0)
            for x in (1,41):
                rect(x,7,x+5,47,8,10)
                for y in (13,33):b(x+1,y,x+4,y+3,3)
            for y in range(12,42,4):line(2,8,y,39,y)
            band(6,5,36);band(7,41,34)
            for x in (10,35):
                b(x,1,x+3,4,16 if f%4 else 13)
        frames.append(im)
    save(name,frames)
for name in ['robo_tv','robo_lata','robo_pneu','entulho','impacto','alvo','aura','parafuso','icone']:
    frames=[]
    for f in range(8):
        start()
        y=f//2%2
        if name.startswith('robo'):
            for x in (3,10):
                rect(x,11,x+3,14+(f+x)%2,3,4)
            rect(3,7+y,12,12+y,3,5)
            if name=='robo_tv':
                line(5,4,0,7,3,10,0)
                rect(1,2+y,14,10+y,3,5);b(3,4+y,11,8+y,0)
                for x in (5,9):b(x,5+y,x,6+y+(f!=6),16)
                dot(13,5+y,10);line(11,6,11+y,9,11+y)
            elif name=='robo_lata':
                rect(3,1+y,12,12+y,8,10)
                for j in (2,10):b(2,j+y,13,j+y+1,0);line(5,3,j+y,12,j+y)
                b(4,5+y,11,7+y,0);b(6+f%3,5+y,7+f%3,6+y,12)
                for x in (0,13):rect(x,8-y,x+2,11-y,9,11)
            else:
                tire(2,2+y);rect(3,5+y,12,9+y,0,0)
                for x in (5,9):b(x,7+y,x+1,7+y,19)
                for j in range(4):dot(4+(j*2+f)%8,4+y,4)
                for x in (0,13):b(x,7,x+1,10,4)
            if f==7:line(12,11,2,14,0)
        if name=='entulho':
            if f%3==0:tire(2,2)
            elif f%3==1:
                rect(1,4,14,11,8,10);band(3,6,10)
            else:drum(2,1)
            im=im.rotate(45*(f%4),resample=Image.Resampling.NEAREST)
        if name=='impacto':
            for j in range(8):
                a=j*math.pi/4
                x=round(7+f*math.cos(a));yy=round(7+f*math.sin(a))
                b(x,yy,x+int(f<5),yy+int(f<4),[12,11,10,9][f//2])
        if name=='alvo':
            d.ellipse((0,3,15,12),outline=P[18 if y else 10])
            line(11,5,6,10,9);line(11,5,9,10,6)
        if name=='aura':
            d.ellipse((0,10,15,15),outline=P[15])
            for j in range(8):
                x=(j*7+f)%16;yy=13-(f+j*3)%12
                line(16 if j%2 else 14,x,yy,x,yy+1)
        if name=='parafuso':
            line(3,1,10,12,6);line(16,1,9,12,5);rect(9,4,13,8,4,6)
            dot(3,5+y,16);dot(6,11-y,15)
        if name=='icone':
            rect(0,0,15,15,1,8);band(2,10,12)
            rect(3,4,12,11,3,5);b(5,6,10,9,0)
            for x in (6,9):b(x,7,x,8,16 if f!=6 else 14)
            line(5,5,2,7,4,10,1)
        frames.append(im)
    save(name,frames)

def layout(f):
    for y in range(12):
        for x in range(20):
            i=(x*13+y*29+x*y*3)%56
            if y in (0,11) or x in (0,19):
                yield ('parede_topo' if i%5==0 else 'parede_topo_2',0,x*16,y*16)
            elif y==1:
                yield ('parede_frente_2' if x%4==0 else 'parede_frente',0,x*16,16)
            else:yield ('piso',i,x*16,y*16)
    yield ('portao',f,136,0)
    for x in [19,51,239,266]:yield ('fumaca',f+x,x,4)
    for x in (0,32,76,206,256,288):yield ('sucata',f,x,14)
    for x in (0,284):
        for j in range(3):yield ('sucata',f+j,x+j%2*5,70+j*32)
    for x,y in [(29,38),(256,36),(35,143),(252,139),(116,154)]:
        yield ('vazamento',f+x,x,y)
    for x,y in [(8,44),(268,48),(28,126),(267,126),(72,155)]:yield ('barris',f,x,y)
    for x,y in [(48,17),(232,22),(16,101),(269,87)]:yield ('tv',f+x,x,y)
    for x in (70,202):yield ('ima',f,x,8)
    yield ('placa',f,136,-3)
    yield ('rato',f,53+f*3,111)
    yield ('alvo',f,212,115)
    yield ('entulho',1,212,47+(f%8)*9)
    yield ('impacto',f,92,85)
    yield ('aura',f,152,91)
    yield ('heroi',0,152,90)
    for j,(x,y) in enumerate([(122,78),(183,88),(138,117)]):
        yield (['robo_tv','robo_lata','robo_pneu'][j],f+j,x,y)
    yield ('parafuso',f,180+f*5,78-f*2)
hero=Image.open(ROOT/'assets/characters/mendigo.png').convert('RGBA')
assets['heroi']=[hero.crop((0,0,16,16))]
if len(sys.argv)>1:
    dest=Path(sys.argv[1]);dest.mkdir(exist_ok=True,parents=True)
    seq=[]
    for f in range(8):
        screen=Image.new('RGBA',(320,192),K)
        for name,i,x,y in layout(f):
            frames=assets[name]
            screen.alpha_composite(frames[i%len(frames)],(x,y))
        seq.append(screen.resize((960,576),Image.Resampling.NEAREST).convert('RGB'))
    seq[2].save(dest/'Lixao.png')
    seq[0].save(dest/'Lixao.gif',save_all=True,append_images=seq[1:],duration=140,loop=0)
    # A cena de demonstração usa os mesmos quadros e as texturas reais do Godot.
    import json
    preview=ROOT/'tests'/'dominio_mendigo'
    preview.mkdir(exist_ok=True)
    rows=list(zip(*(layout(f) for f in range(8))))
    data=[(row[0][0],assets[row[0][0]][0].size,len(assets[row[0][0]]),
           [list(q[1:]) for q in row] if len(set(row))>1 else [row[0][1:]]) for row in rows]
    (preview/'sala.json').write_text(json.dumps(data, separators=(',',':'))+'\n')
print(len(assets)-1,'folhas',sum(map(len,assets.values()))-1,'quadros')
