# Treinamento avançado (seção 23): desenho, ainda sem código

Campo de treino é uma área nova do jogo, não uma região: `map.area == "treino"`, um `DungeonMap` sem expedição.

- **Mapa:** `DungeonMap.generate_training(region, players)` usa `_build_arena()`, com a sala do tipo "entrada" (nunca fecha nem premia), saída `retorno`, cerca em volta e chão de grama e terra. `world._generate` ganha o caso "treino". `trip()` devolve vazio e `world.abandon` recusa nessa área.
- **Entrada:** perto de um boneco da vila ou do Mestre de Lutas (aba Treino). Usar o boneco abre o painel; atacar continua batendo nele, e a lição da Vó Mulesta não muda. Em dupla, o grupo vai junto, como em toda viagem.
- **Alvos:** `data/training.json`. Boneco comum, blindado (metade do dano) e móvel, com comportamento "boneco"; `espadachim_da_bruma` e `besteira_de_fuligem`; chefe e subchefe de expedição já vencida, na dificuldade `cerveja`. `spawn_enemy` e `net_apply_enemies` buscam a definição em `Training.foe(type)`. Boneco sem vida volta a `max_hp - 1`, para o bônus de primeiro golpe não valer sempre.
- **Números, por jogador, contados no host e enviados em `net_state`:** DPS, total, maior golpe, críticos, combo, ataques por segundo, tempo, dano elemental, cura e precisão (`swing` na arma do golpe, marcado em `_attack` e lido em `_hit_enemy`). Pausa maior que 3 s não conta no tempo.
- **Nada fica:** `Training` guarda uma cópia das fichas ao entrar e devolve em `world._begin_trip()` e `world.leave()`. `save.checkpoint()` grava a cópia, então fechar o jogo no meio também não deixa nada. Barrar na origem: `grant_xp`, `add_coins`, `SmithTrade.wear`, `_learn_weapon`, `_reward_kill`, saque, `fists.on_defeat`, `EventBus.entity_defeated` e a crônica (menos `play_s`, com `flush` adiado). Limpar sem devolver em `close_campaign` e `_activate`.
- **Cair:** a vida volta cheia e conta uma queda; sem `player_defeated`.
- **Reiniciar:** limpa o campo e os números, zera recargas, enche vida e elixires e repõe as caixas.
- **Tela:** painel à esquerda, sob as barras, e os botões Alvo, Reiniciar e Sair no alto. Conferir em foto junto da barra do chefe e do analógico.
- **Cuidados:** ajustar nomes de área (`AREA_NAMES`, `AREA_PREFIX`, `MapMarkers.TITLES`, minimapa, mapa, `ExitRules.EXITS`) e a música. A área nova pede subir `PROTOCOL_VERSION`.
