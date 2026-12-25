# Expansão de Território
Especificação de jogo • base 0.98.1 • protótipo isolado

## Núcleo isolado • v0.150.0

- `register(id, nível, liberado)` atualiza a ficha e reconecta o mesmo ID. A carga, a recarga e a fadiga permanecem. Quem está desconectado não recebe carga nem ativa o domínio.
- Se a sala acaba no meio de um Clash, o dono termina normalmente e o desafiante recupera 100 de carga. A disputa é cancelada, sem penalidade para o desafiante. O fim da expedição continua zerando as cargas.
- **Desconexão (provisório).** Chame `player_left(id)` uma vez ao perder a conexão. A saída do dono durante a entrada ou o domínio sem disputa encerra o efeito. Durante o Clash, se o dono sai, o desafiante inicia 60 s. Se o desafiante sai, o dono retoma o tempo restante. O participante que sai perde a carga e recebe fadiga e recarga. O relógio de simulação continua descontando essas penalidades enquanto ele está fora. A saída de um espectador não interfere.
- **Toques (provisório).** Cada participante pode registrar até 15 toques em qualquer janela móvel de um segundo do relógio do Clash. O excesso é descartado. Uma nova rodada começa sem toques da anterior.
- **Chefe.** O anfitrião futuro indicará um chefe elegível com `register_boss(id, nível)` antes da luta. Atualize a vida com `boss_health(vida, máxima)`. O primeiro gatilho consome a única tentativa da batalha. O chefe abre domínio com vida positiva de até 25% ou desafia o jogador ao terminar a entrada de 2 s. A derrota em disputa aplica 5 s de atordoamento (`boss_stun`) e 20 s de fadiga. Use `end_battle()` para liberar uma nova batalha. Renato e Mago já usam isto: ver "Domínios dos chefes".

## Mestre e Feijão com Farinha • v0.151.0

**Prova provisória do Mendigo (Robô de Lixo).** A partir do nível 30, aceitar a prova do Mestre das Expansões, derrotar três Gosmas Teimosas nos arredores da Vila Inicial e voltar à praça. Cada outro personagem terá sua missão. Definir nos dados de cada missão qual domínio libera e em que área os objetivos contam.

O Mestre fica na célula (26, 21) da praça, e o domínio usa a tecla G. A rede usa protocolo 50, e o save continua 3. As branches de combate, interiores, vila e bebidas precisam ser ajustadas sobre esta versão. Falta levar para os dados da missão qual domínio ela libera e em que área conta.

## Inferno Baiano • v0.214.0

**Missão do Taroba (Hexu, nível 30).** "O tesouro lacrado": achar o pentagrama escondido nos arredores da Vila Inicial, vencer o Guardião das Rachaduras no Cofre Rachado e voltar ao Mestre. O pentagrama leva o grupo inteiro. O marcador da missão mostra só os arredores.

Os danos percentuais usam a vida máxima do alvo.

| Alvo | Fogo por segundo | Mãos | Espada da chuva | Execução | Sentença Final | Execução final | Demônio |
|---|---|---|---|---|---|---|---|
| Comum | 3% | 5 s | 10% | abaixo de 20% | 20% | abaixo de 40% | converte |
| Elite | 2% | 5 s | 5% | abaixo de 10% | 10% | abaixo de 20% | 5% |
| Subchefe | 2% | 3 s | 5% | imune | 10% | imune | 5% |
| Chefe | 1% | 3 s | 3% | imune | 6% | imune | 2% |

- Só o chefe tem teto de queimadura: 50% da vida máxima por domínio. Os outros danos não contam nesse teto.
- **Julgamento Infernal.** Aos 10, 20, 30, 40 e 50 s cai uma espada em cada inimigo, sem errar e sem área. O pentagrama e a espada avisam 1 s antes. A execução confere a vida depois do dano.
- **Sentença Final.** O pentagrama gigante aparece aos 59 s, e aos 60 s uma espada colossal atinge todos, antes da limpeza. Se o domínio acaba antes, ela não vem.
- As mãos impedem movimento e ataque.
- Quem morre pelo fogo ou pelas espadas solta um demônio. Quem é convertido ou morre na explosão dos aliados, não.
- O convertido não leva dano. No fim normal ele explode: 2% nos inimigos a até 48 px (raio provisório), no máximo 6% por alvo, sem ferir jogadores.
- Se o dono perde a disputa, os convertidos viram cinzas, sem explosão nem Sentença. Se vence na defesa, tudo continua de onde parou.
- Espada do Inferno: 125% do dano da arma que substitui, no mínimo 5. Usa os golpes da família da espada e não interfere na chuva.
- O anfitrião decide alvos, dano e mortes. O amigo desenha o que recebe, pelo relógio do domínio.
- `tests/inferno_rede.tscn` joga o domínio inteiro na cena real, em um ou dois processos.
- Guardião das Rachaduras: 160 de vida, chifrada, braços e anel em rodízio (tudo provisório).

