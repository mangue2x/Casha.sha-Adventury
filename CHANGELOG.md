# Changelog

Formato: uma seção por versão; cada módulo registra mudanças, limitações e testes.

## v0.308.0 — Jangamarelo, a cidade da praia

- **Terceira parada do Expresso Silvestre.** Abre para quem venceu o Comandante Olorff, o Mago e A Revanche. Cidade para andar: praça, igreja, fonte, cálice, santa, calçadão, praia, cachoeira e forte.
- **Matheus, com th:** o mercado compra e vende por dentro, tem banca de ofertas e um corredor 13. A Peixaria da Quitéria compra peixe e vende varas.
- **Dez moradores novos** com falas, o Seu Silvestre e o Bora Bora.
- **Sem chefes por enquanto:** igreja, altar, forte e jangada só têm um texto na porta.
- Desenho por código: `gen_jangamarelo.py` (cidade), `gen_matheus.py` (por dentro), `gen_moradores_jangamarelo.py` e `gen_mapa.py jangamarelo` (ilha do mapa).
- Limitação: os moradores usam corpos que já existiam, com roupas de outra cor. Não há trilha, missões nem criaturas.
- `PROTOCOL_VERSION` 145: quem não tem a cidade não consegue entrar na sala de quem está nela.
- Testes: `test_jangamarelo.gd`.

## v0.307.0 — O aviso de cada golpe

- **Avisos de ataque refeitos em pixel.** A marca no chão nasce do próprio golpe: gosma que escorre, garras que riscam, chão que racha, fumaça que incha, fios de cabelo, brasa, zeros e uns, lâmina, raiz, gelo e a sombra do que cai.
- **Cada contorno tem a forma do golpe:** poça, labareda, nuvem, trança, garras, lasca de gelo, lâmina, fio. Nunca é menor que a área de dano. Laranja, pisca em creme quando o golpe está para sair. Roxa: alguém vai aparecer ali. Verde: cura.
- **Cortes refeitos** (Tesourão e Rei do Jokenpô): o corte avulso avisa com uma linha vermelha só e, no golpe, o talho aparece inteiro em cima dela. O Retalho estica sete fios num círculo e abre um logo depois do outro.
- **Golpe novo do Rei do Jokenpô, o Corta Geral** (mão de tesoura): três cortes que tomam a sala, um por vez, e só a esquiva salva; depois ele some, cai em cima do jogador e risca o chão. O intervalo é sempre maior que a recarga da esquiva mais lenta do grupo, e a esquiva vale 0,1 s antes e depois do corte.
- **Tiros que dão para reconhecer:** bituca, banana, coco, pente, grampo, fofoca, zero, um, tijolo e outros, no lugar dos riscos de elemento. O objeto aparece na mão de quem vai atirar.
- **O corpo avisa antes:** a gosma murcha e incha, quem investe recua agachado, quem atira enche o peito e a pancada do chefe começa com um salto.
- Vale para criaturas, humanoides, arautos, SYN Ice, Guardião, Rei do Jokenpô, golpes de dificuldade e os domínios do Renato e do Mago. Olorff, Orlof e Entrosa seguem com o desenho próprio.
- O corte avulso acerta só quem está na linha: `width` de Picote, Tesourada e Metades foi de 9 para 6. As outras áreas, os tempos e o dano não mudaram. `PROTOCOL_VERSION` continua 144.
- O tiro das criaturas leva o tipo de quem atirou em `weapon.id`, campo que a rede já enviava.
- Código em `scripts/ui/warn_marks.gd`, `scripts/ui/enemy_shots.gd` (folha feita por `tools/sprites/gen_tiros.py`) e `assets/shaders/aviso_pixel.gdshader`; folha de conferência em `tests/captura_marcas_todas.tscn`.

## v0.306.0 — Igarasselva redesenhada

- **Árvores, mata, ipês, árvore ancestral, moitas, tocos e cogumelos** desenhados do zero, com o mesmo tamanho de ponto e o mesmo contorno dos personagens.
- **Caminhos, grama e água** da vila e da trilha da mata refeitos: o caminho não muda mais de reto para torto no centro da vila, e a grama deixou de parecer um tabuleiro.
- **Portas, placas e lugares onde se anda** continuam iguais: `vila.json` e `trilha.json` não mudaram.
- `tools/sprites/gen_texturas_igarasselva.py` desenha tudo; rodar depois de `gen_mapa_igarasselva.py`. As peças com o dobro de pontos estão em `IslandMap.HD`.
- Limitação: igreja, cachoeiras, arcos, tendas e casas seguem com o desenho anterior.
- `PROTOCOL_VERSION` continua 144.

## v0.305.0 — Dezessete acertos

- **Falas que batem com o jogo:** Seu Toin diz que as passagens estão abertas, o Mercador achou a balança, Tião muda de conversa depois de receber a mala, e o Mestre das Expansões fala do nível 30 para todos.
- **Expansão de Domínio no nível 30.** O texto já dizia 30, mas a barra abria no 10. Quem já podia abrir o domínio entre os níveis 10 e 29 continua podendo (`unlocks.early_domain`), e as missões que o emprestam seguem em qualquer nível.
- **Chefe vencido não se repete:** O Último Cuscuz e Zero ou Um contam a vitória de quem já derrotou o SYN Ice e o Mago.
- **Nomes de agora:** Fusão Alcoólica, SYN Ice no lugar do Obelisco, gosmas, elixires em vez de perks, chefe em vez de boss, especial em vez de Poder de Raça, Sementes-Faísca, praia das navegações. A dificuldade aparece entre parênteses.
- **Textos legíveis:** contorno escuro no nome, no Alcoolismo e nos botões, que sumiam no piso branco; o nome do chefe passa na frente dos botões; o aviso de veneno desce quando há objetivo na sala; o balão fica à frente dos sinais de missão.
- **Dicas sem repetição:** "Sair para a rua", e não "Sair: Sair para a rua". "Estrelas a definir" não aparece mais.
- **Minério e planta** não nascem mais encostados em fonte, baú ou altar.
- `PROTOCOL_VERSION` continua 144.

## v0.304.0 — O que estava torto na tela

- **A dica do tutorial da briga** contra o Mendigo volta a caber em uma linha no alto. Ela saía com uma letra por linha, no meio da tela.
- **Um mendigo só nas Ruínas da Fumaça.** Quem descia ao 3º andar pela Trilha calma encontrava dois. Ele fica sempre na sala vizinha à do chefe.
- **O primeiro aviso de recompensa** depois de abrir o jogo não toma mais a altura da tela.
- **A fonte do jogo ganhou × · • − º**, que apareciam como quadradinhos.
- **Elixires sem o "Raridade a definir"**, e o texto comprido encolhe antes de sair do cartão. A raridade deles segue sem definição.
- **Conquistas do fliperama** em duas colunas que rolam, com o botão ao lado do texto.
- **"SALA LIMPA!" só aparece com a porta aberta.** Com o objetivo da sala por fazer, o aviso espera.
- `PROTOCOL_VERSION` 144.
- `tests/unit/test_avisos.gd` e `tests/unit/test_missoes.gd`.

## v0.303.0 — A primeira masmorra

- **As Ruínas Antigas, do SYN Ice, têm cinco salas em fila, sempre nesta ordem:** inimigos, baú, inimigos, fonte que cura e o chefe. Antes eram de sete a dez, sorteadas. A luta da primeira só começa quando alguém sai da beirada, e a saída ao lado não atende durante a luta.
- **O baú bom fica depois do chefe:** raro ou melhor, com arma incomum ou melhor, de frente para a porta. O da segunda sala é sempre comum.
- **Sala de cura com uma fonte de verdade**, animada. O altar de ressurreição só aparece lá em grupo.
- **Seu Toin ensina o caminho** logo depois da aula de equipar o especial, e Pé na Estrada termina com a derrota do SYN Ice. Quem já o venceu passa direto por essa etapa, e quem terminou a missão não perde nada.
- Tia Branca chama o chefe de SYN Ice, e não mais de obelisco.
- `PROTOCOL_VERSION` 143: as Ruínas Antigas mudaram.
- `tests/unit/test_dungeon.gd` e `tests/unit/test_village.gd`; `tests/captura_ruinas.gd` filma a conversa e a masmorra; `tools/ruinas/fonte.py` desenha a fonte.

## v0.302.0 — Agora dá para achar a masmorra

- **Cada masmorra de Igarasselva tem a sua entrada na vila:** Salão do Comandante e A Revanche ao lado dos arcos, Mago no Portal 01 e Corte do Jokenpô depois da ponte dos macacos. Quem sai de uma delas volta para a mesma porta.
- **O arco da trilha da mata aparece**, ao lado da rua. A trilha ficou só para caça, ervas, fenda e bar.
- Placas com direção na rua, nos arcos e na ponte, ícone de masmorra no mapa e o Seu Silvestre indicando o caminho.
- **Passagens abertas:** rua principal sem parede invisível, estrada ao lado do ônibus, pedras do santuário até a margem, píer inteiro e ruas ligadas na igreja, no acampamento e no sul.
- Moradores, poço, lampiões, açaizeiro, ipês e o bar da trilha saíram de cima uns dos outros, e o mapa da ilha mostra os lugares na posição certa.
- Correção: viajar de ônibus durante o aviso dos macacos gerava erros de fundo.
- `PROTOCOL_VERSION` 142: o mapa da vila e as portas mudaram.
- `tests/unit/test_igarasselva.gd` e `test_mago.gd` conferem as portas e a distância até elas.

## v0.301.0 — Ninguém chamou, mas ele veio

- **A Revanche**, masmorra nova de Igarasselva, fica trancada até vencer o Salão do Comandante e a Masmorra do Mago. O painel diz o que falta.
- **O Olorff volta com duas garrafas** e a sala escurece em volta dele.
- **O Entrosa rouba a luta:** bate na porta, pergunta se pode ir também, risca o nome da barra, escreve o dele, e a sala vira festa. O Olorff fica emburrado do lado da pista.
- Quem já viu a cena vê uma versão curta.
- `PROTOCOL_VERSION` 141: masmorra nova e a cena do roubo.
- `tests/unit/test_entrosa.gd`; `tests/captura_revanche.gd` filma a volta, a luta e o roubo.

## v0.300.0 — Orlof de verdade

- **O Orlof foi redesenhado:** corpo chapado, músculos só no sombreado e a parte de baixo feita de bebida escorrendo, com ondas e respingos.
- **Tiro atravessando:** abre um furo onde a bala entra, espirra do outro lado e se fecha.
- **Os braços dele** agora são jorros que saem do ombro e voltam para o corpo.
- **O Comandante Olorff anda de um jeito fluido**, com passada inteira nas quatro direções.
- A fala do Olorff some da tela quando o Orlof se levanta.
- **Os seis ataques do Entrosa foram refeitos** e ganharam a festa, com pista, globo, banda e mesas. Ele ainda não aparece no jogo.
- `PROTOCOL_VERSION` 140: os golpes do Entrosa mudaram de tamanho e de lugar.
- `tests/unit/test_entrosa.gd` e `tests/unit/test_olorff.gd`.

## v0.299.0 — O Salão do Comandante

- **Comandante Olorff, O Destruidor de Sonhos**, é o primeiro chefe de Igarasselva. A sala parece vazia: doze estátuas de cavaleiro e uma vermelha no centro. Examinar a estátua ou tentar sair faz ela abrir os olhos.
- **Quatro golpes dele:** Bote do Comandante, Mais Uma Saideira, Rolha Estourada e Guarda de Pedra, em que quatro estátuas descem do pedestal e o protegem. Dentro do domínio de um jogador, elas saem do chão. O rastro de cada corte nasce da garrafa.
- **Orlof, o Verdadeiro:** na última dose a bebida sai inteira da garrafa, o comandante volta a ser estátua, o salão fica preto e a bebida se levanta. Tiro passa por ele, e destilado nunca congela. De perto ele sempre toma dano; de longe, só com o corpo denso, depois de um golpe pesado.
- **Três golpes do Orlof:** Dose Dupla, Por Baixo da Mesa e Rodada por Minha Conta.
- A câmera mostra o chefe inteiro, e a estátua fica transparente quando alguém passa por trás.
- A Masmorra do Mago e a Corte do Jokenpô continuam abertas para todos.
- O Entrosa já tem os golpes programados, mas ainda não aparece no jogo.
- `PROTOCOL_VERSION` 139: o chefe leva pose, saltos e alvo do soco pela rede.
- `tests/unit/test_olorff.gd`; `tests/captura_olorff.gd` filma cada golpe.

## v0.298.0 — Os quatro da Igarasselva

- **Vinte missões novas**, cinco para cada um: Taroba, Cachorro Ouvido, Mariapolus e Ratão. A ordem é passiva, especial base, Expansão, personagem na seleção e, por último, a melhoria do especial.
- **Dez brincadeiras que não são só luta** (`scripts/quests/stage_games.gd`): discar no chão, guiar a própria sombra, levar almas em fila, achar pelo ouvido, virar estátua, carregar água, cuidar de três ao mesmo tempo, seguir o copo, passar sem ser visto, pegar penas no granizo e fugir de ratoeira. Quem erra volta um pouco e tenta de novo.
- Quatro clareiras novas e uma seta em volta do jogador quando o objetivo está fora da tela.
- Cachorro Ouvido, Mariapolus e Ratão ganham a missão da Expansão: a aba Poderes não diz mais “Em breve” para eles.
- `PROTOCOL_VERSION` 138: o palco leva o andamento da brincadeira.
- `tests/captura_mata.gd` tira fotos de cada palco.

## v0.297.0 — Três níveis de especial

- **Os personagens fecham de novo.** Só o Personalizável começa livre; os outros voltam a ser ganhos em missão, em todos os aparelhos. Aventuras já começadas continuam, e quem foi ganho de verdade fica.
- **Especial em três níveis:** o Personalizável escolhe uma versão fraca desde o começo, ganha a base na segunda missão do dono e a melhorada na última, depois de liberar o personagem.
- **Sete versões fracas:** Bico de Choro, Robô de Papelão, Cafezinho, Hexu de Ressaca, Só o Sapo, Reza e Mão de Alface.
- **O Hexu luta sempre com a Espada do Inferno**, a da expansão, seja qual for a arma na mão. Vale para a fraca, a base, a melhorada e a sombra da ressaca. O dano por segundo é o da arma coberta.
- **A Mão Leve também rouba o Jokenpô**, na base e na melhorada. A fraca só rouba versões fracas.
- **Taroba, Cachorro Ouvido, Mariapolus e Ratão moram em Igarasselva**, por enquanto. As missões deles ainda não estão no jogo.
- A aba Poderes mostra o nível de cada especial e a missão que falta.
- `tests/unit/test_especiais_fracos.gd`.

## v0.296.0 — Papel que corta

- **O Papel do Jô ficou forte e diferente da postura.** O especial atira papéis, e um a cada cinco explode. Folhas giram em volta dele, cortam quem encosta, rasgam tiros e estouram no fim.
- Os três primeiros golpes que ele leva só pegam papel: a folha que ficou explode, e ele se refaz em outro lugar. Antes era um.
- A postura do Papel usa a espada com alguém por perto e atira papéis sem ninguém. Ela perdeu os −10% de dano.
- `tests/captura_jokenpo.gd` ganhou a cena `papel`.
- `PROTOCOL_VERSION` 136: a rede leva se a postura está de longe.

## v0.295.0 — Instaladores de volta

- Os testes reprovavam desde 28/12 e nenhum instalador saía. Esta versão leva ao celular e ao PC tudo o que entrou na `main` depois da v0.294.0: ligar e desligar melhorias, cartão de recompensa, passada nova, Frajola, jogáveis novos, falas do Bora Bora e SYN Ice.
- Nenhuma criatura dos Arredores nasce a menos de quatro células da porta do Bora Bora. O bar tinha mudado de lugar e ficado perto delas.
- Testes acertados: Horas no Banco, botões do modo canhoto, fala dos chefes e altar.

## v0.294.0 — Jokenpô

- **Movimento e leitura do combate:** a passada acompanha a distância do personagem, e a câmera usa o pixel da tela. Golpes de perto, investidas, projéteis e zonas ganharam rastros e avisos próprios. O Retalho fecha as costuras antes de cortar, e a Dobradura marca a direção de lançamento de cada avião.
- **Tutorial e exploração:** o Mendigo da roda usa a folha do elenco. A fala do palco ganhou espaço, o Bora Bora deixa livre a volta à vila e o minimapa recolhe perto do portal. A geração dos Arredores passa à versão 4.
- **Atlas visual:** PDF e GIFs em `output/pdf/`, com capturas do Godot da caminhada, da corrida, do Retalho e da Dobradura.

- **Rei do Jokenpô**, chefe novo. A cada rodada ele tira pedra, tesoura ou papel, sem repetir, e muda de corpo. Sete ataques: Calçamento, Meteoro, Picote, Retalho, Dobradura, Revoada e, com pouca vida, Tirou os Três. `rei_jokenpo.gd`, `king_art.gd`.
- **Corte do Jokenpô**, masmorra nova em Igarasselva, com quatro inimigos (Rochinha, Tesourinha, Dobradinha e Juizinho) e três variações (Cipoaldo de Pedra, Mutucão de Tesoura e Jacarelho de Papel). O Mago continua na dele.
- Um subchefe de cada mão, um por andar: **Pedregão** rola pela sala e racha o chão, **Tesourão** se parte em duas metades que cortam em diagonal e depois se juntam, **Papelão** vira bola de papel e troca de lugar. `maos_da_corte.gd`.
- **Jô Quempô**, personagem novo. Derrotar o Rei libera ele e as habilidades de uma vez; antes disso, nada dele é emprestado.
- O poder Jokenpô vira Pedra, Tesoura ou Papel por 8 s, e depois fica a postura da mão. Um espaço de arma é da arma comum; o outro, da arma da postura.
- A mão que ganha da do Rei quebra a forma dele e o deixa tonto por 3 s.
- Três materiais do Rei, sons, aprimoramentos do Jô e corpos caídos dos inimigos novos.
- `tests/captura_jokenpo.gd` filma os golpes e joga a luta inteira sozinho.
- Provisórios: vida e atributos do Jô, a passiva Melhor de Três e a vida e o dano do Rei. Faltam o domínio dos dois e as missões do Jô.

## v0.293.0 — A cara de cada um

- **Os sete personagens têm o visual próprio de volta**, agora em 32x32. CLT loiro de óculos escuros, com suspensório e café; Mendigo de gorro furado, barba, saco e garrafinha; Criança de boné para trás e estilingue; Ratão com focinho, rabo, gorro e corrente; Taroba de capuz, chifres e cajado; Cachorro Ouvido de juba, focinho e rabo; Mariapolus de véu, barbatanas e cálice. O Modelo 02 tinha deixado os sete genéricos.
- Os retratos e o desenho grande do Ratão são os de antes.
- Hora Extra, a ligação, o cansaço, a ressaca do Hexu, a Invocação e os três que aparecem como moradores usam o mesmo desenho.
- A cor da roupa troca de novo as peças certas de cada um (`own_cloth` e `portrait_keep`, em `data/lineages.json`).
- `tools/sprites/modelo02/herois.py` desenha os sete; `gerar.py` não mexe mais neles.

## v0.292.0 — Começo com luta e Guia

- **Bom Dia, Vila.** Quem sai da casa da Tia Branca pela primeira vez já cai numa luta contra gosmas na praça, desenhada na cor da região. No meio dela, Seu Toin manda abrir a bolsa e equipar um especial, que vale também fora da luta, e depois usar. Saiu a caminhada pelas três passagens e pelos quatro vizinhos.
- Sem nenhum poder liberado, ou com um personagem fixo, a luta pula a parte da bolsa. A aula do primeiro poder ganho em missão continua como era.
- **A Primeira Latinha.** Zé Latinha pede ajuda, e a Pitú é bebida no meio da briga. Ela volta para a bolsa no fim. Basta achar mais uma bebida depois, em vez de duas.
- **Pé na Estrada.** Depois das três gosmas, a Gosmona espera no meio da trilha. Ela cai e vira três.
- O botão que a dica pede pulsa: Bolsa, Poder e bebida.
- **Quem tem missão aparece de longe.** Exclamação dourada sobre a missão atual e interrogação azul em quem tem outra, verde quando é só entregar. Vale na vila, nos arredores, na porta de quem está dentro de casa e dentro do bar. `quest_sign.gd`, `quest_marks.gd`.
- Uma seta dourada em volta do jogador aponta para a missão atual enquanto ela está longe.
- No minimapa e no mapa, os mesmos sinais, com uma moldura que pulsa na missão atual.
- **Guia**, no menu: oito páginas curtas sobre poderes, luta, domínio, armas, bebidas, forja, missões e masmorras. Textos em `data/guide.json`.
- Fichas no meio dessas missões seguem da etapa equivalente. O formato do save não muda.
- `PROTOCOL_VERSION` 131: missões, palcos e a troca de poder dentro do palco.
- Testes: `test_missoes.gd`, `test_village.gd`, `test_drinks.gd`, `test_minimap.gd`. Fotos: `tests/captura_comeco.tscn`; chão da praça: `tests/captura_praca.tscn`.
- Limitações: falta conferir em celular de verdade.

## v0.291.0 — Peste Negra

- **Ratão, Peste Negra.** A luta passa para dentro de um queijo gigante, com mofos no chão e na parede.
- **Rodinha de ratos:** quatro ratos giram em volta do dono desde o começo. Cada golpe que ele levaria derruba um rato no lugar dele. Quando ele ataca, os ratos avançam no mesmo inimigo e o deixam doente. Os que caem voltam um por vez, a cada 10 s.
- **Rodízio:** dentro do domínio, o Poder traz a cada 10 s o do próximo personagem, na versão da Expansão dele e com 70% da força: Mendigo com os robôs, Lobisomem com a matilha, Mariapolus com serafins e a coluna de luz, Hexu como demônio e a chuva de espadas, Criança com a mãe gigante, e CLT com o DEMITIDO. Não deixa ressaca nem fadiga.
- **Ratoeira**, aos 15 e 45 s: um queijo infectado com barra de vida. Todo inimigo larga o dono e vai morder de perto, até quem luta de longe. Quando o queijo acaba, ela desarma em quem estiver em volta.
- **Enxurrada**, aos 30 s: a onda de ratos arrasta todos até a parede. Chefe não é arrastado.
- **Carroça da Peste**, no fim: chega aos 56 s, e o coletor de máscara puxa com a corrente todo inimigo comum e elite doente. Chefe e mini chefe ficam.
- A peste passa de perto, tira 1% da vida atual por segundo e piora a cada 10 s. Quem morre doente estoura e passa para até dois vizinhos.
- Enquanto as habilidades estão liberadas, a Peste Negra abre sem missão.
- `PROTOCOL_VERSION` 130: a rede leva os ratos, a peste, a vez do Rodízio, a Ratoeira, a Enxurrada e a Carroça. O formato do save não muda.
- Os testes dos domínios novos não dependem mais das caixas e pedras sorteadas na sala.
- Testes: `test_plague.gd`. Quadros: `tests/captura_cena.tscn` com `--luta` e `--poder`. Regras em `docs/design/DOMINIOS.md`.
- Limitações: números provisórios; falta conferir em celular e com dois aparelhos.

## v0.290.0 — O Bicho Vai Pegar e Juízo Final

- **Cachorro Ouvido, O Bicho Vai Pegar.** Clareira de mata com a lua vermelha numa poça. Cinco lobos lutam junto. A cada 8 s o rugido faz os inimigos fugirem por 3 s e deixa todos marcados por 8 s: marcado recebe 20% mais dano. Chefe não foge, só anda mais devagar.
- O dono vira Lobisomem (a garra faz sangrar), Gorila (a pancada treme o chão) e Sapo Musculoso (a língua puxa e ele soca), 10 s cada, duas voltas. No fim, o Lobo da Lua morde a sala inteira.
- **Mariapolus, Juízo Final.** Templo de mármore rachado, com três serafins. A cada 8 s toca uma trombeta: granizo, fogo do céu, água amarga, escuridão, gafanhotos, trovão e o Juízo.
- A cada 10 s o grupo recupera um coração e quem caiu volta com um. A cura que sobra vira escudo dourado, até 2 pontos por pessoa.
- Os dois usam a mesma cena de entrada e de saída dos outros domínios.
- Enquanto as habilidades estão liberadas, os dois abrem sem missão.
- `PROTOCOL_VERSION` 129: a rede leva os lobos, os serafins, a forma e as trombetas. O formato do save não muda.
- O roteiro de teste da música não depende mais da sorte: o herói parado não cai no chefe.
- Testes: `test_new_domains.gd`. Quadros: `tests/captura_cena.tscn` com `--luta`. Regras em `docs/design/DOMINIOS.md`.
- Limitações: números provisórios; falta conferir em celular e com dois aparelhos.

## v0.289.0 — Os domínios do Renato e do Mago

- Os dois chefes abrem o próprio domínio, uma vez por luta: com 25% da vida ou em resposta ao domínio de um jogador. O jogador pode disputar, e o chefe que perde fica 5 segundos tonto.
- Renato, Reino da Fumaça: Os Finados, Foice do Compadre, Roda do Beque, Chuva de Bitucas, Brisa Pesada e Última Tragada.
- Mago, Drop Infinito: Zero ou Um, Desfile dos Manequins, Provador, Cascata de Código e Buraco do Zero.
- Todo golpe avisa antes e tem um jeito de escapar. Com o domínio aberto o chefe recebe metade do dano, e usar a fraqueza dele libera o dano cheio por 4 segundos.
- Correção: o jogo do amigo não acusa mais erro quando o anfitrião sai no meio do feixe do Mago.
- `PROTOCOL_VERSION` 128: o estado do domínio na rede leva o do chefe. O save não muda.
- Testes: `test_boss_domain.gd` e `tests/dominio_chefe_rede.tscn`, com dois jogos ligados. Fotos: `tests/captura_dominio_chefe.tscn`. Tabela em `docs/design/DOMINIOS.md`.
- Limitações: números provisórios; falta conferir em celular e com dois aparelhos.

