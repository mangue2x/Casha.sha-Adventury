<div align="center">

# Casha.sha Adventury

![Abertura animada do jogo: o caranguejo pula na água, o sol nasce e o título aparece](docs/img/abertura.gif)

*O destino escolhe sua origem. A alquimia faz o resto da bagunça.*

**[Baixar o jogo](https://github.com/mangue2x/Casha.sha-Adventury/releases/tag/teste-celular)** ·
[Como se joga](#como-se-joga) ·
[Novidades](CHANGELOG.md)

</div>

RPG de ação em pixel art, visto de cima, com sotaque nordestino. Você sorteia uma origem no
Ritual da Casha, desce em masmorras que mudam a cada entrada e volta para a vila para
forjar armas, pescar e ouvir as mágoas do povo no Bora Bora. Dá para jogar sozinho ou em
grupo de até 5 no mesmo Wi-Fi.

Feito para celular, com iOS como prioridade, e também roda no Windows.
Um jogo da **Manguex Development**, em **Godot 4.8 + GDScript**.

**Versão atual: v0.302.0**, em desenvolvimento. O histórico está no [CHANGELOG.md](CHANGELOG.md).

**Política:** gratuito para jogar, sem anúncios, microtransações, passes,
assinaturas, sorteios pagos ou pay-to-win. Não depende de servidor nem de internet.

| | |
|---|---|
| ![O salão do Bora Bora, com os frequentadores nas mesas e a sinuca](docs/img/jogo_salao.png) | ![Malucaca, a Rainha Macaca, chefe do Templo da Gosma](docs/img/jogo_chefe.png) |
| O salão do Bora Bora | Malucaca, chefe do Templo da Gosma |
| ![A trilha da mata em Igarasselva, com a ponte e o bar](docs/img/jogo_trilha.png) | ![Conversa com Seu Ednaldo no salão](docs/img/jogo_conversa.png) |
| A trilha da mata, em Igarasselva | Seu Ednaldo e a sofrência dele |

## Baixar e jogar

Os instaladores de teste ficam em
[Teste no celular](https://github.com/mangue2x/Casha.sha-Adventury/releases/tag/teste-celular)
e são refeitos a cada mudança do jogo na `main`.

| Aparelho | Arquivo | Como instalar |
|---|---|---|
| Windows | `casha-windows.exe` | Baixe e abra. Não precisa instalar. |
| Android | `casha-android.apk` | Abra no celular e permita a instalação de fontes desconhecidas. |
| iPhone | `casha-iphone.ipa` | Instale pelo PC com o Sideloadly. |

O passo a passo do iPhone e do Android está em [docs/CELULAR.md](docs/CELULAR.md).

## Como se joga

1. Em **Nova Aventura**, escolha um personagem e passe pelo **Ritual da Casha**, que
   sorteia família, terra natal, classe, talento e afinidade. O botão **Chances** mostra a
   porcentagem de cada família antes do sorteio, e no fim dá para guardar a ficha em imagem.
   Um nome parecido com o de uma família já nasce nela: Júlio é Julius, Rômulo é Romulus.
   A família é permanente naquela campanha. Em **Configurações, Gráficos**, a animação do
   ritual pode ser Completa, Reduzida ou Instantânea.
2. A aventura começa sem bebidas: na vila, **Zé Latinha** dá a primeira. No salão, carregue mais na **Alquimia**, escolha as armas que tiver na **Forja** (ou em **Armas**, no menu) e veja
   a ficha, o baú e as missões.
3. Entre no portal para a vila, converse com os moradores e saia pelo portão a
   noroeste para os arredores.
4. No fim da trilha ficam as **Ruínas**. Escolha uma expedição, desça três andares e vença o
   chefe.

Para testar armas, use um boneco de treino da vila: ele abre o **Campo de treino**, com alvos, chefes já
vencidos e números ao vivo. Nada se gasta nem se ganha lá.

### Controles

| Ação | Celular | Teclado | Controle |
|---|---|---|---|
| Andar | Analógico à esquerda | WASD ou setas | Analógico esquerdo |
| Correr | Analógico até o fim | Shift | |
| Atacar (segurar repete) | Atacar | J ou botão esquerdo do mouse | Botão superior esquerdo |
| Golpe carregado (segurar e soltar) | Carga | L | Apertar o analógico direito |
| Tapa da Mulesta (arma corpo a corpo; Vó Mulesta ensina no nível 20) | Soltar a Carga com o anel preto | Soltar o L com o anel preto | Soltar com o anel preto |
| Esquivar | Esquiva | Espaço ou botão direito do mouse | B |
| Usar, conversar e pegar do chão | Atacar, que vira Usar | E | A |
| Poder de Raça | Poder | Q | X |
| Técnica | Técnica | F | Botão superior direito |
| Habilidade da arma fundida | Magia | K | Apertar o analógico esquerdo |
| Trocar de arma | Arma | R | Y |
| Selos | Botões dos selos | 1 a 5 | |
| Inventário | Bolsa | I | |
| Armas | Menu | T | |
| Evoluir Habilidades | Seta ao lado dos selos | H | |
| Comandos do pet | Pata no alto da tela | C | |
| Habilidade do pet | Pata, depois Habilidade | V | |
| Domínio, com a barra cheia | Domínio | G | |
| Mapa | Tocar no minimapa | M | |
| Menu e voltar | Menu, ou Voltar no Android | Esc | Start |

No computador, cada botão da tela mostra a sua tecla, e em **Configurações > Controles** dá para trocar as teclas.

Segure **J**, o botão **Atacar** ou o clique do mouse para atacar; **K** ou o botão **Magia** usa a habilidade da arma fundida. Para levantar um aliado caído, segure **Usar** perto dele por
8 segundos, ou 4 se você for da Mariapolus. Cada andar tem um altar que traz um aliado de volta. Os botões do controle seguem o padrão Xbox.

## Personagens e poderes

Cada personagem tem corações, escudo, Alcoolismo, uma passiva, uma vantagem, uma
fraqueza e um Poder de Raça.

| Personagem | Poder | O que faz |
|---|---|---|
| Criança | Choro | Empurra quem estiver perto; por 5 s, corre e bate mais rápido, e o primeiro acerto é crítico. |
| Mendigo | Robô de Lixo | Vira robô por 7 s, com mais vida e o dobro do dano, mas anda e bate mais devagar. |
| CLT | Hora Extra | Atende a chefia e ataca em dobro por 5 s. Depois, cansa. |
| Taroba | Hexu | 5 s sem levar dano e com 150% mais dano. Depois, ressaca. |
| Cachorro Ouvido | Estouro da Horda | Por 10 s, corre mais, empurra todos e vira Lobisomem, Gorila ou Sapo. |
| Mariapolus | Invocação | Runas curam por 10 s e levantam aliados. |
| Ratão | Mão Leve | Sorteia o poder de outro personagem, com 70% da força. Se um aliado ativar o dele ao mesmo tempo, repete o do aliado. |

A oitava opção é o **Personalizável**: você monta a aparência e começa só
com o combate básico. A passiva, o especial e a Expansão de Domínio vêm das missões dos outros
personagens, e você combina os que liberar.

## O que já existe

### Combate e armas

- **Punhos e classes:** todo mundo começa só com os punhos, e dá para jogar a campanha inteira
  assim. Na vila você escolhe uma de nove classes de combate, com bônus nas armas do domínio.
- **Caminhos:** o Mestre de Habilidades, no campo de treino da vila, ensina três caminhos para Lutador,
  Espadachim, Atirador, Mago, Berserker e Guardião, com talentos, uma técnica e um talento definitivo. Dá para experimentar antes.
- **Armas:** 202 no projeto. Por enquanto, 61 podem ser encontradas nas duas regiões abertas, e
  as outras esperam as próximas. Cada personagem anda com duas, fora os punhos.
- **Ferraria:** comprar, vender, fabricar, reparar e desmontar. Na **Fusão Alcoólica**, um
  minigame de forja cria uma arma com nome, elemento e habilidade próprios.
- **Domínios:** os sete personagens, o Robô de Lixo e o Hexu têm uma expansão que transforma
  a sala da masmorra. O Renato e o Mago abrem a deles contra você.
- **Jô Quempô:** o poder vira Pedra, Tesoura ou Papel, e a mão que saiu deixa uma postura.
  Ele só é liberado ao derrotar o Rei do Jokenpô.
- **Evolução:** nível máximo 50, dez especializações e doze aprimoramentos permanentes.

### Masmorras

- **Oito expedições:** Ruínas Antigas, Ruínas da Fumaça, Masmorra dos Fios, Templo da Gosma,
  Salão do Comandante, Masmorra do Mago, A Revanche e Corte do Jokenpô. O salão é uma sala só, com o
  Comandante Olorff e o Orlof; A Revanche também, e só abre depois do salão e do Mago; as outras, menos a primeira, têm três andares sorteados, com subchefe e chefe.
- **Três dificuldades:** Cerveja, Chicletinho e Destilado. Elas mudam os inimigos e o
  prêmio. No fim sai um rank de D a S, e há troféus para os melhores.
- **Pelo caminho:** elites com oito modificadores, armadilhas, salas secretas, baús
  trancados e José Delivery, que para a moto em cada andar para vender selos.
- **Ondas:** nas salas de luta, os inimigos chegam em até quatro ondas, cada uma com outra
  mistura. O chefe luta sem ondas.
- **Cara própria:** cada masmorra tem formações, perigos e truques só dela: inimigos que somem na
  fumaça, fios que puxam, gosma que se divide e macacos que trocam de lugar.
- **Em dupla:** salas maiores, mais inimigos, chefes com mais vida e prêmio 10% maior para cada um.
- **Caminhos:** na escada, o grupo vota entre três caminhos para o andar seguinte.
- **Chefes em dupla:** cada chefe grande tem um golpe a mais quando há dois de pé, e reparte os
  outros entre vocês.
- **Perks:** 86 elixires com bônus que duram até o fim da expedição, alguns com penalidade.

### Mundo

- **Duas regiões:** Ardor, onde tudo começa, e Igarasselva, aonde se chega de ônibus pelo
  Terminal Pelopedas Silvestre.
- **Bora Bora:** o bar está em todo mapa aberto. O da vila natal tem um salão com sete
  frequentadores, que conversam entre si e com você. De madrugada, só três ficam.
- **Missões:** 27, da vila à sofrência do bar, mais 15 rumores para conferir se são verdade.
  *O Último Cuscuz*, da Tia Branca, traz o Primordial Brask para lutar ao seu lado.
- **Selos:** 95 rótulos de coleção e um grimório de receitas. Os rótulos são peças
  lacradas: a magia vem do selo, e ninguém bebe nada.
- **Pets:** cinco companheiros para encontrar, com nível, afinidade e habilidade própria.
- **Arcade:** oito minijogos com recordes e medalhas, sem aposta.
- **Pesca e cozinha:** cinco peixes para vender ou preparar em cinco receitas.

### Conforto

- **Ateliê:** roupa casual por cima da fantasia, com 319 peças entre camisas de time, calças, cabelos e
  acessórios. Dá para salvar perfis e trocar com amigos por arquivo ou texto.
- **Música:** cinco faixas, que acompanham a luta nas masmorras. Dá para escolher a de base.
- **Mapas:** minimapa na tela, mapa do lugar, da ilha e do mundo.
- **Campanhas:** salvas no aparelho, sozinhas a cada minuto ou pelo menu, com cópia de segurança.

## Jogar com amigos

Até cinco pessoas jogam juntas, contando quem abre a sala. Todos os aparelhos precisam estar no mesmo Wi-Fi e com a mesma versão do jogo. Um cria a
sala em **Wi-Fi Local**, e o outro escreve o endereço que aparece no salão de quem criou.
O personagem de cada amigo fica guardado na campanha do anfitrião.

## O que ainda falta

- As outras regiões, com seus chefes, missões, armas e pets. Por enquanto só dá para
  conquistar um Primordial.
- O balcão do mercado e a Guerra de Pets.
- As músicas de cada região e de cada chefe, e os sons do ambiente.
- O domínio e as missões do Jô, e o domínio do Rei do Jokenpô.
- Os níveis das especializações acima do 2 e os instrutores na vila.
- Busca automática de salas no Wi-Fi.
- Testar em celulares e a cooperação em dois aparelhos. Ela já passa no teste automático com
  dois jogos no mesmo computador.
- Ajustar o equilíbrio: muitos números ainda são provisórios.

## Rodar pelo código

1. Baixe o [Godot 4.8 estável](https://godotengine.org/download), na versão padrão, sem
   .NET. É gratuito.
2. Baixe o projeto:
   ```bash
   git clone https://github.com/mangue2x/Casha.sha-Adventury
   ```
3. No Godot, clique em **Importar** e escolha o `project.godot`.
4. Aperte **F5** para jogar.

### Testes

```bash
# Linux/macOS
GODOT=/caminho/para/godot tools/check.sh
```
```bat
:: Windows (use o executável *_console.exe para ver a saída)
set GODOT=C:\Godot\Godot_v4.8-stable_win64_console.exe
tools\check.bat
```

Na v0.302.0 são 1243 testes, e a verificação termina em `TUDO OK`. Alguns testes provocam
erros de propósito, então mensagens de erro no meio da saída são esperadas.

## Estrutura

```
project.godot          configuração do projeto
assets/                arte original
data/                  personagens, poderes, armas e outras definições em JSON
scenes/                cenas do Godot
scripts/core/          núcleo e contratos entre os módulos
scripts/network/       cooperação no Wi-Fi
scripts/character/     personagens, ritual e atributos
scripts/procedural/    vila, arredores e masmorra
scripts/alchemy/       alquimia e inventário
scripts/fishing/       pesca
scripts/shops/         venda e cozinha
scripts/forge/         ferraria: donos das armas, ofício e fusão
scripts/combat/        combate, poderes, bênçãos e especializações
scripts/companions/    Primordiais
scripts/pets/          Pets e a base da Guerra de Pets
scripts/arcade/        Arcade: regras, minijogos e música
scripts/scenery/       Bancos, redes, lampiões, frutas e segredos
scripts/quests/        missões e diálogos
scripts/ui/            telas, controles e desenho dos personagens
scripts/save/          campanhas e salvamento
tests/                 testes automatizados
tools/                 verificação e geradores de arte
docs/                  documentação
```

## Documentação

- [docs/design/HABILIDADES.md](docs/design/HABILIDADES.md): personagens, poderes e especializações
- [docs/design/EVOLUCAO.md](docs/design/EVOLUCAO.md): aprimoramentos permanentes
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): como os sistemas se comunicam
- [docs/CONTRACTS.md](docs/CONTRACTS.md): formatos de dados, IDs e saves
- [docs/BRANCHES.md](docs/BRANCHES.md): branches e integração
- [docs/CELULAR.md](docs/CELULAR.md): instalação no iPhone e no Android
- [docs/design/MENU.md](docs/design/MENU.md): menu, saídas e configurações
- [docs/AUDIO.md](docs/AUDIO.md): música, ajustes e origem das faixas
- [docs/TESTING.md](docs/TESTING.md): testes feitos e pendentes
