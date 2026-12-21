"""Regenera os conjuntos de arte na raiz do projeto."""
import subprocess, sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
for script in ["gen_modular.py","gen_ui.py","gen_creation.py","gen_world.py",
               "gen_items.py","gen_creatures.py","gen_effects.py","gen_lobby.py","gen_frascos.py"]:
    subprocess.run([sys.executable,str(ROOT/"tools/sprites"/script)],cwd=ROOT,check=True)
