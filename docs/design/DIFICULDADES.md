# Dificuldades das masmorras

Cerveja (leve), Chicletinho (intermediária) e Destilado (extrema). A escolha é obrigatória e vem antes de o andar ser gerado.

## Onde mexer

| O quê | Onde |
|---|---|
| Números de cada dificuldade | `data/difficulty/<id>.tres` |
| Aumento por jogador e limites | `data/dungeon_scaling.json` |
| Ondas | `data/wave_templates.json` |
| Pesos do rank e moedas da conclusão | `data/balance.json`, `ranque` |
| Recurso e ajuste das criaturas | `scripts/procedural/dungeon_difficulty.gd` |
| Combinação em grupo e recordes | `scripts/procedural/difficulty_manager.gd` |
| Desempenho e nota | `scripts/combat/dungeon_run.gd` |
| Telas | `scenes/menus/DifficultySelection.tscn`, `scripts/ui/difficulty_selection.gd`, `scripts/ui/result_panel.gd` |
| Cartas | `assets/ui/difficulty/` |

## Como funciona

1. `world.expedition {id, difficulty}` sem dificuldade válida falha com `no_difficulty`. `world.travel` para a masmorra também.
2. Sozinho, a masmorra abre na hora. Em grupo, só o anfitrião escolhe, `difficulty.proposal` vai pela rede e cada um responde com `world.ready {id, yes}`. A proposta acaba em 30 segundos ou se o grupo sair dos arredores.
3. `spawn_enemy` usa uma cópia da definição ajustada por `DungeonDifficulty.tune()`. O arquivo de criaturas nunca muda.
4. O aumento por jogador multiplica à parte, pela tabela de `DungeonScaling`, e `active_enemies` limita quantas criaturas lutam ao mesmo tempo.
5. Fora da entrada (vila, arredores e testes), vale a dificuldade neutra, sem id e com tudo em 100%.

## Rank

Parte de 100 pontos e desconta: 30 por barra de vida perdida (até 45), 20 por queda (até 40) e 1 a cada 15 segundos além de 5 minutos por andar (até 20). S pede 90, A 75, B 55 e C 35. A dificuldade não entra na conta: ela muda a quantidade de prêmio.

O prêmio em moedas é de 40 por andar, vezes a dificuldade e a nota (`prize`): S 150%, A 125%, B 100%, C 75% e D 50% ❓.

## Elites

`data/elites.json` guarda os modificadores, `scripts/enemies/elite_modifier.gd` as regras e `scripts/ui/elite_art.gd` o visual. A chance (`elite_pct`), o teto por sala (`elite_max`) e quantos modificadores se juntam (`elite_mods`) ficam em `data/difficulty`. O reforço de vida e dano fica em `balance.json`, `inimigos`. Os símbolos e a coroa saem de `tools/sprites/gerar_elites.py`, na ordem de `elites.json`.

## Chefes

`data/boss_moves.json` lista os golpes extras de cada chefe por dificuldade, e `scripts/enemies/boss_difficulty_controller.gd` os executa. `phase` 2 espera a fúria e 3 a fase final, que só existe no Destilado. O que fica no chão usa os `hazards` de `EnemyCombat`; fumaça, gosma, bananas e mechas saem de `tools/sprites/gerar_perigos.py`.

Os números gerais ficam em `balance.json`, `chefes`. Apanhar de perto esquenta o chefe (`heat`); passando do limite, ele revida com a pancada, com aviso. Golpe com `pierce` passa parte do dano pelo escudo, e `open_s` deixa o chefe aberto depois. Todo chefe tem um golpe assim em cada dificuldade. `tests/medir_perigo.tscn` compara quem só avança com quem desvia, sozinho ou em grupo.

O Mago usa os mesmos golpes e mais dois dados: `beams` abre o Zero Um em cruz, e `pulse` diz quantos macacos saem dos portais e quantos são elite. Na fase final, `falha` acende o chão em xadrez, metade por vez, e sempre sobra a outra metade para pisar.

| Dificuldade | O Mago |
|---|---|
| Cerveja | Rajada de Zero Um, feixes cruzados e 2 macacos |
| Chicletinho | Os mesmos golpes, 4 macacos e troca de portal |
| Destilado | 6 feixes, tempestade binária, clones, 2 macacos de elite e a fase ERRO 404 |

## Efeitos ruins

`data/ailments.json` tem os números e `scripts/combat/ailments.gd` as regras. O campo `ailment` de `enemies.json` diz o que cada criatura deixa. Golpe comum deixa às vezes, conforme a dificuldade; golpe pesado de chefe deixa sempre. Nenhum efeito derruba sozinho: sempre sobra meio coração.

| Efeito | De quem | O que faz | Como sair |
|---|---|---|---|
| Queimadura | Fogo, granada e eletricidade | Meio coração por segundo, primeiro no escudo | Esquivar |
| Veneno | Gosma, picada, cipó e a Malucaca | Meio coração a cada 2 s, direto na vida | Beber um elixir ou a fonte |
| Asfixia | Fumaça, neblina e cabelo | Meio coração a cada 2 s, 20% mais lento e o escudo não volta | Ficar longe das criaturas |

## Ondas e grupo

`WaveManager` calcula o total da sala uma vez, quando a porta fecha: criaturas do solo x quantidade da dificuldade x
grupo. Depois divide esse total entre as ondas; ninguém é multiplicado de novo. Quem passa do limite de vivos espera
na fila. Sala de chefe e de subchefe não tem ondas. Nas salas com objetivo, só têm ondas os que terminam sem ninguém de
pé (invasão, resgate, mecanismos, escuridão e chão instável).

O grupo é contado no começo de cada sala. Quem sai diminui só as próximas ondas, quem volta conta a partir da sala
seguinte, e nenhuma criatura muda de vida no meio da luta. A área das salas usa o grupo que abriu o andar.

Vida e dano por andar não têm multiplicador próprio: o nível das criaturas já sobe a cada andar (`level_hp_pct` e
`level_damage_pct` em `balance.json`). Trio e quarteto só têm as contas; a rede continua em dois.

## Salas

`data/room_rules.json` diz quantos espinhos cada dificuldade põe e as chances de runas, ambiente mudado, sobrevivência e subchefe extra. `scripts/combat/room_challenge.gd` executa. Tudo que machuca é um perigo de `EnemyCombat`, com aviso, e sai quando a sala abre.

## Troféus

`data/trophies.json` lista os desafios. Ter um troféu sai sempre dos recordes (`journal.records`), por isso não há
nada para dessincronizar; `journal.honor` guarda só o que o jogador escolheu usar. `Trophies` responde por título,
moldura e visual da arma, e `TrophyPanel` é a tela. As peças de `weapon_looks.json` com `trophy` não aparecem na
ferraria, e o visual sai da arma quando ela troca de dono.

## Ainda falta

O visual de arma no troféu do Mago: ele ainda não tem arma de chefe, então o prêmio é moldura e título.
