# Casha.sha Adventury — Habilidades, especializações e personalização

Documento de design vivo (Manguex Development). Registra as decisões tomadas na conversa
"Definir habilidades e personalização". A implementação acontece na conversa
"Construir primeira versão jogável".

Legenda: ✅ aprovado · ⚖️ pendente de balanceamento · ❓ em aberto · ⚠️ conflito a resolver

Histórico:
- 21/12/2026 — briefing geral (seção 1).
- 21/12/2026 15:07 — **Design aprovado pelo Julio** (seções 2 a 9). Onde conflita com o briefing, vale o design aprovado.
- 21/12/2026 18:31 — **Proposta v3 aprovada pelo Julio** (seção 12): vantagens/fraquezas, solução dos conflitos da seção 10, valores de atributos, especializações, armas e visual. Onde a seção 12 completa ou resolve algo das seções 2–11, vale a seção 12.

---

## 1. Briefing geral (21/12/2026)

> Itens marcados "substituído" foram trocados pelo design aprovado. O resto continua valendo.

### Identidade do personagem
- ⚠️ Jogador escolhe só o nome; o Ritual da Casha sorteia raça, família, região, aparência, afinidade, talento, atributos, arma preferida, classe de origem, peculiaridade e história. *(ver C1: agora há 7 personagens fixos + 1 Personalizável)*
- ✅ Origem e aparência base são permanentes; ritual não se repete.
- ⚠️ Raridade da família: Lendária 1% · Épica 9% · Rara 20% · Comum 70%, com bônus hereditários pequenos. *(ver C1)*
- ✅ Todo personagem pode aprender tudo; família comum pode superar lendária com estratégia e maestria.

### Atributos (data/attributes.json)
- ✅ FOR, VIT, AGI, INT, ESP, DES, SOR.
- Substituído: fórmulas do briefing (vida 100 + VIT×10, energia, crítico máx. 40%, nível máx. 100). Valem as seções 6 e 7.

### Classes de origem (data/classes.json)
Guerreiro, Guardião, Alquimista, Espiritualista, Caçador, Explorador, Curandeiro, Arcanista, Duelista. *(ver C1)*

### Armas
- ✅ 11 categorias + armas humorísticas (Chinelo da Disciplina, Colher Suprema, Peixe de Combate...).
- ✅ Duas armas equipadas; maestria por categoria só com uso em desafios válidos.
- ✅ Algumas armas não consomem Alcoolismo (seção 6).

### Alquimia
- ✅ Poderes elementais ativos vêm de poções e são temporários; receitas e maestria são permanentes.
- ✅ Poções editáveis no inventário (nome, cor, frasco, essências, catalisador...).

### Especializações
- ✅ 10 iniciais: Sangue de Brasa, Guardião do Mangue, Mestre dos Frascos, Ferreiro Arcano, Navegante Abissal, Domador Espiritual, Tecnomante, Capoeirista Arcano, Arauto do Frevo, Ceifador da Névoa.
- ✅ Cada uma com árvore, passivas, técnicas ativas, requisitos, NPC instrutor, missão, níveis de maestria.
- ✅ Todas aprendíveis; no máximo 2 equipadas ao mesmo tempo.
- ❓ Ainda não detalhadas (próxima camada desta conversa).

---

## 2. Personagens (✅ aprovado)

8 personagens pré-selecionáveis + 1 Personalizável. O oitavo, Jô Quempô, é prêmio de chefe (seção 4.2). Cada personagem tem **uma vantagem, uma fraqueza, uma passiva e um Poder de Raça**.

| Personagem | id sugerido | Raça/sprite atual mais próximo | ❤️ Vida base | 🛡️ Escudo | 🍾 Alcoolismo máx. |
|---|---|---|---|---|---|
| Criança | `crianca` | humano | 3 | 4 | 120 |
| Mendigo | `mendigo` | sylvan | 4 | 3 | 220 |
| CLT | `clt` | terrano | 3 | 5 | 140 |
| Taroba | `taroba` | umbrano | 4 | 4 | 160 |
| Cachorro Ouvido | `peludinho` | feral | 6 | 3 | 100 |
| Mariapolus | `mariapolus` | aquaris | 3 | 5 | 200 |
| Ratão | `ratao` | (novo, precisa de sprite) | 5 | 4 | 160 |

