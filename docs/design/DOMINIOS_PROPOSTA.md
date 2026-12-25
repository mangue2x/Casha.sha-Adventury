# Proposta: domínios que faltam

Cachorro Ouvido e Mariapolus entraram no jogo na v0.287.0. O Ratão está sendo refeito, e a parte dele aqui não vale mais. Números provisórios. Complementa DOMINIOS.md, cujas regras gerais continuam.

Ordem: Cachorro Ouvido, Mariapolus, Ratão. O Ratão reaproveita os lobos e o serafim.

## Cachorro Ouvido: O Bicho Vai Pegar

Clareira de mata fechada à noite. A lua cheia vermelha aparece refletida numa poça no meio da sala, olhos piscam entre as árvores e as caixas viram totens de lobo, gorila e sapo.

**Passiva, Cheiro de Medo.** Quem foge do rugido fica marcado com uma patinha por 8 s. O marcado recebe 20% mais dano, e os lobos vão nele primeiro.

| Quando | O que acontece |
|---|---|
| Sempre | Cinco lobos espectrais caçam sozinhos. |
| A cada 8 s | Rugido: os inimigos fogem por 3 s. Chefe não foge, só fica 20% mais lento. |
| 0 e 30 s | Lobisomem: a garra faz sangrar por 3 s. |
| 10 e 40 s | Gorila: a pancada faz a terra tremer e acerta em volta. |
| 20 e 50 s | Sapo Musculoso: a língua puxa o marcado para perto e ele soca. |
| 60 s | Lobo da Lua: a cabeça gigante sai da poça e morde a sala inteira. Tira 15% da vida de comum, 8% de elite e subchefe e 4% de chefe. |

Já combinado: cenário, cinco lobos, rugido e troca de forma a cada 10 s. Novo: Cheiro de Medo, o golpe próprio de cada forma e o Lobo da Lua.

## Mariapolus: Juízo Final

Templo de mármore rachado flutuando nas nuvens. Anéis de olhos vigiam do alto, colunas quebradas ficam no lugar das caixas e a rosácea do chão acende uma pétala a cada trombeta.

**Passiva, Fé que Sobra.** Cura recebida com a vida cheia não se perde: vira escudo dourado, até 2 pontos por pessoa do grupo.

| Quando | O que acontece |
|---|---|
| Sempre | Três serafins guerreiros lutam sozinhos. |
| A cada 10 s | Recupera um coração e levanta aliado caído com um coração. |
| 8 s | Granizo: 4% de dano e 30% mais lento por 4 s. |
| 16 s | Fogo do céu: queima 1% por segundo, por 5 s. |
| 24 s | Água amarga: envenena 1% por segundo, por 5 s, e o inimigo não se cura por 8 s. |
| 32 s | Escuridão: o inimigo erra metade dos golpes por 6 s. |
| 40 s | Gafanhotos: comem 25% da defesa por 8 s. |
| 48 s | Trovão: 4% de dano e 2 s atordoado. Chefe, só meio segundo. |
| 56 s | Juízo: uma coluna de luz em cada inimigo. Tira 15% de comum, 8% de elite e subchefe e 4% de chefe. |

Já combinado: cenário, três serafins, os horários das trombetas e a cura a cada 10 s. Novo: Fé que Sobra e o castigo de cada uma das sete trombetas.

## Ratão: Peste Negra

Cidade medieval de noite, com esgoto verde correndo no meio da rua, casas marcadas com X vermelho, corvos, médicos da peste com lampião e rato saindo dos barris.

**Passiva, Contágio.** Quem morre infectado estoura, passa a peste para até dois vizinhos e sempre deixa uma moeda, que corre para o Ratão.

| Quando | O que acontece |
|---|---|
| Sempre | A peste passa de perto em perto e tira 1% da vida atual por segundo. A cada 10 s ela piora: caveira verde, amarela e vermelha tiram 10%, 20% e 30% de defesa, velocidade e dano. Chefe para na amarela. |
| 0 s | Queijo mofado: robô de sucata do Mendigo. |
| 10 s | Queijo peludo: dois lobos do Cachorro Ouvido. |
| 20 s | Queijo de aura: serafim da Mariapolus. |
| 30 s | Queijo sombrio: mãos do Taroba prendem no chão. |
| 40 s | Queijo pequeno: a mãe gigante da Criança. |
| 50 s | Maço de dinheiro: o DEMITIDO do CLT nos fracos. |
| 60 s | Carroça da Peste: puxada por ratos, atravessa a sala e leva todo infectado comum com menos de 30% da vida. Os outros infectados perdem 8%, e chefe, 4%. |

Já combinado: cenário, infecção, ratos e as seis relíquias que caem do céu. Novo: Contágio, as três caveiras e a Carroça da Peste.

## Arte

Folhas em `assets/dominios/{cachorro_ouvido,mariapolus,ratao}`, quadros em linha. Gerar de novo, nesta ordem, com `python3 tools/sprites/gen_dominio_<nome>.py <pasta>`. O do cachorro aceita uma segunda pasta com a arte nova da branch cachorro-ouvido.
