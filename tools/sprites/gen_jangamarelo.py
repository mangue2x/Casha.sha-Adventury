"""Desenha Jangamarelo e escreve o mapa em assets/tilesets/jangamarelo/.

Uso: python3 tools/sprites/gen_jangamarelo.py   (precisa de Pillow, numpy e opencv)

chao.png tem o terreno, o calçadão, os recifes, as pontes e as sombras. Cada peça com
altura vira um PNG próprio, com o dobro dos pontos. Em vila.json: tiles é o terreno,
solid é onde não se anda (1 bloqueia, 2 é construção, para o mapa), e pieces, [arte, x, y]
do canto em pixels do mundo.
"""
import sys
sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import hashlib,json,cv2,numpy as np
import jangamarelo_pecas as P_, gen_texturas_igarasselva as tx
from jangamarelo_pecas import *
W,H=3072,2048
def mascara(f):
    m=Image.new('L',(W,H)); f(ImageDraw.Draw(m)); return m
def macia(m,s=9,am=.05,seed=3): return tx.suave(np.array(m)/255.,s)+tx.ruido(H,W,36,seed)*am>.5
def linha(d,pts,w):
    d.line(pts,fill=255,width=w,joint='curve'); [d.ellipse((x-w/2,y-w/2,x+w/2,y+w/2),fill=255) for x,y in pts]
COSTA=[(2360,-20),(2420,120),(2440,250),(2380,360),(2230,420),(2120,470),(2090,560),(2080,700),(2110,860),(2160,1020),(2220,1200),(2260,1400),(2300,1600),(2340,1780),(2310,1920),(2300,2070)]
RIO=[(300,250),(270,330),(230,400),(290,480),(330,570),(330,690)]
mar=macia(mascara(lambda d:d.polygon(COSTA+[(W,2070),(W,-20)],fill=255)),14,.04)
rio=macia(mascara(lambda d:(linha(d,RIO,84),d.ellipse((190,210,420,340),fill=255),d.ellipse((250,640,420,760),fill=255))),8,.04,5)
areia=macia(mascara(lambda d:d.polygon([(1780,392),(2000,410),(2260,380),(2500,380),(2600,2070),(1780,2070)],fill=255)),10,.05,6)&~mar
pedra=np.array(mascara(lambda d:(d.rectangle((0,930,1620,H),fill=255),d.rectangle((620,150,1620,H),fill=255),d.rectangle((420,560,1620,H),fill=255),d.rectangle((0,800,460,H),fill=255))))>0
JARDIM=[(480,1210,150,96),(1450,1040,110,80),(1460,300,80,70),(690,590,60,190),(1090,690,1,1),(560,1010,96,52),(720,1420,170,40),(1300,1424,170,36),(540,560,1,1),(1500,1480,70,60)]
pedra=(tx.suave(pedra.astype(np.float32),10)+tx.ruido(H,W,40,31)*.05>.5)&~macia(mascara(lambda d:[d.ellipse((x-a,y-b,x+a,y+b),fill=255) for x,y,a,b in JARDIM]),7,.06,33)
trilha=macia(mascara(lambda d:(linha(d,[(660,470),(520,440),(420,395),(150,400)],54),linha(d,[(1700,120),(1850,250),(2000,350),(2090,356)],62))),8,.06,8)&~rio
pedra&=~rio
base,_=tx.chao(trilha&~pedra,(mar|rio),np.zeros((H,W),np.float32)); a=np.array(base)
c=np.array(P_.chao(W,H).convert('RGB')); a[pedra]=c[pedra]; a[tx.anel(pedra,2)&~rio]=tx.cor('#8d7355')
# areia: seca, molhada e espuma
cor=tx.cor; a[areia]=cor('#ecca8c'); r=tx.ruido(H,W,90,12); a[areia&(r>.7)]=cor('#f2d59c'); a[areia&(r<-1)]=cor('#e5c081')
dist=cv2.distanceTransform((~mar).astype(np.uint8),cv2.DIST_L2,5)+tx.ruido(H,W,40,13)*5
a[areia&(dist<46)]=cor('#dcb273'); a[areia&(dist<26)]=cor('#c79a62')
dm=cv2.distanceTransform(mar.astype(np.uint8),cv2.DIST_L2,5); onda=dm+tx.ruido(H,W,70,14)*16
M=mar; a[M]=cor('#2f93a8'); a[M&(onda<330)]=cor('#38a3b0'); a[M&(onda<170)]=cor('#52bbbb'); a[M&(onda<70)]=cor('#86d6cb')
for k,l in ((0,12),(74,7),(180,6),(338,4),(520,3)): a[M&(abs(onda-k)<l)&((tx.ruido(H,W,50,20+k)>-.7)|(k==0))]=cor('#eafaf0')
im=Image.fromarray(a).convert('RGBA'); d=ImageDraw.Draw(im)
for _ in range(1500):
    x,y=rd.randrange(1810,W-20),rd.randrange(H)
    if mar[y,x] and onda[y,x]>60: n=rd.randrange(6,16); d.line((x,y,x+n,y),fill='#7fd0d0'); d.line((x+2,y+1,x+n,y+1),fill='#237c92')
    elif areia[y,x] and dist[y,x]>50: d.line((x,y,x+rd.randrange(2,6),y),fill='#d9b274')