- ✅ Alcoolismo máximo base é fixo por personagem (só buffs de masmorra aumentam, seção 8).

### Vantagens e fraquezas
✅ Versão final na seção 12.1. Ideias originais do Julio que deram origem a ela:

| Personagem | Vantagem (ideia) | Fraqueza (ideia) |
|---|---|---|
| Criança | ❓ | fraca para elixires ("bebidas") |
| Mendigo | super bônus com elixires | frágil à Água |
| CLT | bônus de resistência | baixa estamina ⚠️ *(não existe recurso de estamina; ver C6)* |
| Taroba | ❓ | ❓ |
| Cachorro Ouvido | rápido e forte; **+15% de movimento** (citado no Estouro da Horda) | pouca inteligência (INT baixa) |
| Mariapolus | ❓ | ❓ |
| Ratão | ❓ | ❓ |

---

## 3. Passivas (✅ aprovado)

| Personagem | Passiva | Efeito |
|---|---|---|
| Criança | **Pequena Demais** | recebe 10% menos dano de projéteis |
| Mendigo | **Nada se Perde** | drops de Alcoolismo recuperam 25% a mais |
| CLT | **Vale-Refeição** | recupera 1 coração a cada 5 eliminações |
| Taroba | **Fúria Interior** | ganha até +25% de dano conforme perde vida ⚖️ (curva) |
| Cachorro Ouvido | **Instinto Selvagem** | cada eliminação dá +5% de movimento por 4 s, até 3 acúmulos |
| Mariapolus | **Bênção Sagrada** | recupera 10% da cura que aplica a aliados |
| Ratão | **Malandragem** | inimigos eliminados têm 20% de chance de deixar moeda extra |

---

## 4. Poderes de Raça (✅ aprovado)

Regras gerais:
- ✅ A recarga começa **quando o poder termina**.
- ✅ Fadiga e ressaca acontecem **ao mesmo tempo** que a recarga.

| Personagem | Poder | Duração | Efeito | Depois | Recarga |
|---|---|---|---|---|---|
| Criança | **Choro** | 5 s | afasta inimigos ao ativar; +20% de movimento, +15% de velocidade de ataque e o próximo ataque que acertar é crítico garantido. Errar não gasta (24/12) | — | 30 s |
| Mendigo | **Robô de Lixo** | 7 s | vira robô com +75% de vida, +100% de dano, −20% de movimento e −25% de velocidade de ataque (24/12) | volta com a vida de antes; se o robô zerar a vida, volta com 1 coração | 30 s |
| CLT | **Hora Extra** | 5 s | recebe uma ligação, pega fogo e duplica visualmente o equipamento e os disparos | fadiga: −20% de movimento e −15% de dano até a recarga acabar | 30 s |
| Taroba | **Hexu** | 5 s (10 s com a melhoria; 25/12) | +150% de dano e invulnerável | ressaca de 6 s: −30% de defesa e −20% de movimento | 30 s |
| Cachorro Ouvido | **Estouro da Horda** | 10 s | corre de quatro e sorteia 1 forma por ativação (decisão 21/12 19:43): **Lobisomem** 30% (+40% velocidade, dano ×2, −33% dano recebido), **Gorila** 50% (+20% velocidade, +80% dano, −38% dano recebido), **Sapo** 20% (encolhe, −30% em tudo). Em todas: empurra inimigos e +50% de movimento (+65% com o bônus racial). "Resistência" do pacote de arte = redução de dano recebido (1/×). | — | 30 s |
| Mariapolus | **Invocação** | 10 s | anjo acima do personagem; runas no chão com animação de vinho escorrendo; área de 5 quadrados de ponta a ponta (≈80 px com tile de 16 px), desenho rúnico não circular; cura 1 coração a cada 2 s e revive aliados caídos na área; no solo, autorressurreição 1x por expedição | — | 60 s |
| Ratão | **Mão Leve** | a do poder copiado | sorteia um dos **7 poderes dos outros personagens**, com o Jokenpô desde 30/12, com 70% da potência (25/12: antes copiava o último do aliado); se um aliado ativar o dele com até 1 s de diferença, repete o do aliado; mantém a duração do poder; brega funk toca para o grupo durante a habilidade. Visual: reaproveita as folhas e os efeitos do poder copiado, com um tom dourado para mostrar que é cópia | ❓ (C4) | 30 s |

