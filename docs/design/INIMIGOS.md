# Inimigos humanoides

Módulo 06. Arte do pacote Humanoides, trazida por `tools/sprites/importar_humanoides.py`.

## Onde fica cada coisa

| Arquivo | Papel |
|---|---|
| `scripts/enemies/enemy_base.gd` | Campos extras de um humanoide e conferência da ficha |
| `scripts/enemies/enemy_state_machine.gd` | Decisões: aproximar, posicionar, bloquear, esquivar, curar, procurar |
| `scripts/enemies/enemy_combat.gd` | Golpes, área de dano por quadro, ondas e áreas no chão, escudo |
| `scripts/enemies/enemy_coordinator.gd` | Quantos atacam por vez, lugar em volta do alvo, separação |
| `scripts/enemies/enemy_animation_controller.gd` | Escolhe a animação pelo estado |
| `scripts/ui/enemy_shots.gd` | O objeto que cada criatura atira (`BY_ENEMY`, `BY_ELEMENT`) |
| `scripts/ui/warn_marks.gd` | Avisos em pixel com a matéria do golpe e o corpo se preparando de quem ataca (`BY_ENEMY`, `BY_ELEMENT`, `BY_HAZARD`) |
| `scripts/ui/enemy_art.gd` | Vultos, perigos que ficam no chão, brilho de conjuração, escudo e tontura |
| `scripts/ui/combat_sounds.gd` | Sons curtos, feitos por código |
| `data/enemies.json` | Ficha: `role`, `ai`, `guard` e `moves` |
| `data/expeditions.json` | `humanoids`: os cinco de cada masmorra |

O estado continua no dicionário de `CombatModule.enemies`, como o das outras
criaturas, e só o host decide. As criaturas antigas seguem com o comportamento
delas e ganharam uma recuperação curta depois do golpe.

## Quem é quem

Os nomes e a arte vêm do pacote. Os comportamentos pedidos para os inimigos da
região inicial foram distribuídos pela arma de cada um.

| Masmorra | Inimigo | Função | Comportamento |
|---|---|---|---|
| Fumaça | Espadachim da Bruma | frente | Combo de três golpes, pode bloquear |
| Fumaça | Vigia da Chaminé | guarda | Estocada longa e varrida, fica à frente de quem atira |
| Fumaça | Besteira de Fuligem | distância | Mira antes do tiro, leque de perto |
| Fumaça | Incensário Errante | distância | Brasas mágicas, some e reaparece longe |
| Fumaça | Carrasco do Breu | pesado | Machadada que empurra, onda de choque |
| Fios | Duelista de Cetim | flanco | Dois cortes, recua e esquiva |
| Fios | Punho de Granada | frente | Socos seguidos e investida |
| Fios | Trancista Rubra | frente | Chicote longo e redemoinho |
| Fios | Guarda da Juba | guarda | Bloqueia, empurra, frágil pelas costas |
| Fios | Quebra-Lajes | pesado | Marretada e tremor |
| Gosma | Batedor da Casca | flanco | Procura as costas, esquiva muito |
| Gosma | Arremessador Real | distância | Banana reta ou três no chão, recarga longa |
| Gosma | Lanceira do Cacho | frente | Estocada e carga |
| Gosma | Guarda da Coroa | guarda | Armadura pela frente e bloqueio |
| Gosma | Xamã do Sebo | apoio | Cura os feridos e prende com raízes |
| Mago | Discípulo Zero | distância | Três zeros em leque, some de perto |
| Mago | Vigia Um | distância | Flecha longa e três marcas no chão |
| Mago | Escriba Binária | apoio | Cura os feridos e prende com o rodapé |
| Mago | Domador de Ecos | frente | Chicote que repete e onda em volta |
| Mago | Sentinela 01 | pesado | Machadada que empurra e carga |


## Mobs que anunciam os chefes

Aprovados pela pessoa em 25/12. Cada masmorra tem criaturas que fazem, em miniatura, um golpe que o chefe dela já
tem. A última de cada grupo entrega a fraqueza dele: quando cai, deixa o elemento no chão por 12 s, e quem pisa
bate com ele por 15 s. O código fica em `scripts/enemies/boss_heralds.gd`; as fichas, em `data/enemies.json`
(`herald`, `leaves` e `wall_stun`); os lugares, em `data/expeditions.json` (`heralds` e `omen`).

