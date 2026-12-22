"""Terrenos com 47 combinações de vizinhos, água animada, árvores e casas."""
from PIL import Image, ImageDraw
from sprite_utils import ROOT, OUTLINE, save_png, write_json, preview

# Ordem horária a partir do norte.
BITS=[(0,-1,"top_side"),(1,-1,"top_right_corner"),(1,0,"right_side"),
      (1,1,"bottom_right_corner"),(0,1,"bottom_side"),(-1,1,"bottom_left_corner"),
      (-1,0,"left_side"),(-1,-1,"top_left_corner")]
VARIANTS=3
TERRAINS=["grama","terra","agua","areia","pedra"]
REGIONS={
 "ardor":[("#986848","#674733","#ca915c"),("#774237","#512e32","#a96143"),
          ("#a84536","#713039","#ef8044"),("#bd8251","#8c5839","#e4aa6a"),("#665569","#463b50","#988094")],
 "ludegreens":[("#61994b","#3e713e","#96c66b"),("#916444","#63452f","#bb8754"),
          ("#388f9a","#276375","#72c6b6"),("#c5a268","#987547","#ecd091"),("#777f79","#505d59","#a3aaa0")],
 "piratobas":[("#729751","#4a733c","#a5c675"),("#9b704b","#705039","#c79762"),
          ("#338eae","#266079","#72d0cf"),("#d1ac70","#a7804f","#f0d796"),("#78879a","#505f76","#acb8bb")],
 "tarabajira":[("#52644f","#394b41","#778561"),("#695044","#493a37","#92705a"),
          ("#467388","#354e69","#76a8a9"),("#9b805c","#725f49","#c1a379"),("#655e78","#443e58","#8e819d")],
}


def normalized(mask):
    for diagonal,a,b in [(1,0,2),(3,2,4),(5,4,6),(7,6,0)]:
        if not (mask>>a&1 and mask>>b&1): mask &= ~(1<<diagonal)
    return mask


MASKS=sorted({normalized(i) for i in range(256)})


def rgba(v):
    return tuple(bytes.fromhex(v[1:]))+(255,)


def mix(a,b,t):
    a,b=(rgba(v) if isinstance(v,str) else v for v in (a,b))
    return tuple(round(a[i]+(b[i]-a[i])*t) for i in range(3))+(255,)


# Recuo da borda em cada pixel. Começa e termina igual, para emendar entre quadros.
WOBBLE={"terra":[2,2,1,1,2,3,3,2,2,1,1,2,3,2,2,2],"areia":[2,1,1,2,2,3,3,3,2,2,1,1,1,2,3,2],
        "agua":[2,2,2,3,3,3,2,2,1,1,1,2,2,3,3,2],"grama":[1]*16,"pedra":[1]*16}
# Pedras do calçamento: (x, y, largura, altura). O desenho dá a volta no quadro.
PAVERS=[(0,0,9,6),(9,0,7,6),(4,6,7,5),(11,6,9,5),(1,11,8,5),(9,11,8,5)]
# Flor de cada região: (pétala, miolo).
BLOOM={"ardor":("#e8866a","#ffd884"),"ludegreens":("#fff0d0","#f0b83c"),
       "piratobas":("#ffd6e0","#e85f7c"),"tarabajira":("#a88fd0","#e2d2ff")}


def inside(kind,mask,x,y):
    """O pixel pertence ao terreno? Aceita um pixel além do quadro, para achar a borda."""
    n,ne,e,se,so,sw,w,nw=[bool(mask>>i&1) for i in range(8)]
    k=WOBBLE[kind]
    if not n and y<k[x%16] or not so and 15-y<k[(x+5)%16 if 0<x<15 else 0]: return False
    if not w and x<k[y%16] or not e and 15-x<k[(y+5)%16 if 0<y<15 else 0]: return False
    r=2 if kind in ("pedra","grama") else 5
    for no_a,no_b,cx,cy in [(n,w,x,y),(n,e,15-x,y),(so,w,x,15-y),(so,e,15-x,15-y)]:
        if not no_a and not no_b and cx+cy<r+k[0]: return False
    c=k[0]+1 if kind not in ("pedra","grama") else 2
    for side_a,side_b,diagonal,cx,cy in [(n,w,nw,x,y),(n,e,ne,15-x,y),(so,w,sw,x,15-y),(so,e,se,15-x,15-y)]:
        if side_a and side_b and not diagonal and cx+cy<c: return False
    return True


