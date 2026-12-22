# Expansão do mundo: levantamento dos ambientes

Primeira etapa da expansão V2 (mundo, transporte e companheiros), feita em 22/12/2026 sobre a v0.92.0.
Mostra o que já existe em cada ambiente, o que falta e o que precisa de resposta antes de construir.

Fontes: GDD V1.2 (seções 7 e 16), `data/regions.json`, `data/places.json`, `data/expeditions.json`, `data/loading.json` e o código.
Estados: ✅ pronto, 🔨 só uma parte, ⬜ não existe, ❓ espera resposta.

## 1. Resumo

- O jogo tem hoje **um ambiente jogável**: a Vila Inicial, com os arredores e quatro expedições.
- Ardor, Ludegreens e Piratobas já estão unificadas: usam o mesmo mapa de vila, e a região natal do personagem só troca chão, árvores e casas.
- As outras sete regiões têm nome, elemento, dificuldade, nome do chefe, material e armas, mas nenhuma tem mapa, moradores, criaturas nem masmorra própria.
- Woodlist Old Town só tem a tela de carregamento e a regra de saída do menu.
- Não existe viagem entre regiões, mapa-múndi nem bloqueio por progresso.

## 2. Os ambientes

Ordem do GDD. As estrelas são o campo `challenge`, que nenhuma regra do jogo usa ainda.

| # | Ambiente | Habitat | Elemento | Estrelas | Chefe |
|---|---|---|---|---|---|
| 1 | Vila Inicial (Ardor, Ludegreens, Piratobas) | vulcânica, verde ou pesqueira | fogo, natureza ou água | 1 | os das expedições |
| ❓ | Woodlist Old Town | cidade antiga de madeira, com mercado | ⬜ | ⬜ | ⬜ |
| 2 | Tarabajira | becos dos ratos e ladrões | sombra | 2 | Ratão, o Usurpador |
| 3 | Ingaratus | floresta selvagem | natureza | 3 | Aratus, o Guardião Ancestral |
| 4 | Consetion | praia das naveganças | água e vento | 3 | Capitão Sem Rumo |
| 5 | Ohbela City | cidade festeira | luz e som | 3 | Mestre do Frevo Caótico |
| 6 | Hellcity | manguezal tecnológico e enchentes | eletricidade e água | 4 | Aratu.exe |
| 7 | Jangateros | porta do Abatedouro (masmorra) | sombra e metal | 5, passa a 4 | O Carcereiro |
| 8 | Itaseaca | ilha do paraíso e templos antigos | luz primordial | 5 | Guardião do Paraíso |

### O que cada um já tem

| Ambiente | Mapa | Chão, árvores e casas | Carregamento | Material | Armas | Criaturas e chefe |
|---|---|---|---|---|---|---|
| Vila Inicial | ✅ | ✅ três versões | ✅ | ✅ comuns | ✅ | ✅ |
| Woodlist Old Town | ⬜ | ⬜ | ✅ | ⬜ | 🔨 duas, por pergaminho | ⬜ |
| Tarabajira | ⬜ | ✅ | ✅ | ✅ Cristal Sombrio | ✅ Adaga do Beco, Corrente Sombria | ⬜ (há um sprite de rato sem uso) |
| Ingaratus | ⬜ | ⬜ | ✅ | ✅ Madeira Ancestral | ✅ Garra de Aroeira, Arco das Raízes | ⬜ |
| Consetion | ⬜ | ⬜ | ✅ | ✅ Pérola Abissal | ✅ Sabre da Maré, Tridente Abissal | ⬜ |
| Ohbela City | ⬜ | ⬜ | ✅ | ✅ Pedra da Ressonância | ✅ Sombrinha Dourada, Trombone Encantado | ⬜ |
| Hellcity | ⬜ | ⬜ | ✅ | ✅ Núcleo Elétrico | ✅ Garra de Aratu Mecânica, Serra de Energia Fictícia | ⬜ |
| Jangateros | ⬜ | ⬜ | ✅ | ✅ Metal Corrompido | ✅ Espada do Sentinela, Mangual do Abismo | ⬜ |
| Itaseaca | ⬜ | ⬜ | ✅ | ✅ Fragmento Primordial | ✅ Lâmina do Primeiro Sol, Cetro dos Primordiais | ⬜ |

Os materiais das regiões fechadas têm `available: false`. Eles passam a cair quando a região abrir, e as receitas das armas já dependem deles.

### Criaturas sugeridas no GDD

| Região | Criaturas e temas |
|---|---|
| Tarabajira | ratos mutantes, espíritos furtivos; becos e esconderijos |
| Ingaratus | feras e guardiões vegetais; ruínas e floresta densa |
| Consetion | serpentes marítimas, espíritos aquáticos; ilhas |
| Ohbela City | espíritos musicais; festivais e competições |
| Hellcity | caranguejos robóticos, espíritos digitais; enchentes e máquinas |
| Jangateros | armaduras vivas, feras corrompidas; entrada para masmorra |
| Itaseaca | espíritos celestiais; templos e segredos |