## Eu Vou Contar Pra Minha Mãe • v0.211.0

**Missão da Criança (Choro, nível 30).** "Vou contar tudo": derrotar três gosmas nos arredores da Vila Inicial e voltar ao Mestre.

- A mãe pula no meio da sala a cada 2 s e solta 12 bolinhas por pulo, até os 58 s. Elas andam devagar, param no chão e ficam lá.
- Só inimigos gastam as bolinhas. Cada uma tira 2 de vida no nível 10 e 0,1 a mais por nível (provisório). A mesma criatura leva no máximo 5 por segundo.
- A mãe não barra ninguém e fica transparente quando tem alguém atrás dela.
- O caminho de cada bolinha sai da sala e do número dela. A rede leva só o relógio e um bit por bolinha, até 44 bytes.
- `tests/captura_mae.tscn` tira as fotos no jogo.

## Salário Mínimo, Esforço Máximo

**Missão do CLT (Hora Extra, nível 30).** "Fechar o turno": usar Hora Extra em uma sala em combate, limpar a sala, passar o crachá no leitor ao lado da porta e voltar ao Mestre. O leitor aparece em toda sala vencida enquanto alguém do grupo precisa dele, e cada jogador bate o próprio ponto.

- Aos 10, 20, 30, 40 e 50 s, a Demissão em Massa elimina juntos os inimigos comuns com menos de 20% da vida máxima (provisório). O relógio apita 1 s antes. Sem ninguém na faixa, não sai carimbo.
- Elites, subchefes e chefes nunca são demitidos. Um marcador amarelo mostra quem está na faixa.
- A chama da Hora Extra fica com o dobro do tamanho, e a segunda arma ganha uma chama menor. É só visual.
- Fim normal: o relógio vira para as 18h00 e as baias apagam. Vitória na disputa: "PONTO REGISTRADO". Derrota: o leitor dá erro.
- As caixas viram caixas de arquivo, com a mesma colisão.
- A rede leva só os carimbos que estão na tela.
- Cenário Call Center 17h59: carpete azul, corredor laranja, janelas com pôr do sol e placar grande, que vira 18:00 no fim. As pedras de dentro da sala viram arquivos de aço, e a parede rachada continua à vista.
- **Estagiário.** Cada aperto do Poder dentro do domínio chama um estagiário para o lado do CLT, mesmo com a Hora Extra em uso ou recarregando. Fica 5 s, joga papel no inimigo mais perto (25% do dano da arma, a cada 0,6 s) e avisa que acabou o horário do estágio. No máximo dois juntos.
- **Boleto Vencido.** Aos 14, 34 e 54 s, os três inimigos com mais vida recebem um boleto, que dobra de valor a cada segundo e vence em 4 s. Tira de quem está perto 10% da vida máxima (comum), 5% (elite e subchefe) ou 3% (chefe). Com um inimigo só na sala, o dano e o valor escrito são o triplo.
- **Café da Firma.** Aos 12, 24, 36 e 48 s aparece um café no chão. Cada um dá 10% de velocidade de ataque e de movimento até o domínio acabar, no máximo três.
- **Rescisão Geral.** Aos 60 s, tira 15% da vida máxima dos comuns, 8% de elites e subchefes e 4% de chefes.
- Todos esses números são provisórios. No palco da missão do CLT, só a Demissão vale.
- `tests/captura_clt.tscn` e `tests/captura_escritorio.tscn` tiram as fotos no jogo.

## Domínios dos chefes

