"""Peças de Jangamarelo desenhadas do zero, com 2 pontos por pixel do mapa (a medida dos
personagens), contorno de 1 ponto e três tons por cor. Usadas por gen_jangamarelo.py."""
import math,random
from pathlib import Path
from PIL import Image,ImageDraw,ImageChops
G=str(Path(__file__).resolve().parents[2]/'assets')+'/'
INK='#231a30'; rd=random.Random(7)
def nova(w,h): im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im); d.fontmode='1'; return im,d
def contorno(im,cor=INK):
    a=im.getchannel('A'); m=a.copy()
    for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
        z=Image.new('L',a.size); z.paste(a,(dx,dy)); m=ImageChops.lighter(m,z)
    o=Image.new('RGBA',im.size); o.paste(Image.new('RGBA',im.size,cor),(0,0),m); o.alpha_composite(im); return o
# ---- coqueiro
V=dict(l='#8ed04f',m='#4aa648',d='#2b7a45',e='#1d5539')
def folha(im,cx,cy,dx,dy,cai,larg,tras=False):
    p,d=nova(*im.size); n=int(math.hypot(dx,dy)+cai); lado=1 if dx>=0 else -1
    C=(V['d'],V['e'],V['m']) if tras else (V['m'],V['d'],V['l'])
    pts=[]
    for i in range(n+1):
        t=i/n; pts.append((cx+dx*t, cy+dy*t*(2-t)*1.0+cai*t*t))
    for i,(x,y) in enumerate(pts):
        t=i/n; w=larg*math.sin(math.pi*min(1,(t*.86+.12)))**.8
        dente=(i%6)/6                                        # recorte da folha: dentes de 6 pontos
        baixo=w*(1-.42*dente); cima=w*.42*(1-.5*((i+3)%6)/6)
        tx=lado*baixo*.35
        d.line((x,y,x+tx,y+baixo),fill=C[1],width=2); d.line((x,y,x+tx*.5,y+baixo*.55),fill=C[0],width=2)
        d.line((x,y,x+lado*2,y-cima),fill=C[0],width=2)
    d.line(pts,fill=C[2],width=2)
    im.alpha_composite(contorno(p))
def coqueiro(alt=150,curva=10):
    W,H=170,alt+50; im,_=nova(W,H); cx,cy=W//2,52; bx=cx-curva; by=H-4
    t,d=nova(W,H)
    for y in range(cy,by+1):
        k=(y-cy)/(by-cy); x=cx+(bx-cx)*k*k; w=4.5+2.2*k+(3*max(0,(k-.93)/.07))
        d.line((x-w,y,x+w,y),fill='#a9703f'); d.line((x-w,y,x-w*.35,y),fill='#d09a5b'); d.line((x+w*.35,y,x+w,y),fill='#7b4a31')
        if (y-cy)%8==0: d.line((x-w,y,x+w,y),fill='#5e3627')
        if (y-cy)%8==1: d.line((x-w,y,x+w*.2,y),fill='#e0b172')
    im.alpha_composite(contorno(t))
    for a in ((-34,-30,14,11),(32,-32,14,11),(4,-42,6,10)): folha(im,cx,cy,*a,tras=True)
    for a in ((-66,-20,34,15),(66,-22,32,15),(-44,-4,50,13),(46,-4,52,13),(-20,-38,8,11),(22,-38,10,11)): folha(im,cx,cy,*a)
    for x,y in ((-8,4),(7,3),(0,10)):
        c,d=nova(W,H); d.ellipse((cx+x-6,cy+y-6,cx+x+6,cy+y+6),fill='#c98a3c'); d.ellipse((cx+x-5,cy+y-6,cx+x+2,cy+y+1),fill='#eab557'); d.point((cx+x-3,cy+y-4),fill='#fff0c0'); im.alpha_composite(contorno(c))
    return im
# ---- pedra lavrada
P=dict(l='#fbf0d6',m='#ead6b0',d='#c9ad84',e='#9c7f61')
def bloco(d,x0,y0,x1,y1,c=P):
    d.rectangle((x0,y0,x1,y1),fill=INK); d.rectangle((x0+1,y0+1,x1-1,y1-1),fill=c['m'])
    d.line((x0+1,y0+1,x1-1,y0+1),fill=c['l']); d.line((x0+1,y0+1,x0+1,y1-1),fill=c['l'])
    d.line((x0+1,y1-1,x1-1,y1-1),fill=c['d']); d.line((x1-1,y0+2,x1-1,y1-1),fill=c['d'])
def pilar(d,x,y0,y1,w,c=P):
    d.rectangle((x,y0,x+w,y1),fill=INK); d.rectangle((x+1,y0,x+w-1,y1),fill=c['m']); d.rectangle((x+1,y0,x+4,y1),fill=c['l']); d.rectangle((x+w-5,y0,x+w-1,y1),fill=c['d'])
    for y in range(y0+16,y1-4,18): d.line((x+1,y,x+w-1,y),fill=c['e'])
