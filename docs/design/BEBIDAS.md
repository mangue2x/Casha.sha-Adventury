# Bebidas

Toda aventura nova começa com os cinco espaços vazios e sem ingredientes. Aventuras
antigas guardam o que já tinham. O código chama as bebidas de selos.

## Efeitos

Valores de um personagem sem bônus. Toda bebida também dá 30 de Alcoolismo e uma
carga por gole. No máximo duas fazem efeito ao mesmo tempo, e as do mesmo efeito
dividem a recarga.

| Bebida | Na hora | Enquanto dura | Duração |
|---|---|---|---|
| Pitú | cura 4% | ataque +34%, arma com Fogo | 16 s |
| Itaipava | cura 4% e explode em volta | ataque +20% | 20 s |
| Jureminha | cura 4% | cadência +42%, arma com Eletricidade | 16 s |
| Famosinha | cura 10% | vida +2,8% por segundo | 30 s |
| Matuta | cura 4%, repõe 28% do escudo | escudo extra de 28% da vida | 30 s |
| Slova Kiwi | cura 4%, repõe 42% do escudo | escudo extra de 42% da vida | 16 s |
| Slova Tradicional | cura 4%, repõe 51% do escudo | bloqueio +51% | 16 s |
| Slova Maracujá | cura 4%, repõe 38% do escudo | bloqueio +38% | 20 s |
| Slova Frutas Vermelhas | cura 8%, repõe 18% do escudo | vida +2,2% por segundo, bloqueio +18% | 30 s |
| Slova Limão | cura 4% | ataque +27%, criaturas enxergam 47% menos | 16 s |
| Slova Blueberry | cura 4% | ataque +20%, criaturas enxergam 35% menos | 20 s |

Os números do gole ficam em `balance.json`, em `alquimia`: `gulp_heal_pct` (cura de
qualquer bebida), `gulp_regen_s` (segundos de vida adiantados nas de vida) e
`gulp_shield` (quanto do escudo e do bloqueio volta para a barra). O ganho de
Alcoolismo não mudou, então as magias das armas custam o mesmo de antes.

## Onde achar

Tudo em `balance.json`, em `achados_bebida`, e em `scripts/alchemy/drink_finds.gd`.

- Vila: 3 barris, caixotes ou isopores por vez. Trilhas: 5. Aberto um, outro surge
  em 2 minutos. Sair e voltar à área não enche de novo.
- Casas: barril na cozinha da Tia Branca e na mercearia, caixotes e barris no
  depósito. Cada pessoa espera 15 minutos por peça.
- Masmorras: 6% por caixa quebrada, e todo baú traz uma bebida.
- Chances: Pitú 34%, as seis Slovas 36% juntas, Itaipava 20% e outra comum 10%. Vêm 1 ou 2.

A bebida achada vai para um espaço livre, pronta para beber. Sem espaço livre, ela
ocupa o de uma que acabou de vez; se não houver, fica na bolsa.

No cooperativo, cada jogador abre a própria parte de cada objeto. O que um pega não
tira nada dos outros. O aberto fica apagado e some quando todos já abriram.

## Missões

- **A Primeira Latinha** (Zé Latinha, perto da casa da Tia Branca): ele dá uma Pitú;
  a pessoa bebe, abre dois achados e volta. Prêmio: Itaipava, Slova Kiwi e Slova
  Frutas Vermelhas.
- **A Caixa de Cachaça** (Damião, ao lado do Bora Bora): buscar a caixa perto do
  terminal, ganhar duas Jureminhas, aprender para que serve cada tipo e vencer uma
  criatura com a bebida fazendo efeito. Prêmio: 2 Famosinhas e 2 Matutas.