## 3. Vila Inicial

| Pedido | Situação |
|---|---|
| Chegada, área segura e moradores | ✅ praça, sete moradores, campo de treino |
| Estabelecimentos | ✅ ferraria, laboratório, armazém e cabana de pesca; 🔨 mercado, ainda fechado |
| Exploração, criaturas e recursos | ✅ arredores, com 12 criaturas e 16 pontos de coleta |
| Missões | ✅ dez missões |
| Masmorras | ✅ Ruínas Antigas, Ruínas da Fumaça, Masmorra dos Fios e Templo da Gosma, todas de uma estrela |
| Torres de Artur Ludgreen, Nobre e Piratobas | 🔨 estão de pé, trancadas; a missão Bom Dia, Vila passa pelas três portas |
| Terminal, Casa dos Companheiros e arcade | ⬜ |
| Passagens secretas, eventos e segredos colecionáveis | ⬜ |
| Banco | 🔨 um, só de enfeite |

## 4. Os sistemas pedidos

| Sistema | O que dá para aproveitar | O que falta |
|---|---|---|
| Viagem | `world_module.gd` já troca o grupo todo de área, espera quem ainda carrega e o anfitrião confere tudo | trocar de região: hoje só muda a área dentro da mesma |
| Progressão | missões e vitórias já são registradas | regra de desbloqueio e registro por personagem |
| Descoberta | o jogo já guarda o que foi explorado por região, na campanha | apresentação da região, diário e mapa |
| Mapa-múndi | mapa local expandido e marcadores | mapa das ilhas |
| Carregamento | tela com arte para todos os destinos | sequência do ônibus |
| Pets | Primordiais: seguir, atacar sozinho, nível, reservas e sincronização em dupla | pets próprios, ver seção 5 |
| Interações | portas, conversa, coleta, pesca e baús | sentar, deitar, carinho, placas, lampiões e as demais |
| Música | volume separado já existe nas configurações | músicas por região |

Os desbloqueios por personagem mudam o save individual: sobe de 3 para 4, com migração. Quem já joga mantém tudo e recebe o que o próprio progresso já liberaria.

## 5. Onde os textos se contradizem

| Assunto | O que há | Como fica |
|---|---|---|
| Estrelas de Jangateros | GDD e dados dizem 5; o pedido diz para manter 4 | **4**, porque o pedido é mais novo. Nada mais muda |
| Ordem das regiões | o GDD diz que a ordem não impede explorar; o pedido bloqueia por progresso | **bloqueio**, com volta livre ao que já abriu |
| Onde fica o desbloqueio | o GDD salva na campanha; o pedido diz por personagem | **por personagem**; a exploração do mapa continua na campanha |
| Igarasselva | está na arte nova, mas não no GDD nem no jogo; o pedido proíbe regiões inventadas no lugar das aprovadas | ❓ |
| As três torres | o pedido diz para não adicionar de novo; elas estão na vila desde a v0.23.0, a pedido | ❓ nada foi removido |
| Woodlist Old Town | é a vila central no pedido, mas não está na lista de regiões do GDD | entra como centro, sem estrelas e sem chefe, como na prévia de destinos |
| Distribuição das armas | o texto do pacote fala em 225 armas e 50 até o Mago; o jogo tem 191 já distribuídas | **fica a do jogo**; o pedido proíbe mexer no balanceamento |
| Pets e Primordiais | são dois sistemas de companheiro, e os dois falam em um ativo | ❓ decidir na etapa dos pets: vaga única ou uma para cada |

## 6. Etapas

Uma versão por etapa. Cada uma termina jogável, testada e com os saves antigos abrindo.

1. **Levantamento**: este documento.
2. **Terminal e viagem**: Terminal Pelopedas Silvestre na Vila Inicial, Seu Silvestre, o Expresso Silvestre, escolha de destino, animação da viagem e viagem em grupo. Inclui o primeiro mapa de Woodlist Old Town, para a linha ter aonde chegar.
3. **Descoberta e mapa-múndi**: apresentação da região, diário, mapa das ilhas e requisitos de cada destino.
4. **Pets**: Caramelo, Frajola e Carijó, comandos, evolução e Casa dos Companheiros. A Guerra de Pets fica só nos dados, desligada.
5. **Arcade e interações**: minijogos de habilidade, com recompensa fixa e sem apostas, e as ações do cenário.
6. **Regiões**: uma por versão, na ordem da seção 2. Tarabajira vem primeiro, porque já tem chão, árvores e casas.

Requisito para sair da Vila Inicial ❓: vencer uma vez a Fumaça, os Fios e a Gosma. Fica em arquivo de dados, fácil de mudar.