## v0.288.0 — Melhorias dos especiais

- Depois de ganhar o especial, uma missão nova e opcional melhora ele. Já dá para fazer a do Mendigo, Revisão dos 10 Mil, e a da Criança, Choro Profissional.
- Ferro-Velho (Mendigo): cada inimigo derrubado vira peça em volta do robô, com mais 10% de dano, até 5, e no fim as peças voam.
- Birra (Criança): se o crítico derruba, ela chora de novo, até três vezes, e a onda do choro quebra os tiros dos inimigos.
- As melhorias do Taroba, do Cachorro Ouvido, da Mariapolus e do Ratão estão prontas e testadas, e entram com as missões que dão o especial de cada um.
- O Hexu passa de 10 para 5 s. A Mão Leve agora sorteia o poder e, se um aliado ativar o dele até 1 s antes ou depois, repete o do aliado.
- Lobisomem, Gorila e Sapo ganharam desenhos novos, mais grotescos.
- "Agora não" numa missão de melhoria deixa passar as outras missões da mesma pessoa.
- O estado do jogador na rede leva a melhoria, as peças, a sombra do Hexu e a escolha do Ratão: `PROTOCOL_VERSION` 127. O formato do save não muda.
- Testes: `test_melhorias.gd`, `test_powers.gd` e `test_missoes.gd`. Fotos: `tests/captura_melhorias.tscn`. Regras em `docs/design/HABILIDADES.md` §4.1.
- Limitações: números provisórios; falta conferir em celular e com dois aparelhos.

## v0.287.0 — O turno do CLT

- Salário Mínimo, Esforço Máximo ganhou o cenário Call Center 17h59: carpete azul, corredor laranja, pôr do sol nas janelas e um placar grande que vira 18:00 no fim.
- Quatro habilidades novas no domínio: o Poder chama um estagiário por 5 s (até dois juntos), o Boleto Vencido (triplo quando sobra um inimigo só), o Café da Firma e a Rescisão Geral no fim. A Demissão em Massa continua igual.
- Missão nova do CLT, Horas no Banco, para quem já tem a Hora Extra: libera o Banco de Horas, que dá mais 1 s por inimigo vencido, até 10 s.
- As pedras de dentro da sala, que o carpete escondia, agora aparecem como arquivos de aço.
- O estado do domínio leva estagiários, papéis, boletos e café: `PROTOCOL_VERSION` 126. O formato do save não muda.
- Testes: `test_office.gd` e `test_missoes.gd`. Fotos: `tests/captura_escritorio.tscn`.
- Limitações: números provisórios; falta conferir em celular e com dois aparelhos.

## v0.286.0 — Mobs que anunciam os chefes

- 26 criaturas novas. Cada masmorra ganhou as que fazem, em miniatura, um golpe que o chefe dela já tem: quem aprende a escapar delas chega pronto na sala dele.
- A última de cada grupo entrega a fraqueza do chefe: quando cai, deixa o elemento no chão, e quem pisa bate com ele por 15 segundos. Vale para o grupo todo.
- Na Masmorra do Mago, os números da marca 01: Zero, Um e Zero Um, mais o Moletom de Barro. Zero e Um entram no lugar de Zerildo e Umbelino.
- Aparecem junto com as criaturas de antes. O primeiro andar mostra só duas delas, e a da fraqueza fica perto do fim.
- No Cofre Rachado, uma onda com as cinco chega primeiro, e o Guardião só entra depois dela.
- Uma formação nova em cada masmorra, na última onda: Roda do Renato, Penteadeira da Rita, Encomenda da Malucaca, Coleção 01 e Som na Calçada.
- `PROTOCOL_VERSION` 125: o estado do jogador na rede leva `lent`, o elemento que ele pegou do chão. O save não muda.
- Testes: `test_mobs_chefes.gd`. Fotos: `tests/captura_mobs_chefes.tscn`. Tabela em `docs/design/INIMIGOS.md`.
- Limitações: vida, dano e intervalos provisórios; subchefes e regiões fechadas ainda sem os deles; falta conferir em celular e com dois aparelhos.

## v0.285.0 — A cena dos domínios

- Os quatro domínios (Mendigo, Taroba, Criança e CLT) entram com a mesma cena: a sala escurece na cor do domínio, uma faixa atravessa a tela com o nome do personagem e o do domínio, o personagem cresce e o cenário novo abre em círculo a partir dele. No fim, o círculo fecha.
- A entrada continua com 2 segundos. A fala do Taroba e a espada dele ficam.
- A faixa vai para baixo quando o personagem está no alto da tela.
- O CLT cresce com a aparência do jogador. A folha antiga, da gravata, e o carpete que desenrolava saíram.
- A cena fica em `scripts/ui/domain_scene.gd` e serve para os próximos domínios. Só o desenho mudou: a rede e o save são os mesmos.
- Testes: `test_domain_scene.gd`. Quadros: `tests/captura_cena.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.284.0 — Katanas das bebidas

- 11 katanas, uma para cada bebida: Pitú, Itaipava, Jureminha, Famosinha, Matuta e as seis Slovas. Cada uma tem desenho, elemento e efeito próprios.
- Com a bebida dela fazendo efeito, a katana desperta: o efeito cresce e a lâmina brilha.
- Fabricadas na ferraria da vila inicial, do nível 2 ao 7 de ferreiro, com minério, moedas e garrafas da própria bebida. Não se compram nem saem de baú.
- Traços novos de golpe corpo a corpo: chance de queimar, faísca em cadeia, espuma no fim da sequência, vida ou escudo a cada tantos acertos, escudo por vitória e inimigo mais fraco.
- `PROTOCOL_VERSION` 124: os efeitos ativos levam o rótulo da bebida (`seal`). O formato do save não muda.
- Testes: `test_katanas.gd`. Fotos: `tests/captura_katanas.tscn`. Tabela em `docs/design/BEBIDAS.md`.
- Limitações: números provisórios; falta conferir em celular e com dois aparelhos.

## v0.283.0 — A mira segue o inimigo

- Com arma de tiro, apertar o ataque prende a mira num inimigo. A arma e o corpo apontam para ele, e quatro cantos vermelhos o cercam. A mira o acompanha enquanto ele anda.
- Só a mira segue: o tiro sai na direção dela naquele instante e voa reto. As armas que já perseguiam por efeito próprio continuam iguais.
- Os tiros seguintes vão no mesmo inimigo, mesmo com outro mais perto. A mira solta quando ele cai, sai do alcance ou some atrás de uma parede, ou 1,5 segundo depois do último tiro.
- Tocar num inimigo passa a mira para ele. Carregar o tiro também prende a mira. O ataque continua manual, e as armas de perto não mudam.
- A habilidade da arma usa quem está na mira quando ninguém foi escolhido.
- O estado do jogador na rede leva `aim`, o inimigo na mira. `PROTOCOL_VERSION` 123. O save não muda.
- Testes: `test_aim.gd`. Fotos: `tests/captura_mira.tscn`.
- Limitações: falta conferir no celular e com dois aparelhos.

## v0.282.0 — O nome escolhe a família

- Quem cria um personagem com um nome parecido com o de uma das 20 famílias já nasce nela, sem sorteio: Júlio e Juliana são Julius, Rômulo é Romulus, Tavares é Tavaroz. Vale também para as lendárias.
- Acentos, maiúsculas, números e grafias do mesmo som não atrapalham: Matheus e Mateus, Souza e Sousa, Karla e Carla.
- Em nome composto, vale a primeira palavra que lembra uma família.
- Os outros nomes continuam no sorteio, com as mesmas chances. O resto da identidade não muda com a regra.
- A cerimônia diz "veio do seu nome" no lugar da porcentagem, e a tela Chances explica a regra.
- Quem decide é o anfitrião, então vale para todos os que entram na sala. Personagens que já existem não mudam.
- A lista de nomes fica em `names`, em `data/families.json`. `Ritual.TABLE` passa a `v3`, e a `v2` foi guardada em `data/ritual_tables.json`.
- `PROTOCOL_VERSION` 122: os aparelhos precisam da mesma versão. O save não muda.
- Testes: `test_family_names.gd`.

## v0.281.0 — Bonecos novos e inimigos que ficam no chão

- Todos os personagens com o desenho do Modelo 02: heróis, amigos, moradores, fregueses do salão, humanoides das masmorras e os chefes que são gente. O dobro dos pixels no mesmo tamanho de antes.
- Roupas do Ateliê, aparência do Personalizável, armaduras e o corpo de quem cai foram refeitos para o corpo novo. A escolha de cada um continua valendo.
- Júlio tem o visual que a pessoa escolheu, em todo lugar em que aparece. Fica em `AMIGOS_FIXOS`, no gerador, para nenhuma troca passar por cima.
- Inimigo derrotado fica caído no chão, cinza escuro e com X nos olhos, até sair do andar ou renascer. Não bloqueia o caminho nem os golpes, e fica embaixo dos vivos. No máximo 40 corpos por vez.
- Minichefes do tamanho dos outros, com contorno dourado: Golem de Calçada, Seu Neblino, Dona Trançuda, Gorilson e Seu Bugio. Os 20 humanoides também diminuíram.
- O corpo deles que leva golpe passou a 8. `strike`, novo em `data/enemies.json`, guarda a largura das investidas, que não mudou.
- Continuam com o desenho de antes: Golem, Gorilson, Seu Bugio, Obelisco, Guardião das Rachaduras, bichos, bonecos de treino, transformações, a mãe da Criança e as ilustrações.
- `data/armor_fit.json` saiu: as peças já nascem no lugar certo.
- `PROTOCOL_VERSION` 121: o tamanho do corpo dos inimigos mudou, então os aparelhos precisam da mesma versão. O save não muda.
- Testes: `test_corpses.gd` e `test_enemies.gd`. Fotos: `tests/captura_elenco.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.280.0 — Queimadura, veneno, asfixia e o gasto de cada arma

- Os golpes das criaturas podem deixar um efeito, conforme quem bate: fogo e eletricidade queimam, gosma e picada envenenam, fumaça e cabelo tiram o ar. Golpe pesado de chefe deixa sempre.
- Cada efeito tem um jeito de sair: esquivar apaga o fogo, beber um elixir cura o veneno e se afastar devolve o ar. A dica aparece ao lado dos corações, que ficam verdes com veneno.
- O dano contínuo não é golpe: cada mordida tira meio coração.
- O veneno e a falta de ar passam pelo escudo. Nenhum efeito derruba sozinho: sempre sobra meio coração.
- A chance é de 25% na Cerveja, 35% no Chicletinho e 45% no Destilado, em `data/ailments.json`.
- A tela mostra quanto a arma da mão gasta de Alcoolismo por ataque, em vermelho quando já não dá para atacar. O cartão da arma no chão ou do baú mostra o gasto dela, com seta verde quando gasta menos que a da mão e vermelha quando gasta mais. A caixinha de troca e a loja também mostram.
- `PROTOCOL_VERSION` 120: os efeitos de cada jogador vão no estado do combate, em um número só. O formato do save não muda.
- Testes: `test_ailments.gd`. Fotos: `tests/captura_efeitos.tscn`.
- Limitações: os números vêm de simulação. A briga da abertura, a sala de treino e os palcos das missões não deixam efeitos.

## v0.279.0 — Inimigos que machucam e chefes que dão medo

- Todo golpe de criatura tira pelo menos um coração, até na Cerveja. Antes o comum era meio coração. Quem bate forte tira de um e meio a dois.
- Nenhum golpe sozinho leva mais de 70% da vida e do escudo cheios: quem está inteiro sempre pode reagir. O dano por nível da criatura cresce 10%, e não mais 20%, porque a base subiu.
- Bater sem parar não trava mais ninguém: depois de um atordoamento, a criatura aguenta firme por 2 s, e um chefe não perde o ataque que já armou.
- Chefe que apanha demais de perto revida com a pancada ("Sai de perto!"), sem esperar a recarga, mas sempre com aviso. De longe, ele esquenta metade.
- Cada chefe ganhou, em todas as dificuldades, um golpe pesado com aviso longo que passa metade do dano pelo escudo: baforada do Renato, marretada da Rita, cacho gigante da Malucaca e feixes cruzados do Mago.
- Depois da pancada e dos golpes pesados o chefe fica aberto e leva 50% a mais: é a hora de bater. O Guardião fica tonto por mais tempo ao bater na parede.
- Chefes com mais vida: 1,3 na Cerveja, 1,7 no Chicletinho e 2,3 no Destilado. A Cerveja deixa de enfraquecer as criaturas; o aviso continua mais longo que nas outras.
- Armadilhas e perigos das salas machucam mais. Os bichinhos aguentam como antes.
- Nenhuma redução deixa um golpe tirar menos de 1 escudo (`hit_min` em `balance.json`): vale para criaturas, chefes, tiros e perigos das salas, em todas as dificuldades. Bloquear, esquivar e os poderes que anulam o golpe continuam valendo.
- Na briga da abertura cada golpe também tira 1 escudo; o resto dela não mudou.
- A Gosma do Giz, da missão da Criança, bate como as outras gosmas. Nos palcos das missões ninguém cai: quem zera a vida levanta na hora.
- `PROTOCOL_VERSION` 119, a mesma em todos os aparelhos. O formato do save não muda.
- Testes: `test_perigo.gd`. `tests/medir_perigo.tscn` joga a mesma luta com um herói que só avança e outro que desvia, sozinho ou com `--grupo=5`.
- Medida com punhos, nível 5, sem elixir e sem perk, contra o Renato: quem só avança perdeu todas as lutas, com 1, 3 e 5 jogadores. Quem desvia venceu todas na Cerveja; no Destilado, 1 de 4 sozinho e 3 de 4 em grupo.
- Limitações: os números vêm de simulação e ainda pedem jogo de verdade, principalmente em grupo.

## v0.278.0 — Caixa menor na fala dos chefes

- A caixa roxa da fala dos chefes encolhe até o tamanho do texto: letra média, chifres e placa do nome menores e no máximo duas linhas, no lugar de três.
- `PROTOCOL_VERSION` 118 acompanha a versão. O save e as mensagens da rede não mudam.
- Teste: `test_boss_speech_stays_small`, em `test_expeditions.gd`.

## v0.277.0 — Missões do Mendigo, da Criança e do CLT

- As 12 missões pessoais do Personalizável: passiva, especial, Expansão de Domínio e personagem na seleção, nessa ordem, para cada um dos três.
- Os poderes emprestados (`Unlocks.LENDING`) continuam ligados nesta versão, para o teste com os amigos.
- `PROTOCOL_VERSION` 117, a mesma em todos os aparelhos: há pedidos novos, `quests.rescue` e `quests.curve`, e as lutas de missão no estado do combate. O formato do save não muda.

### CLT

- O CLT mora na vila inicial, ao lado do terminal, com ícone próprio no minimapa. A primeira conversa já é o encontro.
- Quatro missões: Cobrir Cinco Minutinhos (passiva), Só Mais Uma Coisinha (especial), O Turno Que Não Acaba (domínio) e Meu Primeiro Dia de Folga (personagem jogável).
- A primeira e a última são conversas. Na primeira, Seu Toin e Nalva fazem os pedidos no balcão.
- Na segunda, a Hora Extra é usada nos três bonecos de treino, e depois dá para sentir a Fadiga.
- Na terceira, o relógio fica parado em 17h59 até alguém ser demitido. Enquanto o jogo espera o carimbo, os inimigos ficam com 1 de vida em vez de cair.
- Testes: `test_missoes.gd`. Fotos: `tests/captura_clt.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos.

### Criança

- A Criança mora na vila inicial, abaixo da praça, com ícone próprio no minimapa. A primeira conversa já é o encontro.
- Quatro missões: O Giz Que Ninguém Pegou (passiva), Devolve Meu Giz (especial), Mexeram no Meu Desenho (domínio) e Um Desenho Pra Levar (personagem jogável).
- Na primeira, três rabiscos vermelhos aparecem ao longo da trilha dos arredores e levam até a gosma que engoliu o giz. O lugar muda com o mapa, mas fica sempre na trilha.
- Choro novo: empurra quem está perto e, por 5 s, dá 20% de movimento e 15% de velocidade de ataque. O próximo ataque que acertar é crítico garantido. Errar não gasta, e a velocidade continua depois do crítico. Os 40% de chance de crítico saíram.
- Os ratos do Mendigo ganharam som ao apanhar.
- Testes: `test_missoes.gd` e `test_powers.gd`. Fotos: `tests/captura_crianca.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos.

### Mendigo

- O Mendigo está preso na sala de descanso do último andar das Ruínas da Fumaça, antes do Renato. Solto, passa a morar ao lado da ferraria, com ícone próprio no minimapa.
- Quatro missões: O Robô Que Só Dá Ré (passiva), Só Estacionar (especial), Mexeram na Minha Marmita (domínio) e Feijão Pra Dois (personagem jogável).
- A primeira usa o minigame da forja com o alvo fora do meio, para entortar a espada velha do Ferreiro.
- As duas lutas são palcos (`data/stages.json`): o grupo vai junto, a ficha fica guardada, ninguém cai, e o poder da missão é emprestado só ali.
- Com Feijão com Farinha aberto, o Robô de Lixo dispara um míssil na metade da transformação e outro no fim. A explosão empurra e queima 2% da vida máxima, ao todo, em 3 s.
- Robô de Lixo mais fraco: 7 s em vez de 10 s, +75% de vida em vez de +300%, +100% de dano em vez de +150%, e agora anda 20% e bate 25% mais devagar.
- Testes: `test_missoes.gd`. Fotos: `tests/captura_mendigo.tscn`. Regras: `docs/design/MISSOES.md`.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.276.0 — Começar sem bebidas

- Aventura nova começa com os cinco espaços vazios e sem ingredientes. As antigas não perdem nada.
- Missão *A Primeira Latinha*: Zé Latinha, morador novo, dá uma Pitú e ensina a beber e a procurar mais.
- Missão *A Caixa de Cachaça*: Damião, morador novo, pede a caixa esquecida no terminal, dá Jureminha e explica o que cada tipo de bebida faz.
- Barris, caixotes e isopores com bebida surgem na vila e nas trilhas. Há também barris dentro de três casas, chance nas caixas das masmorras e uma bebida em cada baú. Pitú, Itaipava e Slova são as mais fáceis.
- No cooperativo, cada jogador abre a própria parte.
- Todo gole cura um pouco na hora; as bebidas de vida curam mais, e as de escudo e bloqueio repõem a barra de escudo. O ganho de Alcoolismo é o mesmo.
- A bebida achada, comprada ou ganha vai direto para um espaço livre. Ao beber, o aviso mostra o efeito.
- O objetivo na tela não perde mais a última linha.
- `PROTOCOL_VERSION` 116, a mesma em todos os aparelhos: `alchemy.search` e o objeto `bebida` no mapa. O formato do save não muda.
- Tabela e números em `docs/design/BEBIDAS.md`. Testes novos em `tests/unit/test_drinks.gd`. Falta testar no celular e em dois aparelhos.

## v0.275.0 — Fechar sem perder nada e avisos pequenos

- Fechar o jogo no X da janela, no Alt+F4 ou em Fechar jogo, no menu, pergunta antes só quando há algo a perder: progresso depois do último salvamento, ou uma expedição em curso. Com tudo salvo, fecha direto.
- A caixa oferece Continuar, que volta ao jogo, e Salvar e sair. Se não der para salvar, dá para tentar de novo ou sair assim mesmo. Sozinho, o jogo para enquanto ela está aberta.
- Andar e deixar o tempo passar não contam como progresso, mas continuam gravados ao sair. O treino também não conta.
- Na sala de um amigo, quem grava é o anfitrião: a pergunta só aparece no meio de uma expedição ou se ele não responder.
- No título, Esc fecha direto: ali não há campanha aberta.
- O save e as mensagens da rede não mudam. `PROTOCOL_VERSION` 115 acompanha a versão.
- Testes: `test_menu.gd` e `tests/saidas.tscn`, papéis `solo` e `fechar`.
- Limitações: falta conferir com dois aparelhos.

Avisos pequenos, embaixo:

- Os avisos durante o jogo saem do meio da tela e ficam no canto de baixo, numa faixa escura e fina, com letra média. No celular, ao lado do analógico. Não encostam nos botões nem na fala do chefe. Com uma conversa ou outra tela aberta, vão para o alto.
- Arma no chão: cartão de duas linhas com o nome na cor da raridade, o dano com seta de melhor ou pior que a da mão e o desenho da que fica no chão.
- "Se sair daqui, ela se perde" aparece só na primeira arma largada de cada visita ao mapa. Outros avisos ficaram mais curtos.
- O objetivo e o Alcoolismo, à esquerda, não ficam mais tampados pelos avisos.
- "Tamanho dos alertas" continua com três tamanhos, todos menores que antes. As conversas seguem na caixa de cordel.
- Testes: `test_notes_stay_out_of_the_way` e `test_weapon_card_is_short`, em `test_menu.gd`. Fotos: `tests/captura_avisos.tscn`.

## v0.274.0 — Os apagões da abertura

- Primeiro apagão: tocar na Slovan faz o bar inteiro erguer o copo, virar e sentir o efeito. Tavares e Rafael brindam com água.
- Todo apagão: a vista embaça, a tela escurece devagar, fica um segundo no escuro e volta.
- Os outros apagões só vêm depois de falar com duas pessoas diferentes. Repetir a pessoa não conta, a sinuca vale como falar com Nicolas, e a conversa que já está aberta quando se acorda também não conta.
- No bar aparece o objetivo da vez.
- `prologue.blackout` recebe `met`, com as duas pessoas, no lugar de `who`.
- `PROTOCOL_VERSION` 114: os aparelhos precisam da mesma versão. O save não muda.
- Testes: `test_prologue.gd` e os roteiros de `prologo.tscn`.
- Limitações: falta conferir em celular de verdade.

## v0.273.0 — Expansões de Domínio livres para o teste

- O Personalizável escolhe na aba Poderes as Expansões de Domínio que já existem: Mendigo, Taroba, Criança e CLT. Vale para o anfitrião e para os amigos.
- Enquanto durar o empréstimo, o domínio funciona em qualquer nível, e não só a partir do 10. A barra carrega como antes.
- É a mesma chave dos poderes emprestados, `Unlocks.LENDING`. Nada é gravado como recompensa, e tudo sai junto quando ela for desligada.
- O Mestre das Expansões continua ensinando no nível 30 quem só tem o domínio emprestado.
- `PROTOCOL_VERSION` 113: os aparelhos precisam da mesma versão. O save não muda.
- Testes: `test_lending.gd`, com três jogadores.
- Limitações: personagens fixos de aventuras antigas continuam precisando da prova. O domínio no nível 1 ainda não foi equilibrado.

## v0.272.0 — Cooperativo para até 5 jogadores

- A sala aceita até quatro amigos, além de quem a abriu. A busca no Wi-Fi mostra vaga até ela encher, e o endereço continua na tela do salão enquanto couber mais alguém.
- Todos sabem quem está na sala: o anfitrião manda `room` a cada entrada e saída. O texto do salão mostra os nomes e quantos já entraram.
- Cada amigo continua com a própria lista de personagens liberados.
- Salão: cada amigo chega pelo portal e tem o próprio lugar. O perfil passa por todos, um por toque.
- No mapa, do terceiro em diante, cada um chega ao lado da entrada, e os nomes sobem um degrau em vez de se cobrir.
- Os avisos de saída dizem o nome de todos os que saem ou voltam junto.
- A conexão que o anfitrião vê é a pior entre os amigos. O tempo de jogo conta para todos.
- Lutas muito cheias: perigos, tiros e outras peças do combate podem seguir em outro pacote. Com 5 jogadores e 52 criaturas, um pacote chegava a 1564 bytes; agora nenhum passa de 1300.
- Várias trocas ao mesmo tempo na vila, uma por pessoa. O botão chama quem está mais perto, ou quem já convidou, e o pedido leva `with`. Quem já está trocando não recebe convite.
- O espectador escolhe quem acompanhar em "Ver outro" ou na tecla 5. Se essa pessoa cair, ele passa para outra.
- Quem ajuda levanta o caído mais perto, e não o primeiro da lista.
- Os golpes de área dos chefes passam por todo o grupo, e não só por dois.
- Masmorras com a conta própria de 5 jogadores em `data/dungeon_scaling.json`. Os números de 1 a 4 não mudaram.
- `PROTOCOL_VERSION` 112, a mesma em todos os aparelhos: `room`, `trade.open {with}`, `combat.watch` e `watch` no estado de quem caiu. O formato do save não muda.
- Testes: `test_network.gd`, `test_group_screen.gd` e `tests/grupo.tscn`, que liga cinco jogos no mesmo computador. Fotos: `tests/captura_grupo.tscn`.
- Testes: `test_group_rewards.gd` (convite, votação, prêmio e golpes com cinco), `test_player_trade.gd` e `test_downed.gd`. `tests/grupo.tscn -- --amigos=1` mede a dupla, para comparar.
- Medida em um PC só, com todos os jogos ligados nele e 52 criaturas: o quadro do anfitrião fica perto de 20 ms com 2 jogadores e de 29 ms com 5, e o envio passa de 108 para 440 kB/s. Isso não substitui celulares.
- Limitações: os números de 5 jogadores são provisórios, e os de 3 e 4 ainda não foram jogados. Falta conferir com aparelhos reais.

## v0.271.0 — Poderes de volta, por enquanto

- O Personalizável volta a começar com a passiva e o especial da linhagem e troca por qualquer outro na aba Poderes, no salão ou na vila. Aventuras criadas sem poderes desde a v0.269.0 recebem os da linhagem ao abrir.
- É um empréstimo até as missões ficarem prontas: nada é gravado como recompensa. Para retirar, basta `Unlocks.LENDING := false`.
- A Expansão de Domínio não é emprestada: vem da prova do Mestre das Expansões, no nível 30, com o especial que estiver em uso.
- Os outros personagens continuam com cadeado.
- `PROTOCOL_VERSION` 111: o anfitrião confere os poderes, então os dois aparelhos precisam da mesma versão. O save não muda.
- Testes: `test_lending.gd`. Regras: `docs/design/DESBLOQUEIOS.md`.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.270.0 — A abertura da aventura

