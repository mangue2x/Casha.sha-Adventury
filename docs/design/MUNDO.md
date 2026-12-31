# Expansão do mundo: levantamento dos ambientes

Primeira etapa da expansão V2 (mundo, transporte e companheiros), feita em 22/12/2026 sobre a v0.92.0.
A segunda etapa saiu na v0.95.0: terminal, viagem e a vila de Igarasselva (seção 7).
A terceira saiu na v0.96.0: descoberta das regiões e mapa-múndi (seção 8).
A quarta saiu na v0.97.0: pets e Casa dos Companheiros (seção 9).
A quinta saiu na v0.98.0: arcade e interações do cenário (seção 10).
Igarasselva ficou completa na v0.99.0: trilha, masmorra e Mago (seção 11).
Mostra o que já existe em cada ambiente, o que falta e o que precisa de resposta antes de construir.

Fontes: GDD V1.2 (seções 7 e 16), `data/regions.json`, `data/places.json`, `data/expeditions.json`, `data/loading.json` e o código.
Estados: ✅ pronto, 🔨 só uma parte, ⬜ não existe, ❓ espera resposta.

## 1. Resumo

- O jogo tem hoje **um ambiente jogável**: a Vila Inicial, com os arredores e quatro expedições.
- Ardor, Ludegreens e Piratobas já estão unificadas: usam o mesmo mapa de vila, e a região natal do personagem só troca chão, árvores e casas.
- As outras sete regiões têm nome, elemento, dificuldade, nome do chefe, material e armas, mas nenhuma tem mapa, moradores, criaturas nem masmorra própria.
- Woodlist Old Town só tem a tela de carregamento e a regra de saída do menu.
- Até a v0.92.0 não havia viagem entre regiões nem bloqueio por progresso. Os dois entraram na v0.95.0, e o mapa-múndi na v0.96.0.

## 2. Os ambientes

Ordem do GDD. As estrelas são o campo `challenge`, que nenhuma regra do jogo usa ainda.

| # | Ambiente | Habitat | Elemento | Estrelas | Chefe |
|---|---|---|---|---|---|
| 1 | Vila Inicial (Ardor, Ludegreens, Piratobas) | vulcânica, verde ou pesqueira | fogo, natureza ou água | 1 | os das expedições |
| 2 | Igarasselva | mata fechada e igarapés | natureza | ❓ | Mago |
| 3 | Jangamarelo | cidade colonial na praia | ⬜ | ❓ | ⬜ sem chefes por enquanto |
| ❓ | Woodlist Old Town | cidade antiga de madeira, com mercado | ⬜ | ⬜ | ⬜ |
| 3 | Tarabajira | becos dos ratos e ladrões | sombra | 2 | Ratão, o Usurpador |
| 4 | Ingaratus | floresta selvagem | natureza | 3 | Aratus, o Guardião Ancestral |
| 5 | Consetion | praia das navegações | água e vento | 3 | Capitão Sem Rumo |
| 6 | Ohbela City | cidade festeira | luz e som | 3 | Mestre do Frevo Caótico |
| 7 | Hellcity | manguezal tecnológico e enchentes | eletricidade e água | 4 | Aratu.exe |
| 8 | Jangateros | porta do Abatedouro (masmorra) | sombra e metal | 4 | O Carcereiro |
| 9 | Itaseaca | ilha do paraíso e templos antigos | luz primordial | 5 | Guardião do Paraíso |

### O que cada um já tem

