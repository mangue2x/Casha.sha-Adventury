# Guia de estilo — Personagens (v0.1)
Casha.sha Adventury · Manguex Development · Módulo 09 (Arte)

Referência de estilo: chibi 8-bit, cabeça grande, contorno escuro, olhos de 2 pixels e bochecha rosada. Todos os sprites são originais e gerados pelo script deste pacote; as imagens enviadas servem só como inspiração.

## Bonecos atuais (Modelo 02, desde a v0.281.0)
- Quadro de **32x32 px** que ocupa 16x16 no mundo: `Hd` (`scripts/ui/art/hd.gd`) desenha a folha na metade do tamanho. Recortes e posições continuam na medida do mundo.
- As linhas e colunas são as mesmas das tabelas abaixo, com o dobro dos pixels.
- Tudo sai de `tools/sprites/modelo02/gerar.py`, a partir da pasta do pacote: amigos, moradores, fregueses, humanoides, chefes, mortos, camadas do Personalizável, Ateliê e armaduras.
- Os sete personagens fixos têm visual próprio, desenhado em `tools/sprites/modelo02/herois.py`: folhas, moradores e poderes que usam o corpo deles.
- Chefes das masmorras usam 32x32 no mundo. Humanoides, minichefes e moradores têm o tamanho do jogador (`Hd.PEOPLE`).
- `assets/creatures/mortos/` tem um corpo por criatura: deitado, cinza escuro e com X nos olhos.

O texto abaixo descreve os bonecos de 16x16, de antes, e ainda vale para bichos e formas.

## Regras de desenho
- Quadro de **16x16 px**, personagem com 14 px de altura (2 px livres no topo para chapéus, orelhas e chifres).
- Proporção: cabeça 9 linhas, tronco 3, pernas e pés 2. A cabeça ocupa ~60% do corpo.
- Contorno sempre `#1b1424` (roxo quase preto), 1 px, nunca preto puro.
- Cada material usa no máximo 3 tons: base, sombra e luz. Luz vem do alto à esquerda.
- Olhos: 1x2 px escuros. Bochecha: 1 px `#f08aa8`. Sem boca na vista padrão.
- Importar no Godot com filtro **Nearest** (sem borrão).

## Folha de sprites (96x64)
| Linha | Direção | | Coluna | Quadro |
|---|---|---|---|---|
| 0 | baixo (frente) | | 0-1 | parado (respira 1 px) |
| 1 | cima (costas) | | 2-5 | caminhada (pés alternam, corpo sobe 1 px) |
| 2 | direita | | | |
| 3 | esquerda (espelho da direita) | | | |

Velocidades: parado 2 fps, caminhada 8 fps.

## Camadas modulares (ordem de desenho)
1. Acessório de trás (capa, ponta do cachecol)
2. Pernas e pés (animados)
3. Corpo base: cabeça + tronco, na cor da pele
4. Roupa: `tunica`, `manto`, `armadura`, `colete`
5. Rosto (olhos e bochecha)
6. Cabelo: `curto`, `longo`, `espetado`, `careca`
7. Chapéu: `capuz`, `elmo`, `chapeu`, `chapeu_mago` (o capuz e o elmo escondem o cabelo)
8. Traço da raça (orelhas, chifres, barbatanas)
9. Acessório da frente: `cachecol`, `capa`

Os moldes usam **papéis de cor** (letras), não cores fixas. Trocar a paleta recolore tudo sem redesenhar.

## Raças (GDD seção Ritual da Casha)
| Raça | Traço visual | Pele |
|---|---|---|
| Humano | nenhum | 3 tons (claro, médio, escuro) |
| Sylvan | orelhas pontudas | `#e8d59a` |
| Terrano | marcas de pedra nas bochechas | `#b88a64` |
| Umbrano | chifrinhos, olhos brilhantes | `#9b88c9` |
| Feral | orelhas de animal no topo | `#e0a872` |
| Aquaris | barbatanas laterais | `#8fd0d8` |

## Paletas disponíveis
- Cabelo (8): preto, castanho, ruivo, loiro, branco, verde, azul, rosa
- Roupa (7): vermelho, azul, verde, roxo, marrom, cinza, teal
- Equipamento (6): ferro, couro, vermelho, palha, roxo, verde
- Valores hex em `tools/sprites/gen_characters.py`.

## Como gerar um personagem novo
1. Adicione uma entrada em `CAST` no `gen_characters.py` (raça, pele, cabelo, chapéu, roupa, cores).
2. Na raiz do projeto, rode `python3 tools/sprites/gen_characters.py assets/characters previews` (requer Pillow).
3. A folha sai em `assets/characters/<id>.png`, a lista de opções em `assets/characters/characters.json` e as prévias ampliadas em `previews/` (pasta ignorada pelo Git).

## Uso no Godot
```gdscript
var sheet := preload("res://assets/characters/aprendiz_ardor.png")
$AnimatedSprite2D.sprite_frames = CharacterSpriteBuilder.build(sheet)
var dir := CharacterSpriteBuilder.direction_from_vector(velocity)
$AnimatedSprite2D.play("walk_" + dir)
```

## Testes realizados
- `tools/check.sh` (runner `res://tests/test_runner.tscn`) no **Godot 4.8 stable (Linux, headless)**: 8 folhas, 8 animações cada, nenhum quadro vazio, folha de tamanho errado rejeitada. Resultado: 0 falhas.
- Não testado ainda: execução em iPhone/Android e integração com a cena do protótipo.

## Próximos passos
- Ligar as camadas ao Ritual da Casha (módulo 03): o sorteio gera o `cfg` do avatar.
- Animações de ataque, esquiva, dano, poção e vínculo (GDD seção Direção visual).
- Versão 32x32 para retratos de diálogo e tela do Ritual.
