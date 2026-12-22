# Expedições

Como as masmorras de três andares funcionam e o que falta. Regras de bênçãos: [HABILIDADES.md](HABILIDADES.md) §8 e C10.

## Como funciona

- `data/expeditions.json` define cada expedição: criaturas, subchefe, chefe e a pasta da arte em `assets/masmorras`.
- `DungeonMap.FLOORS` define as salas de cada andar. `generate_floor()` sorteia o lugar delas.
- O anfitrião sorteia `expedition_seed`. A semente de cada andar sai dela, então a mesma seed refaz a expedição inteira.
- O cliente recebe expedição, andar e semente, e refaz o mesmo mapa.
- Cada andar tem quatro lutas. A última guarda a escada ou o portal.

## Decisões

- "A cada dois andares" (briefing) e "andar = sala de luta" (HABILIDADES C10) não batem agora que existem andares de verdade. Por enquanto vale a regra das salas, e o fim do segundo andar sempre dá uma bênção: são cinco por expedição completa.
- A masmorra antiga continua como Ruínas Antigas, porque O Último Cuscuz depende do Obelisco Rabugento.

## Etapas

1. Expedições, três andares e escolha na entrada (v0.30.0)
2. Salas secretas, comerciante, armadilhas e recursos coletáveis
3. Golpes próprios das criaturas e chefes, uma masmorra por vez
4. Recompensas: equipamentos, minérios e materiais
5. HUD da masmorra, barra do chefe e abandonar pelo menu
6. Rank de desempenho e tela de resultados
7. Integração com o minimapa e as telas de carregamento
