"""Personagens modulares e ações. Execute na raiz com Python e Pillow."""
from PIL import Image, ImageDraw
import gen_characters as base
from templates import BODY, LEGS, FACE, RACE_FEATURE, HAIR, HEADWEAR, OUTFIT, ACCESSORY
from sprite_utils import ROOT, save_png, write_json, preview

DIRS = base.DIRS
ACTION = ["atacar_0","atacar_1","atacar_2","dano_0","queda_0","queda_1",
          "pocao_0","pocao_1","item_0","item_1"]
LAYER_ORDER = ["acessorio_tras","corpo","roupa","rosto","cabelo","chapeu","raca","acessorio_frente","gesto"]


def add_hair():
    # Variações desenhadas no mesmo molde, com mechas e volumes próprios.
    for name, source in [("ondulado","longo"),("tranca","longo"),("coque","curto"),("moicano","careca")]:
        HAIR[name] = {}
        for direction in ("down","up","right"):
            g = base.blank()
            base.put_rows(g, HAIR[source][direction])
            if name == "ondulado":
                for y,x,ch in [(6,2,"h"),(7,2,"O"),(8,3,"H"),(9,2,"O"),(10,3,"L"),(8,13,"H"),(9,13,"O")]:
                    g[y][x] = ch
            elif name == "tranca":
                for y,x,ch in [(9,3,"O"),(10,3,"L"),(11,3,"h"),(12,3,"H"),(13,3,"h"),(14,3,"A"),(15,3,"O")]:
                    g[y][x] = ch
                for y in range(10,15):
                    g[y][2] = "O"; g[y][4] = "O"
            elif name == "coque":
                for y, row in enumerate([".....OOOO.......","....OHLLHO......","....OHHhHO......",".....OOOO......."]):
                    base.put_rows(g,[row],y)
            else:
                for y, row in enumerate(["......OO........",".....OLHO.......",".....OLHHO......",".....OHHHHO.....",".....OHHHHO....."]):
                    base.put_rows(g,[row],y)
            HAIR[name][direction] = ["".join(row) for row in g]
    # Trechos trocados sobre o cabelo curto: (linha, coluna, desenho).
    for name, edits in {
        "franja": {"down":[(5,3,"OHHHHHh..."),(6,3,"OHHh......")],"right":[(5,9,"HHHHO"),(6,10,"HhO")]},
        "disfarce": {"down":[(1,4,"."*8),(2,4,"O"*8),(3,3,"OHHLLHHHHO"),(4,3,"OhHHHHHHhO"),(5,3,"O..........")],
                     "up":[(1,4,"."*8),(2,4,"O"*8),(3,3,"OHHLLHHHHO")],
                     "right":[(1,4,"."*8),(2,4,"O"*8),(3,3,"OHHLLHHHHO")]},
    }.items():
        HAIR[name] = {}
        for direction in ("down","up","right"):
            g = base.blank()
            base.put_rows(g, HAIR["curto"][direction])
            for y,x,text in edits.get(direction,[]): g[y][x:x+len(text)] = text
            HAIR[name][direction] = ["".join(row) for row in g]


def layers(cfg, direction, leg="stand", dy=0):
    d = "right" if direction == "left" else direction
    grids = {k:base.blank() for k in LAYER_ORDER}
    back = ACCESSORY[cfg["accessory"]]["back"].get(d,{})
    base.put_dict_rows(grids["acessorio_tras"], back)
    base.put_rows(grids["corpo"], LEGS[d][leg],13)
    upper = base.blank(); base.put_rows(upper,BODY[d])
    grids["corpo"] = base.shift(grids["corpo"],0)
    # Corpo superior desloca junto das demais camadas.
    grids["corpo_superior"] = base.shift(upper,dy)
    hw = cfg["headwear"]
    for y,x,ch in RACE_FEATURE[cfg["race"]][d]:
        if y < 3 and hw != "nenhum": continue
        if y >= 3 and hw in ("capuz","elmo"): continue
        grids["raca"][y][x] = "R" if ch == "A" else ch
    base.put_rows(grids["roupa"], OUTFIT[cfg["outfit"]][d],11)
    for (y,x),ch in FACE[d].items(): grids["rosto"][y][x] = ch
    if hw in ("nenhum","chapeu","chapeu_mago"):
        base.put_rows(grids["cabelo"], HAIR[cfg["hair"]][d])
    if hw != "nenhum": base.put_rows(grids["chapeu"], HEADWEAR[hw][d])
    base.put_dict_rows(grids["acessorio_frente"], ACCESSORY[cfg["accessory"]]["front"].get(d,{}))
    pal = base.palette(cfg["skin"],cfg["hair_color"],cfg["cloth"],cfg["gear"],cfg.get("eye","preto"))
    pal["R"] = base.SKIN["aquaris"][1]
    pal.update(cfg.get("palette",{}))
    result = {}
    for key, grid in grids.items():
        if key == "corpo_superior": continue
        im = base.render(grid,pal)
        if key == "corpo":
            im = Image.alpha_composite(im,base.render(grids["corpo_superior"],pal))
        elif key != "acessorio_tras":
            im = base.render(base.shift(grid,dy),pal)
        if direction == "left": im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        result[key] = im
    return result