| Chefe | Criatura | O que faz |
|---|---|---|
| Renato | Cigarrito | Solta uma nuvem que sufoca embaixo do alvo |
| Renato | Beque Lerdo | Faz dois clones de fumaça, que caem num golpe só e somem com ele |
| Renato | Fumacinha | Some e reaparece na marca roxa, ao lado do alvo |
| Renato | Narguilson | Enche a sala de fumaça e deixa um canto limpo |
| Renato | Isqueirinho | Deixa **fogo** no chão |
| Rita | Pente Fino | Chicote de cabelo em linha reta |
| Rita | Bobe Doido | Atravessa a sala rolando e fica tonto na parede |
| Rita | Chapinha Quente | Fila de rachaduras, uma depois da outra |
| Rita | Secadorzinho | Deixa **vento** no chão |
| Malucaca | Casca Grossa | Poça que prende o pé, com um tiro junto |
| Malucaca | Cacho Doido | Três bananas caem nos círculos marcados |
| Malucaca | Caixote Suspeito | Solta até dois macacos pequenos, sem prêmio |
| Malucaca | Picolé de Banana | Deixa **gelo** no chão |
| Mago | Zero | Três zeros em leque; machucado, troca de lugar |
| Mago | Um | Feixe reto |
| Mago | Zero Um | Feixes em cruz |
| Mago | Moletom de Barro | Deixa **terra** no chão |
| Obelisco | Despertaldo | Onda de som em volta dele |
| Obelisco | Cotoco de Obelisco | Fila de pedras que saem do chão |
| Obelisco | Paredãozinho | Três notas em leque |
| Obelisco | Gelo Baiano | Deixa **gelo** no chão |
| Guardião | Chifrinho | Corre em linha e fica tonto na parede |
| Guardião | Mão Boba | Mergulha e sai embaixo do alvo |
| Guardião | Cadeado Zangado | Anel de fogo com uma abertura |
| Guardião | Porquinho Rachado | Fica mais rápido na metade da vida |
| Guardião | Extintor Vencido | Deixa **água** no chão |

- Zero e Um entram no lugar de Umbelino e Zerildo, porque o Mago é dono da marca 01. As fichas antigas ficam.
- Nas masmorras de três andares, o primeiro mostra só dois deles, e o da fraqueza só aparece no terceiro. Nas
  Ruínas Antigas, ele aparece da metade para o fim.
- No Cofre Rachado, um de cada chega numa onda, e o Guardião só entra depois.
- Cópias e clones só dão o tiro comum. Quem está atordoado no meio de um sumiço perde o golpe.
- Arte: `tools/sprites/gen_mobs_chefes.py`. Fotos: `tests/captura_mobs_chefes.tscn`.

## Um golpe

1. **Aviso** (`PREPARE`): nunca menos de 0,4 s. A área aparece no chão e enche. Na
   primeira metade o inimigo ainda acompanha o alvo; depois a direção trava.
2. **Execução** (`ATTACK`): 12 quadros. A área de dano vale só nos quadros 6 a 8 e
   varre o mesmo caminho da arma. Cada alvo leva um acerto por golpe.
3. **Recuperação** (`RECOVERY`): o inimigo fica aberto e não pode atacar.

Um combo emenda execuções; cada uma tem o seu próprio começo de movimento.

Tipos de golpe: `arco`, `estocada`, `investida`, `tiro`, `onda`, `area`, `cura` e
`teleporte`. `near` e `far` dizem de que distância ele começa, e `weight`, a chance.

## Grupo

- `balance.json`, `inimigos.attackers`: quantos humanoides atacam cada jogador ao
  mesmo tempo. Os outros rodeiam e esperam a vez.
- Uma sala tem no máximo dois inimigos à distância, e um deles de apoio.
- Bloqueio e esquiva respondem ao que já se vê (golpe em andamento ou tiro no ar),
  depois do tempo de reação. O comando do jogador nunca é lido.

## Provisório