### 4.0 Versões fracas (escolha da pessoa em 30/12, 17:16)

Todo especial tem três níveis: **fraco**, livre para o Personalizável escolher desde o começo; **base**, dado pela segunda missão do personagem; **melhorado** (§4.1), dado pela última. Os números da fraca ficam em `weak`, em `data/powers.json`, só com o que muda da base; `null` tira o que a base tem.

| Personagem | Versão fraca | O que faz | Recarga |
|---|---|---|---|
| Criança | **Bico de Choro** | quem está perto fica com pena e para de atacar por 2 s (chefes resistem, como em todo atordoamento); não empurra nem dá crítico | 40 s |
| Mendigo | **Robô de Papelão** | 4 s, +30% de vida e +40% de dano | 40 s |
| CLT | **Cafezinho** | 5 s, +10% de movimento e +20% de velocidade de ataque; sem ligação e sem cansaço | 40 s |
| Taroba | **Hexu de Ressaca** | tenta incorporar e falha: só o chapéu e a espada do Hexu aparecem; 3 s, +60% de dano e metade do dano levado; depois, a ressaca | 40 s |
| Cachorro Ouvido | **Só o Sapo** | 5 s, sempre o Sapo: corre 50% mais, é pequeno e bate 30% mais fraco | 40 s |
| Mariapolus | **Reza** | 3 s; runas menores curam meio coração por segundo, ou meio escudo de quem está com a vida cheia; ela não leva dano em cima das runas; não levanta ninguém | 75 s |
| Ratão | **Mão de Alface** | rouba a versão fraca de um poder, com 70% da força; o Jokenpô não tem versão fraca e fica de fora | 40 s |

**Espada do Hexu.** O Hexu, em qualquer nível, luta sempre com a Espada do Inferno, a mesma da expansão, e não com a arma de quem o chamou. Fora da expansão ela guarda o dano por segundo da arma que cobre, no alcance e no ritmo dela, e não gasta Alcoolismo. A sombra da ressaca melhorada também usa a espada.

**Mão Leve e o Jokenpô.** A base (70%) e a melhorada (100%) também roubam o Jokenpô, mesmo sem um Jô no grupo.

### 4.1 Melhorias dos especiais (decisão de 25/12, 11:25)

A última missão do personagem, opcional, melhora o especial para sempre. Vale para o personagem e para o Personalizável que usa o poder. O Ratão copia sem a melhoria do dono. Regras em `scripts/combat/power_upgrades.gd`, números em `upgrade`, em `data/powers.json`; todos são provisórios.

| Personagem | Melhoria | O que muda |
|---|---|---|
| CLT | **Banco de Horas** | cada inimigo vencido na Hora Extra rende mais 1 s, até 10 s |
| Mendigo | **Ferro-Velho** | quem cai vira peça em volta do robô: +10% de dano cada, até 5; no fim, elas voam nos inimigos e cada uma dá um golpe da arma |
| Criança | **Birra** | se o crítico garantido derruba, ela chora de novo, até 3 vezes nos mesmos 5 s; a onda quebra os tiros dos inimigos |
| Taroba | **Hexu na Linha** | o Hexu volta a durar 10 s; na ressaca ele sai do corpo como sombra e luta com metade da força. Os inimigos vão nele, menos os chefes. O Taroba fica 70% mais lento, sem atacar nem esquivar |
| Cachorro Ouvido | **Segunda Chance** e um golpe de cada bicho | nos primeiros 3 s, o botão troca de bicho uma vez, nunca pelo mesmo; o Lobisomem cura meio coração por queda, o Gorila bate no chão a cada 3 s e o Sapo puxa um inimigo com a língua a cada 2 s |
| Mariapolus | **Procissão** | as runas andam com ela; quem pisa leva um raio, de novo a cada 2 s: 4% da vida de um comum, 2% de elite e subchefe, 1% de chefe |
| Ratão | **Dois Bolsos** | copia com a força inteira e escolhe entre dois poderes, no toque ou nas teclas 1 e 2. Sozinho o jogo para; em grupo não, e depois de 3 s vai o primeiro |

