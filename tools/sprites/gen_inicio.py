"""Marca e conceito visual do menu de Piratobas, em resolução nativa."""
from gen_primordiais import ROOT,INK,spirit
from PIL import Image,ImageDraw,ImageFilter
import json,random
P=ROOT/'assets/inicio'
P.mkdir(exist_ok=True)
D=ROOT/'docs/img'
rng=random.Random(36)
letters=dict(C='01111/11001/11000/11000/11000/11001/01111',A='01110/11011/11011/11111/11011/11011/11011',S='01111/11000/11000/01110/00011/00011/11110',H='11011/11011/11011/11111/11011/11011/11011',D='11110/11011/11011/11011/11011/11011/11110',V='11011/11011/11011/11011/11011/01010/00100',E='11111/11000/11000/11110/11000/11000/11111',N='10001/11001/11101/11111/10111/10011/10001',T='11111/00100/00100/00100/00100/00100/00100',U='11011/11011/11011/11011/11011/11011/01110',R='11110/11011/11011/11110/11100/11010/11011',Y='11011/11011/01010/00100/00100/00100/00100')
def star(d,x,y,r,c):
    d.line((x-r,y,x+r,y),c);d.line((x,y-r,x,y+r),c)
    if r>=3:d.rectangle((x-1,y-1,x+1,y+1),c)
def flask():
    im=Image.new('RGBA',(36,44));d=ImageDraw.Draw(im)
    d.polygon([(13,11),(22,11),(22,19),(30,24),(32,29),(31,35),(26,40),(9,40),(4,35),(3,28),(6,23),(13,19)],'#b8fff1',INK,2)
    d.polygon([(6,28),(12,26),(22,29),(29,26),(29,34),(25,38),(10,38),(6,34)],'#10cbc2')
    d.polygon([(7,32),(14,35),(24,34),(29,30),(29,34),(25,38),(10,38)],'#2876ae')
    d.rectangle((13,7,22,14),'#d37c3c',INK);d.rectangle((12,13,23,16),'#fff2bd',INK)
    d.line((9,26,14,22),'white',2);star(d,18,30,3,'#ffffb4')
    d.rectangle((15,2,17,4),'#67fff0');d.point((22,0),'#ffffff')
    return im
def title():
    im=Image.new('RGBA',(332,102))
    for word,z,y,gap in [('CASHA.SHA',6,12,4),('ADVENTURY',3,68,5)]:
        mask=Image.new('L',im.size);d=ImageDraw.Draw(mask)
        x=(332-(len(word)*(5*z+gap)-gap))//2
        for i,ch in enumerate(word):
            if ch=='.':pos=x-3;x+=5*z+gap;continue
            top=y+int((i-4)**2/3) if z==6 else y
            for j,row in enumerate(letters[ch].split('/')):
                for k,v in enumerate(row):
                    if v=='1':
                        X=x+k*z;Y=top+j*z;d.rectangle((X,Y,X+z-1,Y+z-1),255)
            x+=5*z+gap
        edge=mask.filter(ImageFilter.MaxFilter(7 if z==6 else 5))
        for offset in range(6 if z==6 else 4,-1,-1):im.paste(INK,(0,offset,332,102+offset),edge)
        for offset in range(4 if z==6 else 2,0,-1):im.paste('#993958' if z==6 else '#27658e',(0,offset,332,102+offset),mask)
        for x in range(332):
            for r in range(100):
                if mask.getpixel((x,r)):
                    col=('#fffac8' if r<y+20 else '#ffcb54') if z==6 else '#79f6df'
                    if not mask.getpixel((x,r-1)):col='#ffffff'
                    im.putpixel((x,r),tuple(bytes.fromhex(col[1:]))+(255,))
    im.alpha_composite(flask(),(pos,15));d=ImageDraw.Draw(im)
    for x in (55,277):
        d.line((x-11,78,x+11,78),'#ffbe51');star(d,x,78,4,'#fff2bd')
    star(d,26,15,4,'#fffce7');star(d,307,54,3,'#fffce7')
    return im