def stamp(p,dots,color):
    for x,y in dots: p[x%16,y%16]=color


def texture(kind,colors,variant=0,frame=0,bloom=None):
    """Meio do terreno, que emenda com ele mesmo. As variações só mudam o miolo."""
    b,s,l=colors; im=Image.new("RGBA",(16,16),rgba(b)); p=im.load()
    dark,light=mix(b,s,.5),mix(b,l,.45)
    if kind=="grama":
        tufts=[[(3,4),(11,11)],[(4,10),(11,4)],[(8,7)],[(3,3),(10,7),(5,12)]][variant]
        for x,y in tufts:
            stamp(p,[(x-1,y),(x+1,y),(x,y+1)],dark); stamp(p,[(x-2,y-1),(x+2,y-1)],light)
        stamp(p,[(14,1),(7,15)] if variant!=2 else [(13,13)],dark)
        if variant==2:
            petal,core=(rgba(v) for v in bloom or BLOOM["ludegreens"])
            stamp(p,[(10,6),(9,7),(11,7),(10,8)],petal); stamp(p,[(10,7)],core); stamp(p,[(10,9),(11,9)],rgba(s))
    elif kind=="terra":
        for x,y in [[(3,3),(11,9)],[(9,4)],[(5,11),(12,5)],[(4,7)]][variant]:
            stamp(p,[(x,y),(x+1,y),(x+2,y)],light); stamp(p,[(x+1,y+1),(x+2,y+1),(x+3,y+1)],dark)
        stamp(p,[(7,13),(14,2)] if variant!=3 else [(12,12),(13,12)],dark)
        if variant==2:
            stamp(p,[(6,5),(7,5),(5,6),(6,6)],rgba(l)); stamp(p,[(7,6),(8,6),(6,7),(7,7)],rgba(s))
    elif kind=="areia":
        for x,y in [[(2,4),(9,11)],[(6,6)],[(3,11),(10,4)],[(7,9)]][variant]:
            stamp(p,[(x,y+1),(x+1,y),(x+2,y),(x+3,y+1),(x+4,y+1)],light); stamp(p,[(x+1,y+1),(x+2,y+1)],dark)
        if variant==1: stamp(p,[(11,11),(12,11),(11,12),(12,12)],rgba("#f6e6cf")); stamp(p,[(12,12)],rgba(s))
    elif kind=="pedra":
        gap=mix(s,b,.18)
        for k,(x0,y0,w,h) in enumerate(PAVERS):
            tone=mix(b,l if (k*5)%3==0 else s,[.0,.14,.10][k%3])
            for y in range(h):
                for x in range(w):
                    corner=(x in (0,w-2)) and (y in (0,h-2))
                    v=gap if x==w-1 or y==h-1 or corner else tone
                    if v is tone and (y==0 or x==0): v=mix(tone,l,.38)
                    elif v is tone and (y==h-2 or x==w-2): v=mix(tone,s,.28)
                    p[(x0+x)%16,(y0+y)%16]=v
        if variant==1: stamp(p,[(7,7),(8,7),(9,8),(9,9),(10,10)],rgba(s))
        if variant==2: stamp(p,[(5,5),(5,6),(4,9),(5,9),(6,9),(6,10)],mix("#5f9446",s,.25))
        if variant==3: stamp(p,[(12,12),(13,13)],rgba(s))
    else:
        for x,y,w,go in [(1,3,5,1),(9,7,4,-1),(4,12,5,1),(12,13,3,-1)]:
            shift=[0,1,2,1][frame]*go
            stamp(p,[(x+i+shift,y) for i in range(w)],light)
            stamp(p,[(x+i+shift+1,y+1) for i in range(w-1)],dark)
            stamp(p,[(x+shift+1+frame%2,y)],rgba(l))
    return im


