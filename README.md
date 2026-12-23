# Casha.sha Adventury

> *O destino escolhe sua origem. A alquimia faz o resto da bagunça.*

![Tela inicial do Casha.sha Adventury](docs/img/inicio.png)

RPG em pixel art 8-bit, visto de cima, com combate em tempo real, selos mágicos fictícios,
masmorra sorteada a cada entrada e cooperação para dois jogadores no mesmo Wi-Fi.
Feito para celular, com iOS como prioridade, e também roda no Windows.

Um jogo da **Manguex Development**, feito em **Godot 4.8 + GDScript**.

**Versão atual: v0.181.0**, em desenvolvimento. O histórico está no [CHANGELOG.md](CHANGELOG.md).

**Política:** gratuito para jogar, sem anúncios, microtransações, passes,
assinaturas, sorteios pagos ou pay-to-win. Não depende de servidor nem de internet.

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
   sorteia família, terra natal, classe, talento e afinidade.
2. No salão, carregue os selos na **Alquimia**, escolha as armas que tiver na **Forja** (ou em **Armas**, no menu) e veja
   a ficha, o baú e as missões.
3. Entre no portal para a vila, converse com os moradores e saia pelo portão a
   noroeste para os arredores.
4. No fim da trilha ficam as **Ruínas**. Escolha uma expedição, desça três andares e vença o
   chefe.

### Controles

| Ação | Celular | Teclado | Controle |
|---|---|---|---|
| Andar | Analógico à esquerda | WASD ou setas | |
| Correr | Analógico até o fim | Shift | |
| Atacar (segurar repete) | Atacar | J ou botão esquerdo do mouse | Botão superior esquerdo |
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
| Mapa | Tocar no minimapa | M | |
| Menu e voltar | Menu, ou Voltar no Android | Esc | Start |

No computador, cada botão da tela mostra a sua tecla, e em **Configurações > Controles** dá para trocar as teclas.

Segure **J**, o botão **Atacar** ou o clique do mouse para atacar; **K** ou o botão **Magia** usa a habilidade da arma fundida. Para levantar um aliado caído, segure **Usar** perto dele por
3 segundos. Os botões do controle seguem o padrão Xbox.

## Personagens e poderes

Cada personagem tem corações, escudo, Alcoolismo, uma passiva, uma vantagem, uma
fraqueza e um Poder de Raça.

| Personagem | Poder | O que faz |
|---|---|---|
| Criança | Choro | 40% mais crítico por 5 s e empurra quem estiver perto. |
| Mendigo | Robô de Lixo | Vira robô por 10 s, com quatro vezes a vida e 150% mais dano. |
| CLT | Hora Extra | Atende a chefia e ataca em dobro por 5 s. Depois, cansa. |
| Taroba | Hexu | 10 s sem levar dano e com 150% mais dano. Depois, ressaca. |
| Cachorro Ouvido | Estouro da Horda | Por 10 s, corre mais, empurra todos e vira Lobisomem, Gorila ou Sapo. |
| Mariapolus | Invocação | Runas curam por 10 s e levantam aliados. |
| Ratão | Mão Leve | Copia o último poder de um aliado, com 70% da força. |

A oitava opção é o **Personalizável**: você monta a aparência e escolhe a passiva e o
poder. Usar o poder de outra linhagem é **Mistura de Deuses**, que baixa a vida máxima
para 1 coração.

## O que já existe

- **Começo com os punhos:** todo personagem novo começa só com eles, e dá para jogar a campanha
  inteira assim. Punhos evoluem em cinco níveis, com vitórias e aulas do Mestre de Lutas.
- **Classes de combate:** nove, escolhidas na vila, com bônus nas armas do domínio.
- **Combate:** 191 armas com maestria de 5 níveis, crítico, bloqueio, fraqueza elemental
  e dez especializações com passiva e técnica. Cada arma tem Alcoolismo gasto (0 a 10), velocidade
  de ataque, dano e taxa de crítico. O nível máximo é 50.
- **Alquimia:** cinco atalhos de selos, um álbum com 95 rótulos, dez ingredientes, dez combinações
  elementais para descobrir, misturas caóticas e um grimório de receitas. Os rótulos são peças de
  coleção lacradas: a magia vem do selo, e ninguém bebe nada.
- **Expedições:** Ruínas da Fumaça, Masmorra dos Fios e Templo da Gosma, com três andares
  sorteados, elites, subchefe, chefe, baús e descanso. As Ruínas Antigas, de um
  andar, guardam o Obelisco Rabugento da campanha.
- **Perks:** a cada dois andares o grupo escolhe um de três elixires mágicos, com bônus que
  duram até o fim da expedição. São 86 perks, algumas com penalidade.
- **Vila:** praça, três torres, oficinas, casas e lago, com moradores e bonecos de treino. A
  ferraria e o armazém estão abertos; as torres e o mercado, ainda não.
- **Ferraria:** comprar, fabricar, fundir, vender, reparar e desmontar armas, com o minigame da forja.
- **Evoluir Habilidades:** doze aprimoramentos permanentes, com um ponto a cada cinco níveis.
- **Pesca e comida:** cinco peixes para pescar no lago, vender ou cozinhar em cinco receitas.
- **Missões e Primordial:** seis missões na vila. *O Último Cuscuz*, dada por Dona Zefinha,
  traz o Primordial Brask, que segue e luta ao seu lado.
- **Mapa:** minimapa na tela e mapa grande, com salas descobertas, missões e aliado.
- **Cooperação:** dois jogadores no mesmo Wi-Fi.
- **Telas de carregamento:** tema por destino, progresso real e dicas. No cooperativo, o
  mundo espera os dois jogadores.
- **Campanhas:** salvas no aparelho, com cópia de segurança contra arquivo corrompido.

### Jogar com um amigo

Os dois aparelhos precisam estar no mesmo Wi-Fi e com a mesma versão do jogo. Um cria a
sala em **Wi-Fi Local**, e o outro escreve o endereço que aparece no salão de quem criou.
O personagem do amigo fica guardado na campanha do anfitrião.

## O que ainda falta

- As outras regiões, chefes, missões e Primordiais. Por enquanto só dá para
  conquistar um Primordial.
- Os desafios das torres e o balcão do mercado.
- Os golpes próprios dos chefes das expedições, salas secretas, comerciante e armadilhas.
- Sons (hoje só a Mão Leve toca música).
- Busca automática de salas no Wi-Fi.
- Os níveis das especializações acima do 2 e os instrutores na vila.
- Testar a cooperação em dois aparelhos. Ela já passa no teste automático com dois jogos
  no mesmo computador.
- Ajustar o equilíbrio e trocar a arte provisória das armas mais novas.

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

Na v0.181.0 são 604 testes, e a verificação termina em `TUDO OK`. Alguns testes provocam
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
