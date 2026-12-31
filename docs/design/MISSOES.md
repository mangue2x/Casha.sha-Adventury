# Missões do começo

| Missão | Quem | Etapas | O que ensina |
|---|---|---|---|
| Bom Dia, Vila | Seu Toin | palco da praça, conversar | atacar, equipar o especial na bolsa e usar |
| A Primeira Latinha | Zé Latinha | palco do isopor, abrir um barril, conversar | beber no meio da luta |
| Pé na Estrada | Seu Toin | ir aos arredores, três gosmas, a Gosmona, o SYN Ice, conversar | sair da vila e a primeira masmorra |

- A primeira abre sozinha ao sair da casa da Tia Branca (`quests.alarm`). Quem fechou o jogo ou saiu da luta fala com Seu Toin.
- Os momentos com `if: "troca"` só aparecem para quem tem um especial para equipar. Quando os poderes voltarem a ser ganhos em missão (`Unlocks.LENDING`), eles somem, e a aula passa a ser a do primeiro poder ganho.
- Sinais no mundo e no mapa: `MapMarkers.calls()` e `faces()`. A missão atual é a primeira de `tracked()`, a mesma do texto amarelo.
- O resto está no Guia do menu (`data/guide.json`).

# Missões pessoais

Lore do Romulo de 24/12/2026. O encontro libera as missões e não conta como uma delas. Recompensas e ordem: `DESBLOQUEIOS.md`.

## Mendigo

| | Missão | Etapas | Recompensa |
|---|---|---|---|
| Encontro | Grade nas Ruínas da Fumaça, andar 3 | abrir a grade | libera as missões, para o grupo todo |
| 1 | O Robô Que Só Dá Ré | pedir a espada, entortar na forja, entregar | Nada se Perde |
| 2 | Só Estacionar | palco da baliza e do ratão, conversar | Robô de Lixo |
| 3 | Mexeram na Minha Marmita | palco da marmita e do domínio, conversar | Feijão com Farinha |
| 4 | Feijão Pra Dois | conversar | Mendigo na seleção |

- A grade aparece enquanto alguém do grupo não o encontrou. Quem joga com o próprio Mendigo não conta.
- O domínio da missão 3 não exige o nível 30 do Mestre das Expansões. A prova do Mestre continua para os personagens fixos. Fora da missão, abrir um domínio pede nível 10 quando não há poderes emprestados.
- A origem das três batidas fica em aberto de propósito.

## Criança

| | Missão | Etapas | Recompensa |
|---|---|---|---|
| Encontro | Vila inicial, abaixo da praça | primeira conversa | libera as missões |
| 1 | O Giz Que Ninguém Pegou | três rabiscos na trilha, a gosma do giz, devolver | Pequena Demais |
| 2 | Devolve Meu Giz | palco do cerco e do Choro, conversar | Choro |
| 3 | Mexeram no Meu Desenho | palco do desenho e da mãe, conversar | Eu Vou Contar Pra Minha Mãe! |
| 4 | Um Desenho Pra Levar | conversar | Criança na seleção |

- Os rabiscos são pontos de `data/spots.json` com `trail`: a fração da trilha em que ficam. A gosma espera em `WildMap.LAIR`, só enquanto alguém está nessa etapa (`lair` em `data/quests.json`).
- O crítico do Choro vale para todos que o mesmo golpe pegar e some no quadro seguinte.

## CLT

| | Missão | Etapas | Recompensa |
|---|---|---|---|
| Encontro | Vila inicial, ao lado do terminal | primeira conversa | libera as missões |
| 1 | Cobrir Cinco Minutinhos | conversar | Vale-Refeição |
| 2 | Só Mais Uma Coisinha | palco dos bonecos e da Hora Extra, conversar | Hora Extra |
| 3 | O Turno Que Não Acaba | palco das levas e do carimbo, conversar | Salário Mínimo, Esforço Máximo |
| 4 | Meu Primeiro Dia de Folga | conversar | CLT na seleção |

**Melhoria de habilidade: Horas no Banco.** É a última missão do CLT, depois de ele ficar jogável. Vença 10 inimigos com a Hora Extra ativa e volte ao CLT. Libera o Banco de Horas: cada inimigo vencido rende mais 1 s de Hora Extra, até 10 s no total.

## Os quatro da Igarasselva

O encontro é a primeira conversa, na vila. Cada palco tem uma brincadeira própria (`until` em `data/stages.json`, regras em `scripts/quests/stage_games.gd`, desenho em `scripts/ui/stage_games_view.gd`).