| Ambiente | Mapa | Chão, árvores e casas | Carregamento | Material | Armas | Criaturas e chefe |
|---|---|---|---|---|---|---|
| Vila Inicial | ✅ | ✅ três versões | ✅ | ✅ comuns | ✅ | ✅ |
| Igarasselva | ✅ vila, trilha e masmorra | ✅ | ✅ | ⬜ | ⬜ | ⬜ |
| Jangamarelo | ✅ cidade, Matheus e moradores | ✅ | ✅ | ⬜ | ⬜ | ⬜ |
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
| Chegada, área segura e moradores | ✅ praça, oito moradores, campo de treino |
| Estabelecimentos | ✅ ferraria, laboratório, armazém e cabana de pesca; 🔨 mercado, ainda fechado |
| Exploração, criaturas e recursos | ✅ arredores, com 12 criaturas e 16 pontos de coleta |
| Missões | ✅ dez missões |
| Masmorras | ✅ Ruínas Antigas, Ruínas da Fumaça, Masmorra dos Fios e Templo da Gosma, todas de uma estrela |
| Torres de Artur Ludgreen, Nobre e Piratobas | 🔨 estão de pé, trancadas; a missão Bom Dia, Vila passa pelas três portas |
| Terminal | ✅ |
| Casa dos Companheiros | ✅ |
| Arcade | ✅ |
| Passagens secretas, eventos e segredos colecionáveis | 🔨 segredos espalhados pela vila; passagens e eventos ainda não |
| Banco | ✅ dois, dá para sentar |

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

Os desbloqueios ficam no diário do personagem e não mudam o formato do save. Quem já joga mantém tudo e recebe o que o próprio progresso já liberaria.

## 5. Onde os textos se contradizem

| Assunto | O que há | Como fica |
|---|---|---|
| Estrelas de Jangateros | GDD e dados dizem 5; o pedido diz para manter 4 | **4**, porque o pedido é mais novo. Nada mais muda |
| Ordem das regiões | o GDD diz que a ordem não impede explorar; o pedido bloqueia por progresso | **bloqueio**, com volta livre ao que já abriu |
| Onde fica o desbloqueio | o GDD salva na campanha; o pedido diz por personagem | **por personagem**; a exploração do mapa continua na campanha |
| Igarasselva | não está no GDD; veio no pacote e no resumo de 22/12/2026 | **segunda parada**, logo depois da Vila Inicial, sem tirar nenhuma região aprovada |
| As três torres | o pedido diz para não adicionar de novo; elas estavam na vila desde a v0.23.0 | desde a v0.103.0 são **três passagens temáticas** para as ruínas, com os mesmos ids; a missão Bom Dia, Vila continua valendo |
| Woodlist Old Town | é a vila central no pedido, mas não está na lista de regiões do GDD | entra como centro, sem estrelas e sem chefe, como na prévia de destinos |
| Distribuição das armas | o texto do pacote fala em 225 armas e 50 até o Mago; o jogo tem 191 já distribuídas | resumo de 22/12/2026: 30 na região inicial, mais 20 em Igarasselva e 175 guardadas. Feito na v0.100.0: 30 e 20 liberadas; das 191 do jogo, 141 reservadas (34 do pacote ainda não existem aqui) |
| Pets e Primordiais | são dois sistemas de companheiro, e os dois falam em um ativo | ❓ decidir na etapa dos pets: vaga única ou uma para cada |

## 6. Etapas

Uma versão por etapa. Cada uma termina jogável, testada e com os saves antigos abrindo.

1. **Levantamento**: este documento.
2. **Terminal e viagem**: Terminal Pelopedas Silvestre na Vila Inicial, Seu Silvestre, o Expresso Silvestre, escolha de destino, animação da viagem e viagem em grupo. A linha chega a Igarasselva. ✅ v0.95.0
3. **Descoberta e mapa-múndi**: apresentação da região, diário, mapa das ilhas e requisitos de cada destino. ✅ v0.96.0
4. **Pets**: Caramelo, Frajola e Carijó, comandos, evolução e Casa dos Companheiros. A Guerra de Pets fica só nos dados, desligada. ✅ v0.97.0
5. **Arcade e interações**: minijogos de habilidade, com recompensa fixa e sem apostas, e as ações do cenário. ✅ v0.98.0
6. **Igarasselva completa**: trilha, masmorra e Mago ✅ v0.99.0; divisão das armas ✅ v0.100.0.
7. **Regiões**: uma por versão, na ordem da seção 2. Tarabajira vem primeiro, porque já tem chão, árvores e casas.

## 7. Como a viagem funciona

