"""Terrenos com 47 combinações de vizinhos, água animada e construções."""
from PIL import Image, ImageDraw
from sprite_utils import ROOT, OUTLINE, save_png, write_json, preview

# Ordem horária a partir do norte.
BITS=[(0,-1,"top_side"),(1,-1,"top_right_corner"),(1,0,"right_side"),
      (1,1,"bottom_right_corner"),(0,1,"bottom_side"),(-1,1,"bottom_left_corner"),
      (-1,0,"left_side"),(-1,-1,"top_left_corner")]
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


def tile(kind, colors, mask, frame=0):
    b,s,l=colors; im=Image.new("RGBA",(16,16)); p=im.load()
    for y in range(16):
        for x in range(16):
            n,ne,e,se,so,sw,w,nw=[bool(mask>>i&1) for i in range(8)]
            # Bordas externas de 2 px e cantos internos de 2 px.
            if (not n and y<2) or (not so and y>13) or (not w and x<2) or (not e and x>13): continue
            if ((not nw and x+y<3) or (not ne and 15-x+y<3) or
                (not sw and x+15-y<3) or (not se and 30-x-y<3)): continue
            edge=(not n and y==2) or (not w and x==2)
            shadow=(not so and y==13) or (not e and x==13)
            if kind=="agua":
                v=l if edge or ((y+frame*2)%8==3 and (x+frame*3)%11 in (2,3,4)) else s if shadow else b
            else:
                v=l if edge else s if shadow else b
                q=(x*13+y*7+x*y*3)%53
                if not edge and not shadow:
                    if kind=="grama" and q in (1,2,3): v=l if q==1 else s
                    if kind=="terra" and q in (1,2): v=s if q==1 else l
                    if kind=="areia" and (x+2*y)%17==0: v=l
                    if kind=="pedra" and ((x+3*y)%19==0 or q==1): v=s
            p[x,y]=tuple(bytes.fromhex(v[1:]))+(255,)
    return im


def prop(region, kind, colors):
    b,s,l=colors
    if kind=="arvore":
        im=Image.new("RGBA",(32,32)); d=ImageDraw.Draw(im)
        d.polygon([(12,19),(19,19),(20,29),(23,30),(9,30),(12,27)],fill=OUTLINE)
        d.rectangle((14,20,18,28),fill="#92613d"); d.line((14,22,14,27),fill="#cb9151")
        d.polygon([(2,17),(4,10),(10,5),(15,2),(22,5),(28,11),(30,19),(26,23),(7,23)],fill=OUTLINE)
        d.polygon([(4,16),(7,10),(15,4),(22,7),(27,12),(28,18),(25,21),(7,21)],fill=s)
        d.polygon([(5,14),(10,8),(16,5),(22,8),(26,14),(22,18),(8,18)],fill=b)
        for x,y in [(9,12),(14,8),(18,11),(22,13)]:
            d.line((x,y,x+2,y-1),fill=l)
    else:
        im=Image.new("RGBA",(48,48)); d=ImageDraw.Draw(im)
        d.polygon([(5,22),(40,22),(43,44),(3,44)],fill=OUTLINE)
        d.rectangle((6,23,39,41),fill=b); d.rectangle((7,36,39,41),fill=s)
        d.line((8,25,37,25),fill=l)
        d.polygon([(1,22),(22,3),(46,22),(44,27),(3,27)],fill=OUTLINE)
        d.polygon([(4,21),(22,6),(42,21),(41,24),(6,24)],fill=s)
        d.polygon([(6,20),(22,7),(36,19),(31,20)],fill=b)
        for y in (13,17,21):
            x=22-(y-7)
            d.line((x+1,y,38-(22-y)//2,y),fill=l)
        d.rectangle((19,29,28,43),fill=OUTLINE); d.rectangle((21,31,26,42),fill="#936443")
        d.point((25,37),fill="#e4b761")
        for x in (9,32):
            d.rectangle((x,29,x+5,35),fill=OUTLINE); d.rectangle((x+1,30,x+4,33),fill=l)
        if region=="ardor":
            d.rectangle((33,5,38,13),fill=OUTLINE); d.rectangle((34,6,36,12),fill=s)
        elif region=="piratobas":
            d.line((3,43,43,43),fill="#b88650",width=2)
        elif region=="tarabajira":
            d.line((7,37,16,37),fill=s); d.line((30,38,38,38),fill=s)
    return im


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
            atlas=Image.new("RGBA",(64,16*len(MASKS)) if animated else (128,96))
            coords=[]
            for j,mask in enumerate(MASKS):
                x,y=(0,j) if animated else (j%8,j//8)
                coords.append([x,y])
                for f in range(4 if animated else 1):
                    atlas.paste(tile(kind,pal[i],mask,f),((x+f)*16,y*16))
            path=out/(kind+".png"); save_png(atlas,path); paths.append(path.relative_to(ROOT).as_posix())
            manifest["terrains"][kind]={"file":path.name,"coords":coords,"frames":4 if animated else 1}
            # Amostra de bordas, cantos e centro.
            sample=Image.new("RGBA",(80,48))
            for k,m in enumerate([0,1,5,7,17,31,85,95,119,255,4,20,80,85,255]):
                sample.paste(tile(kind,pal[i],normalized(m),k%4),((k%5)*16,(k//5)*16))
            previews.append((region+" "+kind,sample))
        for kind,index in [("arvore",0),("casa",1)]:
            colors=pal[0 if kind=="arvore" else 1]
            im=prop(region,kind,colors); save_png(im,out/(kind+".png"))
            manifest["props"][kind]={"file":kind+".png","size":list(im.size),
                 "tile_grid":[im.width//16,im.height//16]}
            previews.append((region+" "+kind,im))
        (out/"terrenos.tres").write_text(resource(region,paths,True),encoding="utf8")
        write_json(out/"manifest.json",manifest)
    for region in REGIONS:
        preview([(n,i) for n,i in previews if n.startswith(region+" ")],
                ROOT/("docs/img/mundo_"+region+"_x4.png"),4)


if __name__=="__main__": main()
