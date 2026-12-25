# Proposta: domínios que faltam

Cachorro Ouvido e Mariapolus entraram no jogo na v0.287.0. O Ratão entrou na v0.291.0. Números provisórios. Complementa DOMINIOS.md, cujas regras gerais continuam.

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

A luta é dentro de um queijo gigante: chão furado e mofos verdes, azuis e turquesa no chão e na parede. O cenário não tem faca, colunas, ratoeira nem ratos.

**Passiva, Rodinha de Ratos.** Quatro ratos giram em volta do Ratão desde o começo do domínio. Todo dano que ele levaria vai para um deles. Quando ele ataca, os que estiverem vivos avançam no mesmo alvo e o deixam doente. Os mortos voltam um por vez, a cada 10 s.

**Poder, Rodízio.** Cada uso traz o poder do próximo personagem, na versão da expansão de domínio dele. Espera de 10 s.

| Uso | O que o Ratão copia |
|---|---|
| 1 | Mendigo, Feijão com Farinha: robô, três sucatas vivas e chuva de entulho. |
| 2 | Cachorro Ouvido, O Bicho Vai Pegar: lobisomem, matilha espectral e rugido. |
| 3 | Mariapolus, Juízo Final: três serafins e colunas de luz. |
| 4 | Taroba, Inferno Baiano: Hexu demônio e chuva de espadas. |
| 5 | Criança, Vou Contar Pra Minha Mãe: mãe gigante e bolinhas coloridas. |
| 6 | CLT, Salário Mínimo: Hora Extra e o DEMITIDO. |

| Quando | O que acontece |
|---|---|
| 15 e 45 s | Ratoeira: um queijo infectado com barra de vida. Todo inimigo, até o de longo alcance, larga o Ratão e vai mordê-lo de perto. Quem morde fica doente. |
| 30 s | Enxurrada de Ratos: atravessa a sala, arrasta, esmaga na parede e infecta. |
| Fim | Carroça da Peste: o coletor de máscara puxa com correntes todo inimigo comum doente e o leva embora. Chefe e mini chefe ficam. |

Números e detalhes provisórios:

- Um rato morre com um golpe. Sem rato vivo, o dano vai para o Ratão.
- Cada mordida tira 4% da vida do queijo. Ao acabar, a ratoeira desarma e tira 10% de comum, 5% de mini chefe e 3% de chefe.
- A Enxurrada tira 6%. Chefe não é arrastado e perde 2%.
- Os poderes copiados saem com 70% da força, como na Mão Leve.
- A ressaca do Hexu e a fadiga da Hora Extra não valem dentro do domínio, para o Rodízio não travar.
- A infecção continua como antes: verde, amarela e vermelha, piorando a cada 10 s. Chefe para na amarela.

## Arte

Folhas em `assets/dominios/{cachorro_ouvido,mariapolus,ratao}`, quadros em linha. Gerar de novo, nesta ordem, com `python3 tools/sprites/gen_dominio_<nome>.py <pasta>`. O do cachorro aceita uma segunda pasta com a arte nova da branch cachorro-ouvido.