Vida, dano, velocidade e intervalos são os primeiros valores, à espera de jogo de
verdade. O pacote não traz animação própria de bloquear, recarregar, sacar ou
guardar a arma: o bloqueio usa os quadros de preparo com o arco do escudo por cima,
e a recarga, os de recuperação. Os brilhos e fumaças do pacote têm transparência
parcial, mantida como veio. O contorno foi ajustado para `#1b1424`.

## Perfis (v0.210.0)

`profile`, em `data/enemies.json`, aponta para `data/enemy_profiles.json`. Vale para humanoides e criaturas
comuns; chefes não têm. O código fica em `scripts/enemies/enemy_profiles.gd`, e `mood` vai pela rede.

| Perfil | O que faz |
|---|---|
| Covarde | Com pouca vida, foge por 2,5 s e volta |
| Protetor | Fica entre o jogador e quem atira, cura ou está ferido |
| Estrategista | Dá a ordem, e dois aliados atacam em seguida, dentro do limite |
| Emboscador | Procura uma caixa ou coluna e chega por trás dela |
| Curandeiro | Cura o mais ferido |
| Berserker | Na metade da vida, anda e ataca mais rápido; o aviso não encurta |
| Ladrão | Leva até 15 moedas (no máximo um quinto) e foge; elas voltam quando ele cai ou o mapa muda |
| Mímico | Tem 35% de chance de começar como caixa; sozinho na sala, se entrega |
| Caçador | Vai até onde viu o jogador pela última vez |
| Controlador | Põe no chão uma poça que deixa lento, com 1 s de aviso |

### Comandante Olorff e Orlof, o Verdadeiro

Primeiro chefe de Igarasselva, no Salão do Comandante. Regras em `scripts/enemies/olorff.gd`; números em `olorff`, em `data/balance.json`. Dorme como estátua até ser examinado ou alguém tentar sair.

| Golpe | O que ele faz | Como sair |
|---|---|---|
| **Bote do Comandante** | três saltos; a sombra persegue e o ritmo muda no meio | sair da sombra só quando ela trava |
| **Mais Uma, Saideira!** | desce, sobe, desce, finta e gira | esperar a finta e bater na abertura |
| **Rolha Estourada** | voa no jato da garrafa, e o rastro pega fogo | ficar fora das linhas |
| **Guarda de Pedra** | quatro estátuas protegem ele, que não toma dano | derrubar as quatro; no domínio do jogador elas saem do chão |

Sem vida, ele derrama a última dose e volta para a parede. O Orlof se levanta com a barra cheia: tiro passa por ele e gelo não pega. De perto ele sempre toma dano; de longe, só com o contorno dourado do corpo denso.

| Golpe | O que ele faz | Como sair |
|---|---|---|
| **Dose Dupla** | dois socos e uma martelada, depois fica denso | sair do círculo e atirar |
| **Por Baixo da Mesa** | vira poça, persegue e sobe de gancho | correr para o lado |
| **Rodada por Minha Conta** | três voltas de braço, cada uma mais rápida | ficar colado nele |

### Entrosa, o Amigo de Todo Mundo

Último chefe de Igarasselva, na masmorra **A Revanche** (`festa_entrosa`), trancada até vencer o Salão do Comandante e a Masmorra do Mago (`"needs"` em `data/expeditions.json`).

Quem abre a luta é o Olorff (`"opens"`), com duas garrafas e a sala preta em volta. Com 70% da vida batem na porta: o Entrosa pergunta se pode ir também, risca o nome da barra, escreve o dele e a sala vira festa. O Olorff fica emburrado do lado da pista. Ninguém apanha durante a cena (`COMEBACK` e `THEFT` em `olorff.gd`), e quem já a viu vê uma versão curta. A vitória só conta com o Entrosa no chão.

A luta dele é na festa (`"hall": "festa"` na expedição, desenhada por `scripts/ui/festa_view.gd`): pista, globo, banda, mesas que barram o passo e a regra de cada golpe numa faixa. Regras em `scripts/enemies/entrosa.gd`; números em `entrosa`, em `data/balance.json`. Cada golpe sai uma vez antes de algum voltar.