def tile(kind, colors, mask, frame=0, variant=0, bloom=None):
    b,s,l=colors; im=texture(kind,colors,variant,frame,bloom); p=im.load()
    rim=mix(s,OUTLINE,.25) if kind in ("agua","pedra") else mix(s,b,.15)
    ok={(x,y):inside(kind,mask,x,y) for y in range(-2,18) for x in range(-2,18)}
    for y in range(16):
        for x in range(16):
            if not ok[x,y]: p[x,y]=(0,0,0,0); continue
            near=[not ok[x,y-1],not ok[x-1,y],not ok[x+1,y],not ok[x,y+1]]
            corner=not all(ok[x+i,y+j] for i in (-1,1) for j in (-1,1))
            second=not (ok[x,y-2] and ok[x-2,y] and ok[x+2,y] and ok[x,y+2])
            if any(near): p[x,y]=rim
            elif kind=="agua":
                if not ok[x,y-2]: p[x,y]=rgba(s)                   # sombra do barranco
                elif (second or corner) and (x+y+frame*2)%8<5: p[x,y]=mix(l,"#ffffff",.25)  # espuma
            elif kind=="pedra":
                if second or corner: p[x,y]=mix(b,l,.75)           # meio-fio
            elif not ok[x,y-2] or not ok[x-1,y-1]: p[x,y]=mix(b,s,.5)
            elif not ok[x,y+2] and (x*5)%7<4: p[x,y]=mix(b,l,.5)
    return im


def outlined(im, color=OUTLINE):
    """Contorno de um pixel por fora do desenho."""
    out=Image.new("RGBA",im.size); a=im.getchannel("A"); q=out.load(); src=a.load()
    for y in range(im.height):
        for x in range(im.width):
            if not src[x,y] and any(0<=x+i<im.width and 0<=y+j<im.height and src[x+i,y+j]
                                    for i,j in ((1,0),(-1,0),(0,1),(0,-1))): q[x,y]=rgba(color)
    out.alpha_composite(im)
    return out


def leaves(im, balls, tones):
    """Copa em tufos: cada bola tem luz no alto à esquerda e sombra embaixo."""
    p=im.load(); deep,s,b,l=[rgba(v) if isinstance(v,str) else v for v in tones]
    for cx,cy,r in balls:
        for y in range(int(cy-r),int(cy+r)+1):
            for x in range(int(cx-r),int(cx+r)+1):
                if (x-cx)**2+(y-cy)**2>r*r+.8 or not (1<=x<im.width-1 and 1<=y<im.height-1): continue
                v=((x-cx)*.55+(y-cy))/r
                speck=(x*7+y*5)%9==0
                p[x,y]=deep if v>.72 else s if v>.3 or (speck and v>-.1) else l if v<-.62 or (speck and v<-.3) else b


def ground_shadow(d, box, grass):
    d.ellipse(box,fill=mix(grass[0],grass[1],.7))


def trunk(d, x, top, base, w=5):
    d.rectangle((x,top,x+w-1,base),fill="#7d4f35"); d.line((x+1,top,x+1,base),fill="#b57a48")
    d.line((x+w-1,top,x+w-1,base),fill="#573628"); d.line((x-1,base,x+w,base),fill="#573628")


