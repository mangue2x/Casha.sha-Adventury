"""Elementos e composição de referência da tela de criação."""
import json, unicodedata
from PIL import Image, ImageDraw
import gen_modular as mod
import gen_characters as base
from gen_ui import panel, GLYPHS, LOWER
from pixel_motifs import icon, ELEMENTS, GOLD
from sprite_utils import ROOT, save_png, write_json, preview, OUTLINE


def label(im, pos, text, color="#f4e7c9", scale=1):
    d=ImageDraw.Draw(im); x,y=pos
    accents={"\u0301":[(3,0),(4,0)],"\u0300":[(1,0),(2,0)],"\u0302":[(1,0),(2,0),(3,0)],
             "\u0303":[(1,0),(2,0),(3,0)],"\u0327":[(2,7),(1,7)]}
    for ch in text:
        dec=unicodedata.normalize("NFD",ch)
        pattern=(GLYPHS|LOWER).get(dec[0],GLYPHS["?"]).split()
        pts=[(xx+1,yy+1) for yy,row in enumerate(pattern) for xx,v in enumerate(row)
             if v=="1" and not (len(dec)>1 and yy==0)]
        if len(dec)>1: pts+=accents.get(dec[1],[])
        for px,py in pts:
            d.rectangle((x+px*scale,y+py*scale,x+(px+1)*scale-1,y+(py+1)*scale-1),fill=color)
        x+=6*scale


def character(cfg):
    parts=mod.layers(cfg,"down")
    im=Image.new("RGBA",(16,16))
    for key in mod.LAYER_ORDER:
        if key in parts: im=Image.alpha_composite(im,parts[key])
    return im


def main():
    mod.add_hair()
    out=ROOT/"assets/ui/criacao"; out.mkdir(parents=True,exist_ok=True)
    families=json.loads((ROOT/"data/families.json").read_text(encoding="utf8"))["entries"][:8]
    icons=["luz","terra","ar","sombra","fogo","agua","natureza","mapa"]
    records={}; previews=[]
    def emit(name,im):
        save_png(im,out/(name+".png")); records[name]={"file":name+".png","size":list(im.size)}
        previews.append((name,im))
    for i,f in enumerate(families):
        im=Image.new("RGBA",(64,42)); im.alpha_composite(panel(im.size))
        ic=icon(icons[i],list(ELEMENTS.values())[i%7])
        im.alpha_composite(ic,(24,6)); label(im,((64-len(f["name"])*6)//2,29),f["name"])
        emit("familia_"+f["id"],im)
        save_png(ic,out/("icone_"+f["id"]+".png"))
    classes=json.loads((ROOT/"data/classes.json").read_text(encoding="utf8"))["entries"][:8]
    motifs=["ataque","terra","alquimia","luz","ar","mapa","natureza","sombra","espada"]
    for c,m in zip(classes,motifs):
        emit("classe_"+c["id"],icon(m,GOLD if m in ("ataque","alquimia","mapa","espada") else ELEMENTS.get(m,GOLD)))
    for name,src in [("seta_esquerda","esquerda"),("seta_direita","direita")]:
        emit(name,icon(src,GOLD))
    for name,col in base.HAIRC.items():
        im=Image.new("RGBA",(16,16)); d=ImageDraw.Draw(im)
        d.rectangle((1,1,14,14),fill=OUTLINE); d.rectangle((3,3,12,12),fill=col[0])
        d.line((3,3,11,3),fill=col[2]); d.line((3,12,12,12),fill=col[1])
        emit("cor_"+name,im)
    frame=panel((144,144)); emit("moldura_preview",frame)
    cfg=dict(base.CAST[1],headwear="nenhum",accessory="cachecol")
    avatar=character(cfg)
    portrait=avatar.crop((0,0,16,11)).resize((24,17),Image.Resampling.NEAREST)
    face=Image.new("RGBA",(24,24)); face.alpha_composite(portrait,(0,3))
    emit("retrato_24",face)
    # Composição em 640×360, todos os elementos em pixels inteiros.
    screen=Image.new("RGBA",(640,360),"#30253c"); d=ImageDraw.Draw(screen)
    for y in range(0,360,8):
        for x in range(0,640,8):
            if (x//8+y//8)%2: d.rectangle((x,y,x+7,y+7),fill="#352a42")
    for x in range(0,640,32):
        d.point((x+3,5),fill="#d4a75d"); d.point((x+3,354),fill="#d4a75d")
    screen.alpha_composite(panel((624,344)),(8,8))
    label(screen,(24,16),"Ritual da Casha",scale=2)
    label(screen,(26,53),"Personagem")
    screen.alpha_composite(frame,(24,68))
    screen.alpha_composite(avatar.resize((64,64),Image.Resampling.NEAREST),(64,108))
    screen.alpha_composite(icon("esquerda",GOLD),(32,130))
    screen.alpha_composite(icon("direita",GOLD),(144,130))
    label(screen,(26,228),"Cor do cabelo")
    for i,(name,col) in enumerate(base.HAIRC.items()):
        chip=Image.open(out/("cor_"+name+".png")).convert("RGBA")
        screen.alpha_composite(chip,(26+(i%4)*32,244+(i//4)*26))
    label(screen,(202,53),"Famílias")
    positions={}
    for i,f in enumerate(families):
        x=202+(i%4)*102; y=72+(i//4)*92
        card=Image.open(out/("familia_"+f["id"]+".png")).convert("RGBA")
        screen.alpha_composite(card.resize((96,64),Image.Resampling.NEAREST),(x,y))
        positions[f["id"]]=[x,y,96,64]
    screen.alpha_composite(panel((120,28)),(488,300))
    label(screen,(506,308),"Confirmar")
    emit("tela_640x360",screen)
    write_json(out/"manifest.json",{"screen_size":[640,360],"preview_scale":4,
        "families":positions,"sprites":records,"note":"Composição de referência; posições em pixels."})
    preview([(n,i) for n,i in previews if n!="tela_640x360"],ROOT/"docs/img/criacao_x4.png",6)
    save_png(screen.resize((2560,1440),Image.Resampling.NEAREST),ROOT/"docs/img/tela_criacao_x4.png")


if __name__=="__main__": main()
