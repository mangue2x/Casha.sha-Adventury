# Arsenal, classes de combate e domínio dos punhos

Pedido do dono do projeto em dezembro de 2026, com o que já está no jogo e o que ainda espera resposta.
Estados: ✅ pronto, 🔨 em construção, ⏳ esperando outra parte, ❓ valor ou escolha provisória.

O texto do pedido tem versões diferentes da mesma lista. Onde elas não combinam, vale a última, como provisória.

## 1. Começo da aventura ✅

- Todo personagem novo começa só com os punhos, nos dois espaços de arma.
- Quem já jogava continua com tudo que tinha e ganha os punhos.
- Os punhos são para sempre: não entram na Fusão Arcana, na venda, na desmontagem, no baú nem na troca,
  e não contam no limite de armas.
- Socar não gasta nada. Dano 1, alcance curto e o ataque mais rápido do começo ❓.

## 2. Domínio dos punhos ✅

| Nível | Nome | O que muda | Pontos ❓ |
|---|---|---|---|
| 1 | Punhos básicos | socos alternados | 0 |
| 2 | Punhos treinados | todo quarto soco bate mais forte | 40 |
| 3 | Punhos reforçados | empurra mais e pode atordoar | 120 |
| 4 | Punhos arcanos | mais alcance e mais dano | 260 |
| 5 | Punhos lendários | todo oitavo soco seguido solta uma onda em volta | 500 |

- Vitória com punhos ou manoplas: 1 ponto. Expedição vencida com eles na mão: 5 pontos.
- Aula com o Mestre de Lutas: 8 pontos por moedas, até 4 aulas por nível.
- Números em `data/balance.json` (`punhos`). Progresso em `progression.fists`.

## 3. Classes de combate ✅

Nove classes ❓ em `data/combat_classes.json`. Qualquer classe usa qualquer arma; o bônus só vale com as armas
do domínio, que também batem 10% mais forte.

| Classe | Domínio | Passiva ❓ |
|---|---|---|
| Lutador | punhos e manoplas | 15% mais rápido |
| Espadachim | espadas, cimitarras, adagas e lanças ❓ | 15% mais alcance |
| Atirador | disparadores | tiros mais precisos e rápidos |
| Mago | cajados e grimórios | 12% mais dano |
| Berserker | machados e martelos | 12% mais dano |
| Guardião | armas defensivas | mais 10 de defesa |
| Arqueiro | arcos e bestas | 20% mais alcance |
| Invocador | catalisadores | companheiros 25% mais fortes |
| Engenheiro | armas tecnológicas | 8% mais rápido, torretas 25% mais fortes |

- A escolha aparece na primeira visita à vila e pode ficar para depois.
- Trocar de classe só na vila, falando com o Mestre de Lutas. A maestria das armas nunca se perde.
- A classe de combate não tem relação com linhagem, família, poder de raça nem com a classe do ritual.
- Fica em `progression.combat_class`; vazio quer dizer que a pessoa preferiu decidir depois.

## 4. Mestre de Lutas ✅

Fica no campo de treino, entre os bonecos. Mostra as classes, dá aulas de punhos e mostra a maestria de cada
tipo de arma. Os bonecos dizem o dano e o ritmo de cada golpe, para experimentar armas.

## 5. Armas novas 🔨

Próxima versão. Entram com a arte do kit enviado, preço, receita e nível.

## 6. Perguntas em aberto

- São 9 classes, como na última lista, ou 10, como nos ícones do kit (Bárbaro, Lanceiro e Suporte)?
- Qual das duas listas de disparadores vale?
- As 61 armas que já existem ficam com a arte atual ou passam para a do kit? Por enquanto, a atual.
- O texto das armas míticas chegou cortado. Elas esperam o resto; nenhuma habilidade foi inventada.