A evolução que encurta a ressaca do Hexu encurta também o tempo dele fora do corpo.

### 4.2 Jô Quempô e o Jokenpô (✅ aprovado em 26/12, 15:06)

Só se libera derrotando o Rei do Jokenpô: o personagem e as habilidades vêm juntos, e nada disso é emprestado antes. Regras em `scripts/combat/jokenpo.gd`, números em `jokenpo`, em `data/balance.json`.

O poder tira uma mão por 8 s, com recarga de 30 s. A mesma mão não sai duas vezes seguidas, e o botão mostra a próxima.

| Mão | Forma | Postura que fica depois |
|---|---|---|
| Pedra | +100% de dano, 3 escudos a mais, −30% de movimento e de ataque; segurar joga um pedregulho | o 3º golpe racha o chão; −10% de movimento |
| Tesoura | voa em cima da tesoura: +35% de movimento, +25% de ataque, +30 de crítico; leva 1 ponto a mais por golpe; segurar é um rasante | +10% de movimento, +8 de crítico; o escudo volta 1 s mais tarde |
| Papel | atira papéis com +20% de dano, e **um a cada cinco explode**; segurar abre um leque de 9. **Tempestade de Folhas**: folhas giram em volta, cortam quem encosta, rasgam um tiro a cada 0,5 s e estouram no fim. **Corpo de Papel**: os três primeiros golpes só levam papel, a folha que ficou estoura e ele se refaz em lugar seguro; depois leva 2 pontos a mais | com alguém perto, espada; sem ninguém perto, atira papéis, que não explodem; a esquiva deixa uma cópia a cada 8 s |

- **Armas:** o primeiro espaço leva a arma comum; o segundo é da postura e segue a força da comum.
- ✅ O Papel mudou em 30/12, por escolha da pessoa: antes o especial batia menos que a postura.
- Provisórios: vida, escudo, Alcoolismo, atributos, a passiva **Melhor de Três** (+20% no primeiro golpe) e os aprimoramentos. Faltam o domínio e as missões.

---

## 5. Personalizável (✅ aprovado)

- Sorteia uma das 7 linhagens no Ritual.
- Herda permanentemente a vantagem, a fraqueza e o crescimento de atributos da linhagem.
- Escolhe livremente aparência, cabelo, chapéu, roupa e cores (o gerador de sprites por camadas já suporta isso).
- Desde a v0.269.0, começa sem passiva e sem Poder de Raça e troca só entre os que liberou nas missões. Ver [DESBLOQUEIOS.md](DESBLOQUEIOS.md).
- Misturar passiva e Poder de Raça de outras linhagens não tem penalidade. A **Mistura de Deuses** (1 coração de vida máxima) saiu na v0.269.0.

---

## 6. Recursos e combate (✅ aprovado)

- Controles: movimento, ataque, troca de equipamento e habilidade (Poder de Raça).
- Cada personagem tem uma passiva e um poder ativo.
- **Vida** em corações inteiros. A cada 5 VIT, +1 coração. Bônus percentuais de vida arredondam para cima.
- **Escudo**: cada ponto absorve 1 coração de dano. Recupera 1 ponto/s depois de 5 s sem dano; tomar dano reinicia a espera. Dano que passa do escudo vai para a vida.
- **Alcoolismo**: recuperado por drops e poções. Algumas armas não consomem. ⚖️ custo de cada arma/poção.

---

## 7. Atributos e progressão (✅ aprovado)

- Atributos: FOR, VIT, AGI, INT, ESP, DES, SOR.
- Crescimento automático próprio de cada personagem. ⚖️ tabela por nível.
- **Nível máximo 50.** Depois disso, cada 100 XP vira 1 moeda.