- Nova aventura mostra os personagens na ordem do roteiro. Só o Personalizável começa livre; os outros têm cadeado e a ficha do que fazem.
- A história começa no quarto: guarda-roupa, patinho, três quadros e o grupo Os daocu no celular. As três respostas levam ao mesmo encontro.
- O Uber chega na porta, e o close mostra a roupa escolhida, com a rua passando e as falas embaixo.
- Na frente do Bora Bora, Júlio leva um golpe e cai no meio da roda. Dá para ajudar, com o tutorial de combate e o botão de pular, ou pegar Júlio e correr para dentro.
- No bar: conversas com a galera, a Slovan, a sinuca com Nicolas e os apagões. O amigo de cada apagão nunca é o anterior.
- Três batidas no escuro e o despertar na casa da Tia Branca. A classe se escolhe ao sair da casa.
- Pular abertura, no menu, leva direto à casa da Tia Branca. Fechar o jogo no meio continua do mesmo passo.
- Dona Zefinha agora se chama Tia Branca em todo o jogo. Os ids não mudam.
- O formato do save não muda: a chave nova, `journal.prologue`, é opcional, e campanhas antigas não passam pela abertura.
- `PROTOCOL_VERSION` 110: há pedidos novos, `prologue.*`, então os dois aparelhos precisam da mesma versão.
- Testes: `test_prologue.gd` e `tests/prologo.tscn`, que joga a abertura inteira. Regras: `docs/design/ABERTURA.md`.
- Limitações: a abertura é de uma pessoa só; quem entra na sala de um amigo faz o ritual de sempre. Falta a primeira missão com a Tia Branca e conferir em celular.

## v0.269.0 — Desbloqueio de personagens e poderes

- Aventura nova começa só com o Personalizável, no combate básico. Os outros personagens aparecem bloqueados até a quarta missão pessoal.
- Quatro recompensas por personagem, em ordem e uma vez só: passiva, especial, Expansão de Domínio e personagem jogável. Encontrar alguém não dá recompensa. As missões em si vêm depois.
- Aba Poderes na bolsa, com três espaços. O primeiro desbloqueio de um espaço vazio se equipa sozinho. O domínio continua acompanhando o especial.
- A Mistura de Deuses saiu: usar o especial de outro personagem não deixa mais a vida em 1 coração. Personagens antigos voltam à vida normal.
- No primeiro poder, a bolsa pulsa e a aba mostra onde trocar. Depois disso, só um aviso.
- `SAVE_SCHEMA_VERSION` 4: saves antigos mantêm personagens, poderes e domínios, e cada ficha ganha uma cópia `.antes_dos_desbloqueios`. Uma ficha nova não abre em versões anteriores.
- `PROTOCOL_VERSION` 109: os dois aparelhos precisam da mesma versão.
- Testes: `test_unlocks.gd`. Fotos: `tests/captura_poderes.tscn`. Regras: `docs/design/DESBLOQUEIOS.md`.
- Painel de teste escondido, só no editor e nos pacotes `Android teste` e `Windows teste`: libera tudo, ajusta nível, armas, elixires, poderes e recargas, mede o dano e gera mobs no ponto tocado. A sessão não grava nada. Ver `docs/design/PAINEL_DEV.md`. Testes: `test_dev_panel.gd`. Fotos: `tests/captura_dev.tscn`.
- Limitações: ainda não há missão que entregue as recompensas 1, 2 e 4. Falta conferir em celular e com dois aparelhos.

## v0.268.0 — Trocar os punhos, cartas sem susto e letra mais fácil de ler

- Corrigido: com os punhos na mão e duas armas, o jogo recusava a arma do chão. Agora ela vai para a mão no lugar dos punhos, e a arma que estava solta na bolsa fica no chão, só para o dono. Vale também para o Lutador, a partir da segunda arma.
- Corrigido: escolher a segunda arma na troca rápida deixava os punhos presos no outro espaço. Agora as duas armas ficam prontas para alternar. O Lutador continua com os punhos se quiser.
- Guardar, no menu Armas e na Forja do salão, tira os punhos do espaço mesmo com uma arma só. Para voltar a eles, segure o botão Arma ou use a mesma tela.
- Corrigido: a carta de elixir era escolhida sozinha. No teclado, Espaço esquiva e também confirmava a carta em foco; no celular, o dedo que atacava caía em cima da terceira. Agora as cartas chegam uma a uma, e só vale um aperto novo, depois de 1,2 segundo e com as mãos paradas por 0,4 segundo.
- No controle, o botão de usar escolhe a carta em foco. Antes não havia como confirmar.
- A letra do jogo ganhou g, j, p, q e y com a perna abaixo da linha, e a cor de cada texto sai inteira, sem escurecer.
- Os textos pequenos passam a uma letra 50% maior onde ela cabe: cartas, perks, bolsa, ferraria, balcões, habilidades, expedições e dificuldade. O objetivo na tela ganhou um fundo escuro. As cartas ficam mais largas em celulares compridos.
- `PROTOCOL_VERSION` 108: há um pedido novo, `combat.put_away`, então os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_offer_gate.gd`, e casos novos em `test_arsenal.gd`.
- Limitações: algumas linhas compridas e as abas da bolsa continuam com a letra pequena. Falta conferir em celular, com controle de verdade e com dois aparelhos.

### Barras de domínio e de XP

- A barra de domínio enche pela parte da vida que cada golpe tira da criatura, e não mais por ponto de dano. Arma forte, nível e dificuldade deixam de acelerar a carga por criatura. Cópias de chefe não valem.
- Com o poder de raça ativo, a carga entra a 35%. Os valores ficam em `territorio`, em `data/balance.json`.
- Medido com `tests/medir_dominio.tscn`, uma simulação no nível 10: usando o poder, uma carga leva cerca de 4 salas (antes, 2); sem ele, cerca de 2,7 (antes, 2).
- Botão de domínio novo: medalhão com o poder do personagem e a carga em blocos, na cor dele. Cheio, acende e solta raios. Na recarga e na fadiga, conta os segundos no medalhão.
- Barra de XP nova, no mesmo desenho, com quanto falta para o nível. O ganho acende antes de assentar, e subir de nível faz a barra piscar.
- O flash negro continua zerando a espera sem encher a barra.
- Testes: `test_hud_bars.gd` e as regras de carga em `test_scrap_domain.gd`. `tests/captura_barra_dominio.tscn` tira as fotos.
- Limitações: falta conferir em celular.

## v0.267.0 — Caminhos de Atirador, Berserker e Guardião

- Mais nove caminhos com o Mestre de Habilidades. Atirador: Pistoleiro, Franco-atirador e Especialista. Berserker: Bárbaro, Demolidor e Carrasco. Guardião: Sentinela, Bastião e Sacerdote. Faltam os de Arqueiro, Invocador e Engenheiro.
- Bastião dá escudo e Sacerdote cura também os aliados por perto. Quem está caído não recebe: precisa ser reanimado.
- Corrigido: um morador que mudava de lugar podia parar uma fração de pixel fora do destino.
- As regras são as mesmas da v0.265.0: mesmos pontos, devolução sem custo e teste no Campo de treino.
- `PROTOCOL_VERSION` 107: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_class_paths.gd`. Fotos: `tests/captura_caminhos.tscn`.
- Limitações: os valores são provisórios. Falta conferir em celular e com dois aparelhos.

## v0.266.0 — Forja dos Reinos, etapa 1: vestir armadura

- Cinco espaços de armadura por personagem: capacete, peitoral, luvas, calça e sapatos. Os 10 conjuntos do pacote estão cadastrados em `data/armors.json`, com a arte em `res://armaduras`.
- Cada peça soma bloqueio, dentro do teto de 50%, e um bônus do espaço: capacete, lentidão 2% mais curta; peitoral, 1 escudo a mais; luvas, 2% de dano nos seus golpes; calça, 5% menos empurrão; sapatos, 3% de movimento. Os valores dos espaços ficam em `armaduras`, em `data/balance.json`.
- Trocar de peitoral não enche o escudo.
- A armadura aparece no corpo em todos os quadros, para você e para os amigos. O encaixe nos sete personagens com folha própria vem de `data/armor_fit.json`, medido por `tools/sprites/encaixe_armaduras.py`.
- Tela Armaduras, dentro da Ficha: boneco que gira, os cinco espaços, comparação e a opção de esconder o elmo sem perder a defesa.
- A armadura também aparece por cima da roupa casual do Ateliê. Esconder traje, na mesma tela, mostra a sua roupa sem perder a defesa.
- A ferraria vende o Couro do Viajante por 30 moedas a peça, com o botão Provar.
- `PROTOCOL_VERSION` 106: os dois aparelhos precisam da mesma versão. O formato do save não muda: fichas antigas ganham os cinco espaços vazios ao abrir.
- Testes: `test_armor.gd`, e `tests/captura_armaduras.tscn` faz as pranchas e as fotos das telas.
- Limitações: os outros nove conjuntos ainda não têm como ser obtidos. Faltam fabricar, reforçar, gastar e reparar (etapa 2), as fontes e missões (etapa 3) e os bônus de 2 e 5 peças (etapa 4). Durante as transformações, a Hora Extra e a pose do cálice, a armadura não aparece. Falta testar em celular e com dois aparelhos.

## v0.265.0 — Mestre de Habilidades e caminhos das classes

- Mestre de Habilidades no campo de treino da vila: mostra as nove classes, a árvore de cada caminho, ensina, troca a classe, devolve os pontos sem custo e leva ao Campo de treino para experimentar.
- Três caminhos para as três primeiras classes. Lutador: Boxeador, Monge e Brigão. Espadachim: Samurai, Duelista e Cavaleiro. Mago: Elementalista, Conjurador e Arcanista. As outras seis classes continuam iguais, e a tela avisa que os caminhos delas ainda não chegaram.
- Cada caminho tem quatro talentos, uma técnica, um talento definitivo e efeitos próprios. Completo, custa 7 pontos, os mesmos de Evoluir Habilidades. Nada do que já foi comprado muda.
- Experimentar empresta o caminho inteiro, e uma arma da classe se faltar. Na saída, a ficha volta como estava.
- A técnica do caminho usa o botão Técnica. Quem já tem a de uma especialização continua com ela até escolher a outra com o Mestre.
- Corrigido: o efeito, o nome e os números de dano de técnicas, poderes e habilidades de arma sumiam quando saíam direto do toque no botão.
- `PROTOCOL_VERSION` 105: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_class_paths.gd`. Fotos: `tests/captura_caminhos.tscn`. Regras em `docs/design/CAMINHOS.md`.
- Limitações: os valores são provisórios. Falta conferir em celular e com dois aparelhos.

## v0.264.0 — Treinamento avançado

- O botão Usar em um boneco de treino da vila abre a escolha do alvo e leva o grupo ao Campo de treino, uma sala só. Atacar o boneco da vila continua mostrando o dano da arma, e a lição da Vó Mulesta continua igual.
- Alvos: boneco comum, boneco blindado (tira 40% do dano), boneco móvel, inimigo corpo a corpo, inimigo à distância e os chefes que o personagem já venceu. Bonecos não caem; os outros voltam 2 segundos depois da derrota.
- Painel em tempo real, com os números de cada jogador: dano por segundo, dano total, maior golpe, críticos, combo, golpes por segundo, tempo de combate, dano elemental, cura e precisão. Pausas de mais de 3 segundos não contam como combate, e a cura conta mesmo com a vida cheia.
- No campo, Usar abre a mesma página, para trocar de alvo, reiniciar ou sair. Em dupla, o anfitrião começa, os dois treinam juntos e qualquer um troca o alvo.
- Treinar não gasta durabilidade nem Alcoolismo e não dá experiência, moedas, itens, maestria nem feitos. Quem cai levanta na hora. Ao sair, por qualquer caminho, a ficha volta como estava na entrada, com as poções. O jogo salvo durante o treino guarda essa ficha.
- `PROTOCOL_VERSION` 104: os números vão pela rede, então os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_training.gd`. Fotos: `tests/captura_treino.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos. Só a Vila Inicial e as vilas do mesmo desenho têm bonecos; as de ilha, não.

## v0.263.0 — Reanimar o aliado caído

- Em grupo, quem perde toda a vida fica caído: rasteja devagar, pede ajuda e não é mais atacado. Para levantar, segure o botão Ajudar ao lado dele por 8 segundos, ou 4 se você for da Mariapolus ou de uma classe que cura. As duas coisas não somam.
- Quem volta tem 40% da vida e 1,5 segundo de proteção. Soltar o botão, levar dano, esquivar, atacar ou se afastar recomeça a contagem.
- Médico de Campo agora tira um quarto do tempo: 6 segundos, ou 3 para quem cura. Antes era 1,5 segundo fixo.
- O resgate tem 45 segundos. A contagem para enquanto alguém ajuda e também quando não há criatura por perto, então com a sala vencida dá para levantar o amigo sem pressa.
- Passado esse tempo, o jogador vira espectador: acompanha o aliado, vê a vida dele e fala por sinais. Cada andar tem um altar, na sala de descanso ou na do tesouro, que traz um aliado de volta uma vez.
- Entre as ondas, a próxima espera até 10 segundos pela reanimação.
- Com todos no chão, a tela "O grupo caiu" mostra o que cada um fez e a nota. Itens, moedas e experiência ficam. Sozinho, a derrota é a de sempre.
- Levantar sozinho depois de 20 segundos acabou. A Invocação da Mariapolus, a Fênix e o Até o Fim continuam como eram.
- Animações, sons, cartão no alto da tela e marca no minimapa para o aliado caído.
- Corrigido: no computador, a dica da tecla aparecia entre dois quadradinhos, porque a letra do jogo não tem colchetes.
- Tudo se ajusta em `data/revive.json`. `PROTOCOL_VERSION` 103: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_downed.gd`, e `tests/captura_queda.tscn` tira as fotos.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.262.0 — Domínio do CLT: Salário Mínimo, Esforço Máximo

- Missão nova do Mestre, "Fechar o turno", para quem tem a Hora Extra, a partir do nível 30: usar o poder em uma sala em combate, limpar a sala, passar o crachá no leitor ao lado da porta e voltar ao Mestre. Ela libera o domínio.
- O domínio transforma a sala num call center preso às 17h59. Aos 10, 20, 30, 40 e 50 segundos, a Demissão em Massa elimina juntos os inimigos comuns com menos de 20% da vida. O relógio apita 1 segundo antes, e um marcador mostra quem está na faixa. Elites, subchefes e chefes nunca são demitidos.
- Durante a Hora Extra dentro do domínio, a chama fica com o dobro do tamanho e a segunda arma ganha uma chama própria. É só visual.
- Conserto: uma campanha com dados faltando não derruba mais o salvamento com erro de script.
- `PROTOCOL_VERSION` 102: os carimbos vão pela rede, então os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_office.gd` e `test_save.gd`. Fotos: `tests/captura_clt.tscn`.
- Limitação: falta conferir em celular e com dois aparelhos.

## v0.261.0 — Perfil do aventureiro e insígnias

- Menu, Perfil, com quatro abas:
  - Carteira: o personagem animado, nome completo, brasão, título, insígnia, classe, especialização, nível, ofício, armas, arma favorita e pet.
  - Feitos: 16 números, como tempo de jogo, inimigos, chefes, maior dano, maior combo, esquivas perfeitas, cura e moedas.
  - Insígnias: 14, em bronze, prata e ouro. Tocar em uma sua a coloca na carteira ou a tira. Nenhuma muda atributos.
  - Viagens: as últimas 20 expedições, também as interrompidas.
- Em dupla, um botão mostra o perfil do amigo.
- Salvar imagem guarda a carteira em PNG no lugar que a pessoa escolher. No iPhone, a imagem ocupa a tela, para uma captura; a ficha do ritual passa a funcionar do mesmo jeito.
- No iPhone, a pasta do jogo, com as campanhas salvas, não aparece mais no app Arquivos.
- Personagens que já existem começam com as expedições concluídas e as armas fabricadas que tinham. O resto conta a partir desta versão.
- `chronicle` e `journal.honor.insignia` são partes opcionais da ficha, e `world.insignia` é um pedido novo. `PROTOCOL_VERSION` e formato do save não mudam.
- O plano da atualização O Legado do Aventureiro está em [docs/design/LEGADO.md](docs/design/LEGADO.md).
- Testes: `test_profile.gd`. Fotos: `tests/captura_perfil.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos, inclusive o perfil do amigo. As metas das insígnias ainda não foram medidas em partidas reais.

## v0.260.0 — Salas achadas sozinhas, bolsa mais fácil e botões que respondem

- Wi-Fi Local: as salas abertas na mesma rede aparecem sozinhas, com o nome de quem criou. Sala cheia ou de outra versão aparece apagada, com o motivo. Escrever o endereço continua valendo.
- Em dupla, a demora da rede aparece sob o relógio do minimapa e no salão, em verde, amarelo ou vermelho. Quando o anfitrião para de responder, o amigo recebe um aviso antes de a conexão cair.
- Uma luta cheia demais não estoura mais o tamanho seguro do pacote: o que sobra segue em outro (`more`).
- Bolsa, Álbum: busca pelo nome, ordem por preço, nome ou cargas, e o filtro Só os meus. A busca não revela o nome de rótulo que falta.
- O que chegou desde a última olhada aparece em verde, com um ponto na aba. A marca vale enquanto o jogo está aberto.
- Bolsa, Materiais: agora tem páginas. Com mais de 16 materiais, os últimos saíam da tela.
- A bolsa reabre na aba e na página em que foi fechada.
- Armas: ordem por chegada, dano ou nível, e uma linha que compara a arma escolhida com a da mão.
- Vender item raro ou de chefe no mercado pede um segundo toque, como já era na ferraria.
- Todo botão encolhe de leve e faz um som curto ao toque. Configurações, Geral: Som dos botões, ligado, e Vibrar ao tocar, só no celular e desligado. No Android entra a permissão de vibrar.
- Itens no chão, baús, fontes, plantas e moradores não respondem mais através da parede.
- `PROTOCOL_VERSION` 101: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: casos novos em `test_alchemy.gd`, `test_arsenal.gd`, `test_menu.gd`, `test_dungeon.gd`, `test_network.gd` e `test_inferno.gd`.
- Limitações: falta conferir em celular, inclusive o teclado sobre a busca, a vibração e a procura de salas entre dois aparelhos. A procura cobre os 254 endereços vizinhos, o comum em redes de casa.

## v0.259.0 — Novo Ritual da Casha

- O ritual virou uma cerimônia de cerca de 6 segundos: o personagem entra na plataforma de pedra, as runas e as chamas acendem, os brasões passam cada vez mais devagar e a família aparece com a cor, o som e os efeitos da raridade dela.
- Cada uma das 20 famílias tem brasão próprio, em três tamanhos, e uma frase de apresentação.
- Chances novas:

  | Raridade | Famílias | Cada uma | Total |
  |---|---|---|---|
  | Comum | 10 | 4,5% | 45% |
  | Rara | 5 | 6% | 30% |
  | Épica | 3 | 6% | 18% |
  | Lendária | 2 | 3,5% | 7% |

- O botão Chances mostra essa tabela antes do ritual. O ritual não custa nada, e a família é permanente naquela campanha.
- A origem aparece item por item e termina numa ficha de registro da guilda, com Ver detalhes, Compartilhar ficha e Começar aventura. Compartilhar guarda uma imagem PNG no aparelho e não envia nada para ninguém.
- Botão Pular durante a cerimônia e opção "Animação do ritual" em Configurações, Gráficos: Completa, Reduzida ou Instantânea.
- O resultado é sorteado e salvo antes da animação. Pular, minimizar ou fechar o jogo não muda nem repete o sorteio: ao voltar, a mesma família aparece.
- Personagens que já existem não mudam. As chances antigas ficam em `data/ritual_tables.json`, e cada personagem novo guarda a tabela com que nasceu.
- Em grupo, o anfitrião sorteia e salva, como antes.
- `PROTOCOL_VERSION` 100: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_ritual.gd` (100 mil sorteios conferidos por estatística) e `test_ceremony.gd`. Fotos: `tests/captura_ritual.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos. No iPhone, a imagem fica no app Arquivos, na pasta do jogo, que agora aparece lá junto com as campanhas salvas.

## v0.258.0 — Escolha de caminhos e barra do chefe nova

- Na escada, vocês escolhem como será o andar seguinte:
  - Trilha calma: uma sala de descanso a mais e um tesouro a menos.
  - Rastro de moedas: um tesouro no lugar de uma luta, e criaturas um nível acima.
  - Toca braba: uma elite no lugar de uma luta, com o elixir que toda elite dá.
- Sozinho, escolher já desce. Em grupo, a janela abre para todos e vale o caminho mais votado. No empate, vale o voto do anfitrião.
- A votação dura até 20 segundos. Quem não responde ou sai do jogo não segura o grupo, e ninguém desce com um aliado caído.
- Tudo se ajusta em `data/floor_paths.json`.
- A barra de vida do chefe foi refeita, menor e toda em pixel: caveira de chifres, nome em letra dourada, título ao lado e vida em blocos com moldura de ferro. No último terço da vida, os olhos da caveira acendem e a barra pisca.
- `PROTOCOL_VERSION` 99: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_paths.gd`.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.257.0 — Voltar para a partida, "Estou preso" e o analógico do seu jeito

- Se a conexão da dupla cair, aparece "Conexão com a partida interrompida.", com Tentar reconectar e Voltar ao menu. Quem volta entra com o mesmo personagem, e o anfitrião manda o mundo inteiro outra vez. Se a tentativa falhar, dá para tentar de novo.
- Menu, Estou preso: na vila, leva para a entrada; fora dela, para o chão livre mais próximo. Não tira ninguém de uma sala trancada, não serve a quem caiu em combate e tem espera de 10 segundos. Em dupla, quem decide é o anfitrião.
- Configurações, Controles, Analógico: tamanho, sensibilidade, opacidade e a escolha entre nascer onde o dedo encosta ou ficar preso no canto.
- Modo canhoto: o analógico vai para a direita e os botões para a esquerda, na exploração, no salão e nas casas.
- O padrão de cada opção é o jeito de antes.
- `world.unstick` é um pedido novo. `PROTOCOL_VERSION` e formato do save não mudam.
- Testes: casos novos em `test_dungeon.gd`, `test_abertura.gd` e `test_touch_stick.gd`; `test_menu.gd` confere os botões também no modo canhoto. `tests/segundo_plano.tscn`, com dois jogos, derruba a conexão, reconecta e confere ficha e personagens. `tests/musica.tscn` não depende mais do objetivo sorteado na sala.
- Limitações: falta conferir em celular e com dois aparelhos. Dentro das casas o menu não abre, então Estou preso só vale do lado de fora.

## v0.256.0 — Chefes em dupla

- Com dois jogadores de pé, cada chefe grande ganha um golpe novo. Com um só, a luta fica como era.
- Renato manda uma silhueta de fumaça atrás de cada jogador.
- Rita marca um jogador: o impacto o segue, para um pouco antes de cair, e enquanto isso ela fica aberta e leva 35% mais dano de todos.
- Malucaca chama um macaquinho para perseguir cada um. Eles não dão prêmio.
- O Mago, na metade da vida, ergue um escudo com três runas no chão. Pisar nelas na ordem derruba o escudo e o deixa aberto. Um jogador sozinho consegue terminar, e o escudo cai de qualquer jeito em 20 segundos.
- Nuvens, gosma e chuva de bananas se dividem entre os dois.
- Tudo se ajusta em `data/boss_moves.json`, na lista `dupla`.
- `PROTOCOL_VERSION` 98: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_boss_duo.gd`, e `tests/captura_dupla.tscn` tira as fotos.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.255.0 — A cara de cada masmorra

