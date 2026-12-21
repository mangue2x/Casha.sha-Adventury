"""Verificações dos arquivos gerados. Execute com unittest e Pillow."""
import json
import unittest
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[2]


def read(path):
    return json.loads((ROOT/path).read_text(encoding="utf8"))


class ArtTests(unittest.TestCase):
    def test_modular(self):
        data=read("assets/characters/modular/manifest.json")
        self.assertEqual(data["directions"],["down","up","right","left"])
        self.assertEqual(len(data["action_columns"]),10)
        self.assertEqual(len(data["options"]["corpo"]),6)
        self.assertEqual(len(data["options"]["cabelo"]),10)
        for group in data["options"].values():
            for option in group.values():
                for paths in option.values():
                    for key,path in paths.items():
                        with Image.open(ROOT/path) as im:
                            self.assertEqual(im.size,(96,64) if key=="base" else (160,64))
        examples=read("assets/characters/modular/exemplos/manifest.json")
        for entry in examples["sprites"].values():
            for key,size in [("base",(96,64)),("actions",(160,64))]:
                with Image.open(ROOT/"assets/characters/modular/exemplos"/entry[key]) as im:
                    self.assertEqual(im.size,size)
                    for y in range(0,64,16):
                        for x in range(0,size[0],16):
                            self.assertIsNotNone(im.crop((x,y,x+16,y+16)).getbbox())

    def test_counts(self):
        for path,count in [("assets/potions/manifest.json",11),
                           ("assets/ingredients/manifest.json",10),
                           ("assets/weapons/manifest.json",8),
                           ("assets/creatures/manifest.json",6)]:
            self.assertEqual(len(read(path)["sprites"]),count)
        self.assertEqual(len(read("assets/effects/manifest.json")["effects"]),14)
        for region in ["ardor","ludegreens","piratobas","tarabajira"]:
            data=read("assets/tilesets/"+region+"/manifest.json")
            self.assertEqual(len(data["masks"]),47)
            self.assertEqual(data["terrains"]["agua"]["frames"],4)

    def test_png_metadata(self):
        roots=["assets/characters/modular","assets/ui","assets/tilesets","assets/potions",
               "assets/ingredients","assets/weapons","assets/creatures","assets/effects"]
        for root in roots:
            for path in (ROOT/root).rglob("*.png"):
                with Image.open(path) as im:
                    self.assertFalse(im.info,str(path))


if __name__=="__main__":
    unittest.main()