Regras comuns, em `scripts/combat/boss_domain.gd` (abertura e disputa) e `boss_realm.gd` (o que todos fazem igual). Números em `data/boss_domains.json`, todos provisórios. Um chefe novo entra em `REALMS` com um arquivo de poderes e um desenho que herde de `RealmView`.

- Abre uma vez por luta, com até 25% de vida, ou em resposta ao domínio de um jogador. Dura 60 s ou até ele cair.
- Disputa de 5 s. Ritmo do chefe por segundo: 5 na Cerveja, 6,5 no Chicletinho e 8 no Destilado. Se perder, fica 5 s tonto.
- Com o domínio aberto ele recebe metade do dano. Usar a fraqueza dá 4 s de dano cheio.
- Nenhum golpe tem acerto garantido, e todos avisam antes. Os corações da tabela mudam só com a dificuldade e o tamanho do grupo.
- Os poderes entram na ordem de `plan`: segundo e poder.

### Renato • Reino da Fumaça

| Poder | O que faz | Como escapar |
|---|---|---|
| Os Finados | Três almas seguem o grupo e sufocam: meio coração por segundo. | Um golpe desfaz a alma por 8 s. |
| Chuva de Bitucas | Bitucas caem nas marcas, 1 coração, e ficam em pé. | Sair da marca. Renato em cima da brasa se queima e abre a guarda. |
| Foice do Compadre | Corte marcado por 3 s no chão, 2 corações. | Sair do leque. |
| Brisa Pesada | Deixa o grupo lento e mostra três Renatos. Bater no falso custa 1 coração. | Só o verdadeiro tem sombra. |
| Roda do Beque | O beque gira como ponteiro, 1 coração. | Andar na frente dele. |
| Última Tragada | Aos 55 s puxa por 3 s e solta a caveira, 3 corações. | Ficar atrás de uma bituca em pé. |

### Mago • Drop Infinito

| Poder | O que faz | Como escapar |
|---|---|---|
| Zero ou Um | O chão vira 0 e 1, e um lado apaga, 1 coração. | 2 s para pisar no número pedido. |
| Desfile dos Manequins | Três filas cruzam a sala, 1 coração e empurrão. | Passar pelo vão. |
| Provador | Três cabines trocam de lugar. A errada custa 1 coração. | O tênis dele aparece embaixo da cortina. Acertar abre a guarda. |
| Cascata de Código | Três quedas de números, 1 coração. | A faixa livre fica verde 1 s antes. |
| Buraco do Zero | Aos 55 s um zero gigante cai, 3 corações. | Ficar no buraco do zero. |

Fotos: `tests/captura_dominio_chefe.tscn`. Dois jogos ligados: `tests/dominio_chefe_rede.tscn`.

## Cena de entrada e de saída

Igual em todos os domínios, em `scripts/ui/domain_scene.gd`. São os 2 s de `INTRO`, com o combate parado:

| Segundo | O que aparece |
|---|---|
| 0 | A sala escurece na cor do domínio (`DomainMeter.COLORS`). |
| 0,25 | A faixa abre com o nome do personagem e o do domínio, e o dono cresce. |
| 1,1 | O cenário abre em círculo a partir dele. |
| 2 | A sala inteira mudou e a luta volta. |

No fim, o círculo fecha em 0,6 s. Se outro domínio toma a sala na disputa, não há cena.

Um domínio novo entra em `install()` com um desenho que tenha `floor_layer`, `scene` e `closing()`, os segundos que faltam para o cenário sumir. `entrance()` é opcional e devolve uma folha própria de entrada. `tests/captura_cena.tscn` grava os quadros.

## O Bicho Vai Pegar e Juízo Final • v0.287.0

As tabelas de cada segundo estão em `DOMINIOS_PROPOSTA.md`. O que muda no jogo:

- **Cachorro Ouvido** (`scripts/combat/wild.gd`): a forma sai do relógio do domínio e troca a do poder de linhagem, com os bônus do Lobisomem. O Lobo da Lua aparece aos 57 s e morde aos 59,4 s: 15% da vida de comum, 8% de elite e subchefe e 4% de chefe.
- **Mariapolus** (`scripts/combat/judgment.gd`): as trombetas saem do relógio, aos 8, 16, 24, 32, 40, 48 e 56 s. Gafanhotos somam 25% ao dano recebido, porque muita criatura não tem armadura para tirar.
- Lobos e serafins usam o mesmo grupo, `scripts/combat/spirits.gd`: um golpe a cada 1,2 s, de 1 + 0,12 por nível.
- O desenho dos dois parte de `scripts/ui/domain_view.gd`.
- Os dois ainda não têm missão. `Unlocks.WITHOUT_TRIAL` abre o domínio só enquanto as habilidades estão liberadas.