- A última onda de uma sala com duas ou mais é uma formação da própria masmorra, com nome: Cortejo do Breu, Laço e Tesoura, Panela de Sebo, Última Versão e outras.
- Ruínas da Fumaça: fumacitos e espadachins machucados somem por um instante e voltam pelo lado. Dá para acertar quem sumiu.
- Masmorra dos Fios: cabeludos e trancistas avisam uma linha no chão e puxam quem ficar nela. Não machuca, e sair da linha ou esquivar evita.
- Templo da Gosma: sebosos e mucacões viram dois menores ao cair, sem prêmio extra.
- Masmorra do Mago: zerildos e macacos binários machucados trocam de lugar.
- Cada masmorra tem um perigo de arena só dela: névoa, fios soltos, lodo ou runas digitais. Aparece em um quarto das salas comuns sem objetivo na Cerveja, e em mais salas nas outras dificuldades.
- Tudo se ajusta em `data/enemy_groups.json` e na entrada `arena_pct` de `data/room_rules.json`.
- `PROTOCOL_VERSION` 97: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_quirks.gd`, e `tests/captura_ondas.tscn` tira as fotos.
- Limitações: falta conferir em celular e com dois aparelhos. As Ruínas Antigas só ganharam uma formação.

## v0.254.0 — Conversas e avisos

- As falas aparecem letra por letra. O primeiro toque completa o texto, e só o segundo escolhe a resposta. Fala já lida na mesma sessão aparece inteira.
- Opções, Interface: Velocidade das falas (Instantânea, Rápida, Normal ou Lenta).
- Voltar do Android, Esc ou o botão de menu do controle agora saem da conversa da rua, em vez de abrir o menu por cima dela. Num convite, valem como "Agora não".
- Avisos seguidos não se apagam mais: até três ficam na mesma caixa, e ganhos repetidos se somam, como "+1 Mel x2".
- `PROTOCOL_VERSION` e formato do save não mudam.
- Testes: dois casos novos em `test_menu.gd`, e `tests/segundo_plano.tscn` confere os toques na fala.
- Limitações: falta conferir em celular.

## v0.253.0 — O botão diz o que faz

- O botão principal mostra a ação do que está perto: Falar, Entrar, Pegar, Abrir, Ler, Sentar, Jogar, Reanimar. Nas casas e no salão também.
- Um desenho pequeno flutua sobre o alvo: balão, porta, mão, interrogação, letra i ou exclamação. A dica embaixo diz a ação e o nome, com a tecla da pessoa no computador.
- Entre uma porta e um morador, vale mais quem está à frente, e o alvo não fica trocando por uma diferença pequena.
- Na briga, o botão de Atacar não sai do lugar: o que dá para pegar ganha um botão pequeno ao lado.
- Na vila, sem nada por perto, o botão principal fica apagado. Poder, Técnica e Magia somem ali, e voltam perto do boneco de treino e fora da vila.
- Trocas de tela mais curtas: 0,15 s para escurecer e 0,2 s para clarear.
- O direcional do controle físico agora anda em todos os lugares.
- `PROTOCOL_VERSION` e formato do save não mudam.
- Testes: `tests/segundo_plano.tscn` confere o alvo, o balão e o verbo.
- Limitações: falta conferir em celular. A escolha ainda não olha se há parede entre o personagem e o alvo.

## v0.252.0 — Ondas e objetivos nas masmorras

- As salas de luta das masmorras agora vêm em ondas: de uma a quatro, conforme o tamanho da sala e do grupo. Cada onda tem uma mistura diferente, e o elite chega na última. As Ruínas Antigas ficam em até duas. O chefe e o subchefe lutam sem ondas.
- Entre as ondas há 2,5 segundos, com contagem no alto da tela e o lugar de cada criatura marcado no chão, no estilo da masmorra. Se alguém está sendo levantado, a próxima onda espera até 10 segundos.
- Uma barra pequena no alto mostra masmorra, andar, onda e quantos inimigos faltam.
- Em dupla, as salas de luta têm 45% mais área e 55% mais inimigos, com 15% mais vida (chefes, 65%). Cada um ganha 10% a mais por sala, e quem cura ou protege recebe o mesmo que quem bate.
- Quem cai da conexão deixa só as próximas ondas menores. Quem volta, volta com a vida que tinha e ao lado do grupo.
- Um diretor de combate reparte a luta: há um teto de ataques e de tiros ao mesmo tempo, os inimigos se dividem entre os jogadores e seguram o alvo por alguns segundos, e o chefe alterna. Quem bate chama atenção, e os rápidos procuram quem luta de longe.
- Com o grupo todo machucado, menos ataques juntos e mais tempo entre as ondas. Com o grupo dominando, a próxima onda vem antes. A vida e a quantidade dos inimigos não mudam.
- O golpe final do Mago acende no máximo 40 casas, as mais perto de quem luta.
- Uma criatura presa fora da sala volta para dentro.
- A câmera se afasta mais nas salas grandes, e o minimapa acompanha o herói quando o andar não cabe nele. Sons novos para onda, última onda, elite e sala limpa.
- Nove objetivos novos nas salas de luta das expedições com dificuldade: caçada, invasão, resgate, defesa do cristal, mecanismos, sala da memória, escuridão, fuga e chão instável. Quase metade das salas comuns tem um, sem repetir no mesmo andar.
- Uma barra no alto diz o que fazer e quanto falta, e a seta dourada aponta o objetivo fora da tela.
- Todos se resolvem com um jogador só. Cumprir dá moedas; perder o cristal ou o tempo da fuga não prende ninguém: a sala abre sem o prêmio.
- Tudo se ajusta em `data/room_goals.json`.
- Tudo se ajusta em `data/dungeon_scaling.json` e `data/wave_templates.json`, e o diretor em `data/balance.json`, na entrada `diretor`. As contas de três e quatro jogadores já existem, mas a sala continua com dois.
- `PROTOCOL_VERSION` 96: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_waves.gd`, `test_director.gd` e `test_room_goals.gd`; `tests/captura_ondas.tscn` e `tests/captura_objetivos.tscn` tiram as fotos.
- Limitações: falta conferir em celular e com dois aparelhos. Salas espelho, de gravidade, cooperativas e de enigma ficam para depois.

## v0.251.0 — Sinergias e a Vó Mulesta

- O Flash Negro agora se chama Tapa da Mulesta e se aprende: no nível 20, com a Vó Mulesta, na praça da Vila Inicial. O treino é acertar três vezes, no boneco ao lado dela, a hora em que o anel fica preto. Vale para todos os personagens, e quem já passou do 20 também aprende com ela.
- Sem a lição, o golpe carregado funciona como antes, sem o anel preto. O anfitrião confere quem aprendeu, e isso fica guardado na missão `tapa_mulesta`.
- A expansão de domínio agora se aprende no nível 30, e não mais no 10, em todos os personagens. A prova do Mestre das Expansões é a mesma. Quem já aprendeu ou já aceitou a prova não perde nada.
- Quando chega o nível de uma dessas lições, um aviso diz com quem falar.
- Dez sinergias: duas perks certas dão um efeito a mais. Oxente, Agora Lascou; Parede de Tijolo; Ninguém Me Pega; Sol do Meio-Dia; Tempestade Polar; Cabra da Peste; Bala Perdida; Corte das Trevas; Anjo da Guarda; Café da Manhã dos Campeões.
- Quando a dupla se fecha, os dois elixires se juntam na tela, com o nome e o efeito. A descoberta fica guardada na ficha, e o bônus acaba com a expedição.
- A sala de elite agora dá uma escolha de perk, além da que vem a cada dois andares. Com uma escolha só por expedição, nenhuma sinergia aconteceria.
- Quem tem metade de uma dupla encontra a outra com mais frequência. As chances de raridade não mudam.
- O cartão da perk mostra a vida e o escudo antes e depois, e avisa quando fecha uma sinergia. A página de perks lista as sinergias ativas e as descobertas.
- O Passo Fantasma, que nunca aparecia, agora dá 0,4 s sem dano depois da esquiva.
- `PROTOCOL_VERSION` 95: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_synergies.gd`, e `tests/captura_sinergia.tscn` tira as fotos.
- Limitações: a raridade das 86 perks continua a definir. Falta conferir em celular e com dois aparelhos.

## v0.250.0 — Cada coisa no seu lugar

- Casas, lojas, igreja e terminais: 93 móveis e quadros diminuíram para a medida do personagem, que cabe em 16x16.
- Nenhum móvel de chão se atravessa mais, e os moradores e fregueses também seguram quem anda. Tocar num lugar atrás de um móvel dá a volta nele.
- Vila Inicial: as entradas das masmorras foram para as pontas. Fumaça fica no canto nordeste, Fios a leste e Gosma no canto sudoeste, cada uma com estrada.
- Portais, baús, fontes e a moto do José Delivery são sólidos: o personagem para na frente e usa pelo botão. Quem já estava em cima de um deles consegue sair.
- Salão: o portal e as estações ficaram sólidos, e quem passa por trás de uma estação some atrás dela.
- As fichas antigas continuam valendo. Quem foi salvo onde agora tem uma parede acorda na entrada da vila.
- `PROTOCOL_VERSION` 95: os dois aparelhos precisam da mesma versão.
- Arte: `tools/sprites/encolher_interiores.gd` guarda a largura de cada móvel.
- Testes: `test_homes.gd`, `test_village.gd`, `test_dungeon.gd` e `test_abertura.gd`. As fotos saem de `tests/interiores.tscn -- --solidos` e `tests/captura_colisoes.tscn`.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.249.0 — Ateliê: roupa casual

- Aba Casual com 319 peças: camisas de times, marcas e casuais, calças, calçados, cabelos, barbas, óculos, chapéus, acessórios e tons de pele. Fica no ritual (em Criar), na estação Personagem do salão (botão Roupas) e no provador e no espelho da vila.
- A prévia grande gira e anda, e cada miniatura já mostra a peça vestida. Tem busca sem acentos, filtros Times, Marcas e Casual, Desfazer, Confirmar e aviso ao sair sem confirmar.
- Perfis: salve a roupa com um nome, use em qualquer campanha, exporte e importe o mesmo arquivo JSON do `Atelie.html`, ou copie e cole o texto. Pedro e Nicolas Sousa vêm de exemplo.
- Amigos do salão: no Ateliê, o botão Amigos veste qualquer um dos 13 com um perfil, e Original devolve o desenho dele. Ninguém muda sem você escolher; lugar, passeio e falas ficam iguais. Em dupla, vale a escolha de quem criou a sala.
- É só o desenho: linhagem, atributos, poderes e equipamento não mudam. O botão Fantasia volta ao visual de antes, e fichas antigas continuam iguais.
- O arquivo importado é conferido peça por peça contra o catálogo. Nome repetido só troca o perfil antigo depois de confirmar.
- `PROTOCOL_VERSION` 95: os dois aparelhos precisam da mesma versão. O formato do save não muda; `identity.casual` e `friend_looks` são opcionais.
- Testes: `test_casual.gd` e um caso em `test_network.gd`; `tests/captura_atelie.tscn` tira as fotos. Detalhes em `docs/design/ATELIE.md`.
- Limitações: falta conferir em celular, com controle e com dois aparelhos. Nomes de times e marcas precisam de permissão antes de uma versão vendida.

## v0.248.0 — World Alive, etapa 4: os 13 amigos

- Pedro, Nicolau, Zé, Tavares, Diego, Henryco, Heitor, Rafael, Nicolas Sousa, Rômulo, Júlio, Augusto e Anthony, o Tururu, vivem no Salão da Casha, no lugar dos oito viajantes.
- Cada um passeia perto do seu canto, vira para quem chega, tem três falas e um gesto só dele: Pedro ouve o fone, Tavares ajeita os óculos, Nicolas Sousa faz embaixadinha, Anthony confere o relógio.
- Pedro, Nicolau, Tavares, Diego, Nicolas Sousa e Anthony seguem a descrição do pedido. Os outros sete foram inventados e esperam correção.
- Só a aparência do salão muda: linhagens, classes, atributos e personagens das campanhas continuam iguais. Os desenhos dos viajantes antigos continuam em `assets/lobby/elenco`.
- Os amigos ficam em `data/friends.json`, e os desenhos saem de `tools/sprites/amigos.gd`.
- Testes: `test_lobby_friends.gd` (3).
- Limitações: eles ainda não sentam, não conversam entre si e não brincam com os pets.

## v0.247.0 — World Alive, etapa 4: as alas do Salão da Casha

- Duas portas novas na parede do salão, ao lado do portal: o Pátio de treino e a Ala da memória.
- Pátio: três bonecos que levam golpes com a arma da mão, no ritmo e com o crítico dela, e mostram golpes, dano somado e dano por segundo. Também tem o suporte para trocar de arma, seus pets passeando e a área de espera com bancos e mesa.
- Ala da memória: sala de troféus, exposição de armas lendárias, quadro de conquistas, biblioteca de descobertas e um pedestal para cada um dos nove Primordiais. O que falta aparece apagado.
- Quando o outro jogador entra na sala, ele chega pelo portal, com clarão e som, e espera no salão até o anfitrião atravessar.
- As alas ficam em `data/lobby_wings.json`. Treinar não muda a ficha, e o formato do save não muda.
- Testes: `test_lobby_wings.gd` (6). Fotos: `tests/captura_alas.tscn`.
- Limitações: cada jogador vê o outro parado no salão, e não onde ele está andando. Falta testar em celular e com dois aparelhos.

## v0.246.0 — World Alive, etapa 3: interações do cenário

- Os lampiões acendem sozinhos ao anoitecer e apagam de manhã. Ainda dá para mexer em cada um, e isso vale até a próxima virada.
- Dez sons novos: sentar, deitar na rede, mexer no lampião, colher fruta, puxar água, ler placa, achar segredo, examinar pista, bater à porta e fazer carinho no pet. Ficam no volume "Ambiente".
- Os poços da Vila Inicial e de Igarasselva dizem outras coisas à noite e na chuva. O monumento da praça e a placa do portão, à noite.
- Com isso, a etapa 3 está completa: relógio, clima, iluminação, banda da praça, rotinas e interações.
- `PROTOCOL_VERSION` 95: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_scenery.gd` ganhou os lampiões e os sons, e `tests/ceu.tscn` confere os lampiões em cada hora.
- Limitações: só quem mexe ouve o som, e o amigo não. Dentro dos cômodos ainda não há som ao mexer. Falta testar em celular e com dois aparelhos.

## v0.245.0 — Voltar ao jogo e o mesmo analógico em todo lugar

- Sair do jogo e voltar não trava mais. O sistema avisa a saída num momento em que o jogo não consegue montar telas: a pausa ficava marcada como aberta sem aparecer, e segurava todos os comandos.
- Na volta aparece "Jogo pausado", com Continuar, Configurações e Voltar ao menu. Uma tela que já estava aberta continua onde estava. No meio de uma troca de mapa, a pausa espera a troca terminar.
- Ao sair, tudo é solto: analógico, ataque, golpe carregado e ajuda ao aliado, também para o anfitrião da sala. Baixar as notificações solta os comandos sem pausar. Na volta, o primeiro toque não ataca.
- O salão e o interior das casas têm o mesmo analógico da vila, no mesmo canto, com o botão Usar no lugar do botão principal. Os botões W, A, S e D saíram do celular.
- O analógico fica visível no canto quando está solto, some e solta o dedo quando uma tela abre, e aceita movimentos menores (zona morta de 12%).
- Tocar no chão dos interiores não anda mais sozinho. Quem prefere assim liga em Configurações, Controles, "Tocar no chão para andar". Encostar numa peça ou estação só mostra o que dá para usar: quem abre é o botão.
- A tecla de usar do salão agora respeita a troca de teclas, e funciona no controle.
- `AppLife` (novo autoload) cuida da saída e da volta em todas as cenas. `village_scene.blocks()` diz quem está segurando os comandos, e um bloqueio sem tela se desfaz e vai para o registro.
- `PROTOCOL_VERSION` e formato do save não mudam.
- Testes: `tests/segundo_plano.tscn`, com toques simulados e 20 saídas seguidas; `-- --toque` mostra no computador os controles do celular.
- Limitações: falta conferir em Android e iPhone de verdade, e a reconexão depois de muito tempo fora da partida em dupla.

## v0.244.0 — Moeda na mão

- O saldo de moedas aparece sempre na tela do jogo e em todas as lojas, com o mesmo desenho. Quando entra ou sai dinheiro, o valor aparece ao lado, em verde ou vermelho. Moeda ganha de criatura sai em dourado.
- O resultado da expedição mostra tudo o que você ganhou nela e quanto disso foi prêmio.
- O prêmio do fim dobrou de base e agora depende da nota: S paga 50% a mais e D paga a metade.
- Ferraria: a aba Reforçar deixa a arma até +5, com 5% a mais de dano por nível. Custa moedas e minério, e a fusão mantém o reforço.
- Mercado: a aba Ofertas tem três materiais raros, um de cada, que mudam a cada expedição vencida.
- Elixires: dá para pagar e trocar os três da votação. O preço sobe a cada troca da mesma expedição.
- Preços e prêmios ficam em `data/balance.json`. `tests/medir_moedas.tscn` mede quanto cada masmorra rende.
- `PROTOCOL_VERSION` 94: os dois aparelhos precisam da mesma versão. As fichas antigas continuam valendo.
- Testes: `test_coins.gd`, e `tests/captura_moedas.tscn` tira as fotos.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.243.0 — O golpe final

- O Flash Negro joga o inimigo um quadrado para trás, chefes também. Parede, caixa e água seguram quem é jogado.
- Golpe final: o Flash Negro em um inimigo comum com até 15% da vida, ou em um chefe ou subchefe com até 5%, derrota de vez. A criatura vira uma silhueta preta, é cortada ao meio e some entre os raios.
- A animação dura 0,7 segundo nos comuns e 1,2 nos chefes. Só quem bateu fica sem levar dano enquanto ela passa, e ninguém fica parado. O fundo escurece só na tela de quem derrotou o chefe.
- Os números ficam em `data/balance.json`, na entrada `golpes` (`flash_push` e `flash_finish_*`).
- `PROTOCOL_VERSION` 93: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_black_flash.gd`, e `tests/captura_flash.tscn` com `--caso=comum` ou `--caso=chefe`. O teste dos dois ataques do chefe não depende mais da sorte.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.242.0 — A barra do chefe

- Na luta contra chefe ou subchefe, a vida dele aparece numa barra enorme no alto da tela, com o nome em letra grande. Ela vai do canto esquerdo até a ilha das bebidas: num celular comprido, três vezes mais larga que a anterior.
- A cor acompanha a vida que resta, um terço para cada: amarela, laranja e vermelha. Dois riscos marcam onde a cor muda, e a vida perdida escorre em branco.
- A barra ocupa o lugar do nome do jogador e do lugar, que voltam quando o chefe cai. Botões, bebidas, corações e minimapa ficam onde estavam.
- Vale para todos os chefes e para quem joga na sala de um amigo. `PROTOCOL_VERSION` e formato do save não mudam.
- Testes: `test_expeditions.gd`, e `tests/captura_chefe.tscn` tira as fotos.

- Limitações: falta conferir em celular e com dois aparelhos.

## v0.241.0 — Madrugada no Bora Bora e A Música que Ela Gostava

- Das 23h às 5h o salão muda. A luz baixa e só fica quem não tem para quem voltar: Ednaldo, Valdir e Betinho na vila natal, Biu e Wellington em Igarasselva. Os outros se despedem, saem pela porta um por vez e voltam de manhã. Quem espera notícia de uma missão sua fica acordado.
- De madrugada a máquina toca só as músicas mais tristes, e a turma que ficou tem conversas próprias.
- As janelas mostram a hora e o clima: anoitece, chove, a neblina encosta e o raio clareia. O som da chuva entra mais no salão da mata, que não tem vidro. Os frequentadores comentam a chuva.
- Missão "A Música que Ela Gostava", com Betinho, depois de "Passagem Só de Ida e Volta": junte quatro folhas de partitura, duas na vila e duas em Igarasselva, e leve ao Mestre Sanfona. Ele só toca com a sanfona inteira.
- Sexta música do bar, instrumental, composta em `tools/audio/bares.cjs`. Ela entra na máquina de quem terminou a missão; em dupla, o progresso é de cada um.
- Dados: `late`, `exit`, `bye` e `late_hello` em `patrons.json`, `when` em `patron_chats.json`, `windows`, `open`, `late` e `rain_lines` em `rooms.json`, `late` e `quest` em `music_tracks.json`, e `after` nas testemunhas de `npcs.json`.
- `PROTOCOL_VERSION` 92: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: cinco em `test_patrons.gd` e dois em `test_sofrencia.gd`; `tests/captura_noite.tscn` tira as fotos.
- Limitações: falta testar em celular e com dois aparelhos.

## v0.240.0 — Todo mundo do mesmo tamanho

- Os 32 moradores do jogo e o José Delivery agora têm o tamanho e as proporções do personagem do jogador: quadro de 16x16, cabeça maior que o corpo e contorno escuro.
- Redesenhados: os onze fregueses dos salões do Bora Bora (com as 16 animações de cada um), Ronaldo, Cleitinho, José Delivery com a moto e Seu Silvestre. Os outros já seguiam o padrão.
- Cadeiras e mesas do salão diminuíram para combinar. Balões de fala e de pensamento desceram junto com as cabeças.
- Ronaldo e Cleitinho usam a folha comum dos moradores e se mexem atrás do balcão. Os retratos grandes da loja continuam os mesmos.
- Arte em `tools/sprites/moradores.gd` e `tools/sprites/salao_bora.gd`. `test_npc_size.gd` reprova morador fora do tamanho.
- Inimigos, chefes, animais e a mãe do domínio da Criança não mudam. O protocolo de rede e o formato do save também não.
- Ainda não foi testado em celular.

## v0.232.0 — World Alive, etapa 3: rotinas dos moradores

- Os moradores da Vila Inicial mudam de lugar conforme a hora, e vão andando. No fim da tarde, o Ferreiro, o Alquimista, o Mercador e a Dona Zefinha vão à praça ouvir a banda. O Pescador passa no mercado na hora do almoço e dorme perto da cabana.
- Com chuva, ninguém vai à praça. Quem está conversando com um jogador só sai depois.
- O marcador de missão acompanha o morador. Enquanto ele anda, não dá para conversar.
- Os horários ficam em `routine`, em `data/npcs.json` (docs/design/RELOGIO_E_CLIMA.md).
- `PROTOCOL_VERSION` 84: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_routines.gd`, e o passeio `tests/banda.tscn` confere a praça às 19h.
- Limitações: só cinco moradores têm rotina, e só na Vila Inicial. As falas não mudam com a hora. Falta testar em celular e com dois aparelhos.

## v0.231.0 — World Alive, etapa 3: a banda da praça

- Mestre Sanfona, Zé da Zabumba e Chico do Triângulo moram na praça da Vila Inicial, com desenho próprio e instrumento na mão.
- "Bom Dia, Meu Patrão", forró original. Ele começa baixo a uns sete passos da banda e fica inteiro ao lado do Mestre. A música de base espera e volta de onde parou.
- Missão "O Fole Perdido", depois de "Bom Dia, Vila": o fole da sanfona sumiu, e Zé e Chico põem a culpa um no outro. Até a pessoa achar o fole, só a zabumba e o triângulo tocam. Em dupla, cada um ouve conforme a própria missão.
- A banda toca das 7h às 22h, e para na chuva e na tempestade.
- `PROTOCOL_VERSION` 83: os dois aparelhos precisam da mesma versão. O formato do save não muda, e as vilas continuam com as mesmas árvores e o mesmo bar.
- Testes: `test_band.gd` e o passeio `tests/banda.tscn`.
- Limitações: recompensa provisória, de 50 moedas e 90 de experiência. À noite os três ficam parados no lugar. Falta testar em celular e com dois aparelhos.

## v0.230.0 — World Alive, etapa 3: relógio e clima

- O mundo tem hora. Um dia dura 24 minutos reais e começa às 07h30: a luz passa pela manhã, pelo entardecer e pela noite, e lanternas e fogueiras brilham mais no escuro.
- Cinco climas: sol, nublado, neblina, chuva e tempestade, com raios e trovões. Cada região tem o seu: Igarasselva chove mais, e Ardor quase não chove.
- A hora e o clima aparecem no canto do minimapa.
- À noite os pássaros dão lugar aos grilos. Na chuva, os bichos se calam, e dentro de casa ela chega abafada. Três sons novos, calculados por `tools/audio/ambiente.cjs`.
- Em dupla, os dois veem a mesma hora e o mesmo clima. Reabrir a campanha não troca a chuva.
- Para outros sistemas: `ModuleRegistry.get_module("sky")`, em `docs/design/RELOGIO_E_CLIMA.md`.
- `PROTOCOL_VERSION` 82: os dois aparelhos precisam da mesma versão. O formato do save não muda, e campanhas antigas começam às 07h30.
- Testes: `test_sky.gd` e o passeio `tests/ceu.tscn`.
- Limitações: os moradores ainda não têm rotina, e nada no combate ou na pesca muda com a hora. Com o minimapa desligado, a hora não aparece. Falta testar em celular e com dois aparelhos.

## v0.221.0 — Flash Negro

- Soltar a carga na hora certa, com arma corpo a corpo, dá o Flash Negro: o dobro do dano do golpe carregado, com raios pretos e vermelhos no impacto, som próprio e uma pausa maior.
- A hora certa vai de 1,05 a 1,3 segundo de carga. O anel do herói fica preto e vermelho enquanto ela dura.
- A criatura atingida fica 2 segundos com a defesa menor (recebe 30% a mais de dano), mais lenta e sem atacar. O golpe que ela preparava é cortado. Nos chefes vale igual, e o tempo deles sem atacar tem um ajuste à parte (`flash_boss_s`).
- Ao acertar, o herói recupera metade do Alcoolismo máximo e zera a espera da habilidade da arma, da técnica, do poder de raça e do domínio. A barra do domínio não enche. Acertar várias criaturas não multiplica o prêmio, e errar o golpe não dá nada.
- Tudo se ajusta em `data/balance.json`, na entrada `golpes` (`flash_*`).
- Conserto: o número, o som e as faíscas do golpe carregado não apareciam, porque o golpe saía entre dois quadros.
- `PROTOCOL_VERSION` 91: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_black_flash.gd`, e `tests/captura_flash.tscn` tira os quadros do GIF.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.220.0 — Salas maiores

- As salas das masmorras cresceram em área útil: pequenas 25%, comuns 60%, grandes 90%, elite 100%, subchefe 110% e chefe 140%. O número de inimigos continua o mesmo; o espaço a mais tem colunas, blocos, caixas e chão livre.
- Vinte e dois formatos: quadrado, comprido, fundo, em L, em T, em cruz, com colunas, com corredores, com blocos e arenas abertas. Ficam em `data/room_shapes.json`.
- Câmera de masmorra: olha um pouco para a frente do herói e para os inimigos, mostra a sala em vez da parede e se afasta de leve contra subchefes e chefes.
- Setas na borda mostram inimigos da sala e aliados fora da tela. O desenho muda junto com a cor: aliado tem um quadrado, e caído tem uma cruz.
- A caixa fica transparente quando alguém passa atrás dela, e o minimapa mostra o formato de cada sala.
- Vilas, ilhas e arredores não mudam: as masmorras têm a sua própria versão de gerador (`DungeonMap.ROOMS_VERSION`).
- Quem chega aos arredores bem em cima da porta do Bora Bora volta a ouvir a música do lugar, e não a do bar.
- `PROTOCOL_VERSION` 90: os dois aparelhos precisam da mesma versão. O formato do save não muda.

## v0.214.0 — Inferno Baiano, o julgamento

- O domínio do Taroba foi refeito. A cada 10 segundos cai uma espada em cada inimigo, com um pentagrama e a espada avisando 1 segundo antes. Aos 60 segundos vem a Sentença Final: uma espada colossal que atinge a sala inteira.
- Inimigo comum ou elite que fica com pouca vida depois da espada é executado. Subchefes e chefes não.
- Fogo, mãos e demônios têm força própria para comuns, elites, subchefes e chefes. Quem as mãos seguram não anda nem ataca. A tabela está em `docs/design/DOMINIOS.md`.
- No fim do domínio, os inimigos convertidos explodem e ferem quem estiver perto. Se o dono perde a disputa, viram cinzas.
- Visual novo: o Hexu infernal com asas, armadura e a própria espada, e a sala com lava, fogo negro, correntes, fumaça e pentagrama.
- A Espada do Inferno bate 25% mais forte que a arma que ela substitui, com no mínimo 5 de dano.
- Correção: sem a transformação do Hexu, a Espada do Inferno sumia da mão e dava erro desde o visual novo das armas. Agora ela tem a folha de golpes dela.
- Correção: quem saía da sala de um amigo ficava com o domínio dele ativo.
- `PROTOCOL_VERSION` 84: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_inferno.gd`, e `tests/inferno_rede.tscn` joga o domínio inteiro em um ou dois processos.
- Limitações: raio da explosão provisório. O roteiro em dois processos passou antes da junção com a v0.213.0 e não foi repetido depois. Falta testar em celular e com dois aparelhos.