def tree(region, second, grass):
    im=Image.new("RGBA",(32,32)); d=ImageDraw.Draw(im)
    b,s,l=grass
    base=Image.new("RGBA",(32,32)); ground_shadow(ImageDraw.Draw(base),(6,26,26,31),grass)
    if region=="ardor" and not second:                                # mandacaru
        c,k,h="#5f9a55","#3b6b47","#9fce74"
        for box in [(13,3,18,28),(5,10,9,18),(5,15,14,19),(22,7,26,16),(17,13,26,17)]:
            d.rounded_rectangle(box,2,fill=c)
        for x,y0,y1 in [(18,5,28),(9,11,15),(26,8,16)]: d.line((x,y0,x,y1),fill=k)
        for x,y0,y1 in [(14,4,27),(6,11,17),(23,8,14)]: d.line((x,y0,x,y1),fill=h)
        d.line((16,6,16,27),fill=k); d.line((7,19,12,19),fill=k); d.line((19,17,25,17),fill=k)
        for x,y in [(15,3),(16,2),(7,9),(24,6)]: d.rectangle((x-1,y-1,x,y),fill="#e85f7c")
    elif region=="ardor":                                             # umbuzeiro seco
        trunk(d,14,17,28); d.line((15,20,9,14),fill="#7d4f35",width=2); d.line((17,19,23,13),fill="#7d4f35",width=2)
        leaves(im,[(9,11,6),(23,10,6),(16,8,7),(12,14,4),(21,14,4)],["#69502f","#8c7238","#b59a49","#dcc56c"])
    elif region=="piratobas" and not second:                          # coqueiro
        for y in range(9,29):
            x=17-round(((y-9)/19)*3.4-((y-9)/19)**2*1.5)
            d.line((x-1,y,x+1,y),fill="#a8733f" if y%4 else "#6d4730"); d.point((x-1,y),fill="#d2a05e")
        def frond(points,tone):
            for i in range(len(points)-1): d.line((points[i],points[i+1]),fill=tone,width=2)
        dark,mid,light="#2f6a45","#4a9355","#8cc66a"
        for pts in [[(16,8),(10,9),(5,14),(3,19)],[(17,8),(23,9),(27,14),(29,19)],[(16,8),(12,12),(9,18)],[(17,8),(21,12),(23,18)]]: frond(pts,dark)
        for pts in [[(16,7),(9,6),(3,9),(1,13)],[(17,7),(24,6),(28,9),(30,13)],[(16,7),(12,3),(6,2)],[(17,7),(21,3),(27,2)]]: frond(pts,mid)
        for pts in [[(15,6),(9,5),(4,8)],[(18,6),(24,5),(28,8)],[(15,5),(12,2),(7,1)],[(18,5),(21,2),(26,1)]]: d.line(pts,fill=light)
        for x,y in [(14,10),(18,11),(16,12)]: d.ellipse((x-1,y-1,x+1,y+1),fill="#7a4a2c"); d.point((x-1,y-1),fill="#c98e55")
    elif region=="tarabajira" and not second:                         # tronco retorcido
        d.line((16,28,15,20),fill="#4b3a44",width=5); d.line((15,21,8,13),fill="#4b3a44",width=3)
        d.line((16,20,24,12),fill="#4b3a44",width=3); d.line((14,27,13,20),fill="#7a6270"); d.line((12,28,20,28),fill="#33262f")
        leaves(im,[(7,11,6),(24,10,6),(16,7,6),(12,13,4),(21,14,4)],["#24332f","#35493b","#4c6346","#788c58"])
        for x,y0 in [(5,16),(10,17),(22,17),(27,15)]: d.line((x,y0,x,y0+4),fill="#4c6346")
    elif second and region=="ludegreens":                             # pinheiro
        trunk(d,14,23,28,4)
        deep,dark,mid,light=[mix(v,"#1f4a45",.28) for v in (mix(s,OUTLINE,.35),s,b,l)]
        for top,half,h in [(14,13,11),(8,10,10),(2,7,10)]:
            for y in range(h):
                w=round(half*(y+1)/h)
                for x in range(-w,w+1):
                    if y==h-1 and (x+half)%4==0: continue
                    v=deep if y>=h-2 else light if x<-w*.35 and y%3==0 else dark if x>w*.3 else mid
                    im.putpixel((16+x,top+y),v)
    else:                                                             # árvore de copa cheia
        trunk(d,14,20,28)
        leaves(im,[(8,17,6),(24,17,6),(16,18,7),(8,11,6),(24,11,6),(16,8,7),(16,13,6)],
               [mix(s,OUTLINE,.35),rgba(s),rgba(b),rgba(l)])
        if region=="ludegreens":
            for x,y in [(8,13),(21,9),(24,17),(14,18)]:
                d.rectangle((x,y,x+1,y+1),fill="#d9483f"); d.point((x,y),fill="#ff9a7a")
    base.alpha_composite(outlined(im))
    return base


# Parede (tom, sombra, luz), telhado (tom, sombra, luz) e cor da porta, das duas casas de cada região.
HOUSES={
 "ardor":[(("#c98a5a","#9a6142","#e8b27c"),("#a5503a","#713039","#d07a4c"),"#5f7f8c"),
          (("#d9b27c","#a9804f","#f2d6a2"),("#8a5a3a","#5f3b2e","#b98255"),"#7a4a2c")],
 "ludegreens":[(("#e4d3ad","#b79c75","#f7ecd0"),("#b5523f","#7f3438","#dd8058"),"#7a4a2c"),
          (("#a67850","#77523a","#c99c6a"),("#5d8a45","#3a5f3c","#8fbb5f"),"#4f3428")],
 "piratobas":[(("#8fc3c4","#5f94a0","#c2e6dc"),("#c98f4a","#8e5f38","#eabf74"),"#7a4a2c"),
          (("#ecdcc0","#bda588","#fff6e2"),("#3f7f9c","#285a75","#72b5c4"),"#b5523f")],
 "tarabajira":[(("#7d6a68","#574a52","#a08c84"),("#5b4a6b","#3b3049","#83709a"),"#3a2a30"),
          (("#6b6f5e","#484d45","#8f9378"),("#6d4a3f","#48302f","#966a56"),"#33262f")],
}