| Atributo | Efeito |
|---|---|
| FOR | +1 coração de dano a cada 5 pontos |
| VIT | +1 coração de vida a cada 5 pontos |
| AGI | aumenta movimento ⚖️ |
| INT | aumenta potência e duração dos elixires ⚖️ |
| ESP | aumenta cura recebida e potência dos Poderes de Raça ⚖️ |
| DES | +1 ponto percentual de crítico por ponto |
| SOR | +1 ponto percentual de "sorte" a cada 5 pontos (influencia resultados aleatórios) ⚖️ |

- Crítico: base 5%, limite 50%, causa 2× dano.
- Defesa: 1% de chance de bloquear um golpe por ponto, até 50%. ❓ origem da Defesa (C7)
- Coop: a maior SOR do grupo define o loot compartilhado dos baús.

---

## 8. Buffs da masmorra (✅ aprovado)

> As perks da expedição entraram neste sorteio. Regras atuais: [PERKS.md](PERKS.md).

- A cada 2 andares aparecem 3 opções. Solo: o jogador escolhe 1. Coop: o grupo vota e o anfitrião desempata.
- Duram até o fim da expedição. Um buff já escolhido não reaparece. Buffs diferentes acumulam.
- A raridade de cada opção é sorteada independentemente: Comum 40% · Raro 35% · Épico 20% · Lendário 5%.

| Buff | Comum | Raro | Épico | Lendário |
|---|---|---|---|---|
| Vida | +1 | +2 | +3 | +5 |
| Escudo | +1 | +2 | +3 | +5 |
| Alcoolismo | +100 | +150 | +200 | +300 |
| Dano | +1 | +1 ⚠️ (C9) | +2 | +3 |
| Movimento | +10% | +20% | +30% | +50% |
| Crítico | +2% | +5% | +10% | +15% |
| Atributos | +1 | +2 | +3 | +5 |

- Vida e escudo extras vêm cheios. Capacidade extra de Alcoolismo vem vazia.
- Buffs diferentes de movimento acumulam sem limite.
- Efeitos especiais têm raridade fixa (ex.: recuperação por eliminações, queimadura em críticos). ⚖️ lista completa.

---

## 9. Reanimação e derrota (✅ aprovado)

- Coop: aliado caído é reanimado segurando interação por 8 s, ou 4 s por um curandeiro, ou pela Invocação. As regras completas estão em `data/revive.json` e `scripts/combat/downed_system.gd`.
- Solo: perder toda a vida encerra a expedição, salvo efeito de ressurreição ativo.
- (Briefing, continua valendo) Ao ser derrotado não perde nível, identidade, receitas, companheiros nem equipamento permanente; perde só os buffs da expedição.

---

## 10. Inconsistências encontradas (✅ resolvidas na seção 12.2)