## v0.213.0 — O comércio da vila

- Estufa do alquimista: uma prateleira com cinco selos do Bora Bora, um para cada uso: Ypióca (cura), Matuta (escudo), São João da Barra (velocidade), Gregório (força) e Devassa (elemento na arma). Cada um vem com três cargas, pelo preço do catálogo, e entra no álbum. As essências também estão à venda.
- Mercado: cuscuz, manga, banana e pinha, além das essências e do ferro. A aba Serviços amplia a bolsa três vezes: 150, 250 e 400 de cada item.
- Oficina do pescador: vara básica, reforçada e encantada, isca comum e especial. A melhor vara da bolsa é usada sozinha, e cada lançamento gasta uma isca, a especial primeiro. A missão do Pescador continua dando a vara básica de graça.
- Provador: chapéus, roupas e acessórios custam moedas e ficam na campanha. O que o personagem já usa continua dele. Cores, cabelo e detalhes são de graça.
- Balcões: retrato e nome de quem atende, raridade do item e um segundo toque para confirmar a compra. O anfitrião confere tudo.
- Preços em `data/foods.json`, `data/tools.json` e `data/balance.json` (`alquimia.bag_steps` e `provador`). Quais selos o alquimista vende fica em `data/places.json`.
- `PROTOCOL_VERSION` 83: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda; `inventory.bag` e `wardrobe` são opcionais.
- Arte provisória dos itens novos, em `tools/sprites/gen_vila.py`. O alquimista não tem estoque limitado, como têm os vendedores do bar.
- Ainda não foi testado em celular nem em dois aparelhos.

## v0.211.0 — Eu Vou Contar Pra Minha Mãe

- O domínio da Criança está no jogo. A sala vira um desenho de giz de cera, e a mãe pula no meio dela a cada 2 segundos, soltando bolinhas que ficam no chão e só machucam inimigos.
- Missão "Vou contar tudo", com o Mestre das Expansões: no nível 10 e com o poder Choro, derrotar três gosmas nos arredores e voltar à praça.
- Em dupla, a rede leva só o relógio do domínio e quais bolinhas já foram gastas. Cada aparelho calcula o resto.
- Arte e sala de demonstração do cenário, geradas por `tools/sprites/gen_dominio_crianca.py`.
- `PROTOCOL_VERSION` 81: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Testes: `test_mother.gd`, e `tests/captura_mae.tscn` tira as fotos.
- Limitações: dano provisório. Falta testar em celular e com dois aparelhos.

## v0.210.0 — Inimigos com jeito próprio

- Dez perfis de inimigos: covarde, protetor, estrategista, emboscador, curandeiro, berserker, ladrão, mímico, caçador e controlador. O covarde foge com pouca vida, o emboscador chega por trás das caixas, o mímico finge ser uma delas e o ladrão corre com algumas moedas, que voltam quando ele cai.
- Todo golpe agora mostra no chão o que vai atingir, também o das criaturas comuns e os dos chefes. A forma diz o que fazer: cone, faixa, círculo, tracejado de tiro ou o vulto de quem vai reaparecer. No fim do aviso a borda engrossa e clareia.
- As criaturas comuns também esperam a vez. Atacam juntas até 2 na Cerveja, 3 no Chicletinho e 4 no Destilado; as outras procuram um lado livre.
- Quem morde só acerta para a frente: dá para sair do cone. Golpes de um coração ou mais avisam por mais tempo.
- Justiça: ninguém ataca no primeiro segundo depois que a porta fecha, tiro não nasce mais dentro do jogador, mordida e pancada de chefe não atravessam parede, e quem atira dá a volta na caixa em vez de atirar nela.
- Os perfis ficam em `data/enemy_profiles.json` e a explicação em `docs/design/INIMIGOS.md`. `tests/captura_perigos.tscn` tira as fotos.
- `PROTOCOL_VERSION` 80: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Limitações: falta conferir em celular e com dois aparelhos.

## v0.204.0 — World Alive, etapa 2: sons de ambiente

- Cada lugar tem o seu som: pássaros e mata em Ludegreens e Igarasselva, ondas em Piratobas, brasa em Ardor, vento nos lugares abertos, gotas com eco nas masmorras. A tela inicial tem o mar, e o salão, a brasa.
- A água cresce perto de lagos e rios. Dentro de uma casa, tudo chega baixo e abafado. Na luta e com uma janela aberta, o ambiente abaixa.
- "Ambiente" em Configurações > Áudio, com volume próprio.
- Sete sons sem emenda, calculados por `tools/audio/ambiente.cjs`, sem gravação de ninguém. A mistura de cada lugar fica em `data/ambient_places.json`.
- Testes: `test_ambient.gd`, e `tests/musica.tscn` agora confere o ambiente em cada lugar.
- Limitações: os sons são iguais de dia e de noite, até o relógio do jogo existir. Falta ouvir em celular.
- A rede e o formato do save não mudam.

## v0.203.0 — O Bora Bora de cada região

- Igarasselva ganha o próprio salão, no Bora Bora da trilha: tábua, palha, três janelas abertas para a mata, rede, ventiladores e uma canoa que virou mesa. Ao fundo, a copa pingando.
- Três frequentadores novos, só de lá: Dona Iraci, a raizeira; Biu Canoeiro, que remou a própria desilusão; e Wellington, que veio consertar um código antigo e se apaixonou pelo terminal. Cada um tem conversa com o jogador, 16 animações, costumes e passeio, e os três conversam entre si.
- Nas vilas natais, a janela do salão mostra o lugar: o vulcão em Ardor, a roça em Ludegreens e o mar em Piratobas. Cada uma tem uma lembrança na parede e uma conversa que só se ouve lá.
- Só um salão vive por vez, o da região em que o grupo está, e o pacote de rede leva só a turma dele.
- `region` em `data/rooms.json` guarda uma peça para uma região, e `room` em `data/patrons.json` diz o salão de cada um. As próximas regiões entram por esses arquivos.
- Limitações: Woodlist Old Town, Jangateros e Hellcity ainda não são jogáveis e ficam sem salão. A madrugada, a chuva e a missão 05 esperam o relógio, o clima e o Mestre Sanfona. Não testado em celular.

## v0.202.0 — Armas corpo a corpo redesenhadas

- As 98 armas corpo a corpo têm desenho novo, uma a uma: espada tem fio e guarda, foice tem cabo comprido, lança tem ponta. Antes, muitas eram um bloco colorido de 14 pixels, e várias dividiam o mesmo desenho em outra cor.
- A arma fica em pé, na mão do personagem, do lado certo em cada direção, e acompanha o passo. Antes ela saía deitada do meio do corpo.
- O tamanho acompanha o alcance: um espadão parece um espadão, e a ponta chega perto de onde o golpe acerta.
- Golpes refeitos, com rastro: corte em arco, estocada, soco com uma mão de cada vez, giro completo e instrumentos que balançam. A direção segue a mira, e o ritmo segue a velocidade da arma.
- Cada golpe da sequência da v0.200.0 tem o seu movimento: corte de ida e de volta, estocada, gancho, uppercut, corte duplo, giro e pancada de cima para baixo. Segurar a carga arma o golpe para trás, e o carregado sai com rastro dourado ou laranja, conforme o nível.
- Sombrinhas, guarda-chuva e leques andam fechados e abrem no golpe. Chicote, corrente e mangual esticam.
- A arma nunca é girada pelo jogo: cada uma vem desenhada em 24 ângulos, e os pixels ficam inteiros.
- Os ícones dessas armas no menu, na ferraria e no chão são os novos. Cor, cabo, enfeite e efeito da personalização continuam valendo.
- Dano, alcance, ritmo, rede e save não mudam. `PROTOCOL_VERSION` continua o mesmo.
- Limitações: armas à distância continuam com a arte anterior. Falta conferir em celular.
- Onde mexer: `tools/sprites/golpe_desenhos.py` (desenhos), `scripts/ui/melee_view.gd` (movimento), `move` e `rest` em `data/weapons.json` e `move` em cada golpe de `data/weapon_moves.json`. Fotos: `tests/captura_armas_corpo.tscn`.

## v0.201.0 — O Sino sem Corda e os interiores

- Entram juntas as versões v0.101.0 a v0.104.0: as casas da Vila Inicial e de Igarasselva por dentro, o mapa ampliado de Igarasselva e a Igreja dos Mariapolus. As seções delas estão mais abaixo.
- Missão O Sino sem Corda, em seis etapas: a folha molhada de Davi, o registro de Irmão Bento, os pulsos da lagoa, as placas da cripta, o Mago e a corda de volta no altar.
- Na primeira chegada a Igarasselva o sino toca duas vezes, e os macacos olham a lagoa.
- Davi sai do acampamento para a enfermaria quando entrega a folha, e fica de pé no fim da missão.
- A ordem das placas é a dos pulsos. Errar recomeça sem castigo, e depois de três erros Irmão Bento dá uma dica.
- Descobrir algo antes de aceitar a missão conta, e quem já venceu o Mago não precisa vencer de novo.
- Recompensa: 60 de XP, reputação, o título Guardião do Sino e a estola azul, que se veste ou guarda em qualquer provador ou espelho. Sai uma vez por personagem, mesmo com a bolsa cheia.
- Na dupla, cada um tem o seu progresso, e só uma pessoa por vez monta a ordem das placas. Se a conexão dela cai, a vez fica livre.
- As conversas dentro das salas usam a caixa de fala nova. O Bora Bora de Igarasselva acompanhou o mapa maior.
- Correções: a roupa trocada no provador aparece logo na rua, e a mesa de poções do salão abre a página dos selos.
- Rede: a lista de criaturas vivas vai com um número curto no lugar do id. Com muita criatura, o estado passava do tamanho de um pacote.
- `PROTOCOL_VERSION` 76: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda; os campos novos da ficha são opcionais.
- Conferido no Windows, com dois jogos no mesmo computador. Ainda não foi testado em celular nem em dois aparelhos.

## v0.200.0 — Cada arma com o seu jeito de bater

- Cada tipo de arma tem uma sequência própria de golpes, que recomeça quando se para de bater. A espada termina numa estocada, a adaga atravessa o inimigo, o martelo esmaga em volta, a lança varre, a foice puxa e o cajado termina numa explosão. O dano por segundo de cada arma continua perto do que era.
- **Golpe carregado**: segure o botão Carga (L no teclado) e solte. Há três níveis, com anel e som que crescem. Carregar deixa o passo mais lento, conforme o peso da arma, e esquivar cancela.
- **Esquiva perfeita**: esquivar no instante do golpe deixa o próximo ataque 25% mais forte por até 2 segundos, sem acumular. Cada classe ganha também uma resposta própria, como recuperar escudo ou adiantar a Técnica.
- Os golpes têm peso: pausa curta na tela, criatura que amassa, faíscas na direção do golpe e som conforme o que foi atingido. As armas improvisadas têm sons e pedaços próprios. A pausa é só do desenho, e a partida em dupla não para.
- **Configurações > Combate**: atacar segurando ou com um golpe por toque, impacto dos golpes, câmera lenta e números de dano. Em Interface dá para desligar os clarões.
- Um toque em Atacar um pouco antes da hora agora vale. Golpes seguidos na mesma criatura somam num número só.
- As sequências ficam em `data/weapon_moves.json` e os sons das armas improvisadas em `data/weapon_feels.json`. `tests/captura_golpes.tscn` tira as fotos.
- `PROTOCOL_VERSION` 75: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Limitações: falta conferir em celular e com dois aparelhos. Arcos carregam, mas não têm sequência; armas de disparo e totens não têm nenhum dos dois.

## v0.191.1 — Testes da main de volta

- Na chegada à vila, toca primeiro a música do lugar. A do Bora Bora entra quando a pessoa anda até a porta, ou se afasta e volta. Antes, ela tomava o lugar da outra logo na chegada, porque a vila começa ao lado do bar.
- O anfitrião não manda mais pela rede a recarga dos selos de quem já saiu. Com muita criatura, isso deixava o estado maior que um pacote.
- O corredor de testes espera os testes que levam alguns quadros. O do balcão do Bora Bora terminava depois da contagem, e o resultado dele não valia.
- A prova de estabilidade espera a música da masmorra sair da memória antes de contar. Com o computador ocupado, ela reprovava às vezes.
- `PROTOCOL_VERSION` e o formato do save não mudam.

## v0.191.0 — As músicas do Bora Bora

- Cinco músicas instrumentais originais, de 3 a 3 minutos e meio: Saudade de Mainha (sanfona e violão), Ela Foi Embora (bolero de guitarra), O Último Romântico de Piratobas (balada de sax), Coração Parcelado em Doze Vezes (brega de teclado, com estrofe de doze compassos) e Gaia Interdimensional (brega espacial). De 70 a 94 batidas por minuto.
- No salão a música toca inteira, no balcão um pouco abafada, e na rua só o grave atravessa a parede, mais claro perto da porta. Vale para o Bora Bora de qualquer região.
- A música abaixa enquanto se conversa com um frequentador. Uma luta perto do bar traz a música do lugar de volta.
- A máquina de música do salão foi consertada: cada ficha passa para a próxima, e o jogo diz o nome.
- As músicas são feitas por `tools/audio/bares.cjs`, sem gravação, melodia nem banco de sons de terceiros. O jogo fica cerca de 10 MB maior.
- A rede e o formato do save não mudam. Cada aparelho escolhe a sua música.
- Limitações: a madrugada e a chuva esperam o relógio e o clima do mundo. O som não foi ouvido em celular.

## v0.190.0 — O letreiro desde o primeiro instante

- O letreiro "Casha.sha Adventury" aparece junto com a janela, na imagem parada do Godot, e ondula como bandeira na abertura. O caranguejo pula e bate nele.
- A animação começa bem antes: 1,1 s depois de abrir, no lugar de 3,4 s, medidos no PC. Os módulos do jogo agora carregam em segundo plano, com a tela já se mexendo.
- `ModuleRegistry.start()` monta os módulos. Só a tela de abertura adia essa chamada; testes e cenas abertas direto pelo editor continuam iguais.
- Correção: o teste de fumaça esperava 18 módulos, e a v0.181.0 tem 20. Agora ele conta pela lista.
- `-- --ate-o-titulo` abre o jogo, espera o título e fecha. O `tools/check` usa isso.
- `PROTOCOL_VERSION` e o formato do save não mudam. Falta conferir em celular.

## v0.181.0 — Missões e rumores do Bora Bora

- Quatro missões secundárias, contadas pelos frequentadores do salão:
  - **Minha Muié Me Deixou**, de Seu Ednaldo: siga os rastros da fotografia pela vila. Rende moedas, experiência, reputação e o título Conselheiro Amoroso.
  - **Quem Ama Cuida**, de Dona Creuza: ouça os dois lados de uma briga antes de decidir. Há três decisões, e uma delas só aparece para quem investigar o chão.
  - **Gaia Interdimensional**, de Jailson: entre na Gruta do Espelho, na trilha de Igarasselva. Rende o Fragmento Dimensional, a moldura com chifrinhos e o título Fiscal de Gaia.
  - **O Último Romântico**, de Valdir: leve uma carta de ônibus até Jurema. Tem três finais.
- As duas últimas pedem a passagem de ônibus. Depois de cada missão, o frequentador muda a conversa conforme o final.
- 15 rumores: pergunte "O que o povo anda dizendo?" no salão. Cada um é verdade, meia verdade ou conversa fiada, e só se descobre indo conferir. Conferir rende 10 moedas, uma vez.
- "Missões", no menu, virou o Diário: uma página de missões, com as amizades do Bora Bora, e outra de Rumores.
- O mapa aponta as pistas que faltam e a porta do bar quando a pessoa está no salão. O brilho de uma pista só aparece para quem a procura.
- A tela de Troféus rola, e aceita troféus que vêm de missões.
- Correções: a fonte do jogo não tinha aspas, e elas saíam como um quadradinho. O retrato na conversa dentro dos cômodos voltou a abrir depois da caixa de fala nova.
- No cooperativo, missões, pistas, finais e rumores são de cada jogador.
- `PROTOCOL_VERSION` 69: os dois aparelhos precisam da mesma versão. O formato do save não muda: `journal.quests` ganha `clues` e `ending`, e `journal.rumors` é novo e opcional.
- Limitações: "A Música que Ela Gostava" espera o Mestre Sanfona, e as músicas próprias, a chuva e a madrugada vêm depois. Não foi testado em celular nem em dois aparelhos, só com dois jogos no mesmo computador.
- Onde mexer: `data/quests.json`, `data/rumors.json`, `data/spots.json` (pistas) e `data/npcs.json` (`witness`, `after`, `clue`, `ending`, `needs`).

## v0.180.0 — O salão do Bora Bora

- O Bora Bora da vila natal ganhou um salão, por uma passagem ao lado do balcão. Ronaldo, Cleitinho e a loja continuam iguais. Nos outros mapas o bar ainda não tem salão.
- O salão tem azulejo, piso quadriculado gasto, lâmpadas amareladas, ventiladores girando, televisão com futebol inventado, dominó, sinuca, máquina de música, caixa de som, palco, fotografias, quadro de avisos, relógio, calendário e janelas.
- Sete frequentadores: Seu Ednaldo, Jailson, Robson, Dona Creuza, Valdir, Betinho e Gilvan. Cada um tem desenho, costumes, passeio e conversa com escolhas próprios, e lembra de quem já conversou.
- 16 animações para cada um, de 6 a 10 quadros, e oito balões de pensamento.
- Eles conversam entre si: 16 conversas, uma fala por vez, com pausa entre elas. Todas passam antes de uma se repetir. Quem chega perto ganha um oi.
- No cooperativo o anfitrião comanda a cena, e todos no salão veem os mesmos gestos e falas. A conversa com o jogador é de cada um.
- Móveis do salão ocupam lugar no chão. Portas internas, `zones`, `solid` e `decor` em `data/rooms.json` usam os mesmos nomes da branch `interiores`.
- `PROTOCOL_VERSION` 66: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Limitações: ainda sem música nem sons próprios, e as janelas mostram sempre dia claro. As missões e os rumores vêm na próxima parte. Não foi testado em celular nem em dois aparelhos, só com dois jogos no mesmo computador.
- Onde mexer: `data/patrons.json` (lugar, costumes e passeio), `data/patron_chats.json` (conversas entre eles), `data/npcs.json` (conversas com o jogador) e `tools/sprites/salao_bora.gd` (desenhos).

## v0.170.0 — World Alive, etapa 2: música, primeira parte

- Cinco músicas no jogo. "Coração de Aventureiro" ou "Cantaroladas de um bebo" (xote ou brega) tocam no título, no salão, nas vilas, nos interiores e nos caminhos; "Punho de Aço", nas masmorras; "Baque da Fera", quando a sala do chefe se fecha.
- Configurações > Áudio > Música de base escolhe entre as três. A escolha fica em cada aparelho, e na masmorra vale a partir da volta à vila.
- Um gerenciador só (`MusicManager`) faz todas as passagens. A música não recomeça a cada sala, luta ou andar, e a de base volta de onde parou.
- Na masmorra, a faixa começa abafada e abre com a luta: conta criaturas perto, elites, chefes, tiros, pouca vida, aliado caído, poder e domínio. Depois espera 4,5 s antes de acalmar.
- A música abaixa com menu, mapa, bolsa e conversas, e na abertura de um domínio. Cala no resultado e no fliperama, que tem música própria.
- `docs/AUDIO.md` explica os ajustes e registra a origem das faixas.
- Testes: `test_music.gd` e `tests/musica.tscn`, que percorre o jogo do título ao chefe e pode gravar o som.
- Limitações: as faixas são gravações prontas, então a intensidade abre um filtro em vez de somar instrumentos. As faixas de cada região, chefe e domínio, os sons ambientais e os novos canais de volume ficam para as próximas partes. Ao fechar o jogo tocando, o Godot avisa de 2 recursos em uso; não afeta a partida. Falta ouvir em celular.
- Conferido: 584 testes, já com as duas armas, o caminho da música, trocas de tela e saídas sozinho e em dupla (dois jogos no mesmo computador, cada um com a sua música de base).
- `PROTOCOL_VERSION` 68: junta as mudanças de rede da v0.168.0 e da v0.169.0. O formato do save não muda.

## v0.169.0 — Duas armas por personagem

- Cada personagem anda com duas armas, fora os punhos (`max_weapons` em `data/balance.json`). Pegar outra do chão troca pela que está na mão. A segunda arma ocupa sozinha o espaço vazio.
- A arma trocada fica no chão, só para o dono, e usar de novo desfaz a troca. Como tudo no chão, ela se perde ao mudar de andar ou de mapa, e o jogo avisa. O anfitrião troca as instâncias de lugar, então nenhuma se duplica.
- Campanhas com mais de duas armas não perdem nenhuma: ficam a que está na forja, a da mão e a do outro espaço, e o resto vai para o baú. O formato do save não muda.
- Comprar e fabricar com as duas mãos ocupadas manda a arma da mão para o baú, e a tela diz qual foi. Retirar do baú troca do mesmo jeito. Vender e desmontar valem também para as armas do baú. Só a arma da mão fica presa para vender, desmontar e guardar.
- A arma do chefe cai no chão para quem já tem duas. Na troca entre jogadores, dá para oferecer a arma da mão.
- Não troca: com os punhos na mão, com arma acima do nível, com a arma da mão na forja ou com a Espada do Inferno na mão.
- A caixinha do botão Arma mostra só as duas. O botão ganhou um ícone de setas quando há o que alternar.
- O botão Usar saiu da tela. Atacar vira Usar quando há algo para usar e nenhum inimigo à vista a menos de 96 pontos ou do alcance da arma, depois de 0,35 s sem toque. Volta a Atacar na hora. Levantar um aliado caído vale mesmo na briga. As teclas e o controle continuam separados. A Técnica foi para o lugar do Usar.
- A Fusão Arcana agora se chama Fusão Alcoólica, com o nome no alto da aba Fundir. As versões antigas deste arquivo mantêm o nome da época.
- `PROTOCOL_VERSION` 67: os dois aparelhos precisam da mesma versão. Falta conferir em celular e em dois aparelhos.

## v0.168.0 — World Alive, etapa 1: estabilidade

- Rede: numa luta com 13 criaturas, o estado do mundo tinha 3.000 bytes, mais que o dobro do que o Wi-Fi leva inteiro (1.392). Perder um pedaço perdia o estado todo. Agora ele vai comprimido (952 bytes no mesmo caso) e, com muita criatura, as que sobram seguem em outro pacote.
- Memória: abrir o terminal, entrar numa casa sem música, fechar o resultado do fliperama ou pedir a bolsa com outra janela aberta deixava uma peça esquecida na memória a cada vez. Não deixa mais.
- Masmorras: nenhum recurso nasce encostado numa saída. Colher vem antes de sair, e com a bolsa cheia dava para ficar sem conseguir passar.
- Os menus só pegam o foco se ainda estiverem na tela, o que acaba com 37 avisos de erro por rodada de testes.
- `PROTOCOL_VERSION` 66: os dois aparelhos precisam da mesma versão. O formato do save (3) não muda.
- Testes: um nó esquecido fora da árvore agora reprova; `tests/estabilidade.tscn` repete as trocas de tela e confere que nada se acumula; `tests/campanhas.tscn` abre, grava e reabre campanhas antigas. A suíte pode ser repartida com `--parte=1/3`.
- Conferido: 565 testes, trocas de tela sozinho e em dupla (dois jogos no mesmo computador) e 4 campanhas da v0.21.0.
- Limitações: ao fechar o jogo, o Godot ainda avisa de 8 objetos que sobram; durante o jogo a contagem não cresce. Não foi testado em celular nem em dois aparelhos.

## v0.167.0 — Caixa para as falas

- As falas dos NPCs aparecem numa caixa com letras brancas e fundo pixelado, que mistura preto suave, vermelho e laranja: as conversas da vila, quem mora nas salas, a saudação dos vendedores do Bora Bora, o motorista durante a viagem e a ligação da chefia na Hora Extra.
- Os avisos no alto da tela e a dica de com quem falar, que eram letras soltas sobre o cenário, usam a mesma caixa. Sem texto, a caixa some.
- A moldura é de cordel, com tampinhas de garrafa nos cantos. As conversas ganham bandeirinhas de São João, o nome do NPC numa placa de madeira e o caranguejo sentado na borda.
- O fundo é desenhado por `SpeechStyle`, no tamanho de cada caixa. A moldura fica em `assets/ui/fala.tres`, e tudo é aplicado por `SpeechBox`. A arte sai de `tools/sprites/caixa_fala.gd`.
- Chefes e subchefes falam numa caixa própria: roxa, com dois chifres, caveiras nos cantos e o nome deles. Falam quando aparecem e quando a vida chega a 35%, sem parar a luta. As falas ficam em `data/boss_lines.json`.
- O protocolo e o formato do save não mudam.

## v0.166.0 — Abertura animada

- O jogo abre numa tela animada (`scenes/menus/carregando.tscn`). O caranguejo da logo sai da imagem parada, pula na água, balança a garra e a lata e pisca, enquanto o sol nasce com o carregamento. No fim, uma onda cobre a tela e o título aparece por baixo.
- A barra mostra o carregamento real do título, com 3 s no mínimo para a animação. Tocar ou apertar uma tecla passa assim que tudo carregou.
- A imagem parada do Godot não tem mais tempo mínimo de 0,9 s. Ela continua aparecendo enquanto o motor inicia.
- `PROTOCOL_VERSION` e o formato do save não mudam. Falta conferir em celular.

