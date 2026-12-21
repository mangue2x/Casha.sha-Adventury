"""Motivos originais de 16 px usados em ícones e objetos."""
from PIL import Image, ImageDraw, ImageFilter
from sprite_utils import OUTLINE

ELEMENTS = {
 "fogo":("#dc5739","#a43732","#ffae52"),
 "agua":("#428fce","#315898","#82d8ee"),
 "natureza":("#63a54d","#387343","#b3dd71"),
 "sombra":("#7856a4","#493569","#be91df"),
 "terra":("#a0784b","#705034","#dbc086"),
 "ar":("#65aeb0","#427c90","#b6e6d7"),
 "luz":("#e8bd50","#a97936","#fff0a0"),
}
GOLD = ("#d7a84d","#906332","#ffe398")
STEEL = ("#8496ad","#53677e","#c8dfdf")
WOOD = ("#9a6541","#623e34","#d49a5a")


def icon(kind, colors=GOLD):
    im = Image.new("RGBA",(16,16)); d = ImageDraw.Draw(im)
    b,s,l = colors
    def poly(points, color=b): d.polygon(points,fill=color)
    def rect(box, color=b): d.rectangle(box,fill=color)
    def ellipse(box,color=b): d.ellipse(box,fill=color)
    def line(points,color=b,width=1): d.line(points,fill=color,width=width)
    if kind == "fogo":
        poly([(7,1),(10,5),(11,3),(14,9),(12,13),(8,14),(4,13),(2,10),(4,6),(5,9)])
        poly([(7,8),(10,11),(9,13),(6,13),(5,11)],l)
    elif kind == "agua":
        poly([(8,1),(13,8),(14,11),(11,14),(5,14),(2,11),(3,8)])
        line([(5,8),(4,10),(5,11)],l)
    elif kind == "natureza":
        poly([(3,11),(4,6),(9,3),(14,2),(13,8),(10,12),(5,13)])
        line([(3,14),(10,6)],l)
    elif kind == "sombra":
        ellipse((2,2,13,14)); d.ellipse((7,1,15,10),fill=(0,0,0,0))
        d.point((5,7),fill=l)
    elif kind == "terra":
        poly([(2,10),(5,5),(9,3),(13,6),(14,12),(10,14),(4,13)])
        poly([(5,7),(9,4),(10,7),(6,9)],l)
    elif kind == "ar":
        line([(2,6),(9,6),(11,4),(10,2),(8,2)],b,2)
        line([(1,9),(12,9),(14,11),(12,13),(10,12)],b,2)
        line([(3,12),(7,12)],l)
    elif kind == "luz":
        poly([(8,1),(10,5),(14,7),(11,10),(8,14),(6,10),(2,8),(6,5)])
        line([(8,4),(8,9)],l)
    elif kind == "inventario":
        rect((5,2,10,5),s); rect((6,3,9,5),l)
        poly([(3,6),(5,4),(11,4),(13,7),(13,13),(2,13),(2,8)])
        rect((4,8,11,12),s); rect((6,8,9,10),l)
    elif kind == "mapa":
        poly([(2,4),(6,2),(10,4),(14,2),(14,12),(10,14),(6,12),(2,14)])
        line([(6,3),(6,11)],s); line([(10,5),(10,12)],s)
        line([(3,7),(5,6),(8,9),(12,6)],l)
    elif kind == "alquimia" or kind.startswith("pocao"):
        rect((6,2,9,6),s); rect((5,1,10,3),l)
        poly([(6,5),(9,5),(10,8),(13,10),(12,14),(3,14),(2,10),(5,8)])
        line([(4,10),(9,10)],l); d.point((6,12),fill=l)
    elif kind == "missoes":
        poly([(4,2),(11,2),(13,4),(13,13),(3,13),(3,4)])
        line([(5,6),(10,6)],s); line([(5,8),(10,8)],s); line([(5,10),(8,10)],s)
    elif kind == "configuracoes":
        poly([(6,1),(9,1),(10,4),(13,3),(14,6),(12,8),(14,10),(12,13),(9,12),(8,14),(5,13),(5,11),(2,10),(2,6),(5,5)])
        d.ellipse((6,6,10,10),fill=s); d.point((7,7),fill=l)
    elif kind == "salvar":
        poly([(3,2),(12,2),(14,4),(14,13),(2,13),(2,3)])
        rect((5,3,10,6),s); rect((5,9,11,12),l)
    elif kind == "moedas":
        ellipse((2,2,13,14),s); ellipse((2,1,12,12),b)
        line([(7,4),(7,9)],l,2)
    elif kind == "ataque":
        poly([(5,10),(11,2),(14,1),(13,5),(7,12)],b)
        line([(7,9),(12,3)],l); line([(3,8),(9,13)],s,2); line([(5,11),(2,14)],b,2)
    elif kind == "habilidade":
        poly([(9,1),(3,9),(7,9),(6,14),(13,6),(9,6)],b)
        line([(8,4),(5,8)],l)
    elif kind == "interagir":
        poly([(5,9),(5,4),(6,3),(8,4),(8,7),(10,6),(13,8),(13,11),(10,14),(6,14),(2,9),(3,8)])
        line([(6,5),(6,9)],l)
    elif kind == "menu":
        for y in (4,8,12): line([(3,y),(12,y)],b,2)
    elif kind in ("esquerda","direita"):
        pts=[(10,2),(4,8),(10,14),(12,12),(8,8),(12,4)]
        if kind == "direita": pts=[(15-x,y) for x,y in pts]
        poly(pts); d.point((8,5),fill=l)
    elif kind == "espada" or kind == "adaga" or kind == "cimitarra":
        tip = [(13,1),(14,5)] if kind != "cimitarra" else [(14,1),(14,6),(10,10)]
        poly([(5,10)]+tip+[(7,12)],b); line([(7,9),(12,4)],l)
        line([(3,9),(9,14)],s,2); line([(5,12),(2,14)],b,2)
        if kind == "adaga": d.point((12,2),fill=(0,0,0,0))
    elif kind == "lanca":
        line([(2,14),(12,4)],b,2); poly([(9,5),(13,1),(14,1),(13,6),(11,8)],l)
    elif kind == "arco":
        d.arc((2,1,13,14),270,90,fill=b,width=2); line([(8,2),(8,13)],s)
        line([(3,8),(13,8)],l)
    elif kind == "cajado":
        line([(3,14),(10,5)],b,2); ellipse((8,1,14,7),s); ellipse((9,1,13,5),l)
    elif kind in ("machado","martelo"):
        line([(3,14),(11,4)],b,2)
        if kind == "machado": poly([(7,3),(12,1),(14,5),(11,8),(8,6)],l)
        else: poly([(7,2),(10,1),(14,5),(12,8),(6,4)],l)
    elif kind.startswith("ingrediente"):
        n = int(kind.split("_")[-1])
        if n%3 == 0:
            poly([(4,12),(3,8),(7,3),(11,2),(13,7),(11,12),(7,14)])
            line([(5,11),(10,5)],l)
        elif n%3 == 1:
            ellipse((3,6,10,13)); ellipse((8,5,14,12)); line([(8,6),(10,2)],s,2)
        else:
            poly([(2,12),(4,6),(7,8),(9,2),(13,5),(14,12),(10,14)])
            line([(8,10),(10,5)],l)
    else:
        raise ValueError(kind)
    # Contorno externo de um pixel, sem antialias.
    alpha = im.getchannel("A")
    border = alpha.filter(ImageFilter.MaxFilter(3))
    out = Image.new("RGBA",(16,16),OUTLINE); out.putalpha(border)
    out.alpha_composite(im)
    return out
