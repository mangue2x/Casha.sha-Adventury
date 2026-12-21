"""Arte original da abertura e do salão de partida."""
from PIL import Image, ImageDraw
import random
from sprite_utils import ROOT, OUTLINE, save_png, write_json, preview

O=OUTLINE
STONE=("#51465e","#342b42","#806b80")
GOLD=("#d5a451","#8f603c","#ffe19a")
TEAL=("#4ea9aa","#32677c","#9ce6d1")


def title():
    im=Image.new("RGBA",(320,180),"#312941"); d=ImageDraw.Draw(im)
    d.rectangle((0,0,319,52),fill="#40344f")
    rng=random.Random(42)
    for _ in range(90):
        x=rng.randrange(320); y=rng.randrange(48)
        d.point((x,y),fill="#ad90a0")
    d.ellipse((235,11,267,43),fill="#d6ac72")
    d.rectangle((237,19,264,20),fill="#b18469")
    d.polygon([(0,60),(24,30),(47,49),(78,26),(117,60),(163,34),(188,57),
               (220,36),(251,59),(290,28),(319,53),(319,95),(0,95)],fill="#584360")
    d.polygon([(0,76),(35,49),(63,70),(95,45),(121,71),(166,51),(208,78),
               (246,50),(276,68),(302,46),(319,59),(319,110),(0,110)],fill="#48394f")
    # Fortaleza e torre central ao fundo.
    d.rectangle((188,66,286,103),fill=O)
    d.rectangle((190,68,284,99),fill=STONE[0])
    for x in (190,215,244,271):
        d.rectangle((x,59,x+13,97),fill=O)
        d.rectangle((x+2,61,x+11,94),fill=STONE[0])
        d.rectangle((x+3,63,x+5,92),fill=STONE[2])
        for xx in (x,x+5,x+10): d.rectangle((xx,56,xx+3,61),fill=O)
        d.rectangle((x+5,70,x+8,77),fill=O)
        d.line((x+6,72,x+6,75),fill=GOLD[0])
    d.polygon([(0,101),(40,87),(86,95),(126,80),(175,98),(219,87),
               (273,98),(319,85),(319,179),(0,179)],fill="#302b40")
    d.polygon([(208,180),(236,125),(251,99),(263,99),(255,128),(286,180)],fill="#675066")
    for _ in range(120):
        x=rng.randrange(320); y=rng.randrange(105,180)
        if 215<x<282: continue
        d.line((x,y,x+2,y-1),fill="#42374c")
    # Moldura ornamental nos cantos.
    for x,y,sx,sy in [(2,2,1,1),(317,2,-1,1),(2,177,1,-1),(317,177,-1,-1)]:
        d.line((x,y,x+sx*16,y),fill=GOLD[0],width=1)
        d.line((x,y,x,y+sy*12),fill=GOLD[0],width=1)
        d.point((x+sx*3,y+sy*3),fill=GOLD[2])
    return im.resize((640,360),Image.Resampling.NEAREST)


def floor(variant):
    im=Image.new("RGBA",(16,16),STONE[1]); d=ImageDraw.Draw(im)
    d.rectangle((1,1,14,14),fill=STONE[0])
    d.line((2,1,13,1),fill=STONE[2])
    d.line((1,2,1,12),fill=STONE[2])
    d.line((3,14,14,14),fill=STONE[1])
    if variant==1: d.line((10,5,8,7,10,9),fill=STONE[1])
    if variant==2: d.point((5,9),fill=STONE[2]); d.point((11,11),fill=STONE[1])
    return im


