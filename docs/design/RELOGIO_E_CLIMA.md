# Relógio e clima

Um dia do mundo dura 24 minutos reais: um segundo de jogo é um minuto do mundo.
A campanha começa às 07h30 do dia 1, com sol. Sozinho, o menu, o inventário e o
mapa param o relógio, como param o resto do jogo.

## Usar em outro sistema

```gdscript
var sky := ModuleRegistry.get_module("sky")
sky.hour()            # 0 a 24, com fração: 7.5 é sete e meia
sky.clock()           # "07h30"
sky.day()             # 1, 2, 3...
sky.is_night()        # do pôr ao nascer do sol
sky.between(22, 4)    # a faixa pode atravessar a meia-noite
sky.weather()         # sol, nublado, neblina, chuva ou tempestade
```

Vale nos dois aparelhos. O host decide; o amigo só lê.

`day()` não é o dia das remessas do Bora Bora, que conta expedições concluídas.

## Onde mexer

| O quê | Onde |
|---|---|
| Velocidade, hora inicial, nascer e pôr do sol, cores da luz | `regras` em `data/climates.json` |
| Chance de cada clima, por região ou elemento | `data/climates.json` |
| Chuva, neblina, raios e cor de cada clima | `data/weathers.json` |
| Sons da noite e da chuva | `regras` em `data/ambient_places.json` |
| Desenho da chuva, da neblina e do raio | `scripts/ui/sky_view.gd` |
| Ícones do relógio | `tools/sprites/icones_clima.gd` |

## Rotina dos moradores

Em `data/npcs.json`, `"routine": [{"from": 18, "to": 22, "cell": [36, 22], "dry": true}]`
leva o morador a essa célula entre 18h e 22h. `dry` só vale com tempo seco. Fora
dessas horas ele fica no lugar de `VillageMap.NPC_CELLS`. Para saber onde ele está,
use `map.npcs[id]`, nunca a constante. A célula precisa estar livre em todas as
vilas: `tests/unit/test_routines.gd` confere. Só vale na Vila Inicial.

## Cenário

- Os lampiões acendem no pôr do sol e apagam de manhã. Mexer num deles vale até a
  próxima virada.
- Em `data/spots.json`, `night` e `rain` são listas opcionais: o que a placa ou o
  poço diz à noite e na chuva, no lugar de `text` ou `lines`.

## Como funciona

- O clima pode mudar a cada três horas do mundo. Ele sai da seed da campanha, da
  região e do bloco de horas, então sair e voltar não troca a chuva.
- A campanha guarda só `world_changes.sky.minutes`. Campanha antiga, sem o campo,
  começa às 07h30.
- O anfitrião envia `sky` com a hora e o clima ao entrar, a cada 15 minutos do
  mundo e quando o clima muda. O amigo conta o tempo entre um envio e outro.
- A luz não passa de `darkest`, para os avisos de perigo no chão continuarem visíveis.
- A masmorra e o interior das casas não têm luz do dia nem chuva na tela. A exceção é o
  cômodo com `windows` em `data/rooms.json`: `scripts/ui/room_sky.gd` pinta a hora, a chuva,
  a neblina e o raio nas janelas. `open`, de 0 a 1, é quanto do som da rua entra.
- No Bora Bora a madrugada vai das 23h às 5h (`LATE`, em `scripts/bora/patrons_module.gd`):
  menos gente, luz baixa e músicas mais tristes.
- Em Configurações: Iluminação desliga a luz do dia, Partículas desliga a chuva,
  Clarões na tela desliga o clarão do raio, e Ambiente é o volume da chuva e do trovão.

## Conferir

`tests/unit/test_sky.gd` e o passeio `tests/ceu.tscn -- --papel=ceu`, que com
`--fotos=pasta` e uma janela grava uma imagem de cada hora e clima.
