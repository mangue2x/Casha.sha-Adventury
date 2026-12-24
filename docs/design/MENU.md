# Menu, pausa e saída

O menu é um `GameMenu` (CanvasLayer) aberto pela cena da exploração ou pelo salão. Ele pergunta
e salva; a cena só troca de lugar quando recebe `leave(kind)`.

| Arquivo | O que faz |
|---|---|
| `scripts/ui/exit_rules.gd` | Opções e saídas de cada lugar, textos das confirmações |
| `scripts/ui/game_menu.gd` | Painel, telas abertas por cima e salvamento antes de sair |
| `scripts/ui/confirm_box.gd` | Caixa de confirmação reutilizável |
| `scripts/ui/interrupted_panel.gd` | Resultado provisório da expedição abandonada |
| `scripts/ui/settings_panel.gd` | Página de configurações |
| `scripts/core/settings.gd` | Autoload `Settings`: valores aceitos, padrão e gravação |

## Salvar

"Salvar jogo" chama `SaveModule.save_now()` e mostra a resposta no alto do menu. O mesmo módulo
grava sozinho a cada `AUTOSAVE` segundos em quem é anfitrião ou joga sozinho.

## Botões e ícones

- `ButtonFeel` (autoload) cuida do mouse e do aperto de todo `BaseButton` e `TouchScreenButton`.
- Ícone novo: uma função em `tools/sprites/gen_menu.py` e o nome, na mesma ordem, em `MenuKit.ICONS`.

## Saídas

| Lugar | Opções |
|---|---|
| Vila, arredores e Woodlist Old Town | Sair do mundo, tela inicial |
| Masmorra | Sair da masmorra, sair do mundo, tela inicial |
| Salão | Tela inicial |
| Abertura da aventura | Pular abertura, tela inicial |
| Briga da abertura | Tela inicial |

Encerrar o jogo aparece em todos, menos no iPhone, que não permite.

## Cooperativo

- `world.abandon {seed}`: qualquer um do grupo pede, o anfitrião confere e o grupo inteiro volta
  para a vila, como já acontecia na saída das ruínas.
- `save.request`: o convidado pede que o anfitrião grave antes de sair.
- `refuse {reason: "closed"}`: o anfitrião encerrou a sessão. Ele espera até 1 s pela saída do amigo.
- `area` leva `interrupted` e `rooms_before`; `state` leva `clock`, o tempo da expedição.

## Como acrescentar

- **Lugar novo:** uma linha em `ExitRules.EXITS`.
- **Botão de ação novo:** uma linha em `_pads`, em `village_scene.gd`. Tamanho, posição e opacidade
  vêm das configurações. Comandos novos devem ficar depois do teste de `_is_busy()`.
- **Preferência nova:** uma linha em `Settings.OPTIONS` e outra em `SettingsPanel.TABS`.
- **Tela de resultados definitiva:** trocar `InterruptedPanel.create()` em `_show_results()`. O
  resumo é o de `WorldModule.trip()`.
- **Som novo:** usar o bus `Musica` ou `Efeitos`.
