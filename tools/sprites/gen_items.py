"""Frascos, ingredientes e ícones de equipamento."""
from PIL import Image, ImageDraw, ImageFilter
from pixel_motifs import icon, ELEMENTS, GOLD, STEEL, WOOD
from sprite_utils import ROOT, OUTLINE, export_icons

EXTRA={"gelo":("#77b9d5","#457da7","#c7edf0"),
       "eletricidade":("#d6ac39","#9a7430","#fff087"),
       "metal":STEEL}


def potion(name,cols,index):
    b,s,l=cols; im=Image.new("RGBA",(16,16)); d=ImageDraw.Draw(im)
    d.polygon([(5,1),(10,1),(10,3),(9,3),(9,6),(12,8),(13,11),(12,14),(3,14),(2,11),(3,8),(6,6),(6,3),(5,3)],fill=OUTLINE)
    d.rectangle((6,2,9,3),fill="#b6844c")
    d.rectangle((7,4,8,6),fill="#9bbac5")
    d.polygon([(5,8),(10,8),(12,10),(11,13),(4,13),(3,11)],fill=s)
    d.polygon([(5,8),(10,8),(11,10),(9,12),(4,12),(4,10)],fill=b)
    d.line((5,9,7,9),fill=l); d.point((5,11),fill=l)
    d.point((9+index%2,11),fill=l)
    return im


def ingredient(index,cols):
    b,s,l=cols; im=Image.new("RGBA",(16,16)); d=ImageDraw.Draw(im)
    def p(points,col=b): d.polygon(points,fill=col)
    def line(points,col=l): d.line(points,fill=col)
    if index==0:
        p([(3,12),(4,7),(9,3),(14,2),(12,9),(8,13)]); line([(3,14),(10,6)])
    elif index==1:
        d.rectangle((6,8,10,14),fill=s); p([(2,8),(4,4),(8,2),(12,4),(14,8)])
        line([(5,6),(7,4)]); d.point((10,5),fill=l)
    elif index==2:
        p([(3,10),(6,3),(10,1),(13,6),(12,12),(8,14)],s)
        p([(5,9),(8,3),(10,2),(10,10),(8,12)]); line([(8,5),(7,9)])
    elif index==3:
        d.ellipse((3,5,12,14),fill=s); d.ellipse((4,4,11,12),fill=b)
        line([(6,7),(8,5)]); line([(10,5),(12,2)],s)
    elif index==4:
        p([(2,10),(4,6),(7,3),(10,3),(14,9),(12,13),(5,14)])
        for x in (5,8,11): line([(8,5),(x,12)],l)
    elif index==5:
        p([(4,3),(8,2),(10,7),(13,11),(10,14),(6,12),(6,8)],s)
        p([(4,3),(7,3),(9,8),(10,12),(7,10)]); line([(5,4),(7,7)])
    elif index==6:
        for x,y in [(8,3),(12,6),(11,10),(5,10),(4,6)]:
            d.ellipse((x-2,y-2,x+2,y+2),fill=b)
        d.ellipse((6,6,10,10),fill=l)
    elif index==7:
        p([(2,11),(5,5),(9,3),(13,6),(14,11),(10,14),(5,13)],s)
        p([(4,9),(8,4),(12,6),(10,10)]); line([(6,7),(8,5)])
    elif index==8:
        d.ellipse((3,6,9,13),fill=s); d.ellipse((7,4,13,12),fill=b)
        line([(8,7),(10,5)])
    else:
        p([(2,11),(5,9),(5,4),(8,2),(10,7),(14,9),(12,13),(7,14)])
        line([(6,6),(8,4),(9,9)])
    alpha=im.getchannel("A").filter(ImageFilter.MaxFilter(3))
    out=Image.new("RGBA",(16,16),OUTLINE); out.putalpha(alpha); out.alpha_composite(im)
    return out


def main():
    colors=ELEMENTS|EXTRA
    potions={"pocao_"+n:potion(n,c,i) for i,(n,c) in enumerate(colors.items())}
    with Image.open(ROOT/"assets/potions/pocao_caos.png") as im:  # desenhada à parte
        potions["pocao_caos"]=im.convert("RGBA")
    export_icons("potions",potions)
    names=["folha_lunar","cogumelo_ambar","cristal_violeta","semente_faisca","concha_azul",
           "raiz_carmim","flor_dourada","mineral_cinza","baga_noturna","sal_de_vento"]
    palette=[colors[n] for n in ("natureza","terra","sombra","fogo","agua","fogo","luz","metal","sombra","ar")]
    export_icons("ingredients",{n:ingredient(i,palette[i]) for i,n in enumerate(names)})
    weapons=["espada","lanca","arco","cajado","adaga","machado","martelo","cimitarra"]
    export_icons("weapons",{n:icon(n,STEEL if n in ("espada","lanca","adaga","machado","martelo","cimitarra") else WOOD)
                            for n in weapons})


if __name__=="__main__": main()