# calçadão de ondas, com mureta e passagens
Y,X=np.mgrid[:H,1632:1792]; f=((X-1632)+26*np.sin(Y/31.))%46; w=np.array(im); q=w[:,1632:1792]; q[...,:3]=np.where((f<20)[...,None],cor('#94899a'),cor('#e4d6bd')); ju=((X*3+Y*5)%23==0)|((X*5-Y*3)%29==0); q[ju,:3]=(q[ju,:3]*.88).astype(np.uint8); w[:,1632:1792]=q; w[:110,1632:1792]=np.array(im)[:110,1632:1792]; im=Image.fromarray(w); d=ImageDraw.Draw(im)
def mureta(x,y0,y1):
    d.rectangle((x+14,y0+4,x+18,y1+4),fill='#b98f5e'); d.rectangle((x,y0,x+13,y1),fill=INK); d.rectangle((x+1,y0+1,x+12,y1-1),fill=P['m']); d.rectangle((x+1,y0+1,x+4,y1-1),fill=P['l']); d.rectangle((x+10,y0+1,x+12,y1-1),fill=P['d'])
    for y in range(y0+22,y1-6,24): d.line((x+1,y,x+12,y),fill=P['e'])
    for y in (y0,y1-16): d.rectangle((x-3,y,x+16,y+18),fill=INK); d.rectangle((x-2,y+1,x+15,y+17),fill=P['m']); d.rectangle((x-1,y+2,x+12,y+8),fill=P['l'])
for y0,y1 in ((110,560),(680,1000),(1120,1310),(1450,1720),(1850,2048)): mureta(1609,y0,y1)
for y0,y1 in ((400,640),(760,1000),(1120,1310),(1450,1720),(1850,2048)): mureta(1801,y0,y1)
# ---------------- peças grandes da praça
AZU=('#6fa4e8','#3a66c2','#274891'); BR=('#ffffff','#f3efe6','#cfc9c4'); OU=dict(l='#ffe680',m='#f6b93a',d='#cf8425',e='#9a5a22')
def sino(d,x,y):
    d.pieslice((x-14,y-14,x+14,y+18),180,360,fill=INK); d.rectangle((x-14,y,x+14,y+16),fill=INK); d.pieslice((x-12,y-12,x+12,y+16),180,360,fill=OU['m']); d.rectangle((x-12,y+1,x+12,y+12),fill=OU['m']); d.rectangle((x-10,y-2,x-6,y+12),fill=OU['l']); d.rectangle((x-13,y+11,x+13,y+14),fill=OU['d']); d.ellipse((x-3,y+13,x+3,y+19),fill=OU['d'])
