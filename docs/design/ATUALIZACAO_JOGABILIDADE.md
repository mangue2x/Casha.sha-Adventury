# Atualização de jogabilidade

Registro do pedido de 2026-12-23: aprofundar combate, masmorras, progressão e cooperativo sem mapas
novos. Serve para parar e retomar em qualquer ponto. Cada fase entra testada antes da próxima.

## Situação

| Fase | Estado |
|---|---|
| 1. Fundação: auditoria e testes de referência | feita na v0.191.0 |
| 2. Combate | golpes do jogador na v0.200.0; perfis de inimigos e avisos de perigo na v0.210.0 |
| 3. Masmorras | salas maiores, formatos, câmera e setas na v0.220.0; nove objetivos na v0.244.0; faltam caminhos e chefes em fases |
| 4. Progressão | sinergias entre perks na v0.245.0; faltam insígnias, maestria e diário |
| 5. Cooperativo | não começou |
| 6. Celular | não começou |
| 7. Longevidade | não começou |
| 8. Estabilização | não começou |

## Onde parou (2026-12-23)

A v0.245.0 traz as dez sinergias de perks. Os objetivos das salas, os caminhos e os chefes em fases seguem em outra branch.
A v0.243.0 dá ao Flash Negro o empurrão de um quadrado e o golpe final.
A v0.221.0 (Flash Negro, pedido do dono do jogo) está pronta na branch, em cima da v0.220.0.
A primeira entrega da fase 3 (salas maiores, v0.220.0) está pronta e testada na branch, já junta com a v0.214.0.
A v0.244.0 traz nove objetivos de sala: caçada, invasão, resgate, defesa do cristal, mecanismos, memória, escuridão, fuga e chão instável.
Ficam para depois: sala espelho, gravidade, inimigos invisíveis, oficina, desafio opcional, sala cooperativa, enigma e proteger um aliado que anda.
Em seguida vêm a escolha de caminhos com voto e os chefes em fases.

Para quem continuar os objetivos: as regras estão em `scripts/combat/room_goals.gd`, os números em `data/room_goals.json`, e o sorteio em `scripts/procedural/dungeon_map.gd`.
Quem abre salas por fora, como testes e roteiros, precisa limpar `room.goal`, porque derrotar todos os inimigos não basta em uma sala com objetivo.
Não foi testado em celular nem com dois aparelhos.

### Ondas e grupo (branch claude/project-thread-2g4rat)

- Parte 1 (v0.245.0, provisória): ondas, contas por tamanho do grupo, salas maiores, barra de ondas, câmera e sons. Regras em `wave_manager.gd` e `dungeon_scaling.gd`; explicação em `DIFICULDADES.md`.
- Parte 2: `combat_director.gd` limita os ataques, escolhe alvos e ajusta o ritmo; números em `balance.json`, `diretor`. Falta entrar no CHANGELOG.
- Falta corrigir: `test_bosses.gd::test_mago_glitch_leaves_a_way_out` conta 44 casas, e o teto é 40. Causa ainda não investigada; suspeita: o tamanho da arena.
- Falta rodar com as ondas: rede, os roteiros de `tools/check.sh` e o resto dos testes. Rever as fotos de `tests/captura_ondas.tscn` nas quatro masmorras.
- Falta comparar as moedas com a v0.244.0: a medida com ondas foi feita, a de antes não. O prêmio por criatura cai conforme o total cresce (`share`).
- Ao juntar a Fase 4 do combate, manter `Blessings.found_seal(kind)` em `CombatModule._room_won`.
- Parte 3: formações próprias de cada masmorra, chefes em dupla e em fases, escolha de caminhos com voto.
- Parte 4: salas cooperativas, reanimação, perks por andar, prêmios, desempenho, simulação de 1.000 sorteios e relatório final.

## Auditoria (main em d236cf1, v0.191.0)

