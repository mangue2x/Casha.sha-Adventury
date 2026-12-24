# Perks da expedição

Bônus temporários escolhidos pelo grupo. Valem para todos e acabam junto com a expedição. As evoluções
permanentes da ficha são outro sistema e não passam por aqui.

## Como funciona

- A cada dois andares concluídos aparecem três opções, e o grupo fica com uma. No coop todos votam, e o anfitrião desempata.
- A sala de elite guarda um selo lacrado: uma oferta a mais, fora da conta dos andares (`seal_rooms`).
- A frequência fica em `data/balance.json`, no item `bencaos`: `every` (quantos) e `unit` (`"andar"` ou `"sala"`).
- Uma perk escolhida não volta na mesma expedição. As que ninguém do grupo consegue usar não aparecem.
- As chances aprovadas continuam: Comum 40%, Raro 35%, Épico 20%, Lendário 5%.
- As bênçãos antigas (`data/blessings.json`) seguem no mesmo sorteio. A bênção de escudo passou a se chamar Escudo Reforçado, porque Casca Grossa agora é uma perk.

## Peças

| Peça | Papel |
|---|---|
| `data/perks.json` | Catálogo das 86 perks: textos, números, exigências e o que falta definir |
| `Blessings` | Sorteio, votação, consulta (`picks`, `info`, `has`), remoção e fim da expedição |
| `PerkEffects` | Efeitos em combate. Só o anfitrião muda estado |
| `ElixirArt` | Frascos das ofertas, montados em camadas por uma semente só do visual |
| `PerksPage` | Lista das perks ativas, usada na aba Perks da bolsa |

`mods` muda atributos do grupo e entra em `CharacterModule.set_blessing()`, sem tocar na ficha salva.
`params` guarda os números do efeito, com pontos em meios corações (2 pontos = 1 coração ou 1 escudo).

## Pendente de balanceamento

- **Raridade das 86 perks.** Todas estão como `pendente`. Enquanto isso, entram em qualquer raridade sorteada, e a tela mostra "Raridade a definir". Para classificar uma, basta trocar `rarity` no JSON.
- **Números que o design não definiu.** Cada perk lista os provisórios em `pending`: dano e alcance das explosões, da onda do Contra-Ataque, do raio, da banana, do cuscuz, das sombras e do caranguejo, força do buraco negro e duração do rastro de sabão.
- **Frequência.** As expedições têm três andares, então a conta dos andares dá uma perk, e as salas de elite do segundo e do terceiro dão mais duas. As Ruínas Antigas têm um andar e não dão nenhuma. Antes eram cinco bênçãos por expedição.

## Sinergias

Duas perks certas dão um efeito a mais, na hora e sem escolha. São dez, em `data/synergies.json`, com as
regras em `Synergies` e os efeitos em `PerkEffects`.

- Valem para quem tem as duas perks e pode usá-las, e somem com a expedição.
- Com metade de uma dupla na mão, a outra metade aparece mais: `partner_pct` em `balance.json` (60%). A raridade sorteada não muda.
- O cartão avisa quando a escolha fecha uma dupla. Uma sinergia já descoberta também mostra com quem a perk combina.
- A ficha guarda só a descoberta, em `collection.synergies`.
- Cada perk entra em uma sinergia só, e nenhuma dupla pode ser de perks incompatíveis.

O Passo Fantasma não aparecia, porque a esquiva já atravessa inimigos. Para o Ninguém Me Pega existir, ele
agora dá 0,4 s sem dano depois da esquiva.

## Perks à espera

Estão no catálogo, com o motivo em `waits`, e não aparecem nas ofertas.

| Perk | O que falta |
|---|---|
| Intimidação | Salas com cinco inimigos ou mais (hoje são até quatro) |

Despertar e Oxe, Voltei! funcionam, mas só aparecem se ainda houver um subchefe ou um chefe no meio do
caminho. Com três andares, a escolha vem depois do único subchefe, e o chefe encerra a expedição.

## Regras escolhidas

- **Vida:** as mudanças valem na ordem da escolha, em corações inteiros, arredondadas para cima, com mínimo de um. Dobrar e depois perder dois não é igual a perder dois e depois dobrar.
- **Dano:** os bônus de dano das perks somam entre si. As reduções de dano recebido multiplicam, então nunca chegam a zero.
- **Crítico:** o teto de 50% continua valendo para o Corpo de Vidro. Só um Poder de Raça passa dele, como antes.
- **Sobrecarga Divina:** não piora efeitos ruins, e uma forma ainda deixa passar pelo menos 20% do dano.
- **Morte:** um golpe gasta uma defesa só, nesta ordem: Poder de Raça, Segunda Chance, Imortalidade Imperfeita. Trocar de andar não devolve nenhuma.
- **Raciais:** só funcionam para quem tem o poder, a passiva ou a linhagem. O Personalizável vale pelo que equipou.
- **Irmãos de Guerra:** os 15% de defesa viraram 15% menos dano recebido, porque a Defesa do jogo é chance de bloqueio e costuma ser zero.
- **Calamidade:** cada explosão gasta um ponto de escudo. Sem escudo, ela espera pronta.
- **Incompatíveis:** Combustão com a bênção Crítico em Brasa; Reino das Sombras com as três perks do Primordial.
- **Mistura de Deuses:** com a vida presa em um coração, as perks que mexem na vida máxima não aparecem.
- **Moedas:** Mão de Ouro e Midas só aparecem se alguém ganha moedas em combate.
- **Efeitos de perk** não disparam as perks de golpe, só as de vitória. Cada criatura paga uma recompensa.

## Elixires

São frascos mágicos inventados, sem álcool. A semente do visual vem de um sorteio separado do da
masmorra e muda a cada oferta. O id, o nome e o efeito não mudam.

O desenho atual é feito em código. Um PNG em `assets/elixires/` com o nome certo substitui a camada:

| Camada | Pasta e nomes | Tamanho |
|---|---|---|
| Vidro | `frascos/<formato>_vidro.png` | 32x40 |
| Líquido, em branco, que o jogo tinge | `frascos/<formato>_liquido.png` | 32x40 |
| Tampa | `tampas/`: rolha, cristal, coroa, estrela, folha, laco | até 16x10, base centralizada na última linha |
| Símbolo | `simbolos/`: estrela, lua, sol, raio, coracao, olho, espiral, trevo | 9x9 |

Formatos: redondo, alto, quadrado, gota, cone e losango. As linhas e colunas contam a partir de 0.
O gargalo fica nas colunas 12 a 19 e começa na linha 10. A base da tampa fica na
linha 9. O símbolo cai nas colunas 12 a 20 e linhas 23 a 31. O jogo só tinge o líquido. O vidro e o líquido só valem quando os dois arquivos existem.
As partículas (bolhas, brilhos, folhas e notas) e os ajudantes em campo são animados em código.