| # | Conflito | Sugestão |
|---|---|---|
| C1 | Briefing: ritual sorteia raça, família, classe etc. Design aprovado: 7 personagens fixos + Personalizável que sorteia só a linhagem. | Famílias, classe de origem e região viram sorteio extra do Ritual para todos (sabor e bônus pequenos), e "linhagem" = um dos 7 personagens. Ou cortar famílias/classes. |
| C2 | Regra do projeto e briefing: elixires "mágicos, fictícios e não alcoólicos". Design aprovado usa o recurso **Alcoolismo** e vinho na Invocação. | Decisão do Julio. Referência frequente a álcool sobe a classificação na App Store para 17+/18+. Alternativa: manter a piada com outro nome. |
| C3 | Hexu: 5 s invulnerável com recarga de 30 s = invulnerável 14% do tempo (25% depois da melhoria, com 10 s). Robô de Lixo também é muito forte com 30 s. | Testar; se quebrar, subir a recarga para 60–90 s. |
| C4 | Mão Leve copiando Invocação (recarga 60 s) ou Hexu: qual recarga e qual efeito "depois" valem? | Usar sempre a recarga do Ratão (30 s) e aplicar também o "depois" do poder copiado. |
| C5 | Autorressurreição da Mariapolus no solo: como usar o poder estando morto? | Se morrer dentro da área ativa, revive; ou a revive fica "armada" por alguns segundos após o uso. |
| C6 | CLT "baixa estamina", mas não há recurso de estamina. | Trocar por algo nos recursos existentes (ex.: escudo recarrega mais devagar). |
| C7 | "Defesa dá 1% de bloqueio por ponto" e ressaca "−30% de defesa", mas Defesa não é atributo nem recurso definido. | Defesa vem de equipamento (armaduras e acessórios). |
| C8 | Mistura de Deuses "pode ser desfeita na cidade", mas o poder já é escolhido antes de cada expedição. | Resolvido: a penalidade saiu na v0.269.0. A troca continua só na cidade. |
| C9 | Buff de Dano: Comum e Raro ambos +1. | Confirmar se é intencional. |
| C10 | Briefing: masmorra de 5–12 **salas**. Buffs: "a cada 2 **andares**". | Definir se andar = sala ou se cada andar tem várias salas. |
| C11 | Dano em corações (FOR, buffs) x dano base das armas e vida dos inimigos. | Tudo em corações inteiros (ou meios corações). ⚖️ |
| C12 | Cachorro Ouvido com 6 corações + até 65% de movimento; buffs de movimento sem limite. | Pode ficar rápido demais para controlar; testar um teto técnico. |
| C13 | Nível máximo 50 (aprovado) x 100 (briefing). | Vale 50. |
| C14 | data/races.json tem 6 raças com outros nomes; Ratão é novo; o chefe "Ratão, o Usurpador" já existe em Tarabajira. | Atualizar os dados para os 7 personagens; usar o chefe como rei dos Ratões ou renomeá-lo. |

---

## 11. Pendente de balanceamento (⚖️)

- Custo de Alcoolismo por arma e por poção; quais armas não consomem.
- Atributos iniciais de cada personagem (crescimento e valor por ponto definidos em 12.3).
- Curva da Fúria Interior (Taroba).
- Dano base das armas e vida dos inimigos em corações.
- Lista de efeitos especiais da masmorra e suas raridades.
- Custo e recarga exatos das técnicas de especialização; níveis 3–5 de cada árvore.
- Recarga final do Hexu e do Robô de Lixo após teste.

---

## 12. Decisões complementares (✅ aprovado em 21/12/2026 18:31)

Aprovado pelo Julio. Itens com ⚖️ ou ❓ continuam pendentes de balanceamento/definição.

### 12.1 Vantagens e fraquezas (usando só recursos que existem)

| Personagem | Vantagem | Fraqueza |
|---|---|---|
| Criança | +20% de XP | elixires com −30% de potência e duração |
| Mendigo | elixires com +30% de potência e duração | +50% de dano de Água; lento em água rasa e chuva |
| CLT | escudo começa a recarregar após 3 s (em vez de 5 s) | "baixa estamina": esquiva com recarga 50% maior |
| Taroba | Poder de Raça +20% de potência; **+20% de movimento base** (pedido do Julio 21/12 19:34) | cura recebida −25% |
| Cachorro Ouvido | +15% de movimento (já citado no Estouro da Horda) | armas mágicas (cajado, grimório, catalisador) −25% de dano |
| Mariapolus | curas e elixires de cura +25% | dano causado −15% |
| Ratão | +10% de chance de drop de item | "Procurado": elites e chefes miram nele primeiro |

### 12.2 Resolução dos conflitos

