"""Arte de Eu Vou Contar Pra Minha Mãe. Python 3 + Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
from random import Random
from math import sin, cos, pi
import json,sys
root=Path(__file__).resolve().parents[2]
out=root/'assets/dominios/crianca'
scene=root/'tests/dominio_crianca'
for directory in (out,scene):directory.mkdir(exist_ok=True,parents=True)
ink='#30203e'
paper='#ffefca'
red='#ec4560'
blue='#3265b8'
teal='#179f95'
yellow='#ffbc32'
violet='#8445ac'
pink='#ff8da0'
green='#8aca54'
colors=[red,'#f58124',yellow,green,teal,blue,violet,pink]
assets={}
def new(w=16,h=16,bg=None):
    global im,d
    im=Image.new('RGBA',(w,h),bg)
    d=ImageDraw.Draw(im)
def line(c,*pts,w=1):d.line(pts,c,w)
def oval(x,y,X,Y,c,o=ink,w=1):d.ellipse((x,y,X,Y),c,o,w)
def box(x,y,X,Y,c,o=None):d.rectangle((x,y,X,Y),c,o)
def poly(c,*pts,o=ink):d.polygon(pts,c,o)
def star(x,y,r,c,edge=ink):
    pts=[]
    for j in range(10):
        a=j*pi/5-pi/2
        t=r if j%2==0 else .52*r
        pts.extend([round(x+t*cos(a)),round(y+t*sin(a))])
    poly(c,*pts,o=edge)
def sheet(name,frames,cols=8):
    cols=min(cols,len(frames))
    w,h=frames[0].size
    atlas=Image.new('RGBA',(cols*w,h*((len(frames)+cols-1)//cols)))
    for i,pic in enumerate(frames):atlas.paste(pic,(i%cols*w,i//cols*h))
    atlas.save(out/(name+'.png'))
    assets[name]=frames
def tile(i):
    rng=Random(142+i)
    new(bg=paper)
    line('#c2d6cd',0,12,15,12)
    for _ in range(9):
        x=rng.randrange(16);y=rng.randrange(16)
        line(rng.choice(['#fbe5bd','#fff7db']),x,y,x+rng.randint(0,2),y)
    if i%11==2:star(8,6,4,None,'#e8bb91')
    if i%13==0:line('#b5d2c7',2,9,4,5,6,8,10,4,13,6)
    return im
sheet('piso',[tile(i) for i in range(56)])
sheet('kit_piso',assets['piso'][:9],3)
def crayon(i):
    new()
    c=colors[i]
    poly(c,0,4,10,4,15,8,10,12,0,12)
    box(2,5,9,11,c)
    line('#fff7dc',1,5,9,5);line(ink,1,11,10,11)
    for x in (2,9):line(ink,x,5,x,11)
    line('#fff6dc',4,8,6,6);line('#fff6dc',6,9,7,8)
    return im
sheet('giz',[crayon(i) for i in range(8)])
def mother(f):
    new(64,64)
    hair='#47283a';skin='#f5ad78';light='#ffce94'
    for x in (14,38):
        oval(x,52,x+11,61,skin)
        oval(x-2,57,x+13,62,teal)
        line('#95edd4',x+1,58,x+9,58)
    oval(3,18,60,58,'#aa2a59',ink,2)
    oval(5,19,56,55,red,red)
    for y in range(30,55,7):
        for x in range(10+y%3,55,9):
            if ((x-32)/26)**2+((y-38)/18)**2<.91:oval(x,y,x+2,y+2,'#fff1bc',None)
    poly('#fff5d8',21,28,42,28,48,49,42,53,22,53,16,49)
    line('#e59278',19,47,22,50,42,50,45,47)
    poly(red,32,46,25,40,26,37,29,36,32,39,35,36,38,37,39,40,o=red)
    for flip in (False,True):
        x=50 if flip else 2
        y=15 if 4<=f<=10 else 33
        oval(x,24,x+11,38,'#cd3656')
        oval(x-1,y,x+10,y+11,skin)
        line(light,x+2,y+3,x+6,y+2)
        for j in (3,6):line('#ba6451',x+j,y+7,x+j,y+9)
    oval(22,0,42,14,hair,ink,2)
    line('#a85448',26,5,29,3,35,3)
    box(23,7,40,10,teal,ink)
    oval(12,8,51,32,hair,ink,2)
    oval(15,13,48,33,skin,ink)
    oval(17,15,45,30,light,None)
    poly(hair,15,21,15,14,23,10,38,10,47,14,49,20,41,17,38,14,34,18,24,19,28,15,o=hair)
    for x in (18,34):
        oval(x,19,x+11,26,'#fff3bd',ink)
        line(ink,x+5,21,x+5,24,w=2)
        line(ink,x+1,17 if x==18 else 19,x+9,19 if x==18 else 17,w=2)
        line(pink,x+1,27,x+5,27,w=2)
    line(ink,29,22,34,22)
    oval(29,27,34,31 if f in [0,1,10,11] else 29,ink)
    if f in [0,1,10,11]:line(red,30,30,33,30)
    if f in [1,2,3,12,13,14]:
        h={1:51,2:48,3:56,12:55,13:60,14:62}[f]
        w=64 if f in [1,2] else 58
        frame=Image.new('RGBA',(64,64))
        frame.paste(im.resize((w,h),Image.Resampling.NEAREST),((64-w)//2,64-h))
        return frame
    return im
sheet('mae',[mother(i) for i in range(16)])
def sky(f):
    new(320,52)
    for i,c in enumerate(colors[:7]):
        d.arc((84+i*4,4+i*4,236-i*4,117-i*4),180,360,c,4)
    for x in (0,43,89,190,231,276):
        y=29+round(2*sin((x+f)*pi/4))
        for c,r in [(blue,0),('#fff9e5',2)]:
            for u,v,t in [(9,9,9),(21,4,13),(35,7,10),(44,11,7)]:
                oval(x+u-t+r,y+v-t+r,x+u+t-r,y+v+t-r,c,None)
            box(x+8,y+7,x+44,y+17-r,c)
        for j in (16,26):line(ink,x+j,y+6,x+j,y+8)
        line(red,x+18,y+11,x+21,y+13,x+24,y+11)
    for j in range(12):
        a=(j+f/8)*pi/6
        line('#e88325',48+round(17*cos(a)),19+round(17*sin(a)),48+round(21*cos(a)),19+round(21*sin(a)),w=2)
    oval(33,4,63,34,yellow,'#ef7628',2)
    for x in (42,53):
        line(ink,x,15,x,18,w=2);line(red,x-2,21,x+1,21)
    line(ink,44,23,47,25,50,25,52,23)
    return im
sheet('ceu',[sky(f) for f in range(8)])
def prop(name,f):
    new(32,32)
    k=f%3
    if name=='casa':
        box(5,12,27,30,yellow,blue)
        box(9,17,14,23,'#d5fbf3',blue)
        box(18,17,24,30,red,ink)
        poly(red,0,15,15,1,31,15,o=ink)
        line(pink,6,12,15,4,22,11,w=2)
        oval(20,23,21,24,yellow,None)
    if name=='flor':
        line(teal,16,30,16+k,9,w=2)
        poly(green,15,27,6,24,4,19,12,20,16,24,o=teal)
        for j in range(6):
            x=round(16+k+7*cos(j*pi/3));y=round(11+7*sin(j*pi/3))
            oval(x-4,y-4,x+4,y+4,pink,red)
        oval(11+k,6,21+k,16,yellow,ink)
        for x in (14,18):line(ink,x+k,10,x+k,11)
        line(ink,15+k,13,17+k,13)
    if name=='bicho':
        for x in (6,20):
            line(violet,x,14,x-3,5+k,w=2);star(x-3,4+k,3,yellow)
            line(violet,x+2,23,x+1,28+k,x+6,28+k,w=2)
        oval(2,8,28,26,'#9ee2c4',teal,2)
        for x in (6,16):
            oval(x,10,x+7,18,'white',ink);box(x+2+k,13,x+3+k,16,ink)
        line(ink,10,20,13,22,18,22,21,20)
    if name=='pipa':
        line(violet,12,18,18,22,13,27,17,31)
        poly(yellow,15,0,27,9,12,22,4,6)
        poly(red,15,0,13,8,4,6)
        poly(teal,13,8,27,9,12,22)
        for y in (24,29):line(pink,11,y,18,y+1,w=2)
    if name=='esfera':
        c=colors[f]
        oval(11,11,20,20,c,ink)
        line('#fffef4',13,14,15,12,16,12)
        line(ink,15,18,17,18,18,17)
    if name=='aura':
        for j in range(6):
            a=(j+f/8)*pi/3
            star(round(16+12*cos(a)),round(16+10*sin(a)),2+(j+f)%2,colors[j],colors[j])
    if name=='impacto':
        for j in range(8):
            a=pi*j/4
            r=4+f
            star(round(16+r*cos(a)),round(16+r*sin(a)),3 if f<5 else 2,colors[j],None)
    return im
for name in ['casa','flor','bicho','pipa','esfera','aura','impacto']:
    sheet(name,[prop(name,f) for f in range(1 if name in ('casa','pipa') else 8)])
hero=Image.open(root/'assets/characters/crianca.png').convert('RGBA')
assets['heroi']=[hero.crop((0,0,16,16))]
def layout(t):
    f=t%16
    for y in range(12):
        for x in range(20):yield 'piso',(x*5+y*13)%56,x*16,y*16
    yield 'ceu',t%8,0,0
    for i in range(20):yield 'giz',i%8,i*16,176
    for i in range(8):
        for x in (0,304):yield 'giz',(i+3)%8,x,45+i*16
    for x,y in [(14,37),(265,135),(25,129),(270,39)]:yield 'casa',0,x,y
    for x,y in [(38,48),(7,84),(48,144),(248,141),(284,94),(252,50)]:
        yield 'flor',(x+t)%8,x,y
    for x,y in [(30,90),(265,75),(79,142)]:yield 'bicho',(x+t)%8,x,y
    for x in (71,224):yield 'pipa',0,x,25+round(4*sin(t*pi/8))
    h=round(35*max(0,1-((f-7.5)/4.5)**2))
    yield 'mae',f,128,51-h
    if f in (12,13,14,15,0,1):
        for x in (113,174):yield 'impacto',(f-12)%16,x,97
    for j in range(3):
        age=t-12-j*16
        if age<0:continue
        for i in range(12):
            a=pi*i/6+j*.19
            dist=min(1,age/14)
            x=144+round((76+14*j)*cos(a)*dist)
            y=89+round((44+6*j)*sin(a)*dist)
            yield 'esfera',(i+j*3)%8,x,y
    yield 'aura',t%8,103,103
    yield 'heroi',0,111,111
frames=[]
for t in range(48):
    frame=[]
    for key,i,x,y in layout(t):
        w,h=assets[key][0].size
        frame.append([key,i,x,y,w,h])
    frames.append(frame)
# Dados fixos das bordas e do piso só aparecem uma vez.
fixed=[row for row in frames[0] if row[0] in ('piso','giz')]
motion=[[r for r in fr if r[0] not in ('piso','giz')] for fr in frames]
(scene/'sala.json').write_text(json.dumps([fixed,motion],separators=(',',':'))+'\n')
if len(sys.argv)>1:
    dest=Path(sys.argv[1]);dest.mkdir(exist_ok=True,parents=True)
    seq=[]
    for fr in motion:
        pic=Image.new('RGBA',(320,192),paper)
        for key,i,x,y,w,h in fixed+fr:pic.alpha_composite(assets[key][i],(x,y))
        seq.append(pic.resize((960,576),Image.Resampling.NEAREST).convert('RGB'))
    seq[39].save(dest/'Crianca.png')
    seq[0].save(dest/'Crianca.gif',save_all=True,append_images=seq[1:],duration=[120,130]*24,loop=0,disposal=2)
print(len(assets)-1,'folhas',sum(len(a) for a in assets.values())-1,'quadros')
