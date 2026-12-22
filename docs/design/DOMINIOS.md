# Expansão de Território
Especificação de jogo • base 0.98.1 • protótipo isolado

## Da vila ao fim da expedição

Ao alcançar o nível 10, procurar o Mestre das Expansões na vila. Uma missão própria do personagem libera o poder permanentemente. O Personalizável herda o conjunto inteiro do Poder de Raça escolhido. Preservar o ID peludinho ao mudar o nome exibido para Cachorro Ouvido.

Dano efetivamente causado e recebido alimenta a barra de 0 a 100. Manter entre salas e andares. Zerar ao abandonar ou concluir a expedição. Calibrar o ganho com armas rápidas e lentas. Primeiro alvo de teste de equilíbrio, duas a três salas por carga.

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
Papel e desenhos de giz de cera animados. Mãe gigante e redonda pula a cada 2 s, lançando projéteis lentos em todas as direções. Eles param e acumulam no chão. Apenas inimigos os consomem ao contato, recebendo dano. Limpar ao encerrar.

### CLT • Salário Mínimo, Esforço Máximo
Escritório infernal, computadores em chamas, papéis voando, câmeras e relógios presos às 17h59. Sem patrão gigante. Demissão em Massa executa apenas comuns abaixo de 20% de vida. Carimbo DEMITIDO.

### Taroba • Inferno Baiano
“Com esse tesouro, eu invoco o INFERNO!” Obsidiana negra, rachaduras carmesim, correntes, olhos e fogo negro. Imobilizar por 3 s na entrada. Queimadura de 2% por segundo. Espadas a cada 15 s causam 5% e executam comuns abaixo de 20%. Cada morte libera um espírito guiado contra o inimigo mais próximo por 10%. Calcular os três danos sobre a vida máxima dos comuns e a atual de elites e chefes.

### Cachorro Ouvido • O Bicho Vai Pegar
Selva primordial, lua cheia vermelha, olhos, névoa, totens e espíritos. Cinco lobos espectrais. Rugido a cada 8 s provoca fuga por 3 s. Alternar Lobisomem, Gorila e Sapo musculoso a cada 10 s. Os três usam os bônus originais do Lobisomem somados aos do domínio.

### Mariapolus • Juízo Final
Céu apocalíptico, anéis de olhos, asas, mármore rachado e luz dourada. Três serafins guerreiros. Sete trombetas aos 8, 16, 24, 32, 40, 48 e 56 s. A cada 10 s recuperar um coração e ressuscitar aliados caídos com um coração. É uma exceção de suporte, sem compartilhar o bônus geral.

### Ratão • Peste Negra
Cidade medieval, esgoto transbordando, médicos da peste, corvos e névoa verde. Infecção por proximidade, dano de 1% da vida atual por segundo, enxame de ratos e perda progressiva de defesa, velocidade e dano.

Uma relíquia cai do céu a cada 10 s, da mais fraca à mais forte. Não expira antes do fim da sala. Cada coleta cura 5% da vida máxima e substitui o poder anterior. Proposta de teste para ordem e efeitos, sujeita a ajuste:

| Segundo | Relíquia | Poder |
|---|---|---|
| 0 | Queijo mofado e mordido | Robô de sucata |
| 10 | Queijo peludo com marcas de garras | Dois lobos |
| 20 | Queijo branco com aura | Serafim |
| 30 | Queijo preto sombrio | Mãos do Abismo |
| 40 | Queijo pequeno | Mãe gigante |
| 50 | Maço de dinheiro | Execução do CLT |

## Integração e validação

1. Validar o núcleo isolado com relógio simulado. Separar o tempo do Clash do relógio da partida. Só o anfitrião decide dano, vencedor e efeitos.
2. Integrar combate, HUD, cenas e controles móveis. Usar intenções de ativação e toque, validar participante e rodada, replicar o estado para os dois jogadores. Testar latência, desconexão, empate, último inimigo, abandono e troca de andar.
3. Integrar Mestre, missões e desbloqueio. Conferir versões na base de integração antes de mudar protocolo ou save. Testar migração e restauração com APPDATA isolado.
4. Arte por conjunto: piso, parede, cantos, adereços animados, luz, aura, rastro, ícone, pose, efeitos de entrada e saída e invocações específicas. Interface comum de carga, recarga, fadiga, Clash, espectador, vitória e derrota. Avaliar desempenho com 30 ondas de projéteis da Criança.
5. Antes de integrar à main, executar a suíte, testar dois aparelhos e obter aprovação de Romulo.

Pendências de design: missões, sete punições, chefes elegíveis, coeficientes e limites de acúmulo, comportamento ao cair o dono, interrupção e efeitos simultâneos. Não publicar valores experimentais como balanceamento definitivo.