## v0.165.0 — Salvar jogo, botões que respondem e ícones

- "Salvar jogo" no menu, na campanha sozinha e na sala por Wi-Fi. O menu avisa se salvou. Na sala, quem grava é o aparelho do anfitrião, inclusive o personagem do amigo.
- O jogo também salva sozinho a cada minuto. Antes, moedas, itens e armas pegos entre um acontecimento e outro se perdiam se o jogo fechasse de repente.
- Salvar no meio da masmorra guarda o personagem, não a expedição: a volta é pela vila.
- Todos os botões clareiam sob o mouse e respondem ao aperto, inclusive os de toque da exploração. Vale também para botões de telas novas (autoload `ButtonFeel`).
- Configurações com um ícone em cada categoria e em cada opção. Missões em caixas, cada uma com o seu ícone. Encerrar o jogo ganhou ícone próprio.
- Correção: na lista de teclas, a última linha ficava por baixo do aviso.
- O formato do save e a rede não mudam.

## v0.164.1 — Menu menor

- A janela do menu encolheu e o escurecimento caiu pela metade, então o jogo aparece em volta. Vale também para as confirmações e para a aventura interrompida.
- Nomes mais curtos para caber: Continuar, Ficha, Habilidades, Abandonar, Sair do mundo, Tela inicial e Fechar jogo. A confirmação continua explicando cada saída.
- Os dados, os saves e a rede não mudam.

## v0.164.0 — Inferno Baiano e o Guardião das Rachaduras

- Domínio do Taroba, para quem tem o poder Hexu no nível 10. A sala vira um cofre de obsidiana, e as caixas viram jarros com caveiras, que continuam quebrando.
- Entrada: braços negros prendem todos os inimigos da sala por 5 s. Prender impede de andar, não de atacar.
- Queimadura na sala inteira: 2% da vida máxima por segundo nos comuns e 1% nos chefes, até tirar no máximo 50% da vida do chefe por domínio.
- Cada inimigo que cai solta um demônio guiado. Ele converte um inimigo comum em aliado até o fim do domínio, ou tira 2% da vida máxima de elites, subchefes e chefes. Converter não solta outro demônio.
- A Espada do Inferno ocupa a arma que estava na mão. Trocar de arma passa para a outra.
- O Hexu ganha a forma infernal dentro do domínio, com o mesmo corpo e os mesmos bônus.
- Missão "O tesouro lacrado", com o Mestre das Expansões: um pentagrama escondido nos arredores leva o grupo ao Cofre Rachado, uma sala com o Guardião das Rachaduras. Ele tem três golpes com aviso: chifrada em linha, braços que saem do chão e anel de fogo com abertura.
- Os dados da missão dizem qual domínio ela libera (`domain`), onde as vitórias contam (`where`) e qual arena ela abre (`arena`).
- `PROTOCOL_VERSION` 65: os dois aparelhos precisam da mesma versão. O formato do save (3) não muda.
- Provisórios: dano e ritmo da espada, dos aliados e do Guardião. Faltam os sons e o teste em celular e em dois aparelhos.

## v0.163.0 — Junta com as salas maiores e as caixas

- Traz a v0.153.0: masmorras com o dobro da área, caixas que quebram, o combate novo e o Mestre das Expansões.
- José Delivery escolhe a vaga nas salas maiores sem encostar em caixa e com caminho livre até ele.
- `PROTOCOL_VERSION` 64. O formato do save não muda.

## v0.162.0 — José Delivery

- José Delivery para a moto em cada andar das masmorras depois da primeira luta vencida, e pisca o farol duas vezes ao chegar. Ele fica na sala vencida; se ela leva ao próximo andar ou é a do chefe, espera na sala de descanso ou na entrada.
- A caixa segue a dificuldade: 4 selos na Cerveja, 5 no Chicletinho e 6 no Destilado, uma unidade de cada, sem taxa. Ele nunca traz épico nem lendário.
- Cada andar traz outros rótulos, e voltar ao andar não repõe a caixa. Com criatura por perto ou sala fechada, ele não vende.
- A vaga da moto sai do tamanho da sala e do que já está no chão, sem coordenada fixa.
- `PROTOCOL_VERSION` 63. O formato do save não muda.
- Limitações: não foi testado em celular nem em dois aparelhos, só com dois jogos no mesmo computador.

## v0.161.1 — Junta com as salas secretas

- Traz a v0.120.0 das masmorras: sala secreta, baú trancado, recursos no chão e a barra de vida do chefe.
- `PROTOCOL_VERSION` 62. O formato do save não muda.

## v0.161.0 — Bora Bora, Ronaldo e Cleitinho

- Todo mapa aberto tem um Bora Bora: as vilas, os arredores, Igarasselva e a trilha da mata. A placa traz um aratu vermelho entre dois B, e o telhado muda com o lugar: palha, folhas ou cobre. Onde o bar não cabe, entra um quiosque.
- O salão tem saída à vista, balcão em L e varanda. Entrar toca duas notas, e só quem entra muda de tela.
- Ronaldo traz 12 selos comuns, incomuns e raros. Cleitinho tem 4 épicos e 1 lendário, que só ele vende. O saldo aparece antes da prateleira, e a compra pede confirmação.
- Cada compra vale 3 cargas. A remessa muda depois de uma expedição concluída, nunca pelo relógio. Sair, voltar ou fechar o jogo não repõe o que acabou, e um rótulo só volta depois que a fila inteira passou.
- No cooperativo o estoque é um só, guardado por quem criou a partida: de dois pedidos pela última unidade, só o primeiro paga. Pedido repetido não cobra de novo.
- Quem está dentro de um cômodo não é visto nem ferido pelas criaturas da rua.
- O lugar do bar nos mapas fixos fica em `data/bars.json`; os vendedores, em `data/sellers.json`. Um mapa novo ganha o bar sozinho.
- `PROTOCOL_VERSION` 61, com `bora.visit`, `bora.buy` e `bora.leave`. O formato do save continua 3: o estoque fica em `world_changes.bora`.
- Limitações: José Delivery chega na próxima versão. Não foi testado em celular.

## v0.160.0 — Selos no lugar das poções

- As poções viraram 95 selos de coleção. Cada rótulo leva a receita de uma poção antiga, com o mesmo efeito, a mesma duração e a mesma recarga. Os 22 épicos e lendários mudam só o visual: raridade e preço nunca dão mais força.
- Os rótulos são peças lacradas. A magia vem do selo: ninguém bebe, e não há embriaguez nem bônus por álcool. As moedas são só do jogo.
- A bolsa ganhou o Álbum, com os rótulos já conseguidos, o efeito de cada um e quem vende. Dali o selo vai para um dos cinco atalhos.
- Atalho sem cargas se completa sozinho com as da bolsa. Dois rótulos com o mesmo efeito dividem a recarga.
- Saves antigos passam sozinhos: receita, cargas, apelido e efeitos ativos ficam iguais. Antes da passagem, o jogo guarda uma cópia da ficha. Uma poção que ele não reconheça fica guardada, sem uso, em vez de sumir.
- O mapa das 300 receitas está em `docs/bora_bora/RELATORIO_POCOES.md`.
- `PROTOCOL_VERSION` 60, com o pedido `alchemy.equip`. O formato do save continua 3, só com campos opcionais.
- Testes: cada conjunto começa com a contagem de pedidos zerada, para a ordem deles não importar.
- Limitações: por enquanto os selos só vêm do preparo; as lojas chegam na próxima versão. Não foi testado em celular.

## v0.153.0 — Combate novo com salas maiores e domínio

- Junta a v0.152.1 da main: salas com o dobro da área, caixas que quebram, Mestre das Expansões e Feijão com Farinha. Valem com as três dificuldades, os elites, as armadilhas, as salas secretas e os chefes novos.
- O domínio também congela os inimigos humanoides, as armadilhas e os golpes de chefe durante a abertura e a disputa.
- `PROTOCOL_VERSION` 52: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Falta testar em celular e em dois aparelhos.

## v0.152.1 — Chefes atrás das caixas

- Corrige chefes e criaturas que ficavam parados quando uma caixa escondia o jogador no começo da luta. Agora todos acordam quando a sala fecha.
- Quem persegue segue o caminho livre em volta das caixas, sem ficar preso nas quinas.
- `PROTOCOL_VERSION` 51 e o formato do save não mudam.

## v0.152.0 — Masmorras maiores e com caixas

- As salas das masmorras têm cerca do dobro da área: de 11 a 14 células de largura por 9 a 11 de altura, e 14 por 11 na do chefe. O número de salas não muda.
- Caixas no meio das salas de luta, do tesouro e dos chefes. Elas bloqueiam a passagem, a visão e os tiros, e quebram com dois golpes. Ataques, tiros, explosões de poção, habilidades de linha e de explosão e a pancada dos chefes acertam as caixas.
- As caixas ficam longe das paredes e das passagens, e nunca prendem ninguém. O anfitrião decide quando uma quebra, e o amigo vê o mesmo.
- As criaturas enxergam a sala inteira e contornam as caixas para perseguir.
- `PROTOCOL_VERSION` 51: os dois aparelhos precisam da mesma versão. O formato do save (3) não muda.
- Provisórios: a arte e a quantidade de caixas, que ainda não soltam nada. Falta testar em celular e em dois aparelhos.

## v0.151.0 — Mestre das Expansões e Feijão com Farinha

- O Mestre das Expansões chega à praça da Vila Inicial. No nível 10, quem usa o poder Robô de Lixo recebe a missão O chamado das latas: derrotar três gosmas nos arredores e voltar.
- A missão libera Feijão com Farinha, a expansão do Mendigo. Causar e receber dano na masmorra enche a barra. Com 100%, o botão Domínio ou a tecla G transforma a sala por até 60 s, com três robôs e chuva de entulho. Depois vêm 20 s de fadiga e a recarga.
- Com dois Mendigos, um pode disputar o domínio do outro por toques. Se alguém cai da conexão, valem as regras da v0.150.0, e voltar não apaga a fadiga nem a recarga.
- `PROTOCOL_VERSION` 50: os dois aparelhos precisam da mesma versão. O formato do save (3) não muda, e fichas antigas continuam valendo.
- Provisórios: a prova das três gosmas, dano dos robôs e do entulho e ritmo da carga. Os domínios dos outros personagens e dos chefes ainda não existem. Falta testar em celular e em dois aparelhos.

## v0.150.0 — Regras da Expansão de Território

- O núcleo preserva carga e penalidades ao atualizar a ficha. Trata desconexões e devolve a carga ao desafiante quando a sala encerra a disputa.
- Limite provisório de 15 toques por segundo por jogador. Chefes elegíveis têm uma tentativa por batalha e ficam atordoados por 5 s se perderem a disputa.
- O README e a referência de habilidades passam a exibir Cachorro Ouvido. O ID continua `peludinho`.
- Oito testes novos para o núcleo. Combate, Mestre e multiplayer ficam para uma integração posterior. Protocolo 20 e save 3 preservados.

## v0.120.0 — Salas secretas, baús trancados e recursos

- Cada andar das expedições esconde uma sala secreta. A pista é uma parede rachada: chegue perto e use para derrubar. Se ela fica numa sala de luta, vença a sala antes. Dentro há um baú e recursos.
- A sala do tesouro ganhou um baú trancado, que custa 40 moedas. Ele sai pelo menos raro, dá preferência a armas incomuns ou raras e inclui Ferro Bruto.
- Quatro recursos por andar, entre minério e ingredientes. Em grupo, cada jogador colhe a sua parte.
- Barra de vida com o nome do chefe ou subchefe no alto da tela. As cópias dele não aparecem nela.
- Três perks que esperavam por isto agora entram nas ofertas: Olho de Águia, Chave Mestra e Caçador de Tesouros (20 pontos a mais no sorteio da raridade das armas dos baús).
- Os testes passam em qualquer ordem: cada suíte numera os pedidos do zero.
- `PROTOCOL_VERSION` 38: os dois aparelhos precisam da mesma versão. O formato do save não muda.
- Limitações: preços e quantidades são provisórios (`achados` em `balance.json`). O vendedor das masmorras vem com a expansão de bebidas. Ainda não foi testado em celular nem em dois aparelhos.

## v0.119.0 — Mago por dificuldade

- O Mago muda com a escolha. Cerveja: rajada de Zero Um e 2 macacos. Chicletinho: feixes cruzados, 4 macacos e troca de portal. Destilado: tempestade binária, clones, macacos de elite e a fase final ERRO 404, em que o chão falha em xadrez.
- Cinco inimigos novos na masmorra dele: Discípulo Zero, Vigia Um, Escriba Binária, Domador de Ecos e Sentinela 01.
- Troféu do Mago: moldura e o título "404: Derrota Não Encontrada". Ele ainda não tem arma de chefe, por isso não há visual de arma.
- `PROTOCOL_VERSION` 37. O formato do save não muda. Vida, dano e quantidades são provisórios.

## v0.118.0 — Junção com Igarasselva

- Junta a v0.100.1: saves protegidos, trilha e masmorra do Mago, e as armas por região.
- A masmorra do Mago também pede Cerveja, Chicletinho ou Destilado, com elites, armadilhas e recorde. Os golpes dele ainda são os mesmos nas três.
- `PROTOCOL_VERSION` 36: os dois aparelhos precisam da mesma versão. O formato do save não muda.

## v0.117.0 — Ilhinha de bebidas e troca de arma menor

- A troca de arma virou uma caixinha no canto, perto do botão Arma, só com os desenhos e o nome da arma na mão. Um toque fora fecha.
- As bebidas ficam numa ilhinha flutuante no alto da tela, só com as escolhidas. Os três pontinhos abrem a escolha; começa com as três primeiras.
- As teclas 1 a 5 continuam servindo para as cinco bebidas, mesmo as que não estão na ilhinha.
- A escolha fica guardada no aparelho (`drinks` nas preferências). `PROTOCOL_VERSION` continua 35.
- Ainda não foi testado em celular.

## v0.116.0 — Troféus das expedições

- A primeira vitória com Rank S no Destilado contra Renato, Rita ou Malucaca rende três coisas: um visual exclusivo da arma daquele chefe, uma moldura para o retrato e um título.
- Três desafios a mais dão títulos: vencer as três masmorras no Cerveja, vencer as três no Destilado e tirar Rank A nas três no Chicletinho.
- Tela "Troféus", aberta pela ficha: mostra o que falta e põe ou tira cada parte. Nada disso muda atributos.
- O visual da arma vale para quem ganhou o troféu. Numa troca entre jogadores, ela volta ao desenho normal.
- O resultado da masmorra avisa quando sai um troféu novo.
- `PROTOCOL_VERSION` 35: pedido `world.trophy` e o campo `trophies` no resultado. O save só ganha `journal.honor`, opcional.
- Limitações: o Mago e o Obelisco ainda não têm troféu; não foi testado em celular.

## v0.115.0 — Trocar de arma na luta

- Segurar o botão Arma (ou a tecla dele) abre uma faixa com as armas que o personagem já consegue usar. Um toque põe a escolhida na mão. Sozinho, o jogo pausa enquanto a faixa está aberta, como na bolsa; em dupla, a luta continua.
- Um toque rápido continua alternando entre as duas armas equipadas. Se as duas forem a mesma, ele abre a faixa.
- Personagem novo continua começando só com os punhos, agora com um teste que cobre todas as linhagens.
- `PROTOCOL_VERSION` continua 34. Ainda não foi testado em celular.

## v0.114.0 — Chicletinho, aura vermelha e armadilhas

- A dificuldade intermediária agora se chama Chicletinho, também no cartão.
- Todo inimigo tem contorno e brilho vermelhos no chão. Os elites mantêm o contorno da cor do modificador, com o mesmo brilho vermelho embaixo.
- Espinhos nas salas de luta em todas as dificuldades: avisam, sobem, acertam uma vez e recolhem. Runas que estouram no Chicletinho e no Destilado.
- Só no Destilado: salas com névoa, lodo ou teto caindo; salas de sobrevivência de 40 segundos; e o subchefe pode aparecer numa sala comum. Os dois últimos, no máximo uma vez por andar.
- `PROTOCOL_VERSION` 34: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Os números são provisórios. Ainda não foi testado em celular nem em dois aparelhos.

## v0.113.0 — Chefes por dificuldade

- Renato: cortinas de fumaça no Cerveja; sósias e sumiços curtos no Chicletinho; no Destilado, sósias que atacam juntos e, na fase final, a fumaça toma parte da sala.
- Rita: chicotes de cabelo no Cerveja; combos e quebra-chão em sequência no Chicletinho; no Destilado, ondas de choque, cabeçadas e troca entre cabelo e força bruta. Com meia vida, ela assume a segunda forma.
- Malucaca: gosma e bananas no Cerveja; mais gosma e macacos no Chicletinho; no Destilado, chuva de bananas, bandos maiores e, na fase final, o chão vira gosma.
- Os subchefes e o obelisco também ganham golpes no Chicletinho e no Destilado. A masmorra da campanha, sem dificuldade, não mudou.
- Todo golpe tem aviso no chão de pelo menos 0,4 s. As cópias não valem prêmio e somem com o chefe.
- `PROTOCOL_VERSION` 33: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Os números são provisórios. Ainda não foi testado em celular nem em dois aparelhos.

## v0.112.0 — Inimigos de elite

- Qualquer sala de luta pode ter elites: 5% por inimigo no Cerveja, 15% no Chicletinho e 30% no Destilado, até um, dois e três por sala. A sala de elite dos andares sempre traz um.
- Oito modificadores: Frenético, Blindado, Elétrico, Congelante, Duplicador, Regenerador, Sombrio e Guardião. No Destilado, um elite pode juntar dois que combinem.
- Dá para reconhecer de longe: contorno brilhante, coroa, faíscas, nome colorido, barra de vida maior e o símbolo de cada modificador. Auras e pulsos aparecem no chão, e o pulso elétrico avisa antes.
- Elites têm mais vida e dano e deixam mais moedas e materiais. A cópia do Duplicador some sozinha e não vale prêmio.
- `PROTOCOL_VERSION` 32: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Os números são provisórios. Ainda não foi testado em celular nem em dois aparelhos.

## v0.111.0 — Cerveja, Chicletinho e Destilado

- Toda masmorra pede uma dificuldade antes de ser gerada, inclusive as Ruínas Antigas. A tela mostra as três cartas, os modificadores, as recompensas, o melhor rank e quantas vezes você venceu. Tocar numa carta não começa nada: só Confirmar expedição.
- A dificuldade muda vida, dano, velocidade, quantidade e tempo de aviso dos inimigos, a vida dos chefes, quantos atacam juntos, a reação deles e o que você ganha de XP, moedas e materiais. Nenhum golpe avisa por menos de 0,4 s.
- Em dupla, o anfitrião propõe, o amigo vê e confirma, e só então o andar é gerado. Sem resposta em 30 segundos, o convite acaba. O aumento por jogador é separado da dificuldade e tem teto.
- Rank D, C, B, A ou S ao vencer o chefe, pela vida perdida, pelas quedas e pelo tempo. Ele não depende da dificuldade. Agora o material do chefe e a missão que pede rank funcionam no jogo.
- Tela de masmorra concluída, com rank, tempo, prêmio e aviso de recorde. Os recordes ficam separados por dificuldade.
- `PROTOCOL_VERSION` 31: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Os números do rank e o prêmio em moedas são provisórios. Elites com modificadores e golpes novos dos chefes por dificuldade vêm nas próximas versões. Ainda não foi testado em celular nem em dois aparelhos.

## v0.110.0 — Inimigos humanoides e combate em três tempos

- Quinze inimigos humanoides, cinco em cada masmorra inicial, com arte própria, quatro direções e doze ações animadas. Eles se juntam às criaturas que já existiam.
- Cada um luta do seu jeito: combos, chicote, investida, arco, magia com teletransporte, escudo, martelo com onda de choque, cura e raízes.
- Todo golpe deles tem aviso, execução e recuperação. A área aparece no chão antes, o dano só vale nos quadros em que a arma passa, e cada golpe acerta uma vez.
- Em grupo, só dois atacam cada jogador ao mesmo tempo. Os outros cercam, procuram espaço, protegem quem atira ou curam.
- Bloqueio pela frente, defesa que quebra e dano maior pelas costas. As reações deles levam um tempo, e nenhuma lê o seu comando.
- Efeitos novos: poeira, fagulhas no escudo, lascas ao quebrar a defesa, onda de choque, brilho de conjuração, pausa de impacto e acerto crítico mais visível. O tremor da câmera segue a opção das Configurações.
- Sons curtos para golpes, bloqueios, ondas e curas, no volume Efeitos.
- As criaturas antigas também ficam abertas por um instante depois de atacar.
- `PROTOCOL_VERSION` 30: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Os números são provisórios. Os cinco inimigos do Mago já têm a arte no projeto e entram com a masmorra de Igarasselva. Ainda não foi testado em celular.

## v0.104.0 — A Igreja dos Mariapolus

- A igreja fica na clareira entre a vila e a lagoa e aparece no mapa depois de descoberta. A fachada tem azulejos, sino e asas douradas, e não dá para andar atrás dela.
- Quatro salas ligadas: nave, arquivo à esquerda, enfermaria à direita e a cripta atrás do altar. Sempre dá para voltar à nave.
- Padre Amaro, Irmã Luzia e Irmão Bento têm desenho próprio em quatro direções, passeiam, gesticulam e conversam com retrato. Davi, o aventureiro, descansa na enfermaria.
- A linhagem Mariapolus tem saudação própria e lê a inscrição do arquivo. Uma passiva emprestada não conta; o Personalizável que herdou a linhagem, sim.
- No santuário da lagoa, a água mostra três pulsos com forma, som e legenda. Dá para rever sem limite, e a ordem muda em `data/balance.json` (`sino`).
- Quem já viu os pulsos abre a cripta, e quem está junto entra também. Lá embaixo, as três placas acendem para todos.
- Entrar na igreja não renova recargas nem a autorressurreição.
- `PROTOCOL_VERSION` 24: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda; `sheet.bell` é opcional.
- Ainda não foi testado em celular nem em dois aparelhos.

## v0.103.0 — Igarasselva cresce

- O mapa de Igarasselva passa de 32x20 para 96x64 células. A vila antiga continua igual, no centro de baixo, com os quatro lugares e a trilha da mata.
- Noroeste: duas cachoeiras ligadas por pontes e uma gruta atrás da água. O som da água aumenta perto dela.
- Oeste: acampamento com barracas, fogueira e tocos para sentar.
- Sudoeste: baú escondido na árvore ancestral. O Caramelo fareja, ou basta seguir os cogumelos acesos.
- Nordeste: nas passarelas, os macacos ensinam o sinal do pulo. O círculo enche, e só então eles caem. Ali ninguém se machuca.
- Sudeste: a lagoa cresceu e tem um santuário, com pedras para chegar dos dois lados.
- Norte: três arcos de pedra levam ao portal 01. Ele leva quem já venceu o Mago até a entrada da masmorra. Quem ainda não venceu continua indo pela trilha da mata.
- Os lugares aparecem no mapa depois de descobertos.
- Vila Inicial: as três torres deram lugar às passagens da Gosma, dos Fios e da Fumaça, que levam à entrada das ruínas. Os ids e a missão Bom Dia, Vila continuam valendo.
- Fichas antigas voltam ao mesmo ponto da vila, e o que já tinha sido explorado continua conhecido.
- O terreno é editável em `tools/sprites/gen_mapa_igarasselva.py`.
- `PROTOCOL_VERSION` 23: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda; `location.map` e `explored.mapa` são opcionais.
- Ainda não foi testado em celular nem em dois aparelhos.

## v0.102.0 — Igarasselva por dentro

- Os quatro lugares de Igarasselva abrem: terminal, refúgio da Jurema, feira coberta e Arcade.
- Terminal: guichê com a volta para a vila, mural das rotas na mata e recado do motorista.
- Refúgio: o Macaquinho Travesso anda pela ponte de corda e o Sapo Curandeiro fica no tanque, quando já são seus e não saíram com você.
- Feira: essências da mata para comprar, balcão para vender materiais e peixes, e a mesa do Tião da Mala com as mesmas armas e os mesmos níveis de antes.
- Sala 01, atrás do Arcade: recordes, conquistas e o emblema do macaco. O 01 acende conforme a missão Zero ou Um avança.
- `PROTOCOL_VERSION` 22: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda.
- Ainda não foi testado em celular nem em dois aparelhos.

## v0.101.0 — Vila Inicial por dentro

- As 12 casas da Vila Inicial abrem. Cada uma tem móveis com colisão, luz, uma peça que se mexe, falas e um serviço. A Dona Zefinha ganhou a cozinha e o Arcade ganhou a galeria, atrás de portas internas.
- Cartógrafo: mapa com pistas, regiões e chefes, e um telescópio para o lago.
- Quarto do aventureiro: baú, cama, espelho e um pedestal para expor uma conquista.
- Ateliê de costura: provador que mostra a roupa antes. Só muda quando confirma.
- Mercearia: compra e venda por quantidade, com total e espaço na bolsa. A balança voltou.
- Depósito: baú para essências, peixes, comidas, materiais e armas, dividido com o baú do quarto. Sem espaço, nada se move.
- Ferraria, estufa, oficina de pesca, casa dos companheiros e terminal: cada peça abre a sua parte do serviço antigo. A pesca tem um quadro de encomendas, e a estufa, fichas das plantas.
- Quem sai do jogo dentro de uma sala volta para ela. Se a sala não existir, volta para a porta.
- Na dupla, o anfitrião confere portas internas, cama, baú, compras e encomendas.
- `PROTOCOL_VERSION` 21: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda; a ficha ganhou `home`, opcional.
- Provisórios: preços da mercearia, encomendas e limite do baú. Ainda não foi testado em celular nem em dois aparelhos.

## v0.100.2 — Caranguejo na logo