def igreja():
    w,h=560,540; im,d=nova(w,h); B=h-30; cx=w//2
    def janela(x,y,a,b):
        d.pieslice((x-a-7,y-a-7,x+a+7,y+a+7),180,360,fill=INK); d.rectangle((x-a-7,y,x+a+7,y+b+7),fill=INK); d.pieslice((x-a-5,y-a-5,x+a+5,y+a+5),180,360,fill=OU['m']); d.rectangle((x-a-5,y,x+a+5,y+b+5),fill=OU['m'])
        d.pieslice((x-a,y-a,x+a,y+a),180,360,fill=INK); d.rectangle((x-a,y,x+a,y+b),fill=INK); d.pieslice((x-a+1,y-a+1,x+a-1,y+a-1),180,360,fill='#ffd35a'); d.rectangle((x-a+1,y,x+a-1,y+b-1),fill='#ffd35a'); d.rectangle((x-a+2,y,x-a+5,y+b-2),fill='#fff0a8'); d.line((x,y-a,x,y+b),fill='#9a5a22',width=2); d.line((x-a,y+b//2,x+a,y+b//2),fill='#9a5a22',width=2)
    # nave
    pts=[(130,B),(130,240),(150,232),(162,196),(190,186),(214,150),(250,142),(262,112),(cx,96),(298,112),(310,142),(346,150),(370,186),(398,196),(410,232),(430,240),(430,B)]
    n,q=nova(w,h); q.polygon(pts,fill=BR[1]); q.line(pts[1:-1],fill=AZU[1],width=14,joint='curve'); q.line([(a,b-3) for a,b in pts[1:-1]],fill=AZU[0],width=4,joint='curve'); im.alpha_composite(contorno(n)); d=ImageDraw.Draw(im)
    d.rectangle((131,300,429,312),fill=AZU[1]); d.line((131,300,429,300),fill=AZU[0],width=2); d.line((131,313,429,313),fill=INK)
    for a in range(12): t=math.radians(a*30); d.line((cx,186,cx+30*math.cos(t),186+30*math.sin(t)),fill=OU['m'],width=6)
    d.ellipse((cx-13,173,cx+13,199),fill=INK); d.ellipse((cx-11,175,cx+11,197),fill=OU['l'])
    janela(cx,250,17,36); janela(196,350,16,44); janela(364,350,16,44); janela(196,262,12,22); janela(364,262,12,22)
    # torres
    for x in (72,488):
        t,q=nova(w,h); q.rectangle((x-60,150,x+60,B),fill=BR[1]); q.rectangle((x+38,150,x+60,B),fill=BR[2])
        for y in (150,276,400): q.rectangle((x-64,y,x+64,y+13),fill=AZU[1]); q.rectangle((x-64,y,x+64,y+3),fill=AZU[0])
        q.rectangle((x-60,B-46,x+60,B),fill=AZU[1]); q.rectangle((x-60,B-46,x+60,B-43),fill=AZU[0])
        for u in (-60,50): q.rectangle((x+u,163,x+u+10,B-47),fill=OU['m']); q.rectangle((x+u,163,x+u+2,B-47),fill=OU['l'])
        q.pieslice((x-52,78,x+52,222),180,360,fill=BR[1]); q.pieslice((x-52,78,x+52,222),180,232,fill=AZU[0]); q.pieslice((x-52,78,x+52,222),308,360,fill=AZU[2]); q.pieslice((x-22,80,x+22,220),180,360,fill=AZU[1]); q.rectangle((x-6,44,x+6,82),fill=AZU[1]); q.ellipse((x-11,48,x+11,68),fill=BR[1]); q.polygon([(x-5,46),(x,22),(x+5,46)],fill=AZU[0]); im.alpha_composite(contorno(t)); d=ImageDraw.Draw(im)
        d.pieslice((x-29,174,x+29,232),180,360,fill=INK); d.rectangle((x-29,203,x+29,266),fill=INK); d.pieslice((x-26,177,x+26,229),180,360,fill='#4a3350'); d.rectangle((x-26,203,x+26,264),fill='#33203f'); sino(d,x,216)
        for u in (-56,56): d.polygon([(x+u-6,150),(x+u,128),(x+u+6,150)],fill=AZU[1],outline=INK)
        janela(x,320,15,40); janela(x,428,14,26)
    # cruz e porta
    c,q=nova(w,h); q.rectangle((cx-4,40,cx+4,96),fill=OU['m']); q.rectangle((cx-18,54,cx+18,62),fill=OU['m']); q.line((cx-4,40,cx-4,96),fill=OU['l'],width=2); im.alpha_composite(contorno(c)); d=ImageDraw.Draw(im)
    arco(d,cx,410,42,58,9,dict(l='#ffe680',m='#f6b93a',d='#cf8425',e='#9a5a22'))
    for x in (cx-60,cx+42): pilar(d,x,410,B,18,dict(l=AZU[0],m=AZU[1],d=AZU[2],e=AZU[2]))
    d.pieslice((cx-42,368,cx+42,452),180,360,fill=INK); d.rectangle((cx-42,410,cx+42,B),fill=INK); d.pieslice((cx-40,370,cx+40,450),180,360,fill='#a8683d'); d.rectangle((cx-40,410,cx+40,B),fill='#a8683d')
    for x in (cx-40,cx+2): 
        for y0,y1 in ((408,440),(446,478),(484,B-5)): d.rectangle((x+5,y0,x+32,y1),fill='#7b4a31',outline='#54302a'); d.line((x+6,y1-1,x+31,y1-1),fill='#d09a5b')
    d.line((cx,368,cx,B),fill=INK,width=2); d.rectangle((cx-7,452,cx-4,460),fill='#ffe680'); d.rectangle((cx+5,452,cx+8,460),fill='#ffe680')
    for i,y in enumerate((B-6,B+5,B+16)): d.rectangle((cx-90-i*14,y,cx+90+i*14,y+12),fill=INK); d.rectangle((cx-89-i*14,y+1,cx+89+i*14,y+5),fill=P['l']); d.rectangle((cx-89-i*14,y+6,cx+89+i*14,y+11),fill=P['d'])
    return im
def pedestal(d,x,y,w): bloco(d,x-w//2,y-20,x+w//2,y); bloco(d,x-w//2+12,y-42,x+w//2-12,y-19)
def fonte():
    im,d=nova(230,290); cx=115
    d.ellipse((4,196,226,286),fill=INK); d.ellipse((6,204,224,284),fill=P['d']); d.ellipse((6,196,224,274),fill=P['l']); d.ellipse((18,203,212,266),fill=INK); d.ellipse((20,205,210,264),fill='#3aa6c0'); d.ellipse((34,212,196,256),fill='#5cc6d4')
    d.polygon([(cx-16,176),(cx+16,176),(cx+24,240),(cx-24,240)],fill=P['m'],outline=INK); d.rectangle((cx+6,178,cx+15,238),fill=P['d']); d.ellipse((cx-58,150,cx+58,186),fill=INK); d.ellipse((cx-56,154,cx+56,184),fill=P['m']); d.ellipse((cx-56,150,cx+56,176),fill=P['l']); d.ellipse((cx-46,154,cx+46,172),fill='#5cc6d4')
    garrafa(d,cx,164,46,150,('#ffe680','#f0a02e','#b8641f'))
    for s in (-1,1):
        for k in range(3): d.line([(cx+s*(24+k*10),172),(cx+s*(40+k*12),182+k*2),(cx+s*(46+k*13),232)],fill=('#d9f6f4','#8fe0e4','#5cc6d4')[k],width=3)
    return im
def calice():
    im,d=nova(150,240); cx=75; pedestal(d,cx,236,120); c,q=nova(150,240)
    q.polygon([(12,14),(138,14),(126,76),(98,104),(52,104),(24,76)],fill=OU['m']); q.polygon([(12,14),(36,14),(44,76),(60,104),(52,104),(24,76)],fill=OU['l']); q.polygon([(114,14),(138,14),(126,76),(98,104),(88,104),(108,72)],fill=OU['d'])
    q.ellipse((12,2,138,28),fill=OU['l']); q.ellipse((20,6,130,24),fill='#8e2c35'); q.rectangle((66,104,84,156),fill=OU['m']); q.rectangle((78,104,84,156),fill=OU['d']); q.ellipse((56,116,94,134),fill=OU['m']); q.polygon([(66,154),(84,154),(112,194),(38,194)],fill=OU['m']); q.polygon([(80,154),(84,154),(112,194),(94,194)],fill=OU['d'])
    for x in (46,75,104): q.ellipse((x-7,48,x+7,64),fill='#d9483b'); q.ellipse((x-4,50,x,55),fill='#ff9d7a')
    im.alpha_composite(contorno(c)); return im
def santa():
    im,d=nova(230,360); cx=115; pedestal(d,cx,356,180); c,q=nova(230,360); S=('#efe6d8','#cfc3b4','#a3978f')
    for i in range(18): t=math.radians(180+i*180/17); q.line((cx+40*math.cos(t),64+40*math.sin(t),cx+62*math.cos(t),64+62*math.sin(t)),fill=OU['m'],width=6)
    q.ellipse((cx-44,20,cx+44,108),fill=OU['m']); q.ellipse((cx-36,28,cx+36,100),fill=OU['d'])
    q.polygon([(cx-26,60),(cx-40,130),(cx-74,210),(cx-84,316),(cx+84,316),(cx+74,210),(cx+40,130),(cx+26,60)],fill=S[1]); q.polygon([(cx-26,60),(cx-40,130),(cx-74,210),(cx-84,316),(cx-54,316),(cx-40,210),(cx-14,120)],fill=S[0]); q.polygon([(cx+26,60),(cx+40,130),(cx+74,210),(cx+84,316),(cx+50,316),(cx+44,210),(cx+18,120)],fill=S[2])
    q.ellipse((cx-28,32,cx+28,98),fill=S[1]); q.ellipse((cx-19,42,cx+19,92),fill=S[0])       # sem rosto
    im.alpha_composite(contorno(c)); d=ImageDraw.Draw(im)
    for k in (-34,-12,12,34): d.line((cx+k*.5,190,cx+k*1.5,300),fill=S[2],width=2)
    for y in (262,280,298): d.line([(cx-70+i*10,y+6*math.sin(i*1.3)) for i in range(15)],fill='#3f7fc4',width=5)
    garrafa(d,cx+8,190,28,84,('#ffe680','#f0a02e','#b8641f'))
    for p in ([(cx-52,150),(cx-20,182),(cx+16,172)],[(cx+52,150),(cx+36,190),(cx-4,192)]): d.line(p,fill=INK,width=20,joint='curve'); d.line(p,fill=S[1],width=16,joint='curve'); d.line([(a,b-4) for a,b in p],fill=S[0],width=4)
    return im
def galpao(w,cor,nome,vao):   # peixaria e taberna: telhado sobre arcos abertos
    h=230; im,d=nova(w+12,h); l,m,e=cor; d.rectangle((6,76,w+5,h-1),fill=INK); d.rectangle((7,76,w+4,h-2),fill=m); d.rectangle((7,h-14,w+4,h-2),fill=P['m']); im.alpha_composite(telhado(w+12,86,14)); n=w//92
    for i in range(n): p=porta_arco(60,104); im.alpha_composite(p,(int(6+(i+.5)*w/n-p.width/2),h-p.height+1))
    d=ImageDraw.Draw(im); t=26+8*len(nome); d.rectangle((w//2-t//2,82,w//2+t//2,102),fill=INK); d.rectangle((w//2-t//2+1,83,w//2+t//2-1,101),fill='#1f6b5e'); pix(d,w//2,86,nome,'#ffe680','#123f3b'); return im
def mesa():
    im,d=nova(56,40); d.rectangle((25,16,30,36),fill='#7b4a31',outline=INK); d.ellipse((6,4,49,24),fill=INK); d.ellipse((7,5,48,21),fill='#c98a52'); d.ellipse((10,6,40,16),fill='#e0a56a'); garrafa(d,24,14,7,14,('#b9e38a','#4f9a4c','#2b6a45')); d.rectangle((33,9,36,14),fill='#fff3cf')
    for x in (0,45): d.rectangle((x,20,x+10,34),fill='#8a5434',outline=INK)
    return im
def quiosque():
    im,d=nova(130,140)
    for x in (22,102): d.rectangle((x,54,x+6,136),fill='#a8683d',outline=INK)
    d.rectangle((18,92,112,137),fill=INK); d.rectangle((19,93,111,136),fill='#f2c052'); d.rectangle((15,88,115,97),fill='#d09a5b',outline=INK); [d.line((x,98,x,136),fill='#c98b35') for x in range(28,110,10)]
    for x in (38,56,74,92): d.ellipse((x-6,76,x+6,88),fill='#4aa646',outline=INK); d.rectangle((x-1,70,x,76),fill='#fff')
    c,q=nova(130,140); q.polygon([(65,4),(126,46),(124,58),(6,58),(4,46)],fill=T['m'])
    for i,x in enumerate(range(4,126,12)): q.line((65,4,x,58),fill=T['d'] if i%2 else T['l'],width=3)
    for y,k in ((22,.33),(36,.62),(50,.94)): q.line((65-62*k,y,65+62*k,y),fill=T['e'])
    im.alpha_composite(contorno(c)); return im
def barco(c1,c2):
    im,d=nova(150,66); c,q=nova(150,66); q.polygon([(4,8),(24,24),(126,24),(146,8),(130,52),(112,60),(38,60),(20,52)],fill=c1[1]); q.polygon([(8,20),(24,30),(126,30),(142,20),(138,34),(12,34)],fill=c2[1]); q.polygon([(22,48),(128,48),(112,60),(38,60)],fill=c1[2]); q.ellipse((20,14,130,34),fill='#7b4a31'); q.ellipse((26,18,124,33),fill='#54302a')
    for x in (48,76,104): q.rectangle((x-5,15,x+5,32),fill='#d09a5b')
    im.alpha_composite(contorno(c)); return im
def jangada():
    im,d=nova(150,170); c,q=nova(150,170)
    for i in range(5): q.rounded_rectangle((8+i*3,136+i*6,142-i*3,142+i*6),3,fill=('#d99a5c','#a8683d')[i%2])
    q.rectangle((70,10,75,138),fill='#7b4a31'); q.polygon([(77,14),(138,112),(77,124)],fill='#fbf0d6'); q.polygon([(77,14),(100,52),(92,122),(77,124)],fill='#fff'); q.polygon([(68,24),(68,122),(26,116)],fill='#e9dcbc'); q.ellipse((90,82,112,104),fill='#d9483b'); im.alpha_composite(contorno(c)); return im
def rede():
    im,d=nova(120,90)
    for x in (6,108): d.rectangle((x,6,x+5,86),fill='#a8683d',outline=INK)
    for i in range(0,100,8): d.line([(10+i,14+10*math.sin(math.pi*i/100)),(10+i,62+8*math.sin(math.pi*i/100))],fill='#f4efe2')
    for k in range(7): d.line([(10+i,14+k*8+10*math.sin(math.pi*i/100)) for i in range(0,101,10)],fill='#d5ccb8',width=2 if k==0 else 1)
    return im
def guardasol(c):
    im,d=nova(96,110); d.rectangle((46,30,49,106),fill='#f4efe2',outline=INK); q,e=nova(96,110)
    for i in range(6): e.pieslice((4,6,92,86),180+i*30,210+i*30,fill=c[1] if i%2 else '#fbf0d6')
    im.alpha_composite(contorno(q)); return im
def recife(n):
    im,d=nova(420,210)
    for i in range(n):
        t=6.283*i/n+rd.uniform(-.12,.12)
        if .12<t<.75: continue
        x,y,r=210+160*math.cos(t),110+66*math.sin(t),rd.randrange(20,34); c,q=nova(420,210); q.ellipse((x-r-5,y-r*.3,x+r+5,y+r*.8),fill='#eafaf0'); im.alpha_composite(c); c,q=nova(420,210); q.ellipse((x-r,y-r*.75,x+r,y+r*.6),fill='#8a6a58'); q.ellipse((x-r,y-r*.75,x+r*.6,y+r*.25),fill='#b08a6c'); q.ellipse((x-r*.7,y-r*.65,x+r*.1,y-r*.1),fill='#d3ad86'); im.alpha_composite(contorno(c))
    return im
def rocha(r):
    im,d=nova(r*2+4,int(r*1.6)+4); d.ellipse((2,2,r*2,r*1.6),fill='#766a72'); d.ellipse((2,2,r*1.6,r*1.2),fill='#978a8c'); d.ellipse((r*.4,4,r*1.1,r*.6),fill='#b9adab'); return contorno(im)
def cachoeira():
    im,d=nova(300,270)
    for x,y,r in ((40,60,40),(260,60,40),(24,130,42),(276,130,42),(50,190,40),(250,190,40),(80,34,36),(220,34,36)): p=rocha(r); im.alpha_composite(p,(max(0,min(300-p.width,x-r)),max(0,y-r//2)))
    d=ImageDraw.Draw(im); d.rectangle((92,24,208,250),fill=INK); d.rectangle((94,24,206,250),fill='#4fb7cf')
    for _ in range(90): x,y=rd.randrange(96,204),rd.randrange(26,230); d.line((x,y,x,y+rd.randrange(8,30)),fill=rd.choice(('#bdf0f0','#8fe0e4','#eafaf0','#3a9dbb')),width=2)
    for x in range(88,214,14): d.ellipse((x-12,236,x+12,262),fill='#eafaf0')
    for x in (70,230): im.alpha_composite(moita(60,34),(x-33,2))
    return im
def ponte():
    im,d=nova(150,76); d.rectangle((0,18,149,62),fill=INK); d.rectangle((1,24,148,56),fill=P['d']); [d.line((x,24,x,56),fill=P['e']) for x in range(12,148,14)]
    for y in (12,54): d.rectangle((0,y,149,y+14),fill=INK); d.rectangle((1,y+1,148,y+6),fill=P['l']); d.rectangle((1,y+7,148,y+13),fill=P['m'])
    return im
# ---------------- lugares
def marca(nome):
    f=globals().get(nome) or getattr(tx,nome)
    def g(*a,**k): r=f(*a,**k); r.info['nome']=nome; return r
    return g
for _n in ('igreja','fonte','calice','santa','altar','coqueiro','galpao','banca','mesa','barril','saco','vaso','matheus','cachoeira','forte','rocha','quiosque','barco','jangada','rede','guardasol','poste','arvore','moita','casa'): globals()[_n]=marca(_n)
A=('#7cc4f2','#3f8fd6','#2b66a6'); R=('#ffb9ad','#f2867f','#c95d66'); Y_=('#ffe59a','#f2c052','#c98b35'); V_=('#a5e0b4','#5fb98a','#3b8a68'); C_=('#ffffff','#f0e9dc','#cbbfae')
pc=[]; ad=lambda p,x,b,s=0: pc.append([p,x,b,s]); cores=[A,R,Y_,V_,C_]
def rua(x0,x1,b,k=0):
    x=x0
    while x1-x>=96:
        w=min(rd.choice((112,124,136,148)),x1-x)
        if x1-x-w<96: w=min(x1-x,170)
        c=cores[(k:=k+1)%5]; pt=rd.randrange(16,30); ad(casa(w-12,c,porta=pt,jan=(pt+42,) if w<150 else (pt+42,pt+84)),x+w/2,b); x+=w+4
rua(640,1420,250); rua(640,960,420,2); rua(1090,1420,420,1); rua(1300,1440,600,3); rua(1300,1440,780,1); rua(440,640,700,1); rua(440,640,880,3); rua(20,200,900,2); rua(20,860,1580,0); rua(1200,1440,1580,2); rua(20,230,1800,3); rua(20,230,1980,1)
ad(igreja(),1008,928); ad(fonte(),720,1408); ad(calice(),1008,1344,60); ad(santa(),1296,1408)
ad(altar(),1008,1600); ad(coqueiro(140,8),896,1590,12); ad(coqueiro(140,-8),1146,1590,12)
ad(galpao(340,C_,'PEIXARIA',0),240,1120); ad(galpao(330,Y_,'BORA BORA',0),208,1408)
PX=('#8fb6cc','#e8f6fb'); ad(banca(A,[PX]*3),110,1184,50); ad(banca(A,[PX,('#f2867f','#ffd0c4'),PX]),344,1184,50)
for x,y in ((90,1450),(180,1470),(290,1455),(400,1440)): ad(mesa(),x,y,22)
for x,y in ((420,1390),(448,1396)): ad(barril(),x,y,13)
M0=688; B0=1920; ad(matheus(),M0,B0)
LJ=('#f08a2e','#ffc27a'); VE=('#d9483b','#ff9d7a'); VR=('#6cc04a','#c4ec8a'); AM2=('#f6c83a','#fff0a8')
for dx,c,it in ((-392,VM,(LJ,VE,VR)),(-262,VD,(AM2,LJ,VE)),(232,VM,(VR,AM2,LJ)),(366,VD,(VE,VR,AM2))): ad(banca(c,it),M0+dx,B0+50,52)
for dx,dy,p in ((-148,16,barril()),(-120,20,barril()),(120,16,saco()),(146,22,saco('#e8dcc0','#c2ae86')),(-70,12,vaso()),(70,12,vaso())): ad(p,M0+dx,B0+dy,14)
_t=O('tilesets/igarasselva/terminal.png').resize((208,176),0); _t.info['nome']='terminal'; ad(_t,1288,1920)
ad(cachoeira(),300,268,-1)
ad(forte(),2128,352)
for x,y in ((1960,392),(2010,410),(2070,424),(2140,428),(2210,420),(2280,404),(2340,384),(2392,350),(2424,300),(2436,240),(2424,180),(2400,110)): ad(rocha(rd.randrange(24,38)),x,y+rd.randrange(-6,8),26)

for x,y in ((1880,700),(1880,1290),(1880,1780)): ad(quiosque(),x,y,46)
for x,y,c in ((1980,640,(A,R)),(2010,730,(VD,Y_)),(2010,1640,(VM,A)),(2090,1880,(A,Y_))): ad(barco(*c),x,y,60)
ad(jangada(),2180,1270,50); ad(rede(),1960,900,0); ad(rede(),2080,1500,0); ad(rede(),1960,1950,0)
for x,y,c in ((2000,1130,VM),(2090,1100,A),(1970,1420,Y_)): ad(guardasol(c),x,y,16)
for x,y in ((1850,560),(1860,980),(1870,1500),(1880,1990),(1900,480)): ad(coqueiro(150,rd.choice((-10,10))),x,y,13)
for x,y in ((700,1010),(1330,1010),(540,1290),(1440,1200),(1470,470),(1470,760),(560,1010)): ad(coqueiro(140,8),x,y,13)
for y in (330,640,940,1240,1560,1860): ad(poste(),1640,y,12)
for x,y in ((880,1130),(1140,1130),(880,1420),(1140,1420),(690,680),(690,500),(1200,1660)): ad(poste(),x,y,12)
for x,y in ((860,960),(1160,960)): ad(vaso(),x,y,13)
for x,y in ((560,1180),(1480,1010),(1500,300)) : ad(arvore(),x,y,20)
for x,y in ((590,1420),(850,1400),(1180,1400),(1430,1400)): ad(moita(56,34,flor=('#f06aa8','#ffd0e4')),x,y)
# flores: primavera, ipê e canteiros
PRI=[('#ffc4e0','#f27ab4','#c94a8e','#8c2f6c'),('#ffd9a8','#f59a5a','#d06a3c','#8f4030')]
def florida(t,forma='larga'): r=tx.arvore(t,forma); r.info['nome']='florida'; return r
for x,y,k in ((430,1180,0),(540,1250,1),(1420,1060,0),(1500,1100,1),(1440,330,0),(680,760,0),(560,1030,0),(60,1010,0),(1470,1500,0),(1240,1000,0),(1560,1540,1),(250,1800,0)): ad(florida(PRI[k],rd.choice(('larga','baixa'))),x,y,22)
for x,y in ((480,1290),(1530,900),(610,470)): ad(marca('ipe')(),x,y,24)
FL=(('#f06aa8','#ffd0e4'),('#ffd84d','#d9683f'),('#fff6e0','#ffd84d'))
for x0,x1,y in ((560,880,1430),(1150,1450,1434),(660,700,440),(660,700,560),(1385,1530,1090),(1400,1500,350),(380,600,1290),(490,620,1050)):
    for x in range(x0,x1,46): ad(moita(48,30,flor=rd.choice(FL)),x,y+rd.randrange(-6,6))
for y in range(170,1990,150): 
    if all(abs(y-q)>60 for q in (620,1060,1380,1790)): ad(moita(44,34,flor=FL[0]),1586,y,16)
def banco_():
    q,d=nova(64,40); d.rectangle((2,4,61,14),fill='#c98a52',outline=INK); d.line((3,9,60,9),fill='#8a5434'); d.rectangle((0,20,63,28),fill='#d99a5c',outline=INK)
    for x in (6,52): d.rectangle((x,14,x+5,38),fill='#4b4a5e',outline=INK)
    return q
for x,y in ((880,1360),(1140,1360),(860,1080),(1160,1080),(1760,420),(1760,860),(1760,1240),(1760,1660)): ad(marca('banco_')(),x,y,26)
# mata do noroeste e do alto, com as árvores de Igarasselva
arv=[tx.HD[f'arvore{i}']() for i in (0,1,2,3,4,5)]+[tx.palmeira()]
for _a in arv: _a.info['nome']='mata'
livre=trilha|rio|pedra; ocup=np.array(mascara(lambda d:(d.rectangle((130,0,470,330),fill=255),d.rectangle((1600,90,1840,400),fill=255),d.rectangle((1840,100,3072,460),fill=255))))>0
for y in range(40,900,44):
    for x in range(-10+(y//44%2)*34,2330,70):
        X_,Y0=x+rd.randrange(-10,10),y+rd.randrange(-8,8)
        if X_>1590 and (Y0>110 or X_>2300): continue
        x0,x1=max(0,X_-34),min(W-1,X_+34); r0=slice(max(0,Y0-100),Y0+4)
        if (livre|ocup)[r0,x0:x1].any(): continue
        ad(rd.choice(arv),X_,Y0,22)
for x,y in ((1880,190),(1960,250),(1860,370),(2380,60)): ad(marca('palmeira')() if x<2300 else moita(60,34),x,y,14)

# ---------------- o que o jogo lê
T=32; C,L=W//T,H//T
# Quanto do chão cada peça ocupa, contado da base: (largura, fundo, recuo da base), em pontos.
CHAO={'casa':(0,64,0),'igreja':(0,192,30),'fonte':(190,76,4),'calice':(120,40,0),'santa':(180,58,0),'altar':(170,64,4),'galpao':(0,96,0),'banca':(104,30,0),'mesa':(50,24,0),
 'matheus':(0,128,0),'cachoeira':(0,230,10),'forte':(0,128,0),'quiosque':(94,44,0),'barco':(136,36,0),'jangada':(130,32,0),'rede':(108,16,0),'terminal':(192,128,0),'banco_':(60,26,0),'ipe':(40,26,0)}
SOLTAS=('moita',); PREDIO=('casa','igreja','galpao','matheus','forte','terminal','quiosque')
solido=np.zeros((L,C),int); agua=np.zeros((L,C),bool); med=lambda m:m.reshape(L,T,C,T).mean((1,3))
def ocupa(x0,y0,x1,y1,v,parte=.35):
    for cy in range(max(0,int(y0//T)),min(L,int(-(-y1//T)))):
        for cx in range(max(0,int(x0//T)),min(C,int(-(-x1//T)))):
            a=(min(x1,cx*T+T)-max(x0,cx*T))*(min(y1,cy*T+T)-max(y0,cy*T))
            if a>=parte*T*T: solido[cy,cx]=max(solido[cy,cx],v)
for q in pc:
    p,x,b,_=q; n=p.info['nome']
    if n=='casa': b=q[2]=round(b/T)*T
    if n in SOLTAS: continue
    if n in CHAO: w,f,r=CHAO[n]; w=w or p.width-12; ocupa(x-w/2,b-r-f,x+w/2,b-r,2 if n in PREDIO else 1)
    else:                                                 # tronco, poste, vaso: a célula em que a base está
        cx=int(x//T); 
        if n not in ('mata','rocha'): x=q[1]=cx*T+16; b=q[2]=int(b//T)*T+26
        if 0<=b-4<H and 0<=cx<C: solido[int((b-4)//T),cx]=max(1,solido[int((b-4)//T),cx])
        if n=='mata':
            for dx,dy in ((-1,0),(1,0),(0,-1)):
                if 0<=cx+dx<C and 0<=int((b-4)//T)+dy<L and not (trilha|pedra)[int(b//T+dy)*T+16 if 0<=int(b//T+dy)*T+16<H else 0,(cx+dx)*T+16]: solido[int((b-4)//T)+dy,cx+dx]=max(1,solido[int((b-4)//T)+dy,cx+dx])
for x,ys in ((50,((110,560),(680,1000),(1120,1310),(1450,1720),(1850,2048))),(56,((400,640),(760,1000),(1120,1310),(1450,1720),(1850,2048)))):
    for y0,y1 in ys: ocupa(x*T,y0,x*T+T,y1,1,.5)
agua=med(mar|rio)>.45
PONTES=[(268,452),(332,650)]
for x,y in PONTES: agua[int((y-60)//T)+0:int((y-6)//T)+1,int((x-75)//T):int((x+74)//T)+1]=False
terr=np.full((L,C),'0'); terr[med(areia)>.5]='7'; terr[med(trilha)>.45]='2'; terr[med(pedra)>.5]='6'; terr[:,51:56]=np.where(np.arange(L)[:,None]>=3,'6',terr[:,51:56]); terr[agua]='3'
for x,y in PONTES: terr[int((y-60)//T):int((y-6)//T)+1,int((x-75)//T):int((x+74)//T)+1]='2'
solido[41:44,4:9]=0; terr[40:44,4:9]='0'                  # o Bora Bora ocupa as células dele (data/bars.json)
CHEGADA=(42,61)
GENTE={'silvestre':(43,60),'seu_matheus':(24,61),'quiteria':(5,36),'cida_coco':(61,40),'bastiao':(68,11),'frei_damasio':(34,29),'seu_mare':(65,41),'dona_nene':(25,30),'olivia':(53,22),'juninho':(27,39),'ze_da_rede':(64,52)}
livre_=lambda x,y:0<=x<C and 0<=y<L and not solido[y,x] and not agua[y,x]
BAR={(x,y) for x in range(4,9) for y in range(41,44)}; ONIBUS={(x,y) for x in range(44,50) for y in range(57,60)}
def alcance():
    v={CHEGADA}; f=[CHEGADA]
    while f:
        x,y=f.pop()
        for q in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in v and livre_(*q) and q not in BAR|ONIBUS|set(GENTE.values()): v.add(q); f.append(q)
    return v
v=alcance()
for n,(x,y) in GENTE.items():
    assert livre_(x,y) and (x,y) not in BAR|ONIBUS, ('gente em parede',n)
    assert any(q in v for q in ((x+1,y),(x-1,y),(x,y+1),(x,y-1))), ('gente sem acesso',n)
for y in range(L):
    for x in range(C):
        if (x,y) not in v and not agua[y,x] and not solido[y,x] and (x,y) not in BAR|ONIBUS|set(GENTE.values()): solido[y,x]=1
MARCOS=[(31,30,'Igreja das Garrafas Azuis'),(22,45,'Fonte da Garrafa'),(31,43,'Cálice Dourado'),(40,45,'Santa da Garrafa'),(66,12,'Forte'),(14,10,'Cachoeira'),(66,40,'Jangada'),(21,61,'Matheus')]
RUIM=[n for x,y,n in MARCOS if (x,y) not in v]
for x,y in ((31,29),(31,50),(66,11),(21,60),(7,35),(68,40),(40,60),(6,44)): RUIM+=[(x,y)] if (x,y) not in v else []
# ---------------- grava
ART=__import__('pathlib').Path(G)/'tilesets'/'jangamarelo'; ART.mkdir(exist_ok=True)
for f in ART.glob('*.png'): f.unlink()
for x,y in PONTES: q=ponte(); im.alpha_composite(q,(x-q.width//2,y-q.height+1))
for x,y in ((2780,480),(2770,1080),(2800,1700)): q=recife(17); im.alpha_composite(q,(x-q.width//2,y-q.height+1))
s=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(s)
for p,x,b,k in pc:
    if k>0: d.ellipse((x-k,b-5,x+k,b+5),fill=(48,28,60,85))
    elif k==0: d.rectangle((x-p.width/2+6,b-2,x+p.width/2-6,b+5),fill=(48,28,60,70))
im.alpha_composite(s); im.convert('RGB').quantize(256,dither=0).save(ART/'chao.png',optimize=True)
def quadros(p):                                           # a água da cachoeira desce em 4 quadros
    o=Image.new('RGBA',(p.width*4,p.height)); a=np.array(p); m=a[26:236,94:207].copy()
    for i in range(4): b=a.copy(); b[26:236,94:207]=np.roll(m,i*13,0); b[232:]=a[232:]; o.paste(Image.fromarray(b),(i*p.width,0))
    return o
feitas={}; conta={}; pecas_=[]
for p,x,b,k in sorted(pc,key=lambda t:t[2]):
    n=p.info['nome'].rstrip('_'); n={'arvore':'copada','moita':'flores','poste':'lampiao','banco':'assento','mata':'mata'}.get(n,n)   # nomes que island_map.gd não trata à parte
    if p.width%2 or p.height%2: z=Image.new('RGBA',(p.width+p.width%2,p.height+p.height%2)); z.paste(p,(0,z.height-p.height)); p=z
    h=hashlib.md5(p.tobytes()).hexdigest()
    if h not in feitas:
        conta[n]=conta.get(n,0)+1; feitas[h]=n if n in('cachoeira','matheus','forte','igreja','terminal') else f'{n}_{conta[n]}'
        (quadros(p) if n=='cachoeira' else p).save(ART/(feitas[h]+'.png'),optimize=True)
    pecas_.append([feitas[h],round((x-p.width/2)/2),round((b+1-p.height)/2)])
luz=[[round(x/2),round((b-108)/2),'ffcf87',46] for p,x,b,k in pc if p.info['nome']=='poste']+[[504,745,'ffcf87',60],[1041,140,'ff9a4a',40],[1087,140,'ff9a4a',40]]
json.dump({'size':[C,L],'hd':True,'spawn':CHEGADA,'bus':[44,57],'people':GENTE,'fishing':[[[69,44],[73,44]],[[70,48],[74,48]]],
 'tiles':[''.join(r) for r in terr],'solid':[''.join(map(str,r)) for r in solido],'pieces':pecas_,'landmarks':[list(m) for m in MARCOS],'lights':luz},open(ART/'vila.json','w'),ensure_ascii=False,separators=(',',':'))
for n,(x,y,l) in dict(grama=(1000,20,16),areia=(1900,1000,16),terra=(1770,215,16),agua=(2700,1300,16),pedra=(1200,1080,16)).items(): im.crop((x,y,x+l,y+l)).convert('RGBA').save(ART/f'{n}.png')
q=coqueiro(140,8); q.resize((q.width//2,q.height//2),Image.LANCZOS).save(ART/'arvore.png')
q=casa(112,A,porta=20,jan=(62,)); q.resize((q.width//2,q.height//2),Image.LANCZOS).save(ART/'casa.png')
# vista inteira, para a tela de carregamento e para conferir
o=im.copy()
for p,x,b,k in sorted(pc,key=lambda t:t[2]):
    X0,Y0=int(x-p.width/2),int(b-p.height+1); cx,cy=max(0,-X0),max(0,-Y0); p=p.crop((cx,cy,min(p.width,W-X0),min(p.height,H-Y0))); o.alpha_composite(p,(X0+cx,Y0+cy))
f=o.crop((1100,560,1948,1040)).convert('RGB'); f=Image.blend(f,Image.new('RGB',f.size,'#1b1430'),.28); f.quantize(200,dither=0).save(G+'ui/carregamento/fundo_jangamarelo.png',optimize=True)
if len(sys.argv)>1:                                       # caminho de uma foto com o que bloqueia
    d=ImageDraw.Draw(o,'RGBA')
    for y in range(L):
        for x in range(C):
            if solido[y,x] or agua[y,x]: d.rectangle((x*T,y*T,x*T+T-1,y*T+T-1),fill=(255,0,0,80) if solido[y,x] else (0,0,255,60))
    for x,y in GENTE.values(): d.ellipse((x*T,y*T,x*T+T,y*T+T),fill=(255,255,0,255))
    o.convert('RGB').resize((W//2,H//2)).save(sys.argv[1])
assert not RUIM,('fora de alcance',RUIM)
print(len(pecas_),'peças,',len(feitas),'desenhos')
