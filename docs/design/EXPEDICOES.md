# Expedições

Como as masmorras de três andares funcionam e o que falta. Regras das escolhas temporárias: [PERKS.md](PERKS.md).

## Como funciona

- `data/expeditions.json` define cada expedição: criaturas, subchefe, chefe e a pasta da arte em `assets/masmorras`.
- `DungeonMap.FLOORS` define as salas de cada andar. `generate_floor()` sorteia o lugar delas.
- O anfitrião sorteia `expedition_seed`. A semente de cada andar sai dela, então a mesma seed refaz a expedição inteira.
- O cliente recebe expedição, andar e semente, e refaz o mesmo mapa.
- Cada andar esconde uma sala secreta (`found` falso): ela só vira chão em `reveal_room()`. `DungeonFinds` cuida da parede rachada, do baú trancado e dos recursos.
- Cada andar tem quatro lutas. A última guarda a escada ou o portal.

## Decisões

- "A cada dois andares" vale para andares de verdade, como pede o design das perks: uma escolha por expedição de três andares. A regra antiga, por salas, volta trocando `unit` em `data/balance.json`.
- A masmorra antiga continua como Ruínas Antigas, a primeira do jogo, do SYN Ice: cinco salas em fila (inimigos, baú, inimigos, fonte e chefe), com o baú bom depois dele.

## Etapas

1. Expedições, três andares e escolha na entrada (v0.30.0)
2. Salas secretas, baús trancados e recursos coletáveis (v0.120.0). Armadilhas: v0.114.0. O comerciante fica com a expansão de bebidas
3. Golpes próprios das criaturas (v0.110.0) e dos chefes (v0.113.0 e v0.119.0)
4. Recompensas: equipamentos, minérios e materiais
5. HUD da masmorra: barra do chefe (v0.120.0) e abandonar pelo menu (v0.70.0). Falta mostrar quantos inimigos restam na sala
6. Rank e tela de resultados (v0.111.0), numa versão mais simples que a do briefing do rank
7. Integração com o minimapa e as telas de carregamento (v0.41.0)