| Quem | Missão | O que se faz | Recompensa |
|---|---|---|---|
| Taroba | Disque Além | discar com o pé num telefone pintado no chão, e lutar quase sem vida | Fúria Interior |
| | Hexu em Três Prestações | achar três caixas na vila e lutar com o Hexu inteiro | Hexu |
| | Fila do Além | levar cinco almas em fila até o portão, e abrir a Expansão | Inferno Baiano |
| | A Sombra do Outro Lado | guiar a sombra, que anda ao contrário | Taroba na seleção |
| | Caixa Postal do Além | melhoria | Hexu na Linha |
| Cachorro Ouvido | Quem Cochichou? | achar quatro mutucas invisíveis pelo ouvido | Instinto Selvagem |
| | O Lobisomem Tem Sono Leve | andar só enquanto o bicho ronca | Estouro da Horda |
| | O Uivo do Condomínio | três assinaturas, repetir o coro de memória, e abrir a Expansão | O Bicho Vai Pegar |
| | Quem Leva Quem Pra Passear | uma corrida de argolas com cada bicho | Cachorro Ouvido na seleção |
| | O Sapo Pediu Respeito | melhoria | Segunda Chance |
| Mariapolus | Água, Eu Disse | levar um balde sem derramar | Bênção Sagrada |
| | O Anjo Está de Plantão | cuidar de três ao mesmo tempo, sozinho e depois com as runas | Invocação |
| | O Céu Desafinado | três trombetas na vila, pegar penas no meio do granizo, e abrir a Expansão | Juízo Final |
| | Quem Cuida da Mariapolus? | juntar presentes dos outros três e levar a briga para longe do sono dela | Mariapolus na seleção |
| | Visita em Domicílio | melhoria | Procissão |
| Ratão | Cadê a Bolinha? | seguir o copo certo, três vezes | Malandragem |
| | Devolve a Carteira | um assalto ao contrário: devolver sem ser visto | Mão Leve |
| | O Queijo do Rei | seguir migalhas, fugir de ratoeiras, e abrir a Expansão | Peste Negra |
| | Quem Me Roubou? | ouvir três testemunhas e apontar o culpado | Ratão na seleção |
| | Bolso Furado | melhoria | Dois Bolsos |

- As clareiras e as peças saem de `python tools/missoes/gen_lugares.py`.
- Quem ligou para o Taroba foi a avó dele. Nada aqui explica as três batidas, que seguem em aberto de propósito.

## Melhorias dos outros especiais

É a última missão de cada personagem: abre depois de ele ficar jogável, e é opcional. Quem já tinha começado pela regra antiga continua. O que cada melhoria faz está em HABILIDADES.md §4.1.

| Quem dá | Missão | Prova | Libera | No jogo |
|---|---|---|---|---|
| Mendigo | Revisão dos 10 Mil | juntar 5 peças numa transformação só | Ferro-Velho | sim |
| Criança | Choro Profissional | derrubar 3 no crítico no mesmo choro e quebrar 5 tiros | Birra | sim |
| Taroba | Caixa Postal do Além | derrubar 8 num Hexu só e aguentar a ressaca | Hexu na Linha | sim |
| Cachorro Ouvido | O Sapo Pediu Respeito | uma luta com cada bicho, o Sapo por último | Segunda Chance | sim |
| Mariapolus | Visita em Domicílio | levar as runas a três feridos | Procissão | sim |
| Ratão | Bolso Furado | achar dois poderes caídos e vencer com a cópia certa | Dois Bolsos | sim |

As quatro últimas saem de `tools/missoes/melhorias_espera.json`, por `python tools/missoes/ligar_melhorias.py`.

Para dar uma melhoria a outro poder: `upgrade` no poder em `data/powers.json`, `improves` na missão em `data/quests.json` e a etapa `vencer_com_poder`. O efeito fica em `felled()`, em `race_powers.gd`.

- `who` num nó de conversa (`data/npcs.json`) troca quem aparece falando, sem trocar com quem se conversa.

## Palcos

`data/stages.json`, com as regras em `scripts/quests/story_stage.gd`. É o campo de treino com roteiro: uma lista de momentos com fala, dica, inimigos e o que encerra cada um. Qualquer pessoa do grupo abre, e todos vão. Ao terminar, a missão anda para cada um que estava naquela etapa.

## Mísseis

Só com Feijão com Farinha e Robô de Lixo ativos ao mesmo tempo, na metade e no fim da transformação: 3,5 s e 7 s. A lore dizia 5 s e 10 s, quando o robô durava 10 s. Se um dos dois acaba, o disparo que faltava não sai. A queimadura não soma com outra: recomeça.
