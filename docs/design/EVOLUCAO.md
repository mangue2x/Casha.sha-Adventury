# Casha.sha Adventury: Evoluir Habilidades

Aprimoramentos permanentes da ficha. ⚖️ **Todos os valores desta página são
provisórios e esperam balanceamento.** Os números ficam em `data/upgrades.json`;
o ritmo dos pontos e os custos, em `data/balance.json` (`evolucao`).

## 1. Pontos

- 1 ponto a cada 5 níveis do personagem: 10 pontos no nível 50. Eles acumulam.
- Cada aprimoramento vai até o nível 5. Cada nível custa 1 ponto ⚖️.
- Personagens de versões anteriores recebem os pontos dos níveis que já têm.
- Evoluir vale em qualquer lugar. Redistribuir devolve tudo, sem custo, e só
  funciona no salão ou na Vila Inicial.
- Os mesmos pontos compram o caminho da classe ([CAMINHOS.md](CAMINHOS.md)).
- Com 10 pontos e 12 aprimoramentos de 5 níveis, ninguém completa tudo.

## 2. Raciais

O nível 0 é o valor já aprovado em [HABILIDADES.md](HABILIDADES.md); nenhum foi
alterado. São dois aprimoramentos, que acompanham o poder e a passiva em uso.

| Poder | Ganho por nível ⚖️ |
|---|---|
| Choro | Atordoa quem é empurrado por +0,3 s |
| Robô de Lixo | Recupera 0,2 de escudo quando o poder acaba |
| Hora Extra | Fadiga 10% mais leve |
| Hexu | Ressaca 0,6 s menor |
| Estouro da Horda | Quem é empurrado fica lento por +0,4 s |
| Invocação | Cada cura das runas recupera 0,1 de escudo |
| Mão Leve | +6 de Alcoolismo ao usar |

| Passiva | Base aprovada | Ganho por nível ⚖️ |
|---|---|---|
| Pequena Demais | 10% menos dano de projéteis | +2 pontos |
| Nada se Perde | 25% mais Alcoolismo por vitória | +5 pontos |
| Vale-Refeição | Cura 1 de vida | +0,1 |
| Fúria Interior | Até 25% mais dano | +3 pontos |
| Instinto Selvagem | O embalo dura 4 s | +0,5 s |
| Bênção Sagrada | Recupera 10% da cura feita | +4 pontos |
| Malandragem | 20% de chance de moeda | +3 pontos |

## 3. Combate

| Aprimoramento | Tipo | Ganho por nível ⚖️ | Pré-requisito |
|---|---|---|---|
| Abre-Alas | Ofensivo | +6% de dano em criatura com a vida cheia | |
| Olho Clínico | Ofensivo | +6 pontos no dano extra de fraqueza (base 50%) | Abre-Alas 2 |
| Sai pra Lá | Ofensivo | Golpes de arma empurram 12% mais longe | |
| Couro Curtido | Defensivo | +0,06 s sem levar dano após um golpe (base 0,5 s) | |
| Escudo Ligeiro | Defensivo | Escudo volta 10% mais rápido | |
| Gole de Coragem | Defensivo | Elixir recupera 0,2 de escudo | Escudo Ligeiro 2 |

## 4. Primordiais

Pedem um Primordial com o personagem. Os bônus valem para qualquer um deles.

| Aprimoramento | Ganho por nível ⚖️ | Pré-requisito |
|---|---|---|
| Faro Fino | +8% de alcance | |
| Fôlego de Bicho | Ataca 5% mais rápido | |
| Mesma Essência | +10 pontos no dano com elixir do mesmo elemento (base 50%) | Fôlego de Bicho 2 |
| Patada Grudenta | Lentidão por +0,2 s | |

## 5. Sem efeitos repetidos

Ficaram de fora os efeitos que já existem em outro lugar: vida, dano, crítico e
movimento (atributos); dano por categoria de arma (maestria); dano do Primordial
e queimadura (especializações); recarga e duração do poder, dano recebido,
vampirismo, moedas, experiência e materiais (perks e bênçãos).

A aba Bônus mostra duas colunas: **Permanentes**, com as evoluções da ficha, e
**Nesta expedição**, com as escolhas do grupo, que somem no fim dela.

## 6. Como funciona

- Na ficha: `progression.skills = {points, levels: {id: nível}}`.
- A tela pede `character.evolve {upgrade, level}` ou `character.reset_skills`; só
  o anfitrião muda a ficha. `level` precisa ser o seguinte ao atual, e assim um
  toque repetido não compra duas vezes.
- O saldo é refeito a partir do nível do personagem ao carregar, subir de nível,
  evoluir e redistribuir. Uma ficha com mais gasto do que ganho volta sem
  aprimoramentos e com todos os pontos livres.
- `CharacterModule.trait_of()` soma vantagem, fraqueza, passiva e aprimoramentos.
- Os ícones de `assets/ui/evolucao/` são provisórios.
