# Abertura e salão

Referência consultada: ASSHRiving/soul-knight, especialmente o fluxo TITLE → LOBBY → PLAYING e a descrição de `createLobby`. A arte aqui foi desenhada para Casha.sha.

## Fluxo proposto

1. Abertura com Singleplayer e Multiplayer - off. O segundo botão permanece desativado.
2. Singleplayer abre o salão. O jogador anda até as estações e pressiona E ou Usar no celular.
3. A estação de personagem permite trocar entre seis exemplos. Baú, alquimia, forja e missões mostram uma indicação de etapa futura.
4. O portal abre a cena de integração existente como demonstração da transição.

## Experimentar

Abra `scenes/menus/abertura.tscn` no Godot e execute a cena. A cena principal do projeto permanece a mesma. Use as teclas de movimento configuradas no projeto, E para interagir e Esc para voltar.

## Arte

Execute `python tools/sprites/gen_lobby.py` com Pillow instalado. Os arquivos ficam em `assets/ui/abertura/` e `assets/lobby/`, com manifestos JSON. A prévia 4× dos sprites do salão fica em `docs/img/lobby_x4.png`.

O portal tem quatro quadros de 48×48. As estações medem 32×32, os pisos e a parede 16×16, e o estandarte 16×32. Os botões têm estados normal, foco, pressionado e desativado com margens de nove fatias de 8 px.
