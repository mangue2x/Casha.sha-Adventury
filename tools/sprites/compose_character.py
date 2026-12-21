"""Compõe uma configuração de personagem em duas folhas PNG."""
import argparse, json
from pathlib import Path
from gen_modular import add_hair, compose_sheets, ACTION, DIRS, LAYER_ORDER
from gen_characters import CAST, SKIN, HAIRC, CLOTH, GEAR, EYE
from templates import RACE_FEATURE, HAIR, HEADWEAR, OUTFIT, ACCESSORY
from sprite_utils import save_png, write_json


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("config",type=Path,help="JSON com opções do personagem")
    parser.add_argument("saida",type=Path,help="Pasta de destino")
    args=parser.parse_args()
    add_hair()
    cfg=dict(CAST[0],headwear="nenhum",accessory="nenhum",outfit="tunica")
    cfg.update(json.loads(args.config.read_text(encoding="utf8")))
    choices={"race":RACE_FEATURE,"skin":SKIN,"hair":HAIR,"hair_color":HAIRC,
             "cloth":CLOTH,"gear":GEAR,"eye":EYE,"headwear":HEADWEAR,
             "outfit":OUTFIT,"accessory":ACCESSORY}
    cfg.setdefault("eye","brilho" if cfg["race"]=="umbrano" else "preto")
    for key,values in choices.items():
        if cfg[key] not in values: parser.error(f"{key} inválido: {cfg[key]}")
    for role,color in cfg.get("palette",{}).items():
        if len(color)!=7 or color[0]!="#" or any(c not in "0123456789abcdefABCDEF" for c in color[1:]):
            parser.error(f"Cor inválida no papel {role}")
    regular,actions=compose_sheets(cfg)
    save_png(regular,args.saida/"base.png"); save_png(actions,args.saida/"acoes.png")
    write_json(args.saida/"manifest.json",{"frame_size":[16,16],"directions":DIRS,
        "base_columns":["idle_0","idle_1","walk_0","walk_1","walk_2","walk_3"],
        "action_columns":ACTION,"layer_order":LAYER_ORDER,"config":cfg})


if __name__=="__main__": main()
