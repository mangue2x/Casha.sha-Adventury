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
- O domínio da missão 3 não exige o nível 30 do Mestre das Expansões. A prova do Mestre continua para os personagens fixos. Fora da missão, abrir um domínio ainda pede nível 10.
- A origem das três batidas fica em aberto de propósito.

## Palcos

`data/stages.json`, com as regras em `scripts/quests/story_stage.gd`. É o campo de treino com roteiro: uma lista de momentos com fala, dica, inimigos e o que encerra cada um. Qualquer pessoa do grupo abre, e todos vão. Ao terminar, a missão anda para cada um que estava naquela etapa.

## Mísseis

Só com Feijão com Farinha e Robô de Lixo ativos ao mesmo tempo, aos 5 s e aos 10 s da transformação. Se um dos dois acaba, o disparo que faltava não sai. A queimadura não soma com outra: recomeça.