def arco(d,cx,cy,r0,r1,n,c=P):
    d.pieslice((cx-r1,cy-r1,cx+r1,cy+r1),180,360,fill=INK)
    for i in range(n):
        a0=180+180*i/n; a1=180+180*(i+1)/n
        d.pieslice((cx-r1+1,cy-r1+1,cx+r1-1,cy+r1-1),a0,a1,fill=c['m'] if i%2 else c['l'])
        a=math.radians(a0); d.line((cx+r0*math.cos(a),cy+r0*math.sin(a),cx+(r1-1)*math.cos(a),cy+(r1-1)*math.sin(a)),fill=c['e'])
def garrafa(d,x,y,w,h,c):
    l,m,e=c; g=max(2,w//4); o=y-h
    d.rectangle((x-g-1,o-1,x+g+1,o+h//3+2),fill=INK); d.rounded_rectangle((x-w//2-1,o+h//3-1,x+w//2+1,y+1),4,fill=INK)
    d.rectangle((x-g,o,x+g,o+h//3+3),fill=m); d.rounded_rectangle((x-w//2,o+h//3,x+w//2,y),3,fill=m)
    d.rectangle((x+w//2-3,o+h//3+4,x+w//2,y-1),fill=e); d.rectangle((x-w//2+2,o+h//3+4,x-w//2+3,y-4),fill=l); d.rectangle((x-g,o,x+g,o+4),fill='#b93b32')
    if w>9: d.rectangle((x-w//2+1,y-h//3-2,x+w//2-1,y-6),fill='#fff3cf'); d.line((x-w//4,y-h//3+2,x+w//4,y-h//3+2),fill='#b93b32')
def altar():
    W,H=172,216; im,d=nova(W,H); cx=W//2; cy=92; r=58; dg=dict(l='#ffe680',m='#f6b93a',d='#cf8425',e='#9a5a22')
    # raios da coroa
    s,q=nova(W,H)
    for i in range(12):
        a=math.radians(30*i-90); R=24 if i%2==0 else 17
        q.polygon([(cx+R*math.cos(a),26+R*math.sin(a)),(cx+9*math.cos(a+.45),26+9*math.sin(a+.45)),(cx+9*math.cos(a-.45),26+9*math.sin(a-.45))],fill=dg['m'] if i%2 else dg['l'])
    q.ellipse((cx-11,15,cx+11,37),fill=INK); q.ellipse((cx-10,16,cx+10,36),fill=dg['m']); q.ellipse((cx-8,17,cx+5,31),fill=dg['l'])
    arco(d,cx,cy,r-13,r+13,13); d.pieslice((cx-r+1,cy-r+1,cx+r-1,cy+r-1),180,360,fill=INK); d.pieslice((cx-r+2,cy-r+2,cx+r-2,cy+r-2),180,360,fill=dg['m']); d.pieslice((cx-r+2,cy-r+4,cx+r-2,cy+r-2),180,360,fill=dg['d'])
    d.pieslice((cx-r+6,cy-r+6,cx+r-6,cy+r-6),180,360,fill=INK); d.rectangle((cx-r+6,cy,cx+r-6,176),fill=INK)
    d.pieslice((cx-r+7,cy-r+7,cx+r-7,cy+r-7),180,360,fill='#1c2f63'); d.rectangle((cx-r+7,cy,cx+r-7,175),fill='#1c2f63')
    d.pieslice((cx-r+13,cy-r+17,cx+r-13,cy+r-17),180,360,fill='#2b4a8f'); d.rectangle((cx-r+13,cy,cx+r-13,126),fill='#2b4a8f')
    for x,y in ((-32,62),(-20,52),(24,54),(34,68),(-38,82),(38,88)): d.point((cx+x,y),fill='#ffe680'); d.point((cx+x+1,y),fill='#ffe680')
    A=('#ffe680','#f0a02e','#b8641f'); B=('#b9e38a','#4f9a4c','#2b6a45')
    garrafa(d,cx,126,20,66,A); garrafa(d,cx-23,126,13,44,B); garrafa(d,cx+23,126,13,46,('#ff9d7a','#cf4a3a','#8e2c35'))
    for x in (-39,39): d.rectangle((cx+x-3,110,cx+x+3,126),fill=INK); d.rectangle((cx+x-2,111,cx+x+2,126),fill='#fff3cf'); d.polygon([(cx+x-2,109),(cx+x,102),(cx+x+2,109)],fill='#ffb13a'); d.point((cx+x,107),fill='#fff3cf')
    bloco(d,cx-r+5,126,cx+r-5,136,dg)
    for x in (-31,0,31):      # barris deitados embaixo
        d.ellipse((cx+x-14,142,cx+x+14,170),fill=INK); d.ellipse((cx+x-13,143,cx+x+13,169),fill='#8a5a3a'); d.ellipse((cx+x-10,146,cx+x+10,166),fill='#b97b4a')
        for k in (-5,0,5): d.line((cx+x+k,148,cx+x+k,164),fill='#8a5a3a')
        d.rectangle((cx+x-1,155,cx+x+1,158),fill=dg['l'])
    for x in (cx-r-13,cx+r-9): pilar(d,x,cy+4,178,22); bloco(d,x-4,cy-6,x+26,cy+5); bloco(d,x-3,172,x+25,184)
    for i,y in enumerate((177,188,199)):                      # degraus: piso claro, frente escura
        x0,x1=cx-r+10-i*7,cx+r-10+i*7
        d.rectangle((x0,y,x1,y+12),fill=INK); d.rectangle((x0+1,y+1,x1-1,y+4),fill=P['l']); d.rectangle((x0+1,y+5,x1-1,y+11),fill=P['d']); [d.line((x,y+5,x,y+11),fill=P['e']) for x in range(x0+18+i*6,x1-6,26)]
    im.alpha_composite(contorno(s)); return contorno(im)
# ---- plantas e canteiro
def moita(w,h,cor='verde',flor=None):
    im,d=nova(w+6,h+6); L,M,D=(V['l'],V['m'],V['d'])
    bol=[(rd.uniform(.24,.76),rd.uniform(.35,.8)) for _ in range(max(4,w//9))]
    r=h*.3
    for k,(c,o) in enumerate(((D,0),(M,-2),(L,-5))):
        for x,y in bol:
            q=r*(1-.27*k); X=3+x*w-k; Y=3+y*h+o; d.ellipse((X-q,Y-q,X+q,Y+q),fill=c)
    d.rectangle((0,h+2,w+6,h+6),fill=(0,0,0,0)); im=contorno(im); d=ImageDraw.Draw(im)
    if flor:
        for _ in range(w*h//(70)):
            x,y=rd.randrange(5,w),rd.randrange(5,h-2)
            if im.getpixel((x,y))[3] and im.getpixel((x,y))!=(35,26,48,255):
                d.rectangle((x-1,y,x+3,y+2),fill=flor[0]); d.rectangle((x,y-1,x+2,y+3),fill=flor[0]); d.rectangle((x,y,x+1,y+1),fill=flor[1])
    return im
def canteiro(w):
    im,d=nova(w,46); d.rectangle((0,8,w-1,45),fill=INK); d.rectangle((6,12,w-7,30),fill='#6b4433'); d.rectangle((6,12,w-7,15),fill='#4e3029')
    for x in (0,w-8): d.rectangle((x+1,9,x+6,30),fill=P['m']); d.line((x+1,9,x+1,30),fill=P['l'])
    d.rectangle((1,29,w-2,33),fill=P['l']); d.rectangle((1,34,w-2,44),fill=P['m']); d.rectangle((1,42,w-2,44),fill=P['d'])
    for x in range(24,w-6,26): d.line((x,34,x,44),fill=P['e'])
    return im
def poste():
    im,d=nova(34,128); F='#2f5a52'; f2='#1f3d3c'; f3='#5b9384'
    d.rectangle((14,34,19,110),fill=F); d.line((14,34,14,110),fill=f3); d.line((19,34,19,110),fill=f2)
    for y in (44,78): d.rectangle((12,y,21,y+4),fill=F); d.line((12,y,21,y),fill=f3)
    d.rectangle((10,104,23,112),fill=F); d.line((10,104,23,104),fill=f3); d.polygon([(8,10),(25,10),(22,32),(11,32)],fill='#ffc94a'); d.rectangle((12,12,16,28),fill='#fff0a8'); d.line((17,10,17,32),fill=f2)
    d.polygon([(5,10),(28,10),(20,2),(13,2)],fill=F); d.line((13,2,20,2),fill=f3); d.rectangle((15,0,18,2),fill=F); d.rectangle((10,32,23,35),fill=F)
    im=contorno(im); bloco(ImageDraw.Draw(im),5,112,28,126); return im
# ---- casas
T=dict(l='#f49a5e',m='#d9683f',d='#b04a34',e='#7c2f2f')
def telhado(w,h,ab=10):
    im,d=nova(w,h); d.polygon([(ab,0),(w-1-ab,0),(w-1,h-1),(0,h-1)],fill=T['m']); m=im.getchannel('A').copy()
    for r,y in enumerate(range(6,h,9)):
        for x in range(-4+(r%2)*5,w,10): d.rectangle((x,y,x+8,y+7),fill=T['m']); d.rectangle((x+1,y,x+3,y+5),fill=T['l']); d.line((x+9,y,x+9,y+7),fill=T['d'])
        d.line((0,y+8,w,y+8),fill=T['e'])
    d.rectangle((0,0,w,5),fill=T['l']); d.line((0,5,w,5),fill=T['e']); [d.line((x,0,x,5),fill=T['d']) for x in range(12,w,14)]
    im.putalpha(m); return contorno(im)
def casa(w,cor,porta=None,jan=(),hp=62,ht=46):
    l,m,e=cor; H=hp+ht; im,d=nova(w+12,H+2); d.rectangle((6,ht-4,w+5,H),fill=INK); d.rectangle((7,ht-4,w+4,H-1),fill=m); d.rectangle((7,ht-4,w+4,ht+4),fill=e); d.rectangle((7,ht+4,10,H-9),fill=l)
    d.rectangle((7,H-9,w+4,H-1),fill=P['m']); d.line((7,H-9,w+4,H-9),fill=P['l']); [d.line((x,H-8,x,H-1),fill=P['d']) for x in range(20,w,18)]
    if porta is not None:
        x=porta; y=H-42; d.rectangle((x-5,y-5,x+27,H-1),fill=INK); d.rectangle((x-4,y-4,x+26,H-1),fill=P['l']); d.rectangle((x+22,y-3,x+26,H-1),fill=P['m'])
        d.rectangle((x-1,y-1,x+22,H-1),fill=INK); d.rectangle((x,y,x+21,H-1),fill='#8a5434'); d.rectangle((x,y,x+2,H-1),fill='#b97b4a')
        for r in ((x+4,y+4,x+9,y+17),(x+13,y+4,x+18,y+17),(x+4,y+22,x+9,H-5),(x+13,y+22,x+18,H-5)): d.rectangle(r,fill='#6a3d2c'); d.line((r[0],r[3],r[2],r[3]),fill='#b97b4a')
        d.rectangle((x+17,y+18,x+19,y+20),fill='#ffd84d')
    for x in jan:
        y=ht+11; d.rectangle((x-4,y-4,x+24,y+28),fill=INK); d.rectangle((x-3,y-3,x+23,y+27),fill=P['l']); d.rectangle((x,y,x+20,y+22),fill=INK); d.rectangle((x+1,y+1,x+19,y+21),fill='#2f6f9e'); d.polygon([(x+1,y+1),(x+10,y+1),(x+1,y+12)],fill='#8fd0ea'); d.line((x+10,y,x+10,y+22),fill=P['l'],width=2); d.line((x,y+11,x+20,y+11),fill=P['l'],width=2); d.rectangle((x-5,y+25,x+25,y+28),fill=P['d'],outline=INK)
    im.alpha_composite(telhado(w+12,ht)); return im
def vaso(): 
    im,d=nova(40,48); im.alpha_composite(moita(32,28,flor=('#ffd84d','#d9683f')),(1,0)); d=ImageDraw.Draw(im); d.polygon([(9,28),(30,28),(27,44),(12,44)],fill=INK); d.polygon([(11,30),(28,30),(25,42),(14,42)],fill='#c4623c'); d.rectangle((8,26,31,31),fill=INK); d.rectangle((9,27,30,30),fill='#ef9160'); return im
def arvore(w=120,h=110):
    im,d=nova(w,h); cx=w//2; d.polygon([(cx-7,h*.55),(cx+7,h*.55),(cx+12,h-3),(cx-12,h-3)],fill='#7b4a31'); d.rectangle((cx-6,h*.55,cx-3,h-4),fill='#a9703f'); im=contorno(im)
    for fx,fy,r in ((.24,.42,.2),(.76,.42,.2),(.5,.5,.22),(.36,.24,.2),(.64,.24,.2),(.5,.2,.18)):
        c,d=nova(w,h); X,Y,R=fx*w,fy*h,r*w; d.ellipse((X-R,Y-R*.85,X+R,Y+R*.85),fill=V['d']); d.ellipse((X-R,Y-R*.85,X+R*.75,Y+R*.5),fill=V['m']); d.ellipse((X-R*.7,Y-R*.72,X+R*.2,Y-R*.05),fill=V['l'])
        for _ in range(7): a=rd.uniform(0,6.3);q=rd.uniform(.3,.8)*R; x,y=X+q*math.cos(a),Y+q*.8*math.sin(a); d.arc((x-4,y-3,x+4,y+4),20,160,fill=V['e'])
        im.alpha_composite(contorno(c))
    return im
def chao(w,h,B='#c9a784',cs=('#d6b793','#d6b793','#d9bc99','#d1b08b')):
    im=Image.new('RGBA',(w,h),B); d=ImageDraw.Draw(im)
    for y in range(0,h,9):
        x=-rd.randrange(14)
        while x<w: l=rd.randrange(13,22); d.rounded_rectangle((x+1,y+1,x+l-1,y+8),1,fill=rd.choice(cs)); x+=l+1
    return im
O=lambda p:Image.open(G+p).convert('RGBA')
# ---- mercado Matheus: galpao antigo de telha, com letreiro pintado
def letras(d,x,y,esc=1.0):
    # letras desenhadas ponto a ponto, 36x44, traco de 11, com sombra e brilho
    L={'M':[[(0,0),(11,0),(18,16),(25,0),(36,0),(36,44),(26,44),(26,19),(20,33),(16,33),(10,19),(10,44),(0,44)]],
       'A':[[(12,0),(24,0),(36,44),(25,44),(23,35),(13,35),(11,44),(0,44)],[(18,12),(21,26),(15,26)]],
       'T':[[(0,0),(36,0),(36,11),(24,11),(24,44),(12,44),(12,11),(0,11)]],
       'H':[[(0,0),(11,0),(11,17),(25,17),(25,0),(36,0),(36,44),(25,44),(25,28),(11,28),(11,44),(0,44)]],
       'E':[[(0,0),(34,0),(34,10),(11,10),(11,17),(28,17),(28,27),(11,27),(11,34),(34,34),(34,44),(0,44)]],
       'U':[[(0,0),(11,0),(11,30),(15,34),(21,34),(25,30),(25,0),(36,0),(36,34),(26,44),(10,44),(0,34)]],
       'S':[[(9,0),(34,0),(34,10),(13,10),(11,12),(11,15),(13,17),(28,17),(36,24),(36,36),(27,44),(1,44),(1,34),(23,34),(25,32),(25,29),(23,27),(9,27),(0,20),(0,8)]]}
    W=7*42
    for k,c in enumerate('MATHEUS'):
        ox=x-W//2+k*42+3; oy=y+int(.34*(k-3)**2)                     # arco leve, como pintura a mao
        def pol(q,dx,dy,cor): d.polygon([(ox+a+dx,oy+b+dy) for a,b in q],fill=cor)
        q=L[c][0]
        for a in range(-2,3):
            for b in range(-2,6): pol(q,a+(1 if b>2 else 0),b,INK)
        pol(q,1,3,'#8e2c35'); pol(q,0,0,'#f6b93a')
        l,e=nova(*d._image.size); e.polygon([(ox+a,oy+b) for a,b in q],fill='#ffe680'); z=l.crop((0,0,l.width,oy+15)); d._image.alpha_composite(z,(0,0))
        for a,b in zip(q,q[1:]): 
            if a[1]==b[1] and b[0]>a[0] and a[1]<20: d.line((ox+a[0]+1,oy+a[1]+1,ox+b[0]-1,oy+a[1]+1),fill='#fff6cf')
        if len(L[c])>1: pol(L[c][1],0,0,INK)
_f=None
def pix(d,x,y,t,cor,som=None):
    global _f
    if _f is None:
        import re; A={}; txt=open(G+'ui/fonte_pixel.fnt',encoding='utf8').read(); png=re.search(r'file="([^"]+)"',txt)
        for m in re.finditer(r'^char .*$',txt,re.M): v=dict((k,int(n)) for k,n in re.findall(r'(\w+)=(-?\d+)',m[0])); A[v['id']]=v
        _f=(Image.open(G+'ui/'+png[1]).convert('RGBA'),A)
    im,A=_f; w=sum(A[ord(c)]['xadvance'] for c in t); x-=w//2
    for c in t:
        v=A[ord(c)]; a=im.crop((v['x'],v['y'],v['x']+v['width'],v['y']+v['height'])).getchannel('A')
        if som: d._image.paste(Image.new('RGBA',a.size,som),(x+v['xoffset']+1,y+v['yoffset']+1),a)
        d._image.paste(Image.new('RGBA',a.size,cor),(x+v['xoffset'],y+v['yoffset']),a); x+=v['xadvance']
def toldo(w,c1,c2):
    im,d=nova(w,30)
    for i,x in enumerate(range(0,w,12)):
        c=c1 if i%2 else c2; d.rectangle((x,0,min(w-1,x+11),21),fill=c[0]); d.rectangle((x,0,min(w-1,x+11),5),fill=c[1]); d.pieslice((x,16,min(w-1,x+11),27),0,180,fill=c[2])
    d.line((0,21,w,21),fill=INK); m=Image.new('L',im.size); ImageDraw.Draw(m).polygon([(5,0),(w-6,0),(w-1,20),(w-1,29),(0,29),(0,20)],fill=255); im.putalpha(ImageChops.multiply(m,im.getchannel('A'))); return contorno(im)
VM=('#d9483b','#f07a5e','#a8342f'); CR=('#fbf0d6','#ffffff','#d8c39a'); VD=('#3f9a55','#6cc67a','#2b7a45'); AZL=('#3f7fc4','#74b0e6','#2b5a95')
def caixote(cor,n=6):
    im,d=nova(40,30); d.rectangle((1,13,38,28),fill='#b97b4a',outline=INK); [d.line((2,y,37,y),fill='#8a5434') for y in (18,23)]; d.line((2,14,37,14),fill='#e0a56a'); [d.line((x,14,x,27),fill='#8a5434') for x in (9,30)]
    for r,(a,b) in enumerate(((n,10),(n-1,5))):
        for k in range(a): x=4+k*32//a+r*3; d.ellipse((x-1,b-2,x+7,b+6),fill=INK); d.ellipse((x,b-1,x+6,b+5),fill=cor[0]); d.rectangle((x+1,b,x+2,b+1),fill=cor[1])
    return im
def barril():
    im,d=nova(28,34); d.rounded_rectangle((1,1,26,32),6,fill='#a9703f'); d.rectangle((3,4,7,29),fill='#d09a5b'); d.rectangle((21,4,25,29),fill='#7b4a31'); [d.line((x,3,x,30),fill='#7b4a31') for x in (10,16)]
    for y in (7,24): d.rectangle((1,y,26,y+3),fill='#5b5e70'); d.line((2,y,18,y),fill='#a9adc0')
    return contorno(im)
def saco(c='#d8c39a',e='#b0946a'):
    im,d=nova(28,30); d.rounded_rectangle((2,8,25,28),7,fill=c); d.rectangle((19,12,24,26),fill=e); d.polygon([(8,8),(19,8),(22,2),(5,2)],fill=c); d.line((8,8,19,8),fill='#7b4a31',width=2); d.rectangle((9,15,17,22),fill='#a8342f'); return contorno(im)
def banca(c,itens):
    im,d=nova(108,96); 
    for x in (6,98): d.rectangle((x,18,x+4,94),fill='#8a5434',outline=INK)
    d.rectangle((3,60,104,90),fill=INK); d.rectangle((4,61,103,89),fill='#a9703f'); d.rectangle((4,61,103,64),fill='#d09a5b'); [d.line((x,65,x,89),fill='#7b4a31') for x in range(16,102,12)]
    for k,i in enumerate(itens): im.alpha_composite(caixote(i,5),(2+k*33,36))
    im.alpha_composite(toldo(108,c,CR),(0,0)); return im
def porta_arco(w,h,luz=True):
    im,d=nova(w+20,h+10); cx=(w+20)//2; r=w//2; cy=r+10; arco(d,cx,cy,r,r+9,9)
    for x in (cx-r-9,cx+r): pilar(d,x,cy,h+9,9)
    d.pieslice((cx-r,cy-r,cx+r,cy+r),180,360,fill=INK); d.rectangle((cx-r,cy,cx+r,h+9),fill=INK)
    a,q=nova(w+20,h+10); q.rectangle((0,0,w+20,h+10),fill='#5a3340'); q.rectangle((0,cy-4,w+20,h+10),fill='#7b4a3f')
    for y in range(cy-10,h-14,22):                                    # prateleiras cheias la dentro
        q.rectangle((0,y+17,w+20,y+20),fill='#3d2433')
        x=cx-r+3
        while x<cx+r-6:                                               # garrafas, latas e caixas, em grupos iguais
            t=rd.randrange(3); c=rd.choice(('#f6b93a','#d9483b','#3f9a55','#3f7fc4','#ead6b0')); b=y+16
            for _ in range(rd.randrange(2,4)):
                if t==0: q.rectangle((x,b-7,x+4,b),fill=c); q.rectangle((x+1,b-12,x+3,b-7),fill=c); q.line((x,b-6,x,b),fill='#fff0c0'); q.line((x+1,b-3,x+4,b-3),fill='#fff3cf'); x+=7
                elif t==1: q.rectangle((x,b-6,x+5,b),fill=c); q.line((x,b-6,x+5,b-6),fill='#c9ccd8'); q.line((x+1,b-5,x+1,b),fill='#fff0c0'); x+=8
                else: q.rectangle((x,b-8,x+8,b),fill='#b97b4a'); q.line((x,b-8,x+8,b-8),fill='#e0a56a'); q.rectangle((x+3,b-7,x+5,b-3),fill='#ead6b0'); x+=11
            x+=3
    q.rectangle((0,h-8,w+20,h+10),fill='#e0a56a')
    for x in (cx-r//2,cx+r//2): q.line((x,0,x,cy-14),fill=INK); q.rectangle((x-4,cy-14,x+4,cy-5),fill='#ffe680',outline=INK)
    m,z=nova(w+20,h+10); z.pieslice((cx-r+2,cy-r+2,cx+r-2,cy+r-2),180,360,fill='white'); z.rectangle((cx-r+2,cy,cx+r-2,h+9),fill='white'); im.paste(a,(0,0),m.getchannel('A')); return im
def matheus():
    W,H=860,300; im,d=nova(W,H); B=H-4; Y=146                          # Y: fim do telhado das alas
    MU=('#fff0c8','#f3d99c','#cfa867')
    d.rectangle((16,Y-10,W-17,B),fill=INK); d.rectangle((17,Y-10,W-18,B-1),fill=MU[1]); d.rectangle((17,Y,W-18,Y+9),fill=MU[2]); d.rectangle((17,Y+10,W-18,Y+12),fill='#e2c07f')
    for _ in range(26):                                                # reboco caido mostrando tijolo
        x,y=rd.randrange(30,W-60),rd.randrange(Y+20,B-50)
        for r in range(rd.randrange(1,4)): 
            for k in range(rd.randrange(1,3)): d.rectangle((x+k*9+r*4,y+r*5,x+k*9+r*4+7,y+r*5+3),fill='#d08a5e'); d.line((x+k*9+r*4,y+r*5+4,x+k*9+r*4+7,y+r*5+4),fill='#a8604a')
    d.rectangle((17,B-34,W-18,B-1),fill='#3f7fc4'); d.rectangle((17,B-35,W-18,B-33),fill=P['l']); 
    for x in range(17,W-18,12):                                       # barrado de azulejo
        for y in (B-32,B-21): d.rectangle((x,y,x+10,y+9),fill='#f4f0e6'); d.polygon([(x+5,y+1),(x+9,y+5),(x+5,y+8),(x+1,y+4)],fill='#3f7fc4'); d.point((x+5,y+4),fill='#fff')
    d.rectangle((17,B-10,W-18,B-1),fill=P['m']); d.line((17,B-10,W-18,B-10),fill=P['l'])
    for x in (0,W-304): im.alpha_composite(telhado(304,82,16),(x,Y-78))
    for x in (60,196,W-226,W-90):                                     # agua-furtada
        im.alpha_composite(telhado(48,18,8),(x-8,Y-76)); d.rectangle((x-1,Y-60,x+33,Y-38),fill=MU[1],outline=INK); d.rectangle((x+8,Y-55,x+24,Y-39),fill='#2b4a8f',outline=INK); d.line((x+16,Y-55,x+16,Y-39),fill=P['l'])
    # frontao central, curvo
    x0,x1=W//2-172,W//2+172; pts=[(x0,B),(x0,72),(x0+16,64),(x0+30,44),(x0+66,38),(x0+92,18),(W//2-34,12),(W//2,2),(W//2+34,12),(x1-92,18),(x1-66,38),(x1-30,44),(x1-16,64),(x1,72),(x1,B)]
    c,q=nova(W,H); q.polygon(pts,fill=P['m']); q.line(pts[1:-1],fill=P['l'],width=9,joint='curve'); q.line([(a,b+6) for a,b in pts[1:-1]],fill=P['e'],width=1)
    q.rectangle((x0+9,150,x1-9,B-1),fill=MU[1]); q.rectangle((x0,72,x0+8,B-1),fill=P['l']); q.rectangle((x1-8,72,x1,B-1),fill=P['d']); im.alpha_composite(contorno(c))
    d.rounded_rectangle((x0+13,60,x1-13,142),6,fill=INK); d.rounded_rectangle((x0+15,62,x1-15,140),5,fill='#8a5434')   # tabua pintada
    d.rounded_rectangle((x0+19,66,x1-19,136),4,fill='#1f6b5e'); [d.line((x0+20,y,x1-20,y),fill='#195a52') for y in (80,96,112,128)]; d.rounded_rectangle((x0+21,68,x1-21,134),3,outline='#f6b93a')
    for _ in range(46): x,y=rd.randrange(x0+24,x1-24),rd.randrange(70,132); d.line((x,y,x+rd.randrange(2,6),y),fill='#2f8573')
    letras(d,W//2,69); pix(d,W//2,123,'TEM DE TUDO, E MAIS UM POUCO','#fff3cf','#123f3b')
    s,q=nova(W,H)
    garrafa(q,W//2,56,16,38,('#ffe680','#f0a02e','#b8641f')); im.alpha_composite(contorno(s))
    # portas
    for cx,w,h in ((W//2,104,136),(W//2-116,56,112),(W//2+116,56,112),(92,64,108),(210,64,108),(W-92,64,108),(W-210,64,108)):
        p=porta_arco(w,h); im.alpha_composite(p,(cx-p.width//2,B-p.height+1))
    for cx,c in ((92,VM),(210,VD),(W-210,VM),(W-92,VD)): im.alpha_composite(toldo(96,c,CR),(cx-48,Y+22))
    for cx,t in ((151,'BEBIDAS'),(W-151,'PEIXE FRESCO')): 
        w=24+8*len(t); d.rectangle((cx-w//2,Y+2,cx+w//2,Y+20),fill=INK); d.rectangle((cx-w//2+1,Y+3,cx+w//2-1,Y+19),fill='#1f6b5e'); d.rectangle((cx-w//2+1,Y+3,cx+w//2-1,Y+4),fill='#3d9a86'); pix(d,cx,Y+5,t,'#ffe680','#123f3b')
    # bandeirinhas
    for a,b,y in ((24,x0,Y+14),(x1,W-24,Y+14)):
        ant=None
        for k in range(0,21): 
            x=a+(b-a)*k/20; yy=y+10*math.sin(math.pi*k/20)-12
            if ant and not any(abs(x-c)<62 for c in (151,W-151)): d.line((*ant,x,yy),fill=INK)
            ant=(x,yy)
            if 0<k<20 and not any(abs(x-c)<62 for c in (151,W-151)): d.polygon([(x-4,yy+1),(x+4,yy+1),(x,yy+9)],fill=('#d9483b','#ffd84d','#3f9a55','#3f7fc4')[k%4],outline=INK)
    return im
def forte():
    S=dict(l='#c9bfae',m='#a3988c',d='#7d7370',e='#5d5560'); W,H=420,214; im,d=nova(W,H)
    def parede(x0,y0,x1,y1):
        d.rectangle((x0,y0,x1,y1),fill=S['e'])
        for r,y in enumerate(range(y0,y1,12)):
            x=x0-(r%2)*11
            while x<x1:
                a,b=max(x,x0),min(x+21,x1); c=rd.choice((S['m'],S['m'],S['d'],'#aea394'))
                if b-a>3: d.rectangle((a+1,y+1,b-1,min(y+10,y1)),fill=c); d.line((a+1,y+1,b-1,y+1),fill=S['l'] if c!=S['d'] else S['m'])
                x+=22
        d.rectangle((x0,y0,x1,y1),outline=INK)
    parede(10,74,W-11,206)
    for x in range(10,W-24,34): bloco(d,x,56,x+22,76,S)
    parede(138,44,282,206)
    for x in range(138,270,30): bloco(d,x,26,x+20,46,S)
    bloco(d,132,44,288,54)
    # portão: arco de pedra clara, folhas de madeira com ferro
    cx,cy,r=210,132,38; arco(d,cx,cy,r,r+13,11)
    for x in (cx-r-13,cx+r): pilar(d,x,cy,206,13)
    d.pieslice((cx-r,cy-r,cx+r,cy+r),180,360,fill=INK); d.rectangle((cx-r,cy,cx+r,206),fill=INK)
    mad,_=nova(W,H); q=ImageDraw.Draw(mad)
    for i,x in enumerate(range(cx-r+2,cx+r-2,9)): q.rectangle((x,cy-r,x+8,205),fill='#8a5434' if i%2 else '#9c6340'); q.line((x,cy-r,x,205),fill='#b97b4a'); q.line((x+8,cy-r,x+8,205),fill='#5e3627')
    for y in (122,150,182): q.rectangle((cx-r,y,cx+r,y+6),fill='#4b4a5e'); q.line((cx-r,y,cx+r,y),fill='#8a8da0'); [q.rectangle((x,y+2,x+2,y+4),fill='#c9ccd8') for x in range(cx-r+6,cx+r,10)]
    q.rectangle((cx-1,cy-r,cx+1,205),fill=INK)
    for x in (cx-9,cx+7): q.ellipse((x-3,160,x+5,168),outline='#ffd84d',width=2)
    ma,_=nova(W,H); z=ImageDraw.Draw(ma); z.pieslice((cx-r+2,cy-r+2,cx+r-2,cy+r-2),180,360,fill='white'); z.rectangle((cx-r+2,cy,cx+r-2,205),fill='white')
    im.paste(mad,(0,0),ma.getchannel('A'))
    for x in (156,264): d.rectangle((x-3,120,x+3,134),fill='#4b4a5e',outline=INK); d.polygon([(x-5,120),(x,104),(x+5,120)],fill='#ff8a1f'); d.polygon([(x-2,119),(x,111),(x+2,119)],fill='#ffe680')
    for x in (58,362): d.rectangle((x-12,112,x+12,134),fill=INK); d.rectangle((x-10,114,x+10,132),fill='#2a2038'); d.ellipse((x-8,115,x+8,131),fill='#4b4a5e',outline=INK); d.ellipse((x-4,119,x+4,127),fill=INK)
    return im