## Peste Negra • v0.291.0

Regras em `scripts/combat/plague.gd`, desenho em `scripts/ui/plague_view.gd`. A descrição está em `DOMINIOS_PROPOSTA.md`. Números provisórios:

- **Ratos:** um golpe derruba um rato. A mordida vale metade da de um lobo e infecta.
- **Rodízio:** 10 s contados do aperto. `press()` toma o lugar do uso normal do Poder. O que é de outro domínio roda no módulo dele, e `borrowed()` corta os golpes para 70%. Coluna de luz aos 4 s da vez, espadas aos 5 s, DEMITIDO aos 2 e 8 s.
- **Ratoeira:** cada mordida tira 4% do queijo, e a de um chefe, 20%. Dura no máximo 10 s. Ao desarmar tira 10% de comum, 5% de elite e mini chefe e 3% de chefe.
- **Enxurrada:** 2,2 s de uma parede à outra. Tira 6% e atordoa por 0,6 s; de chefe, só 2%.
- **Carroça:** o domínio acaba aos 60 s, então ela entra aos 56 s, puxa a partir dos 57,2 s e termina aos 59,6 s.
- **Peste:** menos 10%, 20% e 30% de defesa, velocidade e dano. Chefe para na amarela.
- Como os outros dois, abre sem missão só enquanto as habilidades estão liberadas.

## Dados das missões

`domain` na missão diz qual domínio ela libera. Na etapa, `where` diz em que área as vitórias contam, e `arena`, qual expedição o pentagrama abre. `usar_poder` conta quando o jogador usa o poder em uma sala em combate, e `bater_ponto`, quando ele passa o crachá.

## Da vila ao fim da expedição

Ao alcançar o nível 30 (era 10 até a v0.244.0), procurar o Mestre das Expansões na vila. Quem já aprendeu ou já aceitou a prova antes disso não perde nada. O Guardião das Rachaduras acompanha o nível do grupo, e a recarga continua contada a partir do nível 10. Uma missão própria do personagem libera o poder permanentemente. O Personalizável herda o conjunto inteiro do Poder de Raça escolhido. Preservar o ID peludinho ao mudar o nome exibido para Cachorro Ouvido.

Dano efetivamente causado e recebido alimenta a barra de 0 a 100. Manter entre salas e andares. Zerar ao abandonar ou concluir a expedição. A carga vem da parte da vida que o golpe tira, vezes o valor do tipo de criatura (`territorio`, em `data/balance.json`), e cai para 35% com o poder de raça ativo. Alvo: duas a três salas por carga sem o poder e cerca de quatro com ele.

Exigir barra cheia, recarga concluída e sala de masmorra com inimigos. Congelar o combate. Em dois segundos, aproximar a câmera, mostrar a pose, anunciar o nome e transformar a sala com uma onda. Sem fala introdutória, exceto para Taroba. Durante a disputa, não deixar o tempo da sala avançar.

Por até 60 s, ou até cair o último inimigo da sala, o dono recebe +50% aditivo em todos os atributos, Alcoolismo infinito e acerto garantido. Projéteis seguem até o alvo através de caixas e paredes. Não remover as colisões físicas do mapa. Todas as técnicas e poderes continuam disponíveis com realce visual. O aliado vê a transformação, mas não recebe os bônus gerais.

No fim normal, fixar Alcoolismo em 10. Na derrota em Clash, descontar 50 do saldo real, mínimo zero, em vez de fixar em 10. Aplicar fadiga de −30% nos atributos por 20 s com habilidades bloqueadas nos primeiros 10 s. Ataques básicos e esquiva continuam disponíveis. Recarga em segundos = 120 − 1,5 × (nível − 10), limitada a 60–120. Começa ao terminar ou perder. Mostrar segundos restantes no botão escurecido e permitir carregar a barra durante a espera.

## Clash