- O caranguejo é o novo ícone do jogo no Windows, no Android e no iPhone. No Windows ele aparece no executável, na janela e na barra de tarefas.
- A tela de abertura mostra o caranguejo sobre fundo roxo, no lugar da marca do Godot.
- No menu principal ele fica ao lado dos botões, respirando e balançando de leve. O título com o nome do jogo continua igual.
- Os arquivos saem de `art/logo_original.png` com `python tools/sprites/gen_logo.py`.
- `PROTOCOL_VERSION` e fichas não mudam.
- Conferido num executável do Windows. Os ícones do Android e do iPhone ainda não foram vistos num aparelho.

## v0.100.1 — Primeira arma de Invocador e Engenheiro

- Cristal Rachado (nível 3) e Chave Inglesa do Mecânico (nível 5) entram na ferraria da Vila Inicial, para Invocador e Engenheiro terem arma da própria classe desde o começo.
- Sandália de Couro e Coco Voador passam para as reservadas. Continuam sendo 30 armas na região inicial, e quem já tem uma das duas fica com ela.

## v0.100.0 — Armas por região

- As armas agora chegam aos poucos: 30 na região inicial, mais 20 em Igarasselva. As outras 141 do jogo ficam reservadas para as próximas regiões. A lista fica em `data/weapon_stock.json`.
- Quem já tem uma arma reservada continua com ela e pode usar, vender, desmontar, guardar, trocar e fundir como antes. Receita aprendida em pergaminho também continua.
- Região inicial: 11 na ferraria, 6 caem das criaturas dos arredores, 6 vêm de missões, 6 dos baús das masmorras, e os punhos.
- Igarasselva: 5 na feira, que abriu com a banca do Tião da Mala, 5 caem na trilha, 5 nos baús da masmorra e 5 do Mago, uma por vitória, sem repetir.
- O nível de ferreiro ensina só as armas das lojas aonde a pessoa já chegou. Os pergaminhos ensinam as que se acham naquela região.
- Quatro receitas viraram recompensa de missão: Rolo de Massa, Sandália de Couro, Frigideira da Vovó e Foice do Agricultor. Quem já fez a missão recebe também.
- Provisórios: a divisão e a chance de 4% por criatura.

## v0.99.0 — Trilha da mata, masmorra e o Mago

- A trilha de Igarasselva abriu, pela saída norte da vila: igarapé, ponte, ervas para colher, um baú que paga uma vez por personagem e três criaturas novas (Cipoaldo, Mutucão e Jacarelho), mais fortes perto da masmorra.
- Masmorra do Mago, com três andares, cenário próprio, Umbelino, Zerildo e Macaco Binário, e o subchefe Seu Bugio.
- Chefe Mago. O Zero Um avisa com uma linha dourada no chão, que não muda mais de direção: saia do corredor antes do feixe. O pulso abre dois portais, um de cada lado, e traz dois macacos por vez, até três vezes por luta. Com metade da vida, ele atira três feixes.
- Cada entrada mostra só as expedições da sua região: as quatro antigas na Vila Inicial, a do Mago em Igarasselva. Sair da masmorra leva de volta à trilha.
- Missão nova de Tião da Mala, em Igarasselva: Zero ou Um. As Bagas Noturnas da Jurema agora também crescem na trilha, e o mapa aponta para lá.
- O mapa-múndi, o mapa da ilha e o minimapa mostram a trilha e a masmorra.
- Três materiais do Mago para as próximas armas. Como os dos outros chefes, eles ainda esperam a nota das expedições.
- `PROTOCOL_VERSION` 20: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Provisórios: duas estrelas de dificuldade, vida, dano, quantidades, nomes das criaturas novas e recompensas. Ainda não foi testado em celular nem em dois aparelhos.

## v0.98.2 — Saves protegidos

- Um save feito por uma versão mais nova do jogo não é mais trocado pelo backup antigo nem sobrescrito. O jogo recusa abrir e mantém os dois arquivos como estão.
- Quem volta para uma versão anterior do jogo continua com a mesma identidade e o mesmo personagem.
- A lista de campanhas não registra mais erro no primeiro acesso, quando a pasta ainda não existe.
- O formato do save (3) e o `PROTOCOL_VERSION` (19) não mudam.
- Testado no Windows. Ainda não foi testado em celular.

## v0.98.1 — Juntos dentro do arcade

- Na dupla, os dois jogadores e os pets se veem dentro do Arcade, nas duas vilas, e na casa da Dona Zefinha. O nome do amigo aparece sobre ele, e o do jogo também, enquanto ele joga.
- Quem entra num cômodo some da rua para o amigo e volta quando sai. Só cabe um na cama.
- Cada um joga a sua partida e tem os seus recordes e decorações.
- Teste do pet que falhava às vezes corrigido.
- `PROTOCOL_VERSION` 19: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Testado com duas cópias do jogo no mesmo computador. Ainda não foi testado em celular nem em dois aparelhos.

## v0.98.0 — Arcade e interações do cenário

- Arcade aberto na Vila Inicial e em Igarasselva, com salão, música própria, NPCs, quadro de recordes e estante de conquistas.
- Oito minijogos de habilidade: Pescaria Cronometrada, Corrida de Aratus, Memória, Acerte o Alvo, Labirinto, Reflexos, Ritmo e Corrida de Obstáculos. Funcionam no teclado e no toque.
- Jogar é de graça. Não há aposta, depósito nem perda de moeda. Bronze, prata e ouro pagam 10, 20 e 40 moedas, uma vez cada por jogo.
- Oito títulos, cinco decorações para o salão e dois acessórios de pet, liberados por conquista. O título escolhido aparece sobre o personagem na vila.
- Nas vilas: sentar em bancos, deitar na rede, puxar água do poço, apagar e acender lampiões, colher caju e açaí, ler placas, ver o mapa da linha no terminal, bater em portas fechadas e achar coisas escondidas. Lourdes e Tião, passageiros, conversam nos terminais.
- A casa da Dona Zefinha abre por dentro: cama, livros e gavetas.
- `PROTOCOL_VERSION` 18: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Provisórios: pontos de cada medalha, moedas, conquistas, nomes dos NPCs novos e o que cada fruta dá. O salão maior fica para Woodlist. Ainda não foi testado em celular.

## v0.97.0 — Pets e Casa dos Companheiros

- Pets acompanham o jogador numa vaga própria, separada da do Primordial, e ajudam menos do que ele.
- Cinco já podem ser encontrados: Cachorro Caramelo, Gato Frajola e Galinha Carijó, com a Nalva, na Vila Inicial; Macaquinho Travesso e Sapo Curandeiro, com a Jurema, em Igarasselva. As outras 15 espécies aparecem no álbum, para as próximas regiões.
- Cada pet tem nível até 30, vida, ataque, defesa, velocidade, personalidade, afinidade, passiva, ataque e especial. Sem vida, ele cansa, descansa 45 segundos e volta. Nunca se perde.
- Comandos no botão Pet (tecla C): Seguir, Ficar, Atacar alvo, Proteger, Recuar e Habilidade. A tecla V usa a habilidade direto.
- Casa dos Companheiros aberta nas duas vilas: trocar, renomear, vestir, treinar, especializar, testar a habilidade, escolher a aparência e ver o álbum.
- Quatro aparências por pet (níveis 1, 5, 15 e 30) e cinco acessórios.
- Carinho no pet, perto dele na vila, aumenta a afinidade a cada 5 minutos.
- Os pets sobem no ônibus e aparecem para o amigo na dupla.
- Guerra de Pets preparada e desligada: equipe de até três, modos, elementos e balanço próprio em `data/pet_league.json`.
- Junta com as armas e os baús da v0.94.0.
- `PROTOCOL_VERSION` 17: os dois aparelhos precisam da mesma versão. Fichas antigas continuam valendo.
- Os números, a distribuição por região e os nomes de Nalva e Jurema são provisórios. O Caranguejo Dourado ainda não tem desenho. A casa maior fica para Woodlist, e o faro ainda não acha passagens secretas, porque elas não existem.

## v0.96.0 — Descoberta das regiões e mapa-múndi

- O mapa (tecla M ou toque no minimapa) ganhou três abas: Local, Ilha e Mundo.
- Mapa-múndi em pergaminho, com as dez ilhas desenhadas, a estrada pontilhada, o ônibus andando entre as paradas já visitadas e nuvens sobre o que ainda não foi descoberto. Mostra estrelas, missões, masmorras, chefes, terminal, cidades, recursos e exploração.
- Mapa da ilha, com a vila, a mata e as masmorras. Tocar num lugar mostra o que tem lá, as missões e quantas vezes a expedição foi concluída.
- Na primeira chegada a uma região, a câmera passeia pelos lugares principais. Um toque pula. A descoberta entra no Livro de Memórias, e a tela de Missões lista as regiões descobertas.
- Missão nova de Seu Toin, Passagem Só de Ida e Volta, depois de Pé na Estrada: abrir a estrada, conhecer Igarasselva e voltar para contar.
- `PROTOCOL_VERSION` 15: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda.
- Limitação: ainda não há música por região. Na dupla, só o anfitrião vê a porcentagem de exploração no mapa-múndi.

## v0.95.0 — Terminal Pelopedas Silvestre e a viagem até Igarasselva

- O Terminal Pelopedas Silvestre abre na Vila Inicial, com placa, banco, poste, rota e o Expresso Silvestre estacionado. Seu Silvestre atende ao lado, com falas que mudam com a hora e com o seu progresso.
- Quadro de destinos: mapa ilustrado com dez paradas, estrada pontilhada, estrelas, exploração, chefes, missões, recursos, requisitos e passagem. O que não abriu aparece em silhueta, com cadeado.
- Igarasselva é a segunda parada. A estrada abre depois de vencer as Ruínas da Fumaça, a Masmorra dos Fios e o Templo da Gosma. O desbloqueio é de cada personagem e não fecha mais. Quem já venceu as três nas versões antigas viaja na hora.
- Animação da viagem: Seu Silvestre chama, o personagem embarca, o ônibus cruza a paisagem da origem até a do destino e chega. A primeira chegada apresenta a região; as repetidas podem ser puladas com um toque.
- Em dupla, o anfitrião escolhe e o amigo confirma. O ônibus só sai se os dois cumprirem os requisitos, e quem falta é avisado. Sem resposta em 30 segundos, a viagem é cancelada.
- Vila de Igarasselva com a arte nova: terminal, água, ponte e mata. Sair do jogo e voltar mantém o personagem na ilha.
- Jangateros passa a ter 4 estrelas.
- Correção: a primeira escolha de classe agora fecha sozinha também para o amigo da dupla.
- `PROTOCOL_VERSION` 14: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda.
- Limitação: em Igarasselva, a Casa dos Companheiros, a Feira, o Arcade e a trilha até a masmorra do Mago ainda estão fechados. As estrelas da região estão por definir. Falta a música da viagem, e os testes em dupla foram feitos em um computador só.

## v0.94.0 — Baús no chão, combate mais claro e teclado

- Os baús soltam tudo no chão: três ingredientes e sempre uma arma, de raridade e tipo sorteados (60% comum, 30% incomum, 10% rara, e a sorte do grupo melhora). Cada jogador escolhe o que pegar da sua parte.
- O que fica no chão some ao trocar de andar ou sair da masmorra. As armas pegas continuam na bolsa.
- Perto de uma arma, a tela mostra o nome, a raridade e o dano dela ao lado do dano da arma na mão. O brilho no chão tem a cor da raridade.
- Levar dano acende as bordas da tela (vermelho na vida, azul no escudo), treme a câmera, pisca o personagem e mostra em branco os corações perdidos. Com pouca vida, as bordas pulsam. O tremor pode ser desligado em Gráficos.
- Tiros com rastro, brilho, sombra, clarão na saída e faísca na parede. Os das criaturas têm um halo vermelho. As criaturas piscam ao serem atingidas.
- As criaturas nascem separadas e se afastam quando se encostam.
- No computador, os botões mostram a tecla de cada ação, o botão esquerdo do mouse ataca para qualquer lado, o direito esquiva, T abre Armas e as teclas podem ser trocadas em Configurações > Controles.
- `PROTOCOL_VERSION` 13: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda.
- Limitação: falta testar em celular e em dois aparelhos.

## v0.93.0 — Armas fáceis de achar

- A primeira arma que o personagem já consegue usar vai sozinha para a mão, uma vez só, e os punhos ficam no outro espaço. Lutadores continuam com os punhos na mão e a arma no outro espaço.
- Campanhas da v0.92.0 com armas esquecidas na bolsa também recebem uma na mão, de preferência da classe de combate.
- Aviso de "Arma nova!" no alto da tela, por cinco segundos, dizendo se ela já está na mão ou onde trocar.
- Nova tela Armas no menu: dá para escolher as duas armas na vila, nos arredores e na masmorra, sem voltar ao salão.
- Para quem só tem os punhos, o primeiro baú sempre traz uma arma, da classe de combate se houver. Os outros baús continuam com 30% de chance.
- A missão "Bom Dia, Vila" passa a dar 30 moedas, que compram uma arma simples na ferraria.
- O protocolo não muda. No save entra um campo opcional, `equipment.armed`.
- Limitação: falta testar em celular e em dois aparelhos.

## v0.92.0 — Tudo junto e estatísticas das armas

- Entram juntos na `main`: Fusão Arcana, arsenal, menu e pausa, perks das expedições e Evoluir Habilidades.
- As armas têm quatro estatísticas: Alcoolismo gasto (de 0 a 10), velocidade de ataque, dano e taxa de crítico. Aparecem na Forja do salão, na ferraria, na ficha das armas fundidas e nas trocas.
- O ataque gasta Alcoolismo. A energia de combate da v0.91.0 e a barra dela saíram. O Alcoolismo não volta sozinho: elixires, vitórias e a fonte recuperam.
- Todas as 191 armas têm taxa de crítico própria, somada à do personagem.
- Evoluir Habilidades abre na tecla H; K continua sendo a habilidade da arma. No celular, é a seta ao lado das poções. O menu também abre Evoluir Habilidades e, nas expedições, Perks ativas.
- Ajustes da junção: as perks de moedas e de materiais valem para o que as criaturas deixam, e as de moedas podem aparecer para qualquer personagem; as perks de tiro valem para as armas novas; os botões de toque diminuem quando não cabem ao lado do analógico.
- `PROTOCOL_VERSION` 12: os dois aparelhos precisam da mesma versão. O formato das campanhas não muda.
- Limitação: as taxas de crítico são provisórias. Falta testar em celular e em dois aparelhos.

## v0.91.0 — O arsenal

- 129 armas novas com a arte do kit: 51 de iniciante, 16 básicas, 12 disparadores, 16 improvisadas, 16 especiais e 18 regionais. O jogo passa a ter 191 com os punhos.
- Efeitos próprios: armas que voltam para a mão, quicam, perseguem, saltam entre alvos, disparam em rajada, atrasam, prendem, puxam, fazem ondas em volta, defendem e devolvem tiros.
- Torreta, totem, dragãozinho e marionete lutam sozinhos por alguns segundos.
- Energia de combate: uma reserva de 30 que volta sozinha. As armas gastam dela por ataque, e o Alcoolismo fica só para as técnicas.
- Duas categorias novas na maestria: escudos, do Guardião, e totens, do Invocador.
- Loja em ordem de nível, receitas para todas as armas novas e baús que às vezes trazem uma arma que você já consegue usar.
- A Pexera de Seu Toin e a Colher de Dona Zefinha vêm das missões deles, até para quem já as terminou.
- `PROTOCOL_VERSION` 11: os dois aparelhos precisam da mesma versão. O save não muda.
- Limitação: os números são provisórios. As armas de regiões fechadas esperam a região abrir, e as míticas esperam o texto completo.

## v0.90.0 — Punhos, classes de combate e Mestre de Lutas

- Personagens novos começam só com os punhos: socos alternados, rápidos e de graça. Quem já jogava mantém todas as armas e ganha os punhos.
- Os punhos são para sempre: não se fundem, vendem, desmontam, guardam nem trocam, e não ocupam lugar na bolsa de armas.
- Domínio dos punhos em cinco níveis, com sequência, impacto, alcance e uma técnica final. Sobe com vitórias, expedições e aulas.
- Nove classes de combate, escolhidas na primeira visita à vila ou depois. Qualquer classe usa qualquer arma; o bônus vale com as armas do domínio.
- Mestre de Lutas no campo de treino: classes, aulas e maestria de cada tipo de arma. Os bonecos mostram o dano e o ritmo do golpe.
- Botões de página dos balcões agora têm texto legível.
- O save e o protocolo não mudam: os campos novos são opcionais.
- Limitação: os números são provisórios. Decisões e perguntas em `docs/design/ARSENAL.md`.

## v0.84.0 — Trocas entre jogadores

- Na vila, chegue perto do amigo e aperte Usar para trocar armas, materiais e moedas. Os dois precisam confirmar a mesma oferta, e qualquer mudança desfaz as confirmações.
- O anfitrião confere tudo na hora e move os dois lados de uma vez. A arma chega igual, com o nome do ferreiro, a data, a maestria e a durabilidade.
- Se alguém sai no meio, a troca é cancelada e ninguém perde nada.
- Armas rápidas gastam menos durabilidade por golpe, para não quebrarem muito antes das lentas.
- O teste com dois jogos ligados em rede agora também roda no Windows.
- `PROTOCOL_VERSION` 10: os dois aparelhos precisam da mesma versão.
- Limitação: raridade lendária e armas de chefe esperam a nota das expedições.

## v0.83.0 — Durabilidade, venda, desmontagem e baú

- As armas fundidas se gastam a cada ataque. Com 0 de durabilidade ainda funcionam, com 25% do dano. O botão da arma mostra o estado e avisa quando está acabando.
- Ferraria com as sete abas: entraram Vender, Reparar e Desmontar.
- Vender: materiais, um a um ou todos, e armas. As fundidas têm preço fixo por raridade.
- Desmontar devolve parte dos materiais e dá experiência de ferreiro.
- Baú das armas no salão (na Forja) e no armazém da vila, que agora abre.
- Armas que vieram de graça não rendem nada. Uma verificação automática impede ciclos com lucro.
- `PROTOCOL_VERSION` 9: os dois aparelhos precisam da mesma versão.
- Limitação: os preços e o desgaste são provisórios.

## v0.82.1 — Arte nova das armas

- Entram as imagens novas das 34 armas, dos 17 projéteis e dos 25 materiais, que tinham ficado de fora da v0.82.0.

## v0.82.0 — Habilidades das armas e ataque manual

- **O ataque agora é manual**: segure J, o botão Atacar ou o clique numa criatura. Sem apertar, o personagem não ataca.
- Habilidade da arma fundida na tecla K ou no botão Magia: 16 ativas, com efeito próprio, e 7 passivas. A recarga só anda com a arma na mão.
- A arma fundida tem maestria própria, que reforça só as habilidades.
- Personalizar: na aba Fundir, escolha uma arma fundida e mude nome, forma, cor, cabo, enfeite e efeito. A primeira vez é de graça. O Selo de Mestre é exclusivo do rank S.
- Ícones das 23 habilidades.
- Botões do celular reorganizados: Atacar no canto, Esquiva e Usar ao lado.
- `PROTOCOL_VERSION` 8 (a 7 é a do menu novo): os dois aparelhos precisam da mesma versão.
- Limitação: os números das habilidades são provisórios.

## v0.81.0 — Fusão Arcana e minigame da forja

- Aba Fundir na ferraria: escolha a arma base, o nome, a essência e as habilidades. A tela mostra o custo e quanto a arma pode variar conforme a forja.
- A arma base é consumida e a nova ocupa o lugar dela na mão. Cada arma só pode ser fundida uma vez.
- Minigame da forja: segure o fole (E) para manter o calor na faixa e martele (Espaço) no tempo certo, em cinco rodadas. No celular, os dois botões ficam na tela.
- A nota vai de D a S e muda só o dano e a durabilidade. B (+10%) e A (+15%) são valores provisórios, à espera de aprovação.
- A arma guarda raridade, nota, elemento, habilidades, quem fez e a data. A ficha aparece no resultado e na Forja do salão.
- Uma forja já paga fica guardada: dá para fechar o jogo e continuar depois.
- No cooperativo, o ferreiro mais experiente da sala faz as armas dos dois, e o host repete os toques para conferir a nota.
- Limitação: as habilidades já ficam gravadas na arma, mas só passam a funcionar na v0.82.0. A durabilidade ainda não se gasta.

## v0.80.0 — Ferraria: catálogo e ofício

- A ferraria abriu. O balcão tem as abas Comprar, Fabricar e Receitas, com preço, comparação com a arma da mão, aviso de moedas insuficientes e confirmação antes de gastar.
- 34 armas novas: 6 medievais, 6 mágicas, 6 tecnológicas, 12 cômicas e 4 de chefe. As 27 antigas não mudaram.
- 25 materiais: 8 de região, 8 refinados e 9 de chefe. Por enquanto só o Ferro Bruto aparece no mundo; os outros esperam as regiões abrirem e a nota das expedições.
- Ofício de ferreiro até o nível 20, separado do nível de aventura, com quatro missões do Ferreiro que liberam as raridades.
- Cada arma agora tem dono. Personagem novo começa com duas; quem já jogava fica com uma de cada modelo antigo.
- Criaturas deixam moedas e minério. Cada expedição vencida ensina uma receita de pergaminho.
- A bolsa ganhou a aba Materiais, e a Forja do salão mostra só as armas que você tem.
- `SAVE_SCHEMA_VERSION` 3, com migração das campanhas antigas. `PROTOCOL_VERSION` 6: os dois aparelhos precisam da v0.80.0.
- O teste de fumaça conta 13 módulos.
- Limitações: a arte das armas novas e dos materiais é provisória; fundir, vender, reparar e desmontar chegam nas próximas versões; a nota das expedições ainda não existe, então a missão Obra-Prima não termina.

## v0.70.0 — Menu, pausa e saída

- Botão de menu ao lado do minimapa e no salão. Abre também com Esc, com Start no controle e com Voltar no Android. Sozinho, o jogo pausa; com a sala aberta, o mundo continua. Com o menu aberto o personagem não aceita comandos.
- O menu tem ficha do personagem, inventário, missões, mapa e configurações, e só mostra as saídas que valem no lugar. Evoluir habilidades e Perks ativas aparecem quando essas telas entrarem no jogo.
- Sair da masmorra: mostra expedição, andar, tempo e salas concluídas antes de confirmar. Depois vem o resultado "Aventura interrompida" e a viagem para a vila. Valem as regras que já existiam: as perks se perdem, itens, moedas e experiência ficam, e o grupo sai junto.
- Salvar e sair do mundo, voltar à tela inicial e encerrar o jogo salvam antes. Se a gravação falhar, dá para tentar de novo, continuar jogando ou sair sem salvar.
- No cooperativo, o amigo que sai não derruba a sala, e o anfitrião salva o personagem dele. Quando o anfitrião encerra a sessão, o amigo volta para a tela de rede com o aviso.
- Configurações em cinco categorias, gravadas no aparelho: geral, áudio, gráficos, controles e interface.
- Tela inicial com Continuar, Nova aventura, Campanhas, Wi-Fi Local, Configurações e Créditos.
- Brilho suave em lanternas, tochas e portais, que desliga em Gráficos.
- `PROTOCOL_VERSION` 7: os dois aparelhos precisam da v0.70.0. As campanhas não mudam.
- Limitações: o resultado da aventura interrompida é provisório e não calcula rank; só existe o idioma português; Woodlist Old Town tem a regra de saída pronta, mas o lugar ainda não existe.
- Testes: 15 novos na suíte e um roteiro com todas as saídas (`tests/saidas.tscn`), sozinho e em dupla no mesmo PC com Windows. Falta testar em Android e iPhone.

## v0.60.0 — Perks das expedições

- A cada dois andares concluídos, o grupo escolhe um de três elixires mágicos. A perk escolhida vale para todos até o fim da expedição. No coop há votação, e o anfitrião desempata.
- Catálogo com 86 perks: combate, movimento, elementos, amaldiçoadas, cooperação, caóticas e raciais. As que ninguém do grupo consegue usar não aparecem.
- Cada opção mostra nome, raridade, descrição, vantagem e penalidade. A bolsa ganhou a aba Perks, com as ativas.
- Os frascos são montados em camadas por um sorteio só do visual, que não muda a masmorra nem o efeito.
- As bênçãos antigas seguem no mesmo sorteio. A de escudo agora se chama Escudo Reforçado.
- A escolha passou de duas salas para dois andares: uma por expedição de três andares e nenhuma nas Ruínas Antigas.
- Corrigido: o bônus de movimento continuava depois de sair da expedição.
- Limitações: a raridade das 86 perks e os números que o design não definiu são provisórios. Cinco perks esperam outros sistemas. A lista está em docs/design/PERKS.md.
- O protocolo de rede foi para 5, então os dois aparelhos precisam desta versão.

## v0.50.0 — Evoluir Habilidades

- Nova tela Evoluir Habilidades, aberta pela ficha, pelo botão ao lado das poções ou pela tecla K, com as abas Raciais, Combate, Primordiais e Bônus.
- O personagem ganha 1 ponto a cada 5 níveis, e os pontos acumulam. Personagens antigos recebem os pontos dos níveis que já têm.
- São 12 aprimoramentos permanentes de até 5 níveis. A tela mostra o efeito atual, o próximo, o custo e o pré-requisito.
- A redistribuição é grátis e só vale no salão ou na Vila Inicial.
- A aba Bônus separa os bônus permanentes dos que valem só na expedição.
- O anfitrião valida cada evolução e grava na hora, também a do amigo.
- Pendente: balancear os valores ([EVOLUCAO.md](docs/design/EVOLUCAO.md)) e trocar os ícones provisórios.

## v0.42.0 — Cenário novo

- Grama, terra, areia, pedra e água redesenhadas em Ludegreens, Ardor, Piratobas e Tarabajira. As falhas que apareciam na borda dos caminhos a cada quadro sumiram.
- Um em cada quatro quadros do meio do terreno usa uma de três variações, com flores, pedrinhas e musgo.
- Duas árvores e duas casas por região: macieira e pinheiro, mandacaru e umbuzeiro, coqueiro e árvore de copa, e as árvores retorcidas de Tarabajira.
- Lago e arbustos da vila no mesmo estilo.
- Colisões, mapas, missões, saves e rede não mudam.
- Limitação: as construções especiais da vila e as masmorras continuam com arte provisória.

