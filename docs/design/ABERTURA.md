# Abertura da aventura

O caminho de **Nova aventura** até a primeira saída da casa da Tia Branca.

| Passo (`journal.prologue.step`) | O que acontece | Onde |
|---|---|---|
| `quarto` | Quarto e sala. O grupo Os daocu precisa de uma resposta antes de sair | `prologue_scene.gd` |
| `rua` | O Uber chega; close no banco de trás | `prologue_scene.gd`, `uber_ride.gd` |
| `roda` | Estacionamento, a roda, o golpe em Júlio e a escolha. Quem ajuda luta no tutorial | `brawl_circle.gd`, `brawl_view.gd` |
| `bar` | Conversas, Slovan, sinuca e os três primeiros apagões | `prologue_scene.gd`, `pool_table.gd` |
| `casa` | Três batidas, Tia Branca e a casa. A classe abre na porta | `village_scene.gd`, `room_panel.gd` |
| `done` | Gosmas na praça (`quests.alarm`, palco `palco_praca`), depois a vila | `quests_module.gd`, `story_stage.gd` |

- Regras e save em `scripts/prologue/prologue_module.gd`; lugares, falas e a roda em `data/prologue.json`; arte em `assets/abertura/`.
- Cada passo grava. Fechar o jogo volta ao começo do passo; no bar, ao último apagão.
- Ficha sem `journal.prologue` é de antes da abertura, ou de quem entrou na sala de um amigo, e vale como `done`. Quem entra na sala de um amigo faz o ritual de sempre.
- A abertura é de uma pessoa só. Uma campanha no meio dela não abre sala.
- A briga usa o campo de treino (`Training.open_story`): a ficha é copiada na entrada e devolvida na saída, então nada dela vale fora.
- Primeiro apagão: tocar na Slovan faz o bar inteiro brindar, virar e sentir o efeito (`bar_toast.gd`). Tavares e Rafael brindam com água.
- Os outros apagões vêm depois de falar com duas pessoas diferentes. A sinuca vale como falar com Nicolas; a conversa que já está aberta quando se acorda não conta. Quem acorda o personagem é outra pessoa, sorteada.
- Todo apagão: a vista roda (`tontura.gdshader`), escurece devagar, fica um segundo no escuro e volta (`_faint`).
- Cada conversa no bar mostra uma fala. Falar de novo traz a seguinte, e depois da última volta a primeira.
- Sem classe escolhida não se sai da casa: `combat.set_class` com `""` é recusado até `done`.
- Ninguém sabe quem encontrou o protagonista. A Tia Branca diz isso, e fica em aberto.
- O id da Tia Branca continua `dona_zefinha`, e o da casa, `casa_zefinha`. Só o nome que aparece mudou.
- A cerimônia do ritual fica para a primeira chegada ao Salão.

## Arte

- `python tools/abertura/gera_uber.py` desenha o carro da rua. `gera_mendigo_e_sons.py` monta o corpo do mendigo e os sons.
- No close, os bonecos de 16x16 dobram duas vezes (Scale2x) para ficar na escala da cabine, com a roupa da pessoa.

## Falta

- A primeira missão com a Tia Branca.
- Conferir em celular de verdade.