Desafiar um domínio ativo congela combate, projéteis, recargas, efeitos e duração para todos. Barra de cabo de guerra começa em 50/50. Contar toques durante exatamente 5 s, mesmo se alcançar 100%. Maior porcentagem vence. Empate favorece o defensor. Se defender, retomar o tempo restante, sem repetir efeitos de entrada. Se tomar a sala, iniciar 60 s novos. O perdedor consome a carga, sofre fadiga e entra em recarga completa.

Só alguns chefes têm domínio. Usam uma vez por batalha ao atingir 25% de vida ou em resposta ao jogador, o que vier primeiro. O jogador também pode desafiá-los. O aliado apenas assiste. Ritmo do chefe depende de nível e padrão individual de pressão. Derrota do chefe causa 5 s de atordoamento e a mesma fadiga, sem segunda tentativa.

## Direção de arte e passivas

Pixel art 8-bit, chão, paredes e adereços substituídos visualmente, iluminação, sombras, partículas e distorções modernas. Preservar a leitura de ameaças e os limites de colisão. Todas as entidades temporárias pertencem à instância do domínio e são removidas ao terminar ou perder.

### Mendigo • Feijão com Farinha
Lixão industrial de ferrugem e grafite, guindastes, TVs piscando, líquido radioativo e aura verde. Três robôs de sucata autônomos mais chuva periódica de entulho com dano em área.

### Criança • Eu Vou Contar Pra Minha Mãe
Papel e desenhos de giz de cera animados, com a mãe gigante no meio da sala. As regras em vigor estão em "Eu Vou Contar Pra Minha Mãe • v0.211.0".

### CLT • Salário Mínimo, Esforço Máximo
Call center em chamas, preso às 17h59. Sem patrão gigante. As regras em vigor estão em "Salário Mínimo, Esforço Máximo".

### Taroba • Inferno Baiano
“Com esse tesouro, eu invoco o INFERNO!” Obsidiana negra, rachaduras carmesim, correntes, olhos e fogo negro. As regras em vigor estão em "Inferno Baiano • v0.214.0".

### Cachorro Ouvido • O Bicho Vai Pegar
Selva primordial, lua cheia vermelha, olhos, névoa, totens e espíritos. Cinco lobos espectrais. Rugido a cada 8 s provoca fuga por 3 s. Alternar Lobisomem, Gorila e Sapo musculoso a cada 10 s. Os três usam os bônus originais do Lobisomem somados aos do domínio.

### Mariapolus • Juízo Final
Céu apocalíptico, anéis de olhos, asas, mármore rachado e luz dourada. Três serafins guerreiros. Sete trombetas aos 8, 16, 24, 32, 40, 48 e 56 s. A cada 10 s recuperar um coração e ressuscitar aliados caídos com um coração. É uma exceção de suporte, sem compartilhar o bônus geral.

### Ratão • Peste Negra
Dentro de um queijo gigante, com mofos no chão e na parede. Rodinha de quatro ratos, Rodízio dos seis poderes, Ratoeira, Enxurrada e Carroça da Peste. Substitui as relíquias que caíam do céu.

## Integração e validação

1. Validar o núcleo isolado com relógio simulado. Separar o tempo do Clash do relógio da partida. Só o anfitrião decide dano, vencedor e efeitos.
2. Integrar combate, HUD, cenas e controles móveis. Usar intenções de ativação e toque, validar participante e rodada, replicar o estado para os dois jogadores. Testar latência, desconexão, empate, último inimigo, abandono e troca de andar.
3. Integrar Mestre, missões e desbloqueio. Conferir versões na base de integração antes de mudar protocolo ou save. Testar migração e restauração com APPDATA isolado.
4. Arte por conjunto: piso, parede, cantos, adereços animados, luz, aura, rastro, ícone, pose, efeitos de entrada e saída e invocações específicas. Interface comum de carga, recarga, fadiga, Clash, espectador, vitória e derrota. Avaliar desempenho com 30 ondas de projéteis da Criança.
5. Antes de integrar à main, executar a suíte, testar dois aparelhos e obter aprovação de Romulo.

Pendências de design: missões das demais linhagens, sete punições, chefes elegíveis, coeficientes e limites de acúmulo, interrupção e efeitos simultâneos. Não publicar valores experimentais como balanceamento definitivo.
