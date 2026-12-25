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

**Melhoria de habilidade: Horas no Banco.** Abre para quem já liberou a Hora Extra (emprestada não conta). Vença 10 inimigos com a Hora Extra ativa e volte ao CLT. Libera o Banco de Horas: cada inimigo vencido rende mais 1 s de Hora Extra, até 10 s no total. A contagem não segura as outras missões do CLT.

Para dar uma melhoria a outro poder: `upgrade` no poder em `data/powers.json`, `improves` na missão em `data/quests.json` e a etapa `vencer_com_poder`. O efeito fica em `felled()`, em `race_powers.gd`.

- `who` num nó de conversa (`data/npcs.json`) troca quem aparece falando, sem trocar com quem se conversa.

## Palcos

`data/stages.json`, com as regras em `scripts/quests/story_stage.gd`. É o campo de treino com roteiro: uma lista de momentos com fala, dica, inimigos e o que encerra cada um. Qualquer pessoa do grupo abre, e todos vão. Ao terminar, a missão anda para cada um que estava naquela etapa.

## Mísseis

Só com Feijão com Farinha e Robô de Lixo ativos ao mesmo tempo, na metade e no fim da transformação: 3,5 s e 7 s. A lore dizia 5 s e 10 s, quando o robô durava 10 s. Se um dos dois acaba, o disparo que faltava não sai. A queimadura não soma com outra: recomeça.