| Golpe | O que ele faz | Como sair |
|---|---|---|
| **Solicitação de Amizade** | põe dois botões no chão: aceitar cura você, mas ele gruda e termina num abraço; recusar faz ele chorar | recusar e desviar das lágrimas |
| **Sou do Seu Time!** | finge ser aliado e não toma dano; o Olorff, de duas garrafas, salta em cima de você | levar a marca até ele e sair |
| **Toca Aqui!** | uma mão gigante desce | tocar na hora certa derruba ele |
| **Tamo Junto!** | prende você numa pulseira, enjoa e vomita em volta | depois, puxar ele para a poça |
| **Me Empresta Aí?** | pega a sua arma e gira com ela | quatro acertos de punho devolvem; ela volta sozinha no fim |
| **Selfie da Rodinha** | a roda de amigos fecha até o flash | passar pela brecha |

### Rei do Jokenpô e a corte dele

Mora na Corte do Jokenpô, masmorra própria em Igarasselva, por enquanto. Regras em `scripts/enemies/rei_jokenpo.gd`; números em `rei_jokenpo`, em `data/balance.json`.

A cada 12 s ele tira uma mão, nunca a mesma em seguida, e muda de corpo:

| Mão | Golpe | Como sair |
|---|---|---|
| Pedra | **Calçamento**: fileiras de rocha saem do chão | ficar entre elas; a segunda vez sai nos vãos |
| Pedra | **Meteoro**: o punho em chamas cai do céu | sair da sombra |
| Tesoura | **Picote**: cortes que atravessam a sala | sair da linha |
| Tesoura | **Retalho**: chega perto e corta tudo em volta | afastar; a mão dele fica presa |
| Tesoura | **Corta Geral**: três cortes que tomam a sala; depois cai em cima do jogador e risca o chão | esquivar em cada corte, que andar não salva; na queda, ficar entre os riscos |
| Papel | **Dobradura**: quatro cópias | só o verdadeiro tem sombra; as outras explodem em folhas |
| Papel | **Revoada**: filas de aviõezinhos, três vezes | o vão, que muda a cada vez |
| as três | **Tirou os Três**, com 25% da vida | depois ele fica 4 s sem fôlego |

A mão que ganha da dele, na forma do Jô e não na postura, quebra a forma e o deixa tonto por 3 s. Todo golpe cansa o Rei depois.
Inimigos da masmorra: Rochinha, Tesourinha, Dobradinha, Juizinho, Cipoaldo de Pedra, Mutucão de Tesoura e Jacarelho de Papel.

Cada andar tem o subchefe de uma mão. Regras em `scripts/enemies/maos_da_corte.gd`; números em `maos_da_corte`, em `data/balance.json`. Depois de cada golpe ele cansa.

| Andar | Subchefe | Golpes |
|---|---|---|
| 1 | **Pedregão** | **Rolamento**: rola pela faixa marcada. **Racha-Chão**: três fileiras de rocha |
| 2 | **Tesourão** | **Duas Metades**: se parte, as metades cruzam a sala em X ou em cruz e se juntam num estalo; partido, ninguém acerta ele. **Tesourada**: corte reto |
| 3 | **Papelão** | **Bola de Papel**: roda de aviõezinhos com vãos. **Origami**: leque, e reaparece em outro lugar |

As moedas roubadas nunca saem da ficha: `robbed`, no combate, só impede de gastar. Fechar o jogo não perde nada.

**Vez de atacar.** Criaturas comuns também pedem a vez. O limite por jogador é 2 na Cerveja, 3 no
Chicletinho e 4 no Destilado, com contas separadas para perto e para longe. Quem espera procura um lado livre.

**Avisos.** Cone: saia da frente. Faixa: saia do caminho. Linha vermelha: saia de cima dela. Linha vermelha com o chão todo escurecendo: esquive. Círculo: saia de perto. Gotas em fila, com o objeto na mão: tiro. O contorno tem a forma da matéria e nunca corta a área. Borda roxa:
onde alguém vai aparecer. Verde: cura. No último quarto do tempo a borda pisca em creme e o corpo clareia. Nenhum golpe avisa por menos
de 0,4 s, e os de um coração ou mais avisam por 0,6 s ou mais.