## v0.41.0 — Tudo junto na main

- Junta na `main` o minimapa (v0.22.0), a vila com pesca (v0.23.0 a v0.25.0), as expedições (v0.30.0) e as telas de carregamento (v0.40.0), mais as artes dos resultados das expedições.
- O mapa mostra a vila nova inteira e aponta torres, moradores, lago e portão das missões novas.
- Cada andar das expedições começa por explorar. O mapa mostra o nome da expedição, o andar, a escada e o portal de volta.
- Descer a escada também passa pela tela de carregamento, com o nome da expedição e o andar.
- Correção: no cooperativo, o amigo podia ficar preso na tela de carregamento quando um dos aparelhos engasgava.
- O teste de fumaça conta os 12 módulos.
- `PROTOCOL_VERSION` 4: os dois aparelhos precisam da v0.41.0. As campanhas antigas abrem sem migração.
- Limitação: torres, ferraria, mercado e armazém ainda só avisam que não abriram.

## v0.40.0 — Telas de carregamento e transições

- Tela de carregamento com logo, fundo do destino, barra e porcentagem reais, nome do lugar, o seu personagem andando, partículas e uma dica. Aparece ao criar e abrir campanha, entrar na vila, nos arredores e nas Ruínas, conectar a um amigo e voltar ao salão.
- Não há espera artificial: em aparelho rápido a tela passa depressa.
- Mudar de sala dentro da masmorra dá só um escurecimento curto, sem parar o jogo.
- Comandos de andar e lutar ficam bloqueados durante a troca, e um toque duplo não dispara duas trocas.
- A posição inicial é conferida: ninguém começa dentro de uma parede.
- No cooperativo, o mundo espera os dois carregarem. Quem passa de 15 s sai do mundo e volta quando terminar. Conexão parada por 30 s volta ao salão com aviso, e dá para cancelar.
- O protocolo de rede mudou: os dois precisam da v0.40.0.
- Os oito outros destinos (de Woodlist Old Town a Itaseaca) já têm tema em `data/loading.json`, mas os lugares ainda não existem. Os andares da masmorra também estão só preparados.
- Limitação: os fundos são cores lisas provisórias em `assets/ui/carregamento/`. Trocar o arquivo pelo mesmo nome basta.
- Testes: seis novos na suíte e um roteiro com todas as trocas (`tests/transicoes.tscn`), sozinho e em dupla no mesmo PC com Windows. Falta testar em Android e iPhone.

## v0.30.0 — Expedições de três andares

- A entrada das ruínas abre a escolha de expedições, com dificuldade, chefe, andares e quantas vezes cada uma foi concluída.
- Três expedições novas: Ruínas da Fumaça, Masmorra dos Fios e Templo da Gosma, com nove criaturas, três subchefes e três chefes.
- Cada expedição tem três andares sorteados por uma seed do anfitrião: Exploração, Desafio e Confronto final. O segundo termina no subchefe. No terceiro, a sala antes do chefe é de descanso.
- A escada aparece ao vencer a última sala do andar. Vida, escudo, recargas e bênçãos seguem para o andar de baixo. Ninguém desce com um aliado caído.
- Vencer o chefe abre o baú e um portal direto para a vila. Sair pela entrada pede confirmação.
- As bênçãos continuam a cada duas salas de luta, e o fim do segundo andar sempre dá uma.
- A masmorra de um andar da campanha virou as Ruínas Antigas, com o Obelisco Rabugento. O Último Cuscuz segue igual.
- Limitações: a arte é provisória. Os chefes novos ainda lutam como o Obelisco, sem os golpes próprios. Faltam salas secretas, comerciante, armadilhas, recompensas próprias e a barra de vida do chefe. Os números ainda não foram ajustados jogando.
- O protocolo de rede foi para 3, então os dois aparelhos precisam desta versão.

## v0.25.0 — Vila nova, etapa 3: pesca

- Quatro pontos de pesca no lago, marcados pela água borbulhando. Lance, espere a boia afundar e puxe na hora; andar larga a vara. Os amigos na sala veem a linha uns dos outros.
- Cinco peixes: Piabinha, Tilápia, Cará Dourado, Traíra Sombria e Peixe Luminoso. Quanto mais raro, menor o tempo para puxar. Números em `data/fish.json`.
- A vara vem da missão Linha e Anzol, do Pescador. A Peixada de Sexta, da Dona Zefinha, pede tilápias.
- A bolsa ganhou o registro de peixes e as comidas. A cabana do pescador compra peixe e tem fogareiro: cinco receitas, com cura e um efeito leve que não ocupa a vaga dos elixires.
- Módulos novos: `fishing` e `shops`. Os itens da bolsa agora podem vir de ingredientes, peixes, comidas e ferramentas.
- O aviso de interação foi para a esquerda da tela, fora dos botões de toque.
- Limitação: arte provisória na pesca (`assets/vila/pesca`) e nas comidas (`assets/foods`).

## v0.24.0 — Vila nova, etapa 2: conversas e missões

- Seu Toin apresenta a vila e responde sobre os moradores, as três torres, os arredores e dá dicas.
- Missões novas: a de boas-vindas e a dos arredores, com o Seu Toin, e a da horta, com a Dona Zefinha. O Último Cuscuz continua igual.
- As missões agora aceitam visitar um lugar, conversar com alguém, chegar a uma área e vencer uma quantidade de inimigos. Uma missão pode depender de outra (`requires`).
- O quadro da vila mostra as duas primeiras missões abertas.

## v0.23.0 — Vila nova, etapa 1: o mapa

- A vila passou de 48x32 para 60x40 quadros, com desenho fixo: praça com monumento, ruas, floresta fechada em volta e portão para os arredores. A semente da campanha muda as árvores e os enfeites soltos.
- Três torres (Artur Ludgreen, Nobre e Piratobas), ferraria, laboratório, mercado, armazém, casa da Dona Zefinha, cabana de pesca, três casas, horta comunitária, campo de treinamento e lago com píer.
- Toda porta responde. A do laboratório abre a bancada de poções; as torres, a ferraria, o mercado e o armazém avisam que ainda não abriram.
- Moradores novos: ferreiro, alquimista, mercador e pescador. Seu Tonho agora se chama Seu Toin; o id `seu_tonho` é o mesmo.
- Os bonecos de treino mostram o dano e a cadência da arma equipada. Quem passa atrás de uma construção continua visível.
- Os estabelecimentos ficam em `data/places.json`. A arte é provisória, em `assets/vila`, nos nomes e tamanhos finais (`tools/sprites/gen_vila.py`).
- `GENERATOR_VERSION` 3: arredores e masmorras mudam de desenho. Quem salvou num ponto que virou parede ou mata aparece perto do portal.
- Limitação: os desafios das torres ainda não existem.

## v0.22.0 — Minimapa

- Minimapa no canto superior direito, abaixo das poções, na vila, nos arredores e nas ruínas. Tocar nele ou apertar M abre o mapa grande, com legenda, missão, exploração e pontos descobertos.
- Nas ruínas, as salas aparecem conforme a exploração: cinza escuro (descoberta), cinza claro (visitada) e verde (concluída). Contorno dourado na sala atual e vermelho na sala em combate, com as portas fechadas em vermelho. O que uma sala guarda só aparece depois da visita.
- Na vila e nos arredores, o mapa usa as cores da própria região e escurece o que falta explorar.
- Marcadores de missão por jogador: missão nova, objetivo, entrega e secundária. Se o objetivo fica em outra área, a saída que leva até ele é destacada. O mapa só lê as missões, nunca avança etapas.
- No cooperativo, o aliado aparece em verde, ou com um X quando cai, e as descobertas são do grupo. O mapa grande pausa só quem joga sozinho.
- As descobertas da vila e dos arredores ficam na campanha, em `regions`. Campanhas antigas abrem sem migração, com o mapa por explorar. As das ruínas valem só para aquela expedição.
- Pronto para o que vier: `landmarks` no mapa marca pontos de interesse, e `"role": "comerciante"` em `npcs.json` marca comerciantes. Ainda não existe nenhum dos dois no jogo.
- Limitações: ainda não foi testado em celular de verdade. Não há missão secundária no jogo, então o diamante azul só foi conferido nos testes.
- Testes: `tests/unit/test_minimap.gd`.

## v0.21.0 — Ícones das passivas

- As sete passivas têm ícone próprio, na ficha e na escolha do Personalizável. Os poderes também mostram o ícone nessa escolha.

## v0.20.0 — Arte própria do Ratão e Mão Leve

- O Ratão ganhou o seu sprite, retrato, ícone de poder e um desenho grande na ficha. O botão Cor muda o gorro.
- Na Mão Leve, a mão alcança o aliado, pega a faísca e volta. O poder copiado aparece em tom dourado.
- Os sete personagens agora têm arte própria. As camadas antigas seguem no Personalizável e nos moradores.

## v0.19.0 — Arte própria da Mariapolus e Invocação

- A Mariapolus ganhou o seu sprite, retrato e ícone de poder. O botão Cor muda os detalhes azuis da roupa.
- Na Invocação ela ergue o cálice, as runas abrem no chão, por baixo de todos, e o anjo sobe do centro. No fim, o anjo desce e as runas se apagam.

## v0.18.0 — Arte própria do Peludinho e formas do Estouro da Horda

- O Peludinho ganhou o seu sprite, retrato e ícone de poder. O botão Cor muda o colete.
- O Estouro da Horda começa com a corrida de quatro e sorteia uma forma: Lobisomem (30%), Gorila (50%) ou Sapo (20%).
- Lobisomem: 40% mais movimento, dano dobrado e 33% menos dano recebido.
- Gorila: 20% mais movimento, 80% mais dano e 38% menos dano recebido.
- Sapo: 30% menos movimento, dano e resistência.
- Todas empurram os inimigos e somam os 50% de movimento do poder.

## v0.17.0 — Arte própria do Taroba e Hexu

- O Taroba ganhou o seu sprite, retrato e ícone de poder. O botão Cor muda o manto.
- O Hexu tem corpo próprio de 48x48, com a transformação no começo e a volta no fim. A colisão cresce e volta junto.
- Na Ressaca, o Taroba fica cinza e tonto.
- O Taroba anda 20% mais rápido.

## v0.16.0 — Arte própria do CLT e Hora Extra

- O CLT ganhou o seu sprite, retrato e ícone de poder. O botão Cor muda a camisa.
- A Hora Extra começa com a ligação da chefia, de 1,6 s. Os 5 s do poder só contam depois dela, e dá para andar e atacar enquanto toca.
- Durante o poder o CLT pega fogo, e na Fadiga anda com uma nuvem na cabeça.
- Quem copia a Hora Extra ganha o telefone e a aura, sem virar o CLT.

## v0.15.0 — Arte própria do Mendigo e Robô de Lixo

- O Mendigo ganhou o seu sprite, retrato e ícone de poder. O botão Cor muda o gorro.
- O Robô de Lixo tem corpo próprio de 48x48, com montagem, andar e ataque.
- Transformado, ele ocupa mais espaço e é mais fácil de acertar. Ao voltar, o corpo volta ao tamanho de antes.
- Sem espaço para crescer, a colisão com as paredes continua pequena até caber.

## v0.14.1 — Arte própria da Criança

- A Criança ganhou o seu sprite, com ataque, esquiva, dano e queda, além de retrato, ícone de poder e efeito do Choro.
- O botão Cor muda os detalhes azuis da roupa dela.

## v0.14.0 — Especializações

- Dez especializações, na Forja, em Técnicas. Cada uma pede um desafio do instrutor antes de aprender.
- Leve duas: a principal e a secundária dão a passiva, e a principal também dá a técnica.
- A técnica chega depois de 15 vitórias com a especialização equipada. Botão Técnica, tecla F ou o botão superior direito do controle. Gasta Alcoolismo e recarrega.
- Limitações: só os níveis 1 e 2 existem. Os instrutores ainda não aparecem na vila, e os desafios são versões simples das missões do projeto. A passiva do Ferreiro ajuda na maestria até existir aprimoramento de armas.

## v0.13.0 — Armas e maestria

- 15 armas novas na Forja: adaga, machado, lança, manopla, cimitarra, arco, cajado, grimório e catalisador, cada uma com o seu jeito.
- Seis delas são daquelas: Chinelo da Disciplina, Colher Suprema, Peixe de Combate, Panela do Destino, Vassoura Injustiçada e Cajado do Estagiário.
- Maestria por tipo de arma, com 5 níveis. Cada nível dá +5% de dano e +5% de cadência, e só conta vencer criatura que dá experiência.
- Limitações: a arte das armas novas é provisória, e os números ainda vão ser ajustados.

## v0.12.0 — Bênçãos da masmorra e reanimação

- A cada duas salas de luta vencidas aparecem três bênçãos. Sozinho, você escolhe; em grupo, todos votam e o anfitrião desempata. Elas valem para o grupo até o fim da expedição.
- Sete tipos (vida, escudo, Alcoolismo, dano, movimento, crítico e atributos) em quatro raridades, e duas especiais: Sede de Briga e Crítico em Brasa.
- Vida e escudo extras chegam cheios; o Alcoolismo extra chega vazio. Uma bênção já escolhida não volta.
- Levantar um aliado agora é segurando Usar por 3 segundos, perto dele.
- Baús têm raridade, e a maior Sorte do grupo ajuda no sorteio.
- Movimento acima de +150% vira crítico.
- Limitações: na sala com amigo, a escolha espera 30 segundos depois do primeiro voto.

## v0.11.0 — Personalizável e Mistura de Deuses

- Oitava opção no ritual: "Criar". Você monta pele, cabelo, olhos, chapéu, roupa, cores e acessório; a casha sorteia a linhagem, que dá a vantagem, a fraqueza e o crescimento.
- No salão, a ficha do Personalizável tem o botão Poderes, com qualquer passiva e qualquer Poder de Raça.
- Mistura de Deuses: usar o poder de outra linhagem baixa a vida máxima para 1 coração. O jogo avisa antes, e dá para desfazer no salão. Misturar passivas não custa nada.
- Os sete personagens fixos podem trocar a cor da roupa na ficha.

## v0.10.0 — Poderes de Raça

- Cada personagem tem um poder: botão Poder no celular, Q no teclado ou X no controle.
- Choro, Robô de Lixo, Hora Extra, Hexu, Estouro da Horda, Invocação e Mão Leve, com a duração, a recarga e o cansaço do documento de design.
- A recarga começa quando o poder acaba. Fadiga e ressaca correm junto com ela.
- Hora Extra: cada ataque sai duas vezes, e o segundo não gasta Alcoolismo.
- Mão Leve toca uma batida de brega funk própria para o grupo todo.
- Bônus de movimento agora somam em vez de multiplicar.
- Limitações: os visuais dos poderes são provisórios, desenhados por código. Hexu não protege de empurrão nem de atordoamento, mas nenhuma criatura faz isso ainda. Mudar de área zera a recarga.

## v0.9.0 — Passivas, vantagens e fraquezas

- Cada personagem tem uma passiva, uma vantagem e uma fraqueza, mostradas na escolha do personagem e na ficha.
- Passivas: Pequena Demais, Nada se Perde, Vale-Refeição, Fúria Interior, Instinto Selvagem, Bênção Sagrada e Malandragem.
- Chefes e criaturas de elite perseguem o Ratão primeiro, se ele estiver à vista.
- O golpe da Gosma Teimosa agora conta como Água.
- Limitações: a Bênção Sagrada só terá uso quando houver cura em aliados, na próxima versão. A lentidão do Mendigo em água rasa e chuva espera o mapa ter esses terrenos.

## v0.8.0 — Corações, escudo e Alcoolismo

- A vida agora é em corações e cada personagem começa com a sua quantidade. A cada 5 de Vitalidade, mais um coração. Ela não volta sozinha: use elixires ou a fonte.
- Escudo: recebe o dano primeiro e volta 1 por segundo depois de 5 segundos sem apanhar.
- Alcoolismo: armas de distância e mágicas gastam um pouco por disparo. Criaturas vencidas, elixires e a fonte recuperam. Sem ele, a arma dá coronhada, fraca e de perto.
- Atributos com efeitos novos: Força dá 1 coração de dano a cada 5; Destreza, 1% de crítico; Agilidade, movimento e esquiva mais rápida; Inteligência, elixires mais fortes e longos; Espírito, mais cura; Sorte, mais itens.
- Crítico causa o dobro, com limite de 50%. Defesa vira chance de bloquear o golpe inteiro, também até 50%.
- Armas, criaturas, explosões e Primordial refeitos em corações.
- Limitações: números provisórios, que precisam de jogo de verdade para acertar o equilíbrio.

## v0.7.0 — Personagens

- Sete personagens para escolher antes do Ritual da Casha: Criança, Mendigo, CLT, Taroba, Peludinho, Mariapolus e Ratão. Cada um tem aparência própria.
- O ritual continua sorteando família, terra natal, classe, talento e afinidade.
- Os atributos crescem sozinhos a cada nível, do jeito de cada personagem. Personagens antigos podem gastar os pontos que já tinham.
- Nível máximo 50. Depois dele, cada 100 de experiência vira uma moeda.
- Campanhas antigas continuam abrindo: a raça vira o personagem correspondente, sem mudar a aparência.
- Sprites próprios entram sozinhos: basta colocar `assets/characters/<id>.png` (208x64) e `<id>_retrato.png` (32x32).
- Corrigido: textos longos das telas saíam da moldura em vez de quebrar a linha.
- Limitações: a aparência dos sete é provisória, e o Ratão usa o corpo do Peludinho até ganhar sprite próprio, e as moedas ainda não compram nada. Corações, escudo, Alcoolismo, passivas e poderes chegam nas próximas versões.

## v0.6.0 — Wi-Fi Local

- Dois jogadores no mesmo Wi-Fi: um cria a sala, o outro entra pelo endereço IP. Sem servidor externo.
- O aparelho de quem cria a sala manda em tudo; o amigo só envia o que quer fazer.
- O personagem do amigo fica guardado na campanha do anfitrião e volta com ele na próxima vez.
- Aliado caído pode ser levantado por quem está perto, ou se levanta sozinho depois de 20 segundos. Com o grupo todo no chão, todos acordam na vila.
- Vida do amigo na tela e nome em cima dele.
- Teste automático com dois jogos abertos ao mesmo tempo.
- Limitações: sem busca automática de salas e sem troca de itens entre jogadores.

## v0.5.0 — Ruínas, chefe e Primordial

- Ruínas no fim da trilha dos arredores: masmorra de 7 a 10 salas, sorteada a cada entrada, com combate, elite, tesouro, descanso e chefe.
- Salas de luta fecham as passagens até a última criatura cair e puxam o grupo todo para dentro.
- Chefe Obelisco Rabugento: pancada com aviso no chão, tiros em leque e segunda fase com ajuda e tiros em círculo.
- Golem de Calçada, criatura de elite das ruínas.
- Missão completa O Último Cuscuz, dada por Dona Zefinha, com quatro etapas, recompensa e registro no Livro de Memórias.
- Primordial Brask, obtido só pela missão: segue o jogador, ataca sozinho, ganha nível e fica mais forte com elixires de fogo.
- Objetivo atual na tela e quadro de Missões no salão.
- Limitações: um único chefe e um único Primordial, sem melhorias temporárias entre as salas e sem som.

## v0.4.0 — Alquimia e inventário

- Inventário aberto pela bolsa, na exploração, ou pelo Baú e pela Alquimia, no salão. Sozinho, ele pausa o jogo.
- Cinco poções editáveis: nome, cor, frasco, uma ou duas essências e catalisador. Preparar gasta ingredientes e enche três doses.
- Dez ingredientes, colhidos nos arredores ou deixados por criaturas do mesmo elemento.
- Dez combinações elementais para descobrir. Os outros pares viram misturas caóticas: gigantismo, invisibilidade parcial ou cópias.
- Grimório com receitas descobertas, favoritas e últimos preparos.
- Até dois elixires ativos por vez. Os efeitos acabam com o tempo ou quando o personagem cai; as receitas ficam para sempre.
- Limitações: sem som, sem compra e venda e sem troca de itens entre jogadores.

## v0.3.2 — Logo nova

- A logo do menu agora traz a lata Aratu Alquimix no lugar do frasco.

## v0.3.1 — Animações de combate

- As 12 armas aparecem na mão fora da vila e têm animação de ataque própria.
- Cada arma de disparo tem o seu projétil animado, que gira na direção do tiro.

## v0.3.0 — Combate

- Arredores da vila: área de exploração gerada pela seed, com saída a oeste da praça.
- Ataque automático com prioridade de alvo (escolhido, ameaça, mais próximo), linha de visão, crítico, atordoamento, empurrão e fraqueza elemental.
- Doze armas com os sprites novos, escolhidas na Forja do salão: duas por aventura, trocadas pelo botão Arma. Algumas pedem nível. Usar uma categoria aumenta a maestria.
- Três criaturas com comportamentos próprios: Gosma Teimosa persegue, Morcego Fofoqueiro atira e Lobo Avexado investe. Todo golpe tem aviso.
- Experiência, níveis, barras de vida e experiência, números de dano e efeitos.
- Quem cai acorda na vila sem perder nada permanente.
- `GENERATOR_VERSION` passou a 2: casas e árvores da vila mudam de lugar em campanhas antigas. Personagem e progresso continuam iguais.
- Limitações: sem som, sem habilidade especial e sem itens deixados pelas criaturas.

## v0.2.1 — Sprites novos

- Oito viajantes no salão (Brasa, Maré, Caju, Lua, Duna, Raio, Coral e Névoa), animados e com uma fala cada.
- Dois cabelos novos no Ritual da Casha: franja e disfarce.
- Brasão da família na tela de origem e na ficha, para as 20 famílias.
- Efeitos e ícones de gelo, eletricidade e caos, e a poção de caos, prontos para o combate e a alquimia.

## v0.2.0 — Vila

- Vila explorável nas três regiões de origem, gerada pela seed da campanha: praça, portal e moradores fixos; casas, lago e árvores variam.
- Movimento em oito direções com colisão, corrida (analógico até o fim ou Shift) e esquiva com recarga. O host simula; o jogador só envia a direção.
- Seu Tonho e Dona Zefinha com diálogos, escolhas e reputação regional.
- Controles de toque com dois dedos: analógico à esquerda, Esquiva e Usar à direita.
- A posição na vila é salva. O portal do salão agora leva à vila.
- Limitações: sem combate, missão ou masmorra ainda. A cena antiga de integração segue só para os testes.

## v0.1.0 — Origem do personagem

- Menu principal com a arte de Piratobas: Continuar, Nova Aventura e Opções. Wi-Fi Local fica desativado até a etapa de rede.
- Campanhas: criar, listar e abrir. Uma ficha ilegível nunca é trocada por uma nova.
- Ritual da Casha: o jogador escolhe o nome e o host sorteia raça, família, terra natal, talento, afinidade, peculiaridade, atributos, classe, aparência e história. É único por personagem e salvo na hora.
- Atributos derivados, experiência, níveis e pontos de atributo, com fórmulas em `data/balance.json`.
- Sprite do personagem montado com as camadas modulares e as cores sorteadas.
- Salão: a estação de personagem mostra a ficha e gasta pontos. Ela substitui a troca livre de raça.
- Arte dos 9 Primordiais em `assets/primordiais/`, ainda sem uso no jogo além do menu.
- `tools/check.sh` falha se houver erro de script durante a execução. As branches de trabalho são testadas pelo workflow `testes.yml`.
- Limitações: o portal ainda abre a cena de integração; vila, combate, poções, masmorra e rede local são as próximas versões.

## Base visual e celular

- Base de sprites dos personagens v0.1: 8 folhas 16x16 (4 direções x 6 quadros) em `assets/characters/`, `CharacterSpriteBuilder` (SpriteFrames), 5 testes, gerador em `tools/sprites/` (Python + Pillow, opcional). Revisado e integrado pelo módulo 01.
- Runner de testes: arquivo de teste com erro de script agora conta como falha em vez de travar.
- Celular: direcional de toque, botões Salvar/Carregar e geração automática do IPA (sem assinatura) e do APK de debug. Guia em `docs/CELULAR.md`.
- Testado: Godot 4.8 Linux headless, 25 testes, 0 falhas; fumaça OK.
- Limitação: os testes de sprite leem os PNG direto do disco, então rodam a partir do código-fonte, não de um build exportado.

## v0.0.1 — Fase 1: Fundação (Módulo 01) — 2026-12-18

### Adicionado
- Projeto Godot 4.8 (Compatibility, 640×360 escalado, paisagem, filtro *nearest*, snap de pixel).
- Mapa de input: mover (WASD/setas), esquiva, interagir, especial, poções 1–4, debug F5/F9.
- Autoloads: GameLog, EventBus, DataRegistry, SaveManager, GameSession, ModuleRegistry.
- Contratos: `Schema` (versões e formatos de save), `Ids` (IDs estáveis), `Intent` (ações host-autoritativas), `GameModule` (interface de módulo).
- 10 módulos registrados (core pronto, save em andamento, demais stubs).
- SaveManager: envelope versionado, checksum SHA-256, gravação atômica (.tmp → rename), backup (.bak), recuperação, migrações.
- Perfil local com `player_id` estável (não depende de IP).
- Dados do GDD em `data/`: atributos, elementos, raças, raridades, 20 famílias, classes, 10 regiões, Primordiais.
- Cena de integração com movimento via intenção autoritativa, save/load e painel de módulos.
- Testes: 20 testes unitários + teste de fumaça (`tools/check.sh` / `tools/check.bat`).
- Documentação: README, arquitetura, contratos, branches, testes.

### Testado
- Godot 4.8 stable (Linux, headless e com renderização OpenGL via Xvfb): importação sem erros, 20/20 testes, fumaça OK, captura de tela.

### Não testado
- Windows (máquina do desenvolvedor), Android, iOS.