| # | Decisão |
|---|---|
| C1 | Os 7 personagens = linhagens. O Ritual continua sorteando família, região natal, classe de origem e afinidade elemental para todos, só como sabor e bônus pequenos (família lendária: +5% cura, +5% XP etc.). Personalizável sorteia também a linhagem. |
| C2 | Decisão do Julio (nome Alcoolismo e classificação etária). Mantido como está até ele mudar. |
| C3 | Lançar com 30 s como aprovado e ajustar no teste; Hexu passa a ser "invulnerável a dano, mas não a empurrão/atordoamento". |
| C4 | Mão Leve usa sempre a recarga do Ratão (30 s) e carrega o efeito "depois" do poder copiado (ressaca, fadiga). |
| C5 | Autorressurreição: se a Mariapolus cair **dentro da área ativa**, levanta com 2 corações (1x por expedição). |
| C6 | Resolvido em 12.1 (estamina = recarga da esquiva). |
| C7 | Defesa vem de armaduras e acessórios. Ressaca do Hexu tira 30% da Defesa de equipamento. |
| C8 | Penalidade vale enquanto o poder de outra linhagem estiver equipado; só dá para trocar na cidade. |
| C9 | Raro de Dano vira +1 de dano e +5% de crítico. |
| C10 | Andar = 1 sala concluída de combate. Expedição de 5–12 salas → 2 a 6 escolhas de buff. Substituído em [PERKS.md](PERKS.md): andar é o andar da expedição. |
| C11 | Dano e vida em **meios corações** internamente (1 coração = 2 pontos), exibido em corações. |
| C12 | Teto técnico de movimento: +150%. Acima disso o bônus vira +1% de crítico por 10% excedente. |
| C13 | Nível máximo 50. |
| C14 | data/races.json vira data/lineages.json com os 7 personagens. Chefe "Ratão, o Usurpador" vira o rei dos Ratões (gancho de história do Ratão). |

### 12.3 Atributos (valores por ponto e crescimento)

| Atributo | Por ponto |
|---|---|
| AGI | +2% de movimento e −1% de recarga da esquiva |
| INT | +2% de potência e +1% de duração dos elixires |
| ESP | +2% de cura recebida e +2% de potência do Poder de Raça |
| SOR | a cada 5: +1 ponto percentual nos sorteios (drop, raridade de baú e de buff) |

Crescimento automático por nível: +1 no atributo principal todo nível, +1 no secundário a cada 2 níveis, +1 nos outros a cada 5 níveis.

| Personagem | Principal | Secundário |
|---|---|---|
| Criança | DES | SOR |
| Mendigo | INT | VIT |
| CLT | VIT | FOR |
| Taroba | ESP | INT |
| Cachorro Ouvido | FOR | AGI |
| Mariapolus | ESP | VIT |
| Ratão | SOR | AGI |

XP para o próximo nível: arredondar(100 × nível^1,5) (fórmula do briefing, agora até o nível 50).

### 12.4 Especializações e skills

Estrutura: cada especialização tem **5 níveis de maestria** (ganhos usando-a em combate válido + missão do instrutor):
Nv1 passiva · Nv2 técnica ativa · Nv3 segunda passiva · Nv4 técnica melhorada · Nv5 sinergia final.
- 2 equipadas: a **principal** dá a técnica ativa (novo botão "Técnica", gasta Alcoolismo); a **secundária** dá só as passivas.
- Técnica custa 30–60 de Alcoolismo ⚖️, recarga 8–15 s ⚖️.

| # | Especialização | Elemento | Passiva Nv1 | Técnica (Nv2) | Instrutor | Missão de desbloqueio |
|---|---|---|---|---|---|---|
| 01 | Sangue de Brasa | Fogo | críticos queimam (1 ❤ em 3 s) | **Explosão de Brasa**: área de fogo ao redor | Seu Tonho (Ardor) | acender a fornalha da vila |
| 02 | Guardião do Mangue | Natureza/Água | +1 escudo | **Raízes do Mangue**: prende inimigos e dá +2 escudo | Caranguejo Arnaldo | proteger o mangue da enchente |
| 03 | Mestre dos Frascos | Alquimia | elixires gastam −20% de Alcoolismo | **Frasco Arremessado**: lança o elixir equipado em área | Tia Branca (Ludegreens) | O Último Cuscuz |
| 04 | Ferreiro Arcano | Metal | aprimoramento de arma 20% mais barato | **Bigorna Viva**: torreta-bigorna que bate em volta por 8 s | Seu Tonho | forjar a primeira arma arcana |
| 05 | Navegante Abissal | Água | sem lentidão em água; +10% dano perto de água | **Maré Alta**: onda em linha que empurra | Capitã Marola (Piratobas) ❓ NPC novo | resgatar o barco perdido |
| 06 | Domador Espiritual | Espírito | Primordial ativo +20% de dano | **Comando**: Primordial usa ataque especial | Mestre Aperreio | primeira Quest de Vinculação |
| 07 | Tecnomante | Eletricidade | armas de distância +20% de alcance | **Drone de Sucata**: torreta voadora por 10 s | Estagiário Supremo | A Maldição do Estagiário |
| 08 | Capoeirista Arcano | Vento | após esquivar, próximo golpe é crítico | **Meia-Lua Arcana**: giro que empurra e esquiva junto | Mestre Gingado ❓ NPC novo | vencer a roda de capoeira |
| 09 | Arauto do Frevo | Som | aliados próximos +10% de movimento | **Sombrinha do Frevo**: área que dá +20% de movimento e +1 escudo ao grupo | Dona Passista (Ohbela City) ❓ NPC novo | salvar o festival |
| 10 | Ceifador da Névoa | Sombra | +20% de dano em inimigos com menos de 30% de vida | **Passo da Névoa**: teleporte curto, invisível 2 s, próximo golpe 2× | O Sem-Nome ❓ NPC novo | encontrar quem some na névoa |

