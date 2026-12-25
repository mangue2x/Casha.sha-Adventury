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

## Katanas

Uma katana para cada bebida que se acha no jogo. Só se fabricam, na ferraria da vila
inicial, com minério, moedas e garrafas da própria bebida; não se compram nem saem de
baú. A receita chega com o nível de ferreiro. Só contam as garrafas da bolsa.

Com a bebida dela fazendo efeito, a katana desperta: os traços melhoram, a lâmina brilha
e aparece o aviso "A katana despertou!". Outra bebida não a desperta. Sem Alcoolismo para
o golpe, ela vira porrete, como toda arma que gasta.

Dano em corações. Todos os números são provisórios ❓.

| Bebida | Elemento | Nível / ofício | Dano | Velocidade | Crítico | Alcoolismo | Sempre | Bebendo | Receita |
|---|---|---|---|---|---|---|---|---|---|
| Pitú | Fogo | 3 / 2 | 1,0 | 2,0/s | 6% | 1 | O camarão da lata esquenta a lâmina. 20% de chance de queimar. | todo golpe queima | 5 garrafas, 90 moedas |
| Itaipava | Fogo | 4 / 2 | 1,5 | 1,4/s | 5% | 1 | O último golpe da sequência estoura em espuma e pega quem está em volta. | a espuma cresce e bate em dobro | 3 garrafas, 120 moedas |
| Slova Kiwi | Natureza | 4 / 3 | 1,0 | 2,1/s | 6% | 1 | Cada vitória devolve meio escudo. | a vitória devolve um escudo e meio | 4 garrafas, 130 moedas |
| Slova Tradicional | Metal | 5 / 3 | 1,5 | 1,4/s | 5% | 1 | Pura e sem gelo. Na mão, dá 5% de bloqueio. | 12% de bloqueio e o golpe empurra mais | 4 garrafas, 150 moedas |
| Jureminha | Eletricidade | 5 / 4 | 1,0 | 2,4/s | 7% | 2 | Dá choque de tão doce. A faísca pula para mais um inimigo. | a faísca pula para três | 5 garrafas, 170 moedas |
| Famosinha | Água | 6 / 4 | 1,5 | 1,5/s | 5% | 2 | Um gole a cada corte: oito acertos curam meio coração. | bastam quatro acertos | 5 garrafas, 180 moedas |
| Slova Maracujá | Vento | 6 / 5 | 1,5 | 1,4/s | 5% | 1 | Calmante. 8% de chance de o inimigo cochilar. | a chance sobe para 20% | 4 garrafas, 200 moedas |
| Matuta | Terra | 7 / 5 | 2,0 | 1,1/s | 6% | 2 | Firme feito gente do interior: seis acertos devolvem meio escudo. | bastam três acertos | 5 garrafas, 220 moedas |
| Slova Limão | Luz | 8 / 6 | 1,5 | 1,7/s | 5% | 2 | Azeda o inimigo, que bate 15% mais fraco por 2 s. | ele bate 30% mais fraco | 3 garrafas, 250 moedas |
| Slova Blueberry | Gelo | 8 / 6 | 1,0 | 2,4/s | 10% | 2 | Gelada. Cada corte deixa o inimigo lento por 1 s. | 2 s de lentidão e 24% de crítico | 3 garrafas, 260 moedas |
| Slova Frutas Vermelhas | Sombra | 9 / 7 | 1,5 | 1,8/s | 7% | 2 | O vermelho não é só da fruta: deixa sangrando. | cada vitória cura um coração | 3 garrafas, 300 moedas |

Os traços ficam em `data/weapons.json` (`drink`, `drink_mods` e `drink_text`) e em
`scripts/combat/weapon_tricks.gd` (`wake` e `landed`). Os desenhos são feitos por
`tools/sprites/gen_golpe.py`. Fotos: `tests/captura_katanas.tscn`.