- Paradas em `data/routes.json`: ordem, região, estrelas, requisitos (`needs`), custo e se está `open`. A arte é provisória nas que estão fechadas e não aparece no jogo.
- Requisito para sair da Vila Inicial: vencer uma vez a Fumaça, os Fios e a Gosma.
- A primeira viagem e a volta para casa são de graça. As outras usam `cost`, hoje 0.
- Regras em `scripts/transport/transport_module.gd`, só no anfitrião. A visita fica em `journal.stops` da ficha.
- Falas de Seu Silvestre em `data/driver_lines.json`.
- Ilha de desenho pronto: `assets/tilesets/<região>/vila.json` e as peças da pasta, lidos por `scripts/procedural/island_map.gd`. As portas ficam em `data/places.json`, com o campo `region`.
- Para abrir uma parada: criar a pasta da ilha, as portas, o fundo de carregamento e trocar `open` para `true`.

## 8. Descoberta e mapas

- Apresentação da região: `scripts/ui/region_tour.gd`. Passa por todas as portas da região em `data/places.json` e só aparece na primeira chegada.
- Abas Ilha e Mundo: `scripts/ui/world_map.gd`, dentro do mapa expandido. Os lugares da ilha ficam em `areas`, em `data/routes.json`.
- Desenhos em `assets/mapa/`, feitos por `python tools/sprites/gen_mapa.py`. O mapa grande segue os pontos de `areas`: mudou um ponto, rode de novo.
- Uma parada nova precisa também de `areas`, de `memory` e do nome dela na lista de mapas grandes do gerador.
- Falta: música por região, que ainda não existe no projeto.

## 9. Pets

- Regras em `scripts/pets/pets_module.gd`, espécies em `data/pets.json` e números em `data/balance.json`, no bloco `pets`.
- Vaga: `with_primordial` em `true` deixa pet e Primordial juntos. Em `false`, o pet espera em casa enquanto houver um Primordial.
- Provisórios, para decidir: descanso (`tired_s`, 45 s), as quatro aparências (`forms`), os acessórios (`accessories`), preço do treino, personalidades, especializações e em que região cada espécie vive (`stop`).
- Uma espécie nova precisa de uma linha em `pets.json`, da folha em `assets/pets/<id>.png` e de rodar `python tools/sprites/gen_pets.py`, que desenha as outras aparências. Para dar o pet numa missão, use `rewards.pet`.
- Guerra de Pets: `data/pet_league.json`, com `enabled` em `false`. Só ligue quando os modos existirem.

## 10. Arcade e interações

- Regras do arcade em `scripts/arcade/arcade_module.gd`. O host marca o começo e confere tempo mínimo e teto de pontos. Nenhuma ação do arcade tira moeda.
- Jogos em `data/arcade_games.json`, com medalhas e ajustes, e em `scripts/arcade/jogos/<id>.gd`. Um jogo novo precisa dos dois, do id em `ArcadeGame.GAMES` e de uma máquina em `data/rooms.json`.
- Conquistas em `data/arcade_prizes.json`. São calculadas pelas medalhas e pelos segredos, então não ocupam a ficha.
- Cômodos por dentro em `data/rooms.json`, com o mesmo id do lugar em `data/places.json`. Um lugar com cômodo abre `scripts/ui/room_panel.gd`.
- Pontos da rua em `data/spots.json` e regras em `scripts/scenery/scenery_module.gd`. Números em `data/balance.json`, no bloco `scenery`.
- A ficha ganhou `arcade` (recordes, medalhas, título e decorações guardadas) e `secrets`. As duas são opcionais.
- Desenhos por `python tools/sprites/gen_arcade.py`.
- Provisórios, para decidir: pontos das medalhas, moedas, títulos, decorações, moedas dos segredos, itens das frutas e os nomes Lourdes, Tião, Bite e Jurandir.
- Na dupla, `scenery.room` conta ao anfitrião onde cada um está no cômodo, e o amigo aparece com o pet (v0.98.1).
- Falta: o salão maior, que espera Woodlist.

### Casas da Vila Inicial (v0.101.0)