def portal(frame):
    im=Image.new("RGBA",(48,48)); d=ImageDraw.Draw(im)
    d.polygon([(4,43),(4,20),(8,9),(17,3),(30,3),(39,9),(44,20),(44,43)],fill=O)
    d.polygon([(7,40),(7,20),(11,11),(18,6),(29,6),(37,12),(41,21),(41,40)],fill=STONE[0])
    d.line([(9,35),(9,20),(13,12),(19,8),(28,8)],fill=STONE[2],width=2)
    d.polygon([(13,40),(13,21),(17,15),(22,12),(27,12),(33,17),(35,23),(35,40)],fill=O)
    d.polygon([(16,39),(16,22),(20,17),(24,15),(29,18),(32,23),(32,39)],fill=TEAL[1])
    for y in range(20,39):
        x=18+((y+frame*3)//3)%8
        d.line((x,y,min(x+3,31),y),fill=TEAL[0])
        if (y+frame)%5==0: d.point((x,y),fill=TEAL[2])
    d.polygon([(20,8),(24,5),(28,8),(24,12)],fill=GOLD[0],outline=O)
    d.rectangle((2,40,45,45),fill=O); d.line((4,41,43,41),fill=GOLD[0],width=2)
    return im


def station(kind):
    im=Image.new("RGBA",(32,32)); d=ImageDraw.Draw(im)
    d.polygon([(2,25),(6,22),(25,22),(30,26),(28,30),(4,30)],fill=O)
    d.polygon([(4,25),(8,23),(24,23),(28,26),(26,28),(6,28)],fill=STONE[0])
    if kind=="personagem":
        d.rectangle((12,10,19,25),fill=O); d.rectangle((14,11,17,24),fill=STONE[2])
        d.polygon([(8,8),(11,3),(20,3),(24,8),(20,15),(12,15)],fill=O)
        d.polygon([(10,8),(13,5),(19,5),(22,8),(18,13),(13,13)],fill=TEAL[0])
        d.line((13,7,17,6),fill=TEAL[2])
    elif kind=="bau":
        d.rectangle((5,14,26,25),fill=O); d.rectangle((7,16,24,23),fill="#88533d")
        d.polygon([(5,15),(8,10),(23,10),(26,15)],fill=O)
        d.line((8,13,23,13),fill=GOLD[0],width=2)
        d.rectangle((14,15,18,20),fill=GOLD[0]); d.point((16,18),fill=O)
    elif kind=="alquimia":
        d.rectangle((5,23,26,26),fill=O); d.rectangle((7,23,24,24),fill=GOLD[0])
        d.polygon([(13,6),(19,6),(19,12),(25,20),(22,23),(9,23),(6,20),(13,12)],fill=O)
        d.polygon([(13,16),(19,16),(22,20),(20,21),(10,21),(9,19)],fill=TEAL[0])
        d.line((14,9,14,15),fill=TEAL[2]); d.line((13,7,19,7),fill=GOLD[0],width=2)
    elif kind=="forja":
        d.rectangle((10,18,22,26),fill=O); d.rectangle((12,19,20,24),fill=STONE[0])
        d.polygon([(3,12),(27,12),(29,15),(22,19),(10,19),(4,16)],fill=O)
        d.line((5,13,25,13),fill=STONE[2],width=2)
        d.polygon([(11,10),(13,5),(16,8),(18,3),(21,9),(19,11)],fill="#df7045")
        d.point((17,8),fill=GOLD[2])
    else:
        d.rectangle((8,8,24,26),fill=O); d.rectangle((10,10,22,23),fill="#815746")
        d.rectangle((11,4,21,10),fill=GOLD[0]); d.rectangle((12,12,20,19),fill="#dbc18d")
        d.line((13,14,19,14),fill="#92694b"); d.line((13,17,18,17),fill="#92694b")
    return im


def button(state):
    im=Image.new("RGBA",(48,24)); d=ImageDraw.Draw(im)
    col={"normal":STONE[0],"foco":"#68546c","pressionado":STONE[1],"desativado":"#41394a"}[state]
    rim=GOLD[0] if state=="foco" else STONE[2] if state!="desativado" else STONE[0]
    d.polygon([(3,0),(44,0),(47,3),(47,20),(44,23),(3,23),(0,20),(0,3)],fill=O)
    d.rectangle((2,3,45,20),fill=rim); d.rectangle((4,4,43,18),fill=col)
    d.line((5,19,42,19),fill=STONE[1])
    return im


def stretch(im, size, m=8):
    """Amplia em nove partes, como o StyleBoxTexture do jogo."""
    w,h=im.size; W,H=size; out=Image.new("RGBA",size)
    for x0,x1,X0,X1 in ((0,m,0,m),(m,w-m,m,W-m),(w-m,w,W-m,W)):
        for y0,y1,Y0,Y1 in ((0,m,0,m),(m,h-m,m,H-m),(h-m,h,H-m,H)):
            out.paste(im.crop((x0,y0,x1,y1)).resize((X1-X0,Y1-Y0),Image.Resampling.NEAREST),(X0,Y0))
    return out


def wall():
    im=Image.new("RGBA",(16,16),STONE[1]); d=ImageDraw.Draw(im)
    for x,y,w in [(0,1,8),(9,1,7),(-4,9,8),(5,9,10)]:
        d.rectangle((x,y,x+w-1,y+6),fill=STONE[0])
        d.line((x+1,y,x+w-2,y),fill=STONE[2])
    return im


def banner():
    im=Image.new("RGBA",(16,32)); d=ImageDraw.Draw(im)
    d.rectangle((0,1,15,3),fill=O); d.line((1,2,14,2),fill=GOLD[0])
    d.polygon([(2,4),(13,4),(13,26),(8,31),(2,26)],fill=O)
    d.polygon([(4,5),(11,5),(11,25),(8,28),(4,25)],fill=TEAL[1])
    d.line((5,6,5,23),fill=TEAL[0])
    d.polygon([(8,10),(11,15),(8,19),(5,15)],fill=GOLD[0])
    return im


def main():
    out=ROOT/"assets/ui/abertura"; out.mkdir(parents=True,exist_ok=True)
    save_png(title(),out/"fundo.png")
    for s in ("normal","foco","pressionado","desativado"):
        save_png(button(s),out/("botao_"+s+".png"))
    lobby=ROOT/"assets/lobby"; lobby.mkdir(parents=True,exist_ok=True)
    for i in range(3): save_png(floor(i),lobby/("piso_"+str(i)+".png"))
    save_png(wall(),lobby/"parede.png"); save_png(banner(),lobby/"estandarte.png")
    portal_sheet=Image.new("RGBA",(192,48))
    for i in range(4): portal_sheet.paste(portal(i),(i*48,0))
    save_png(portal_sheet,lobby/"portal.png")
    kinds=["personagem","bau","alquimia","forja","missoes"]
    for k in kinds: save_png(station(k),lobby/(k+".png"))
    # Prancha de prévia em 4× dos sprites individuais.
    preview([(k,station(k)) for k in kinds]+[("portal",portal(1))]+
            [("piso "+str(i),floor(i)) for i in range(3)],ROOT/"docs/img/lobby_x4.png",3)
    from gen_creation import label
    mock=title()
    overlay=Image.new("RGBA",mock.size)
    ImageDraw.Draw(overlay).rectangle((16,58,268,236),fill=(31,20,41,220))
    mock=Image.alpha_composite(mock,overlay)
    label(mock,(32,70),"Casha.sha",scale=3); label(mock,(32,98),"Adventury",scale=3)
    for state,text,y in [("foco","Singleplayer",148),("desativado","Multiplayer - off",190)]:
        mock.alpha_composite(stretch(button(state),(220,36)),(32,y))
        label(mock,(32+(220-len(text)*12)//2,y+10),text,scale=2)
    label(mock,(12,338),"v0.0.1")
    save_png(mock,ROOT/"docs/img/abertura_640.png")
    write_json(out/"manifest.json",{"background":"fundo.png","size":[640,360],
        "buttons":{s:{"file":"botao_"+s+".png","slice_margins":[8,8,8,8]}
                   for s in ("normal","foco","pressionado","desativado")}})
    write_json(lobby/"manifest.json",{"tile_size":[16,16],"floor":["piso_0.png","piso_1.png","piso_2.png"],
        "wall":"parede.png","banner":"estandarte.png",
        "portal":{"file":"portal.png","frame_size":[48,48],"frames":4,"fps":6},
        "stations":{k:{"file":k+".png","size":[32,32]} for k in kinds}})


if __name__=="__main__": main()