def scenery():
    a=Image.new('RGB',(640,360));d=ImageDraw.Draw(a)
    for y,c in [(0,'#211d49'),(33,'#35285c'),(68,'#50346e'),(102,'#804575'),(131,'#b45376'),(158,'#ea796b'),(183,'#ffa668'),(211,'#ffd081'),(223,'#614775'),(244,'#3e416d'),(290,'#24305a')]:d.rectangle((0,y,639,359),c)
    for _ in range(130):
        x,y=rng.randrange(640),rng.randrange(135)
        star(d,x,y,rng.choice([0,0,0,1,2]),'#fbe4b4')
    d.ellipse((435,144,517,226),'#ffdf90')
    for x,y in [(86,119),(420,127),(581,82),(258,158),(0,75),(540,173)]:
        for _ in range(12):
            X=x+rng.randrange(-55,52);Y=y+rng.randrange(-9,10);d.rectangle((X,Y,X+rng.randrange(12,47),Y+3),'#f99083' if y>120 else '#915178')
    for i in range(100):
        x=rng.randrange(640);y=rng.randrange(201,223);d.polygon([(x-36,222),(x,y),(x+35,222)],'#854973')
    for _ in range(550):
        y=rng.randrange(224,360);x=rng.randrange(640);d.line((x,y,x+rng.randint(2,24),y),rng.choice(['#ffc16a','#ea796b']) if abs(x-471)<(y-199)*.52 else rng.choice(['#465480','#7670a0','#393663']))
    for x,y in [(41,188),(87,167),(141,195),(575,183),(621,153)]:
        d.rectangle((x-23,y,x+22,231),'#30294d',INK)
        d.polygon([(x-31,y+3),(x,y-25),(x+31,y+3)],'#9b4559',INK)
        d.line([(x-31,y+3),(x,y-25),(x+31,y+3)],'#ffb45b',2)
        for j in (-13,5):
            d.rectangle((x+j,y+8,x+j+8,y+21),'#ffb148',INK);d.line((x+j+4,y+8,x+j+4,y+21),INK)
        for j in (-16,16):d.rectangle((x+j,231,x+j+3,246),INK)
    for x,y in [(409,194),(431,181),(394,172)]:
        d.line([(x-4,y-2),(x,y),(x+4,y-2)],'#512b50')
    for x,y in [(518,235),(185,227)]:
        d.polygon([(x-20,y),(x+20,y),(x+12,y+6),(x-12,y+6)],INK)
        d.line((x,y-40,x,y),INK,2);d.polygon([(x-2,y-38),(x-2,y-4),(x-17,y-4)],'#f5aa79',INK)
    for side in (1,-1):
        def poly(pts,c):d.polygon([((x if side==1 else 639-x),y) for x,y in pts],c)
        poly([(0,0),(20,0),(42,45),(55,112),(41,121),(15,55),(0,40)],INK)
        for j in range(10):
            x=rng.randrange(10,115);y=rng.randrange(5,68)
            poly([(0,0),(x,0),(x+34,y),(x,y-10),(x+5,y+9),(0,y//2)],'#191832' if j%2 else '#28204a')
        poly([(0,285),(44,306),(72,296),(140,340),(220,360),(0,360)],INK)
        for _ in range(55):
            x=rng.randrange(132);y=315+x//3;poly([(x,y),(x+rng.randrange(-25,25),y-rng.randrange(8,45)),(x+9,y)],rng.choice(['#1d203c','#30436a','#27616a']))
    for j in range(7):
        y=301+j*9;w=87+j*12;d.rectangle((320-w,y,320+w,y+8),'#704054',INK);d.line((322-w,y+1,318+w,y+1),'#b36259')
    for x in (203,437):
        d.rectangle((x-6,279,x+6,341),'#492b43',INK);d.rectangle((x-8,278,x+8,287),'#bf7050',INK)
        d.rectangle((x-6,257,x+6,277),'#ffab48',INK,2);d.rectangle((x-2,260,x+2,273),'#fff49a');d.polygon([(x-9,257),(x,249),(x+9,257)],INK)
    return a.convert('RGBA')
def button(label,active):
    font=ROOT/'assets/ui/fonte_pixel.fnt'
    atlas=Image.open(font.with_suffix('.png')).convert('RGBA')
    chars={}
    for row in font.read_text().splitlines():
        if row.startswith('char '):
            v={k:int(value) for k,value in [s.split('=') for s in row.split()[1:]]}
            x,y=v['x'],v['y'];chars[chr(v['id'])]=atlas.crop((x,y,x+8,y+12))
    im=Image.new('RGBA',(176,32));d=ImageDraw.Draw(im)
    d.rounded_rectangle((0,0,175,31),5,INK)
    d.rounded_rectangle((2,2,173,27),4,'#177679' if active else '#30254c','#8affde' if active else '#ac7ca0')
    x=89-6*len(label)
    for c in label:
        if c!=' ':
            glyph=chars[c].resize((16,24),0)
            im.paste('#fff1c4',(x,3,x+16,27),glyph.getchannel('A'))
        x+=12
    if active:
        for x in (11,163):star(d,x,15,3,'#ffe586')
    return im
if __name__=='__main__':
    bg=scenery();logo=title();layers=[]
    def put(name,img,xy):
        img.save(P/(name+'.png'));bg.alpha_composite(img,xy)
        layers.append(dict(file=name+'.png',position=xy,size=img.size,frame=0))
    put('piratobas',bg.copy(),(0,0));put('logo',logo,(154,27))
    for i,(id,label) in enumerate([('continuar','CONTINUAR'),('nova','NOVA AVENTURA'),('rede','WI-FI LOCAL'),('opcoes','OPÇÕES')]):
        put(id,button(label,i==0),(232,145+36*i))
    for k,xy in [(0,(255,288)),(2,(304,291)),(5,(352,287))]:
        bg.alpha_composite(spirit(k,0).resize((32,32),0),xy)
        layers.append(dict(file='../primordiais/'+['brask','','mossu','','','bluum'][k]+'.png',frame=0,frame_size=[16,16],scale=2,position=xy))
    flask().save(P/'simbolo.png')
    (P/'manifest.json').write_text(json.dumps(dict(viewport=[640,360],layers=layers,icon='simbolo.png',filter='Nearest'),indent=2))
    for name,img in [('inicio',bg),('logo',logo)]:
        img.resize((img.width*4,img.height*4),0).save(D/(name+'_x4.png'))
    bg.save(D/'inicio.png')