def action_layer_set(cfg, direction, n):
    result = layers(cfg,direction)
    gesture = Image.new("RGBA",(16,16))
    d = ImageDraw.Draw(gesture)
    pal = base.palette(cfg["skin"],cfg["hair_color"],cfg["cloth"],cfg["gear"])
    pal.update(cfg.get("palette",{}))
    skin = pal["S"]; outline = base.OUTLINE
    if n in (0,1,2,3,6,7,8,9):
        dy = [0,-1,0,1,0,0,0,-1,0,0][n]
        dx = (1 if direction == "right" else -1 if direction == "left" else 0) if n == 1 else 0
        if dy or dx:
            for key,im in result.items():
                moved = Image.new("RGBA",(16,16)); moved.paste(im,(dx,dy)); result[key] = moved
    if n in (4,5):
        for key, im in result.items():
            # Queda em duas etapas, sem redimensionar nem girar em ângulo quebrado.
            tmp = Image.new("RGBA",(16,16))
            if n == 4:
                # Joelhos dobram: some parte do tronco e a cabeça desce inclinada.
                tmp.paste(im.crop((0,12,16,16)),(0,12))
                tmp.paste(im.crop((0,0,16,10)),(-1 if direction == "left" else 1,2))
            else:
                tmp.paste(im.transpose(Image.Transpose.ROTATE_90),(0,2))
            im = tmp
            result[key] = im
    if n in (0,1,2):
        if direction in ("right","left"):
            pts=[(11,12),(14,8),(14,12)]
            x,y=pts[n]; shoulder=(10,12)
            if direction=="left": x=15-x; shoulder=(15-shoulder[0],shoulder[1])
        else:
            pts=[(4,12),(8,9),(12,12)]
            x,y=pts[n]; shoulder=(7,12)
        d.line((*shoulder,x,y),fill=outline,width=3)
        d.line((*shoulder,x,y),fill=skin,width=1)
        d.rectangle((x-1,y-1,x+1,y+1),fill=outline)
        d.point((x,y-1),fill=skin); d.point((x,y),fill=skin)
    if n==3:
        x=3 if direction=="left" else 12
        d.rectangle((x-1,11,x+1,13),fill=outline); d.point((x,12),fill=skin)
    if n in (6,7,8,9):
        x = (11 if n in (6,8) else 10) if direction != "left" else (4 if n in (6,8) else 5)
        y = 11 if n in (6,8) else 9
        d.rectangle((x-1,y,x+1,y+2),fill=outline)
        d.point((x,y+1),fill=skin)
        if n in (6,7):
            d.rectangle((x-1,y-3,x+1,y-1),fill=outline)
            d.point((x,y-4),fill="#e5b76a")
            d.line((x-0,y-2,x,y-1),fill="#cf4965")
        else:
            d.rectangle((x-1,y-3,x+1,y-1),fill=outline)
            d.point((x,y-2),fill="#e5b76a")
    result["gesto"] = gesture
    return result


