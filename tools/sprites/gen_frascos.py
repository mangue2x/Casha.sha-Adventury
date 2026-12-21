"""Três formatos de frasco em duas camadas: vidro (cor final) e líquido (cinza, tingido no jogo)."""
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"assets/potions/frascos"
# k contorno, r rolha, v vidro, b brilho; 1 a 3 são os tons do líquido.
VIDRO={"k":"#1b1424","r":"#bf7f4a","v":"#9fb8c8","b":"#f4fbff"}
LIQUIDO={"1":"#ffffff","2":"#c8c8c8","3":"#8c8c8c"}
FRASCOS={
"redondo":[
"......kkkk......",
"......krrk......",
"......krrk......",
"......kvvk......",
"......kvvk......",
".....kkvvkk.....",
"....kv1111vk....",
"...kv111111vk...",
"..kvb1122222vk..",
"..kvb1222222vk..",
"..kv22222222vk..",
"..kv22222233vk..",
"...kv222333vk...",
"....kv3333vk....",
".....kkkkkk.....",
"................"],
"alto":[
".....kkkkkk.....",
".....krrrrk.....",
"......krrk......",
".....kkvvkk.....",
".....kvvvvk.....",
".....kv11vk.....",
".....kb11vk.....",
".....kb12vk.....",
".....kb22vk.....",
".....kv22vk.....",
".....kv22vk.....",
".....kv23vk.....",
".....kv33vk.....",
".....kkvvkk.....",
"......kkkk......",
"................"],
"quadrado":[
"......kkkk......",
"......krrk......",
"......krrk......",
"...kkkkvvkkkk...",
"...kvvvvvvvvk...",
"...kv111111vk...",
"...kb111112vk...",
"...kb112222vk...",
"...kb122222vk...",
"...kv222222vk...",
"...kv222223vk...",
"...kv222333vk...",
"...kv333333vk...",
"...kkkkkkkkkk...",
"................",
"................"],
}
if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    for nome,linhas in FRASCOS.items():
        assert len(linhas)==16 and all(len(l)==16 for l in linhas),nome
        for camada,cores in (("vidro",VIDRO),("liquido",LIQUIDO)):
            im=Image.new("RGBA",(16,16))
            for y,linha in enumerate(linhas):
                for x,c in enumerate(linha):
                    if c in cores: im.paste(cores[c],(x,y,x+1,y+1))
            im.save(OUT/f"{nome}_{camada}.png")