def house(region, second):
    (wall,ws,wl),(roof,rs,rl),door=HOUSES[region][int(second)]
    im=Image.new("RGBA",(48,48)); d=ImageDraw.Draw(im)
    d.rectangle((6,23,41,46),fill=wall)
    d.rectangle((6,23,41,25),fill=ws); d.line((41,23,41,46),fill=ws); d.line((6,26,6,43),fill=wl)
    if second or region=="tarabajira":                                 # tábuas
        for y in range(29,44,4): d.line((7,y,40,y),fill=mix(wall,ws,.6))
        for x,y in [(12,31),(36,35),(9,39),(33,41)]: d.point((x,y),fill=ws)
    else:                                                              # reboco com tijolo aparente
        for x,y in [(9,30),(37,28),(35,40),(10,40)]: d.rectangle((x,y,x+3,y+1),fill=mix(wall,ws,.55)); d.point((x+1,y+2),fill=mix(wall,ws,.55))
    d.rectangle((6,44,41,46),fill="#7b7482"); d.line((6,44,41,44),fill="#a7a0ac")
    for x in range(10,41,6): d.line((x,45,x,46),fill="#554e5e")
    # telhado: fileiras de telha, mais largas embaixo
    for y in range(7,25):
        half=13+round((y-7)*.56) if not second else 5+round((y-7)*1.04)
        for x in range(24-half,24+half):
            row,cut=(y-7)//4,(y-7)%4
            tooth=(x+row*2)%5
            v=rs if cut==3 or tooth==4 and cut>0 else rl if cut==0 and tooth<3 else roof
            if x>24+half*.55 and v==roof: v=mix(roof,rs,.45)
            im.putpixel((x,y),rgba(v) if isinstance(v,str) else v)
    top=13 if not second else 5
    d.line((24-top,6,23+top,6),fill=rl); d.line((2,24,45,24),fill=rs)
    if not second or region=="piratobas":                               # chaminé
        d.rectangle((33,2,38,12),fill="#857c8a"); d.line((33,2,33,12),fill="#b2a9b5"); d.line((38,3,38,12),fill="#5d5566")
        d.rectangle((32,1,39,3),fill="#a7a0ac"); d.line((32,3,39,3),fill="#5d5566")
    # porta no meio, com soleira
    d.rectangle((19,30,28,46),fill=OUTLINE); d.rectangle((20,31,27,45),fill=door)
    d.line((20,31,20,45),fill=mix(door,"#ffffff",.3)); d.line((24,32,24,45),fill=mix(door,OUTLINE,.35))
    d.point((26,38),fill="#ffcb54"); d.rectangle((18,46,29,46),fill="#c9b9a0")
    for x in (9,32):                                                   # janelas acesas
        d.rectangle((x,30,x+6,37),fill=OUTLINE); d.rectangle((x+1,31,x+5,36),fill="#ffd884")
        d.line((x+1,31,x+2,31),fill="#fff6d2"); d.line((x+3,31,x+3,36),fill="#9a6a3c"); d.line((x+1,34,x+5,34),fill="#9a6a3c")
        if region in ("ludegreens","piratobas"):                       # floreira
            d.rectangle((x-1,38,x+7,39),fill="#7a4a2c")
            for i,c in enumerate(["#e85f7c","#6fae4e","#ffcb54","#6fae4e","#e85f7c"]): d.point((x+i+i//2,37),fill=c)
        elif region=="ardor": d.line((x-1,29,x+7,29),fill="#7a4a2c")
        else: d.line((x+1,32,x+5,36),fill="#5a4636")                   # tábua pregada
    return outlined(im)


def prop(region, kind, colors, second=False):
    return tree(region,second,colors) if kind=="arvore" else house(region,second)


def resource(region, files, water):
    # Uma fonte por terreno, com bits de terreno compartilhados.
    lines=['[gd_resource type="TileSet" load_steps=12 format=3]',""]
    for i,path in enumerate(files):
        lines.append(f'[ext_resource type="Texture2D" path="res://{path}" id="{i+1}"]')
    for i in range(5):
        lines+=["",f'[sub_resource type="TileSetAtlasSource" id="Atlas_{i}"]',
                 f'texture = ExtResource("{i+1}")',"texture_region_size = Vector2i(16, 16)"]
        for j,mask in enumerate(MASKS):
            x,y=(0,j) if i==2 else (j%8,j//8)
            prefix=f"{x}:{y}/0"
            lines.append(prefix+" = 0")
            if i==2:
                lines += [f"{x}:{y}/animation_columns = 4",f"{x}:{y}/animation_speed = 4.0"]
                lines += [f"{x}:{y}/animation_frame_{f}/duration = 1.0" for f in range(4)]
            lines += [prefix+"/terrain_set = 0",prefix+f"/terrain = {i}"]
            for k,(_,_,name) in enumerate(BITS):
                if mask>>k&1: lines.append(prefix+"/terrains_peering_bit/"+name+f" = {i}")
        if i!=2: lines += [f"{v}:6/0 = 0" for v in range(VARIANTS)]
    lines+=["","[resource]","tile_size = Vector2i(16, 16)","terrain_set_0/mode = 0"]
    for i,name in enumerate(TERRAINS):
        col=REGIONS[region][i][0]; rgb=[int(col[k:k+2],16)/255 for k in (1,3,5)]
        lines += [f'terrain_set_0/terrain_{i}/name = "{name}"',
                  f'terrain_set_0/terrain_{i}/color = Color({rgb[0]}, {rgb[1]}, {rgb[2]}, 1)']
        lines.append(f"sources/{i} = SubResource(\"Atlas_{i}\")")
    return "\n".join(lines)+"\n"


def main():
    previews=[]
    for region,pal in REGIONS.items():
        out=ROOT/"assets/tilesets"/region; out.mkdir(parents=True,exist_ok=True)
        paths=[]; manifest={"tile_size":[16,16],"neighbor_bits":[b[2] for b in BITS],
            "masks":MASKS,"terrains":{},"props":{}}
        for i,kind in enumerate(TERRAINS):
            animated=kind=="agua"
            # A última linha dos terrenos parados tem três variações do meio.
            atlas=Image.new("RGBA",(64,16*len(MASKS)) if animated else (128,112))
            coords=[]
            for j,mask in enumerate(MASKS):
                x,y=(0,j) if animated else (j%8,j//8)
                coords.append([x,y])
                for f in range(4 if animated else 1):
                    atlas.paste(tile(kind,pal[i],mask,f),((x+f)*16,y*16))
            for v in range(0 if animated else VARIANTS):
                atlas.paste(tile(kind,pal[i],255,0,v+1,BLOOM[region]),(v*16,96))
            path=out/(kind+".png"); save_png(atlas,path); paths.append(path.relative_to(ROOT).as_posix())
            manifest["terrains"][kind]={"file":path.name,"coords":coords,"frames":4 if animated else 1}
            if not animated: manifest["terrains"][kind]["variants"]=[[v,6] for v in range(VARIANTS)]
            # Amostra de bordas, cantos e centro.
            sample=Image.new("RGBA",(80,48))
            for k,m in enumerate([0,1,5,7,17,31,85,95,119,255,4,20,80,85,255]):
                sample.paste(tile(kind,pal[i],normalized(m),k%4),((k%5)*16,(k//5)*16))
            previews.append((region+" "+kind,sample))
        for name in ["arvore","arvore_2","casa","casa_2"]:
            im=prop(region,name.split("_")[0],pal[0],name.endswith("_2")); save_png(im,out/(name+".png"))
            manifest["props"][name]={"file":name+".png","size":list(im.size),
                 "tile_grid":[im.width//16,im.height//16]}
            previews.append((region+" "+name,im))
        (out/"terrenos.tres").write_text(resource(region,paths,True),encoding="utf8")
        write_json(out/"manifest.json",manifest)
    for region in REGIONS:
        preview([(n,i) for n,i in previews if n.startswith(region+" ")],
                ROOT/("docs/img/mundo_"+region+"_x4.png"),4)


if __name__=="__main__": main()