def main():
    add_hair()
    root = ROOT/"assets/characters/modular"
    cfg = dict(base.CAST[0], headwear="nenhum", accessory="nenhum", outfit="tunica")
    options = {}
    options["corpo"] = [(r,dict(cfg,race=r,skin=("humano_medio" if r=="humano" else r),
                              eye=("brilho" if r=="umbrano" else "preto"))) for r in RACE_FEATURE]
    options["pele"] = [(s,dict(cfg,skin=s)) for s in ("humano_claro","humano_medio","humano_escuro")]
    for group, key, values in [("cabelo","hair",HAIR),("roupa","outfit",OUTFIT),
                                ("chapeu","headwear",HEADWEAR),("acessorio","accessory",ACCESSORY)]:
        options[group] = [(v,dict(cfg,**{key:v})) for v in values if v != "nenhum"]
    manifest = {"frame_size":[16,16],"directions":DIRS,"base_columns":base.ANIM and
                ["idle_0","idle_1","walk_0","walk_1","walk_2","walk_3"],
                "action_columns":ACTION,"layer_order":LAYER_ORDER,"options":{}}
    previews = []
    for group, entries in options.items():
        manifest["options"][group] = {}
        layer = {"corpo":"corpo","pele":"corpo","cabelo":"cabelo","roupa":"roupa",
                 "chapeu":"chapeu","acessorio":"acessorio_frente"}[group]
        for name, conf in entries:
            if group in ("corpo","pele"): keys = ["corpo","raca","rosto"]
            elif group == "acessorio": keys = ["acessorio_tras","acessorio_frente"]
            else: keys = [layer]
            sheets = {k:Image.new("RGBA",(96,64)) for k in keys}
            actions = {k:Image.new("RGBA",(160,64)) for k in keys+["gesto"]}
            for row, direction in enumerate(DIRS):
                for col, (_,_,leg,dy) in enumerate(base.ANIM):
                    parts = layers(conf,direction,leg,dy)
                    for k in keys: sheets[k].paste(parts[k],(col*16,row*16))
                for col in range(10):
                    parts = action_layer_set(conf,direction,col)
                    for k in actions: actions[k].paste(parts[k],(col*16,row*16))
            files = {}
            for k, im in sheets.items():
                p = root/group/(name+"_"+k+".png"); save_png(im,p)
                q = root/group/(name+"_"+k+"_acoes.png"); save_png(actions[k],q)
                files[k] = {"base":p.relative_to(ROOT).as_posix(),"actions":q.relative_to(ROOT).as_posix()}
            if "gesto" in actions:
                p = root/group/(name+"_gesto_acoes.png"); save_png(actions["gesto"],p)
            files["gesto"] = {"actions":p.relative_to(ROOT).as_posix()}
            manifest["options"][group][name] = files
            parts = layers(conf,"down")
            im = Image.new("RGBA",(16,16))
            for k in LAYER_ORDER:
                if k in parts: im = Image.alpha_composite(im,parts[k])
            previews.append((group+" "+name,im))
    manifest["palettes"] = {"skin":base.SKIN,"hair":base.HAIRC,"cloth":base.CLOTH,
                            "gear":base.GEAR,"outline":base.OUTLINE,"blush":base.BLUSH}
    manifest["palette_roles"] = {"S":"skin base","s":"skin shadow","H":"hair base",
        "h":"hair shadow","L":"hair light","C":"cloth base","c":"cloth shadow",
        "K":"cloth light","A":"cloth accent","G":"gear base","g":"gear shadow","Y":"gear light"}
    write_json(root/"manifest.json",manifest)
    preview(previews,ROOT/"docs/img/personagens_modulares_x4.png",6)
    export_examples(cfg)


def compose_sheets(conf):
    base_sheet=Image.new("RGBA",(96,64)); act_sheet=Image.new("RGBA",(160,64))
    def flatten(parts):
        frame=Image.new("RGBA",(16,16))
        for k in LAYER_ORDER:
            if k in parts: frame=Image.alpha_composite(frame,parts[k])
        return frame
    for row,direction in enumerate(DIRS):
        for col,(_,_,leg,dy) in enumerate(base.ANIM):
            base_sheet.paste(flatten(layers(conf,direction,leg,dy)),(col*16,row*16))
        for col in range(10):
            act_sheet.paste(flatten(action_layer_set(conf,direction,col)),(col*16,row*16))
    return base_sheet,act_sheet


def export_examples(cfg):
    out=ROOT/"assets/characters/modular/exemplos"
    records={}; previews=[]
    for race in RACE_FEATURE:
        conf=dict(cfg,race=race,skin=("humano_medio" if race=="humano" else race),
                  eye=("brilho" if race=="umbrano" else "preto"))
        base_sheet,act_sheet=compose_sheets(conf)
        save_png(base_sheet,out/(race+".png")); save_png(act_sheet,out/(race+"_acoes.png"))
        records[race]={"base":race+".png","actions":race+"_acoes.png","config":conf}
        previews.append((race,act_sheet.crop((0,0,160,16))))
    write_json(out/"manifest.json",{"frame_size":[16,16],"directions":DIRS,
        "base_columns":["idle_0","idle_1","walk_0","walk_1","walk_2","walk_3"],
        "action_columns":ACTION,"sprites":records})
    preview(previews,ROOT/"docs/img/acoes_personagens_x4.png",1)


if __name__ == "__main__": main()
