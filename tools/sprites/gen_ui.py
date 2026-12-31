"""HUD, controles, painéis, ícones e fonte bitmap."""
import unicodedata
from PIL import Image, ImageDraw
from sprite_utils import ROOT, OUTLINE, save_png, write_json, preview
from pixel_motifs import icon, ELEMENTS, GOLD, STEEL, WOOD

DARK="#30243b"; MID="#57425d"; LIGHT="#88687b"; TRIM="#d4a75d"; GLEAM="#f3d68b"


def panel(size, state="normal"):
    w,h=size; im=Image.new("RGBA",size); d=ImageDraw.Draw(im)
    fill,edge = {"normal":(DARK,MID),"pressionado":("#251c30","#46314c"),
                 "desativado":("#39333f","#514957")}[state]
    d.polygon([(3,0),(w-4,0),(w-1,3),(w-1,h-4),(w-4,h-1),(3,h-1),(0,h-4),(0,3)],fill=OUTLINE)
    d.rectangle((2,3,w-3,h-4),fill=edge)
    d.rectangle((4,2,w-5,h-3),fill=edge)
    d.rectangle((4,4,w-5,h-5),fill=fill)
    d.line((4,2,w-5,2),fill=LIGHT); d.line((2,4,2,h-5),fill=LIGHT)
    d.line((4,h-2,w-5,h-2),fill=MID)
    for x,y in [(4,4),(w-5,4),(4,h-5),(w-5,h-5)]:
        d.point((x,y),fill=TRIM)
    return im


def bar(color):
    im=Image.new("RGBA",(96,10)); d=ImageDraw.Draw(im)
    d.polygon([(3,0),(92,0),(95,3),(95,6),(92,9),(3,9),(0,6),(0,3)],fill=OUTLINE)
    d.rectangle((3,2,92,7),fill=MID); d.line((4,2,91,2),fill=LIGHT)
    fill=Image.new("RGBA",(88,4),color)
    f=ImageDraw.Draw(fill); f.line((0,0,87,0),fill="#f2dca4"); f.line((0,3,87,3),fill="#59394d")
    return im,fill


def control(radius, knob=False):
    n=radius*2; im=Image.new("RGBA",(n,n)); d=ImageDraw.Draw(im)
    d.ellipse((0,0,n-1,n-1),fill=OUTLINE)
    d.ellipse((2,2,n-3,n-3),fill=LIGHT)
    d.ellipse((3,4,n-4,n-3),fill=MID)
    d.ellipse((5,5,n-6,n-6),fill=DARK)
    if not knob:
        d.line((radius,6,radius,n-7),fill=MID); d.line((6,radius,n-7,radius),fill=MID)
    else:
        d.arc((5,5,n-6,n-6),190,280,fill=TRIM,width=2)
    return im


