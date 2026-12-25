# Arsenal, classes de combate e domínio dos punhos

Pedido do dono do projeto em dezembro de 2026, com o que já está no jogo e o que ainda espera resposta.
Estados: ✅ pronto, 🔨 em construção, ⏳ esperando outra parte, ❓ valor ou escolha provisória.

O texto do pedido tem versões diferentes da mesma lista. Onde elas não combinam, vale a última, como provisória.

## 1. Começo da aventura ✅

- Todo personagem novo começa só com os punhos, nos dois espaços de arma.
- Quem já jogava continua com tudo que tinha e ganha os punhos.
- Os punhos são para sempre: não entram na Fusão Alcoólica, na venda, na desmontagem, no baú nem na troca,
  e não contam no limite de armas.
- Cada personagem anda com duas armas. Pegar outra troca pela da mão, que fica no chão só para o dono; longe do chão (loja, forja), a da mão vai para o baú.
- A primeira arma que o personagem consegue usar vai sozinha para a mão, uma vez só (`equipment.armed`). Lutadores
  ficam com ela no outro espaço. Depois, a troca é na tela Armas do menu, em qualquer lugar.
- Todo baú solta no chão três ingredientes e uma arma, de raridade (60% comum, 30% incomum, 10% rara) e tipo sorteados, entre as que o grupo já consegue usar.
- Nada vai sozinho para a bolsa: cada jogador escolhe o que pegar da sua parte. O que fica no chão some ao trocar de andar ou sair; o que foi pego fica.
- `armas_achadas.regions`, em `data/balance.json`, diz quais armas cada região sorteia (`{"ardor": ["espada", ...]}`). Região sem lista sorteia todas; por enquanto, nenhuma tem.
- Não saem de baús os punhos, as recompensas de missão e as armas que pedem material de região fechada.
- A missão "Bom Dia, Vila" dá 30 moedas ❓ para a primeira compra na ferraria.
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
- Trocar de classe só na vila, falando com o Mestre de Lutas ou o Mestre de Habilidades. A maestria das armas nunca se perde.
- A classe de combate não tem relação com linhagem, família, poder de raça nem com a classe do ritual.
- Fica em `progression.combat_class`; vazio quer dizer que a pessoa preferiu decidir depois.

## 4. Mestre de Lutas ✅

Fica no campo de treino, entre os bonecos. Mostra as classes, dá aulas de punhos e mostra a maestria de cada
tipo de arma. Os bonecos dizem o dano e o ritmo de cada golpe, para experimentar armas.

## 5. Armas novas ✅

129 armas em `data/weapons.json`. As à distância usam a arte do kit enviado; as corpo a corpo ganharam desenho próprio na v0.202.0. Dano, preço, nível e intervalo são provisórios ❓,
menos os que vieram no pedido (dano e preço das 12 primeiras de iniciante e o custo de cada arma).

| Grupo | Quantas | De onde vêm |
|---|---|---|
| iniciante | 51 | loja, receita e baús |
| base | 16 | loja, receita e baús |
| disparador | 12 | loja, receita e baús |
| improvisada | 16 | loja, receita e baús |
| especial | 16 | baús e receita: metade pelo nível de ferreiro 10, metade por pergaminho de expedição |
| regional | 18 | baús e receita com material da região; as de regiões fechadas esperam ela abrir |
| bebida | 11 | só receita, com garrafas da bebida (ver [BEBIDAS.md](BEBIDAS.md)) |

- Pexera de Seu Toin: missão "Pé na estrada". Colher da Tia Branca: missão da horta. Quem já terminou recebe a receita.
- Lâmina da Guilda e Martelo do Mestre Ferreiro são de Woodlist Old Town, que ainda não existe no jogo ❓. Por enquanto, vêm por pergaminho.
- Disparadores: os 12 com arte no kit, com o nome e o custo da última lista ❓.
- As categorias `escudos` e `totens` são novas. O Guardião domina a primeira e o Invocador, a segunda.

### Estatísticas da arma

- Alcoolismo gasto por ataque (`cost`, de 0 a 10), velocidade (`interval`), dano (`damage`) e taxa de crítico (`crit_pct`).
- O custo é por ataque: um leque ou uma rajada gasta uma vez só. Sai da mesma reserva das técnicas.
- Sem Alcoolismo, a arma vira porrete. Ele volta com elixires, vitórias e fontes, nunca sozinho.
- O crítico da arma soma ao do personagem. Os valores são provisórios: partem da categoria (adagas e arcos no alto, martelos e escudos embaixo), com ajuste por raridade, velocidade e número de projéteis ❓.

### Efeitos próprios

Campos de cada arma, em `scripts/combat/weapon_tricks.gd`: `returns`, `bounce`, `homing`, `chain`, `burst`, `alternate`,
`slow`, `hold`, `pull`, `ring`, `guard`, `reflect` e `summon`. Chefes resistem a prisão e puxão.

## 6. Perguntas em aberto

- São 9 classes, como na última lista, ou 10, como nos ícones do kit (Bárbaro, Lanceiro e Suporte)?
- Qual das duas listas de disparadores vale? Por enquanto, a última.
- As armas à distância que já existiam ficam com a arte atual ou passam para a do kit? Por enquanto, a atual.
- O texto das armas míticas chegou cortado. Elas esperam o resto; nenhuma habilidade foi inventada.
  As híbridas e as secretas do kit também não têm descrição no pedido e ficaram de fora.
