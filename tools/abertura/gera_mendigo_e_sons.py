"""Corpo do mendigo da roda e os sons da abertura (batida, patinho e celular).

Uso: python tools/abertura/gera_mendigo_e_sons.py
"""
import sys, wave, struct, math, random
from pathlib import Path

from PIL import Image
r = str(Path(__file__).resolve().parents[2])
s=Image.open(r+"/assets/characters/mendigo.png").convert("RGBA")
o=Image.new("RGBA",(112,16))
for i,c in enumerate([3,4,5,2,6,7,8]): o.paste(s.crop((c*16,32,c*16+16,48)),(i*16,0))
o.save(r+"/assets/creatures/mendigo.png")
SR=22050
def grava(n,a):
    m=max(abs(x) for x in a) or 1
    w=wave.open(r+"/assets/audio/abertura/"+n,"wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b"".join(struct.pack("<h",int(x/m*26000)) for x in a)); w.close()
random.seed(4)
# batida na madeira: grave curto, com estalo
def batida():
    a=[];lp=0
    for i in range(int(SR*.42)):
        t=i/SR; n=random.uniform(-1,1); lp+=.18*(n-lp)
        a.append(math.sin(2*math.pi*(92+60*math.exp(-t*60))*t)*math.exp(-t*17)+.55*math.sin(2*math.pi*213*t)*math.exp(-t*30)+1.6*lp*math.exp(-t*70))
    return a
grava("batida.wav",batida())
# quack: serra com dois formantes, descendo
def quack():
    a=[];ph=0;y1=y2=z1=z2=0
    N=int(SR*.24)
    for i in range(N):
        t=i/SR; f=330-330*t+18*math.sin(t*2*math.pi*38); ph=(ph+f/SR)%1
        x=(2*ph-1)
        def res(x,y1,y2,fc,bw):
            q=math.exp(-math.pi*bw/SR); return x+2*q*math.cos(2*math.pi*fc/SR)*y1-q*q*y2
        n=res(x,y1,y2,1150,160); y2,y1=y1,n
        m=res(x,z1,z2,2300,260); z2,z1=z1,m
        env=min(1,t/.012)*min(1,(N-i)/SR/.07)
        a.append((n*.6+m*.5)*env)
    return a
grava("quack.wav",quack())
# celular vibrando: dois pulsos
a=[]
for i in range(int(SR*.6)):
    t=i/SR; on=(t<.2) or (.3<t<.5)
    a.append((math.sin(2*math.pi*155*t)+.4*math.sin(2*math.pi*310*t)+.25*random.uniform(-1,1))*(1 if on else 0))
grava("celular.wav",a)