# Cada sequência contém sete linhas de cinco pixels.
GLYPHS = {
"A":"01110 10001 10001 11111 10001 10001 10001",
"B":"11110 10001 10001 11110 10001 10001 11110",
"C":"01111 10000 10000 10000 10000 10000 01111",
"D":"11110 10001 10001 10001 10001 10001 11110",
"E":"11111 10000 10000 11110 10000 10000 11111",
"F":"11111 10000 10000 11110 10000 10000 10000",
"G":"01111 10000 10000 10111 10001 10001 01111",
"H":"10001 10001 10001 11111 10001 10001 10001",
"I":"11111 00100 00100 00100 00100 00100 11111",
"J":"00111 00010 00010 00010 10010 10010 01100",
"K":"10001 10010 10100 11000 10100 10010 10001",
"L":"10000 10000 10000 10000 10000 10000 11111",
"M":"10001 11011 10101 10101 10001 10001 10001",
"N":"10001 11001 10101 10011 10001 10001 10001",
"O":"01110 10001 10001 10001 10001 10001 01110",
"P":"11110 10001 10001 11110 10000 10000 10000",
"Q":"01110 10001 10001 10001 10101 10010 01101",
"R":"11110 10001 10001 11110 10100 10010 10001",
"S":"01111 10000 10000 01110 00001 00001 11110",
"T":"11111 00100 00100 00100 00100 00100 00100",
"U":"10001 10001 10001 10001 10001 10001 01110",
"V":"10001 10001 10001 10001 10001 01010 00100",
"W":"10001 10001 10001 10101 10101 11011 10001",
"X":"10001 10001 01010 00100 01010 10001 10001",
"Y":"10001 10001 01010 00100 00100 00100 00100",
"Z":"11111 00001 00010 00100 01000 10000 11111",
"0":"01110 10001 10011 10101 11001 10001 01110",
"1":"00100 01100 00100 00100 00100 00100 01110",
"2":"01110 10001 00001 00010 00100 01000 11111",
"3":"11110 00001 00001 01110 00001 00001 11110",
"4":"00010 00110 01010 10010 11111 00010 00010",
"5":"11111 10000 10000 11110 00001 00001 11110",
"6":"01110 10000 10000 11110 10001 10001 01110",
"7":"11111 00001 00010 00100 01000 01000 01000",
"8":"01110 10001 10001 01110 10001 10001 01110",
"9":"01110 10001 10001 01111 00001 00001 01110",
".":"00000 00000 00000 00000 00000 00100 00100",
",":"00000 00000 00000 00000 00100 00100 01000",
"!":"00100 00100 00100 00100 00100 00000 00100",
"?":"01110 10001 00001 00010 00100 00000 00100",
":":"00000 00100 00100 00000 00100 00100 00000",
"-":"00000 00000 00000 11111 00000 00000 00000",
"/":"00001 00001 00010 00100 01000 10000 10000",
"+":"00000 00100 00100 11111 00100 00100 00000",
"—":"00000 00000 00000 11111 00000 00000 00000",
"(":"00010 00100 01000 01000 01000 00100 00010",
")":"01000 00100 00010 00010 00010 00100 01000",
"'":"00100 00100 00000 00000 00000 00000 00000", '"':"01010 01010 00000 00000 00000 00000 00000",
"%":"11001 11001 00010 00100 01000 10011 10011",
";":"00000 00100 00100 00000 00100 00100 01000",
"=":"00000 00000 11111 00000 11111 00000 00000",
" ":"00000 "*6+"00000",
}
# Sinais dos textos do jogo, no fim da folha para as outras letras não mudarem de lugar.
SIGNS = {
"×":"00000 00000 10001 01010 00100 01010 10001",
"·":"00000 00000 00000 00100 00000 00000 00000",
"•":"00000 00000 01110 01110 01110 00000 00000",
"−":"00000 00000 00000 11111 00000 00000 00000",
"º":"01110 10001 01110 00000 11111 00000 00000",
}
# g, j, p, q e y têm nove linhas: a perna desce abaixo da base, como nas letras comuns.
LOWER = {
"a":"00000 00000 01110 00001 01111 10001 01111",
"b":"10000 10000 11110 10001 10001 10001 11110",
"c":"00000 00000 01111 10000 10000 10000 01111",
"d":"00001 00001 01111 10001 10001 10001 01111",
"e":"00000 00000 01110 10001 11111 10000 01111",
"f":"00110 01000 11100 01000 01000 01000 01000",
"g":"00000 00000 01111 10001 10001 10001 01111 00001 01110",
"h":"10000 10000 11110 10001 10001 10001 10001",
"i":"00100 00000 01100 00100 00100 00100 01110",
"j":"00010 00000 00110 00010 00010 00010 00010 10010 01100",
"k":"10000 10000 10010 10100 11000 10100 10010",
"l":"01100 00100 00100 00100 00100 00100 01110",
"m":"00000 00000 11010 10101 10101 10101 10101",
"n":"00000 00000 11110 10001 10001 10001 10001",
"o":"00000 00000 01110 10001 10001 10001 01110",
"p":"00000 00000 11110 10001 10001 10001 11110 10000 10000",
"q":"00000 00000 01111 10001 10001 10001 01111 00001 00001",
"r":"00000 00000 10110 11001 10000 10000 10000",
"s":"00000 00000 01111 10000 01110 00001 11110",
"t":"01000 01000 11100 01000 01000 01001 00110",
"u":"00000 00000 10001 10001 10001 10011 01101",
"v":"00000 00000 10001 10001 10001 01010 00100",
"w":"00000 00000 10001 10001 10101 10101 01010",
"x":"00000 00000 10001 01010 00100 01010 10001",
"y":"00000 00000 10001 10001 10001 10001 01111 00001 01110",
"z":"00000 00000 11111 00010 00100 01000 11111",
}


# Acentos em duas linhas. O y é relativo ao topo da letra; valores negativos
# ficam acima da linha e os da cedilha ficam abaixo da base.
ACCENTS={"\u0301":[(3,0),(2,1)],"\u0300":[(1,0),(2,1)],"\u0302":[(2,0),(1,1),(3,1)],
         "\u0303":[(1,0),(2,0),(4,0),(0,1),(2,1),(3,1)],"\u0308":[(1,1),(3,1)]}
CEDILLA=[(2,8),(1,9),(2,9)]


def glyph_points(ch):
    """Pixels da letra em uma célula de 8 px, já com o acento."""
    dec=unicodedata.normalize("NFD",ch)
    pattern=(GLYPHS|LOWER|SIGNS).get(dec[0],GLYPHS["?"]).split()
    above=len(dec)>1 and dec[1]!="\u0327"
    # O pingo do "i" dá lugar ao acento.
    pts=[(xx+1,yy+1) for yy,row in enumerate(pattern) for xx,v in enumerate(row)
         if v=="1" and not (above and dec[0]=="i" and yy==0)]
    if above:
        lift=-2 if dec[0].isupper() else 0
        pts+=[(xx+1,yy+lift) for xx,yy in ACCENTS.get(dec[1],[])]
    elif len(dec)>1:
        pts+=[(xx+1,yy) for xx,yy in CEDILLA]
    return pts


