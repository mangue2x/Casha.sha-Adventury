# Áudio

Dono: Módulo 09. Código em `scripts/audio/`, dados em `data/music_*.json`,
arquivos em `assets/audio/`.

## Como a música funciona

- `MusicManager` (autoload) é a única fonte de música contínua. Uma faixa sobe
  e todas as outras descem, então trocar depressa nunca deixa duas tocando.
- `MusicDirector` lê o mapa, a tela e o combate a cada 0,25 s e responde duas
  perguntas: que situação é esta e quão intensa está a luta (0 a 100).
- Cada aparelho decide sozinho, com o estado que já recebeu. Nada de áudio passa
  pela rede, e dois amigos podem ter músicas de base diferentes.
- A música de base continua de onde parou ao voltar da masmorra. As faixas da
  masmorra saem da memória na volta.

| Arquivo | O que ajusta |
|---|---|
| `music_tracks.json` | Nome, arquivo, volume (`gain_db`) e se a faixa pode ser a de base |
| `music_states.json` | Situação, faixa, prioridade, tempo da passagem e se reage à luta |
| `music_rules.json` | Pontos da intensidade, espera depois da luta, filtro e quanto cada tela abaixa |

### Situações

| Situação | Faixa | Prioridade |
|---|---|---|
| Título, salão, vilas, interiores e caminhos | base escolhida | 0 a 20 |
| Masmorra | Punho de Aço | 30 |
| Chefe vencido, até sair | silêncio | 40 |
| Sala do chefe fechada | Baque da Fera | 60 |
| Tela de resultado | silêncio | 90 |

Na masmorra, a faixa começa abafada e abre conforme a luta cresce. Depois da
luta ela espera 4,5 s e fecha devagar. A abertura de um domínio abaixa a música.
Menu, mapa, bolsa e conversas também abaixam, sem recomeçar nada.

### Lugar com música própria

```gdscript
MusicManager.claim(self)           # silêncio: o lugar toca o próprio AudioStreamPlayer
MusicManager.claim(self, "brega")  # ou uma faixa de music_tracks.json
MusicManager.claim(self, "brega", 0.3)  # a mesma faixa, abafada por uma parede
MusicManager.release(self)         # sair da árvore também devolve
```

O fliperama e a batida da Mão Leve usam `claim`. Um AudioStreamPlayer de música
fica no canal `Musica`; o de efeito, em `Efeitos`.

### O Bora Bora

`BarMusic` toca as faixas marcadas com `bar` em `music_tracks.json`, uma depois da
outra. No salão a música vem inteira, no balcão um pouco abafada, e na rua só o
grave atravessa a parede, a até 130 pontos da porta. Quem chega ao mapa já perto
do bar ouve a música do lugar até andar para a porta, ou se afastar e voltar. Luta por perto cala o bar, e
conversar com um frequentador abaixa a música. A máquina do salão passa para a
próxima. Cada aparelho escolhe a sua. Das 23h às 5h só tocam as marcadas com `late`, e a
que tem `quest` só toca para quem terminou aquela missão.

### Ambiente

`AmbientManager` (autoload) mistura até quatro sons por lugar, com
`data/ambient_places.json`. Vale a primeira entrada que existir: `região_área`,
`elemento_área` (o elemento da região) e a área. Lugar novo é uma linha nova. A
água entra sozinha, pela distância até a célula de água mais perto. Os sons
estão em `data/ambients.json`. À noite os grilos tomam o lugar dos pássaros, e a chuva
entra com o clima (docs/design/RELOGIO_E_CLIMA.md); a mudança de lugar leva 1,5 s.

### Canais

`Master` recebe `Musica`, `Efeitos` e `Ambiente`, cada um com volume em Configurações.
`Trilha` é um canal interno que passa por `Musica` e tem o filtro da masmorra.

## Origem e licenças

| Arquivo | Título | Origem |
|---|---|---|
| `musica/coracao.ogg` | Coração de Aventureiro | Pacote "Trilha, 5 faixas", entregue pelo dono do projeto |
| `musica/xote.ogg` | Cantaroladas de um bebo, xote | O mesmo pacote |
| `musica/brega.ogg` | Cantaroladas de um bebo, brega | O mesmo pacote |
| `musica/rock.ogg` | Punho de Aço | O mesmo pacote |
| `musica/baque.ogg` | Baque da Fera | O mesmo pacote |
| `musica/bares/*.ogg` | As seis músicas do Bora Bora | Compostas e sintetizadas por `tools/audio/bares.cjs` |
| `musica/praca/*.ogg` | "Bom Dia, Meu Patrão", o forró da banda da praça, com e sem sanfona | Composta e sintetizada por `tools/audio/praca.cjs` |
| `interacoes/*.wav` | Sentar, deitar, acender, colher, bater à porta e os outros sons de mexer no cenário | Calculados por `tools/audio/interacoes.cjs` |

As músicas do Bora Bora não usam gravação, melodia nem banco de sons de terceiros:
corda, sanfona, sax, órgão e percussão são calculados no próprio arquivo.
`node tools/audio/bares.cjs` grava tudo de novo, com o ffmpeg instalado.

O pacote das cinco primeiras declara: "Composições criadas com IA para o projeto, com síntese digital
e instrumentos virtuais TimGM6mb via FluidSynth."

O TimGM6mb é de Tim Brechbill e está sob GPL-2, segundo o
[registro do Debian](https://metadata.ftp-master.debian.org/changelogs/main/t/timgm6mb-soundfont/stable_copyright).
O jogo traz só as músicas gravadas, não o arquivo de instrumentos. A licença não
diz como trata uma gravação feita com ele: **confirmar antes de uma publicação
comercial**. A saída, se for preciso, é gravar de novo com um banco de licença
MIT, como o MuseScore_General.

As demais músicas (`ArcadeMusic`, `BregaFunk`) são geradas por código do projeto.

Os sons de `assets/audio/ambiente/` são calculados por `node tools/audio/ambiente.cjs`,
também sem gravação de terceiros.

## Conferir

- `tests/unit/test_music.gd`: trocas, posição, reserva, escolha e intensidade.
- `tests/musica.tscn -- --papel=musica`: o caminho inteiro, do título ao chefe e
  de volta. Com `--gravar=C:/pasta/jogo.wav`, grava o que sairia no alto-falante.
