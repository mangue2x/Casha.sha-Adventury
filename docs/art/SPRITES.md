# Sprites de Casha.sha Adventury

O guia visual está em [art/STYLE.md](../../art/STYLE.md). Os PNGs são gerados por Python e Pillow e usam pixels sem antialiasing. As prévias em `docs/img` usam ampliação Nearest de 4×.

## Gerar

Na raiz do projeto, instale Pillow no ambiente Python e execute

```sh
python -m pip install Pillow
python tools/sprites/generate_all.py
python -m unittest discover -s tests/sprites
```

Cada categoria também pode ser gerada separadamente pelos scripts `gen_modular.py`, `gen_ui.py`, `gen_creation.py`, `gen_world.py`, `gen_items.py`, `gen_creatures.py` e `gen_effects.py`. Os arquivos são sobrescritos pelo gerador.

## Organização

| Categoria | Arquivos |
|---|---|
| Personagens | `assets/characters/modular/` |
| Interface | `assets/ui/` |
| Criação | `assets/ui/criacao/` |
| Mundo | `assets/tilesets/<regiao>/` |
| Itens | `assets/potions/`, `assets/ingredients/`, `assets/weapons/` |
| Criaturas | `assets/creatures/` |
| Efeitos | `assets/effects/` |

Os manifestos JSON descrevem os arquivos e quadros. Os exemplos de personagens completos ficam em `assets/characters/modular/exemplos/`. A folha base mede 96×64, com linhas baixo, cima, direita e esquerda e colunas parado 0–1 e andar 2–5. A folha de ações mede 160×64, com atacar 0–2, dano 3, queda 4–5, poção 6–7 e item 8–9.

As camadas seguem `layer_order` no manifesto modular. As opções de corpo incluem traços e rosto. A paleta usa os papéis descritos em `palette_roles`. Para compor uma combinação com cores próprias, crie um JSON como

```json
{
  "race": "sylvan",
  "skin": "sylvan",
  "hair": "tranca",
  "hair_color": "verde",
  "headwear": "nenhum",
  "outfit": "tunica",
  "cloth": "teal",
  "gear": "couro",
  "accessory": "cachecol",
  "palette": {"C": "#2e9a9a", "c": "#1e6a70", "K": "#5ac8c0"}
}
```

```sh
python tools/sprites/compose_character.py config.json pasta_de_saida
```

No Godot, use `CharacterSpriteBuilder.build(textura)` para a base e `CharacterSpriteBuilder.build_actions(textura)` para ações. Os nomes seguem `atacar_down`, `dano_up` e as demais combinações de ação e direção. Defina o filtro de textura como Nearest nos nós que exibem a arte.

## Interface e mundo

Os painéis incluem recursos `.tres` de StyleBoxTexture com margens de 8 px. A fonte `fonte_pixel.fnt` referencia o atlas PNG ao lado. O layout de criação é uma composição visual de referência de 640×360. Os oito cartões usam as primeiras oito famílias de `data/families.json`. O catálogo contém vinte famílias.

Cada região possui um `terrenos.tres` com cinco fontes de atlas, 47 combinações de vizinhos por terreno e água com quatro quadros. Os arquivos JSON relacionam os bits às coordenadas. Árvores e casas ocupam grades de 16 px e podem ser colocadas como objetos de vários tiles.

Para verificar os recursos após importar o projeto no Godot

```sh
godot --headless --path . --script res://tests/sprites/check_tilesets.gd
godot --headless --path . res://tests/test_runner.tscn
```

## Arte desenhada à parte

Estes arquivos não saem dos geradores: `assets/lobby/elenco` (viajantes do salão, só vista
frontal, 12 quadros de 0,12 s, camadas corpo, traje, cabelo e extra), `assets/ui/brasoes`
(um por família) e gelo, eletricidade e caos em `assets/effects`, `assets/ui` e
`assets/potions`. Os geradores apenas incluem os três elementos nos manifestos.

Também são desenhados à parte `assets/weapons/mao` (ícones das 12 armas), `assets/weapons/ataque`
(12 quadros de 32x32 a 16 fps, cabo em (10,16), virados para a direita) e
`assets/weapons/projeteis` (6 quadros de 16x16 a 16 fps). `ataque` só guarda armas à distância.

As armas corpo a corpo ficam em `assets/weapons/golpe`: quadros de 64x64 com a mão no centro, a arma
já virada em 24 ângulos de 15 graus, 8 por linha. As que mudam de forma no golpe (sombrinhas, leques,
chicote, corrente e mangual) têm mais 24 quadros. Desenhos em `tools/sprites/golpe_desenhos.py`,
gerados por `tools/sprites/gen_golpe.py`, que também faz o ícone delas em `mao`. O movimento e o rastro
são de `scripts/ui/melee_view.gd`. `res://tests/captura_armas_corpo.tscn` fotografa as armas em jogo.