Nv3–Nv5 de cada uma: ⚖️ a detalhar depois do primeiro teste jogável.

### 12.5 Armas e maestria

Corpo a corpo não gasta Alcoolismo; distância e mágicas gastam por disparo. No arsenal, algumas armas corpo a corpo também gastam (ver ARSENAL.md). Dano em corações (½ = meio coração).

| Categoria | Dano | Cadência | Alcance | Alcoolismo/disparo | Traço |
|---|---|---|---|---|---|
| Espada | 1 | média | curto | 0 | equilibrada |
| Adaga | ½ | muito rápida | curto | 0 | +10% crítico |
| Machado | 2 | lenta | curto | 0 | acerta em arco |
| Martelo | 2 | lenta | curto | 0 | empurra |
| Lança | 1 | média | médio | 0 | atravessa 2 inimigos |
| Manopla | ½ | muito rápida | curtíssimo | 0 | combo +1 dano no 5º golpe |
| Cimitarra | 1 | rápida | curto | 0 | sangramento |
| Arco | 1 | média | longo | 2 | projétil |
| Cajado | 1½ | lenta | longo | 5 | elemental |
| Grimório | 1 | lenta | médio | 6 | dano em área |
| Catalisador | ½ | média | médio | 4 | potencializa o elixir ativo |

Armas humorísticas:
| Arma | Categoria | Efeito especial |
|---|---|---|
| Chinelo da Disciplina | Adaga | 10% de chance de atordoar 1 s ("vem cá!") |
| Colher Suprema | Martelo | eliminações curam ½ coração |
| Peixe de Combate | Espada | dano de Água; escorregadio: empurra mais |
| Panela do Destino | Martelo | bloqueia 1 projétil a cada 5 s |
| Vassoura Injustiçada | Lança | varre: empurra todos na linha |
| Cajado do Estagiário | Cajado | 1% de chance de dano 10×, 10% de chance de errar feio |

Primeira versão jogável (3 armas): Espada, Arco e Chinelo da Disciplina.

Maestria por categoria: 5 níveis; cada nível +5% de dano e +5% de cadência. Só ganha maestria ao acertar inimigo que dá XP (sem ganho em alvo vazio ou repetição artificial).

### 12.6 Visual

- Personagens fixos: aparência própria; podem trocar só a cor da roupa.
- Personalizável: escolhe pele, cabelo (4), cor de cabelo (8), chapéu (5), roupa (4), cor de pano (7), detalhe de equipamento (6), acessório (3) e olhos (3) — tudo já existe no gerador de sprites.
- Cosméticos extras liberados por missões (chapéus e títulos humorísticos). Sem loja, sem dinheiro real.
- Equipamento e transformações (Robô de Lixo, Hexu, forma quadrúpede) mudam o visual só enquanto durarem.

---

## 13. Próximas camadas desta conversa
- Detalhar Nv3–Nv5 das especializações após o primeiro teste.