- As 12 portas da vila abrem salas; a cozinha da Tia Branca e a galeria do Arcade ficam atrás de portas internas. Tudo em `data/rooms.json`: `decor` (piso, parede, móvel, frente, com `anim`), `lights`, `solid` (o pé que barra o passo), `zones` (chão em pedaços) e `items`.
- Um item `servico` só diz qual tela abre (`scripts/ui/room_services.gd`). As regras ficam em `scripts/scenery/homes_module.gd`.
- Quem fica na rua continua na rua: Nalva, Tia Branca, o ferreiro, Lourdes, Silvestre e Tião não aparecem dentro das salas, para ninguém estar em dois lugares. A exceção é a Tia Branca durante a abertura ([ABERTURA.md](ABERTURA.md)): a peça dela em `rooms.json` tem `prologue` e some depois.
- Os móveis vieram das artes do pacote de interiores, recortados e reduzidos. Paredes, pisos e peças pequenas saem de `python tools/sprites/gen_interiores.py`.
- Conferir no jogo: `res://tests/interiores.tscn`, com `--pasta` para as fotos e `--servicos` para abrir cada tela.
- Igarasselva (v0.102.0): terminal, refúgio da Jurema, feira e Arcade com a Sala 01. A feira só vende o que a mata dá (`sells_only`). Os pets aparecem nas peças com `pet`, e o 01 do emblema segue a missão em `glow`.
- Ofertas do mercado: três materiais raros por vez, um de cada, pelo triplo do preço de venda. Mudam a cada expedição vencida, e os de nota S nunca aparecem.
- Provisórios, para decidir: preços da mercearia, preço das ofertas, pedidos do quadro de encomendas e o limite de 999 por pilha no baú.

## 11. Trilha da mata, masmorra e Mago

- Caminho (v0.302.0): a estrada grande sobe da vila até as entradas das masmorras, uma por porta (lugares de tipo `masmorra` em `data/places.json`, com a lista `expeditions`): Salão do Comandante e A Revanche, Portal 01 (Mago) e Corte do Jokenpô. A trilha da mata é outra saída da vila, só para caça, ervas e bar. `IslandMap.generate_trail` lê `assets/tilesets/<região>/trilha.json`; criaturas, níveis e plantas ficam em `data/trails.json`.
- Uma expedição com `region` só aparece na entrada daquela região. O anfitrião confere.
- O Mago é um chefe com `beam` (o Zero Um), `pulse` (os macacos) e `fx` (pasta dos efeitos) em `data/enemies.json`. Qualquer chefe novo pode usar os mesmos campos.
- A tela desenha o aviso com a mesma conta do dano (`beam_lines`), então a linha dourada é exatamente o corredor que fere.
- Vieram do pacote: a trilha, o Mago, o macaco, o cenário e os efeitos. Foram desenhados para esta versão: Cipoaldo, Mutucão, Jacarelho, Umbelino, Zerildo, Seu Bugio, as peças da masmorra e os três materiais (`tools/sprites/gen_igarasselva.py`).
- Provisórios: duas estrelas, vida, dano, quantidades, nomes novos e recompensas.

- **Corte do Jokenpô**: segunda masmorra da região, na mesma entrada, com o Rei do Jokenpô. Ele fica aqui por enquanto (26/12); a região dele vem depois.
- **A Revanche**: masmorra do Entrosa, na mesma entrada. Só abre depois do Salão do Comandante e da Masmorra do Mago.

## 12. Armas por região

- `data/weapon_stock.json` diz a parada e o jeito de conseguir cada arma. Fora da lista, a arma está reservada. Para abrir uma região nova, basta acrescentar uma entrada.
- `scripts/forge/weapon_stock.gd` responde de onde a arma vem; a ferraria, os baús, as criaturas e os pergaminhos consultam ali.
- Nada mexe nas armas que a pessoa já tem.
- Na v0.100.1, Cristal Rachado e Chave Inglesa do Mecânico entraram no lugar de Sandália de Couro e Coco Voador, para toda classe ter arma na região inicial. A do Guardião vem de missão e a do Arqueiro, dos baús.