def font(out):
    chars=list(GLYPHS)+list(LOWER)+list("ÁÀÂÃÉÊÍÓÔÕÚÇáàâãéêíóôõúçüÜ")+list(SIGNS)
    # Células de 12 px: 2 acima para acento de maiúscula e 2 abaixo para cedilha.
    cell=12; top=2
    atlas=Image.new("RGBA",(128,((len(chars)+15)//16)*cell)); d=ImageDraw.Draw(atlas)
    lines=['info face="Casha Pixel" size=8 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0',
           f'common lineHeight=8 base=7 scaleW=128 scaleH={atlas.height} pages=1 packed=0',
           'page id=0 file="fonte_pixel.png"', f'chars count={len(chars)}']
    for i,ch in enumerate(chars):
        x=(i%16)*8; y=(i//16)*cell
        for xx,yy in glyph_points(ch): d.point((x+xx,y+top+yy),fill="#ffffff")  # branca: a cor de cada texto sai inteira
        lines.append(f"char id={ord(ch)} x={x} y={y} width=8 height={cell} xoffset=0 yoffset=-{top} xadvance=6 page=0 chnl=15")
    save_png(atlas,out/"fonte_pixel.png")
    (out/"fonte_pixel.fnt").write_text("\n".join(lines)+"\n",encoding="utf8",newline="\n")


def main():
    out=ROOT/"assets/ui"; out.mkdir(parents=True,exist_ok=True)
    entries={}; images=[]
    def emit(name,im,extra=None):
        save_png(im,out/(name+".png"))
        entries[name]={"file":name+".png","size":list(im.size),**(extra or {})}
        images.append((name,im))
    for name,size,state in [("janela",(32,32),"normal"),("botao",(32,24),"normal"),
       ("botao_pressionado",(32,24),"pressionado"),("botao_desativado",(32,24),"desativado"),
       ("aba",(32,20),"normal"),("dialogo",(40,28),"normal"),("tooltip",(24,20),"normal")]:
        emit(name,panel(size,state),{"slice_margins":[8,8,8,8]})
        tres='''[gd_resource type="StyleBoxTexture" load_steps=2 format=3]

[ext_resource type="Texture2D" path="res://assets/ui/%s.png" id="1"]

[resource]
texture = ExtResource("1")
texture_margin_left = 8.0
texture_margin_top = 8.0
texture_margin_right = 8.0
texture_margin_bottom = 8.0
''' % name
        (out/(name+".tres")).write_text(tres,encoding="utf8")
    for name,col in [("vida","#d54d58"),("energia","#408fce"),("xp","#77b95b")]:
        empty,fill=bar(col); emit("barra_"+name,empty,{"fill_rect":[4,3,88,4]})
        emit("preenchimento_"+name,fill)
    emit("moldura_retrato_24",panel((24,24)),{"portrait_rect":[4,4,16,16]})
    from gen_modular import add_hair, layers, LAYER_ORDER
    from gen_characters import CAST
    add_hair()
    parts=layers(dict(CAST[1],headwear="nenhum"),"down")
    avatar=Image.new("RGBA",(16,16))
    for key in LAYER_ORDER:
        if key in parts: avatar=Image.alpha_composite(avatar,parts[key])
    portrait=panel((24,24))
    portrait.alpha_composite(avatar.crop((0,0,16,11)).resize((20,14),Image.Resampling.NEAREST),(2,5))
    emit("retrato_24",portrait)
    emit("atalho",panel((24,24)))
    emit("analogico_base",control(32)); emit("analogico_bola",control(12,True))
    for name in ("ataque","habilidade","interagir","menu"):
        im=control(16,True); ic=icon(name,GOLD).resize((16,16),Image.Resampling.NEAREST)
        im.alpha_composite(ic,(8,8)); emit("toque_"+name,im)
    for name in ["inventario","mapa","alquimia","missoes","configuracoes","salvar","moedas"]:
        emit("icone_"+name,icon(name,GOLD))
    for name,col in ELEMENTS.items(): emit("elemento_"+name,icon(name,col))
    for name in ("gelo","eletricidade","caos"):  # desenhados à parte
        with Image.open(out/("elemento_"+name+".png")) as im: emit("elemento_"+name,im.convert("RGBA"))
    for name in ("esquerda","direita"): emit("seta_"+name,icon(name,GOLD))
    font(out)
    with Image.open(out/"fonte_pixel.png") as atlas:
        save_png(atlas.resize((atlas.width*4,atlas.height*4),Image.Resampling.NEAREST),
                 ROOT/"docs/img/fonte_pixel_x4.png")
    write_json(out/"manifest.json",{"sprites":entries,"font":{"file":"fonte_pixel.fnt","height":8},
        "nine_slice":"slice_margins na ordem esquerda, topo, direita, base"})
    for label, group, cols in [
        ("paineis",[(n,i) for n,i in images if n in ("janela","botao","botao_pressionado","botao_desativado","aba","dialogo","tooltip")],4),
        ("hud",[(n,i) for n,i in images if n.startswith(("barra_","preenchimento_","toque_","analogico_","retrato_","moldura_","atalho"))],4),
        ("icones",[(n,i) for n,i in images if n.startswith(("icone_","elemento_","seta_"))],6)]:
        preview(group,ROOT/("docs/img/interface_"+label+"_x4.png"),cols)


if __name__=="__main__": main()