| Assunto | O que já existe | O que falta |
|---|---|---|
| Ataque | Só ataca com comando; segurar repete; o toque espera 0,25 s | Modo de um golpe por toque, espera de 100 a 150 ms |
| Combos | Só um contador: todo quinto soco bate mais forte em algumas armas | Sequência própria por categoria |
| Carregado | Nada | Tudo |
| Impacto | Clarão, faíscas, tremor em três casos, nove sons feitos por código | Pausa no impacto, peso por golpe, sons por superfície, ajustes |
| Esquiva | 0,2 s sem dano, espera de 0,8 s | Esquiva perfeita |
| Inimigos | Humanoides com estados, papéis, vez de atacar, lugar em volta do alvo, investigação, bloqueio, apoio | Fuga, fúria, roubo, mímico, emboscada; bichos comuns não pedem a vez |
| Avisos | Humanoides e chefes avisam; tempo mínimo por dificuldade | Conferir cada golpe com a tabela de tempos |
| Salas | Grade de 4 x 3 blocos de 16 x 13; ver medidas abaixo | Aumentos por tipo, formatos, câmera, indicadores |
| Tipos de sala | Combate, elite, subchefe, chefe, tesouro, descanso, secreta; sobrevivência, runas, espinhos, névoa, lodo e tremor | O resto do catálogo |
| Caminhos | Andar inteiro aberto, sem escolha de porta | Portas com símbolo e voto |
| Perks | 86, votação, fim com a expedição; todas com raridade pendente | Sinergias, comparação antes e depois |
| Insígnias | Troféus de expedição e títulos do Bora Bora e do arcade | Coleção com raridades, uso e exibição |
| Chefes | Duas fases (vida em 50%), falas, barra própria, golpes por dificuldade | Introdução, terceira camada de golpes, vulnerabilidade |
| Reanimação | 3 s segurando, na main; 8 s e 4 s na branch `reanimacao` (v0.134.0) | Juntar a branch e rever Médico de Campo |
| Pets | 20 espécies, afinidade, personalidade, formas, especialização, acessórios | Quase tudo pronto; rever navegação |
| HUD | Tamanho, distância, altura, opacidade; Atacar que vira Usar | Arrastar botões, canhoto, layouts |
| Resultado | Nota por vida perdida, quedas e tempo | Estatísticas, destaques, o que faltou |
| Modos especiais | Nada | Tudo |

O pedido fala em cinco pets; o projeto tem 20, e todos ficam.

### Medidas das salas

600 andares sorteados (200 por andar), em células de chão. Todas as salas tinham caminho até a entrada.

| Tipo | Média | Menor | Maior |
|---|---|---|---|
| Entrada, combate, tesouro, descanso, secreta, elite, subchefe | 125 | 99 | 154 |
| Chefe | 154 | 154 | 154 |

Os aumentos da fase 3 partem destes números. Na v0.220.0, a área útil média em 1.000 andares ficou a no
máximo 0,08 do pedido em cada grupo (`tests/unit/test_room_shapes.gd`): pequena 1,25 vez, comum 1,6, grande
1,9, elite 2,0, subchefe 2,1 e chefe 2,4. Os 22 formatos ficam em `data/room_shapes.json`, e a grade se ajusta
à maior sala de cada coluna e linha, para o andar inteiro caber no minimapa.

### Testes de referência

- 607 testes de unidade. Dois avisos no mesmo teste, `test_bora_shop::test_the_counter_opens_and_sells`: a janela fica fora da árvore.
- Fumaça, abertura, trocas de tela (sozinho e viagem) e estabilidade passam.
- `tests/musica.tscn` falha: depois de chegar à vila, o roteiro espera até o tempo acabar. Repetiu em duas rodadas, uma delas sem os outros testes, com outros jogos abertos no PC.

As duas falhas já estavam na main e são tratadas à parte, na correção dos testes do GitHub.

## Regras escolhidas

- As fases são dados em `data/`, e cada sistema novo é uma peça do combate, como os que já existem.
- Pausa no impacto e câmera lenta são só da tela. O anfitrião nunca para de simular.
- Os sprites de `Cabra_da_Peste_Sprites.zip` entram conforme cada sistema precisa. Os atores ficam de fora: são só frontais.
