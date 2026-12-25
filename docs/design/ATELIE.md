# Ateliê: roupa casual

A fantasia do ritual continua como sempre. A roupa casual é um segundo visual, opcional, que
cobre a fantasia sem mudar linhagem, atributos, poderes, equipamento ou falas.

## Onde fica

| Peça | Lugar |
|---|---|
| Catálogo, camadas e montagem | `vestuario/` (`catalogo.json`, `look_NNN_mov.png`, `look_NNN_acao.png`, `compor.gd`) |
| Regras, busca, validação e cache | `scripts/character/casual.gd` |
| Perfis guardados no aparelho | `scripts/character/casual_shelf.gd`, em `user://atelie.json`, até 60 |
| Tela Casual | `scripts/ui/atelier_panel.gd` |
| Tela de perfis | `scripts/ui/atelier_shelf.gd` |

As folhas têm 192x128 (movimento) e 320x128 (ações), em quadros de 32x32 que ocupam 16x16 no mundo, com as linhas baixo, cima,
direita e esquerda. É o mesmo formato das camadas de `assets/characters/modular`.

## Por onde se chega

- **Ritual:** em Criar, na tela "Sua aparência", botão Casual.
- **Salão:** estação Personagem, botão Roupas.
- **Vila:** provador do ateliê e espelho do quarto, aba Casual.

Mexer na fantasia (peça ou cor) tira a roupa casual, para a mudança aparecer. O botão Fantasia faz
o mesmo sem mudar nada nela.

## Perfil

```json
{"nome": "Pedro", "camadas": {"Pele": "look_000", "Pernas": "look_116", "Calçados": "look_148", "Camisa": "look_008",
  "Cabelo": "look_253", "Barba": "look_299", "Óculos": "look_213", "Chapéu": "look_172", "Acessório": "look_226"}}
```

É o mesmo arquivo do `Atelie.html`. Para entrar no jogo, ele precisa ter:

- no máximo 8.192 caracteres e JSON válido;
- nome de 1 a 24 letras, sem colchetes (BBCode) nem caracteres de controle;
- as nove categorias, cada uma com um id que existe no catálogo e é daquela categoria.

Campos a mais são ignorados. Nenhum caminho de arquivo é lido do perfil. Um nome repetido só troca o
perfil antigo depois de confirmar.

## Ficha e rede

`identity.casual` (opcional) guarda só as camadas, sem o nome do perfil. O pedido é
`character.set_casual {look}`, e `{}` volta à fantasia. O anfitrião confere tudo e a ficha leva os ids
ao amigo. Se faltar uma peça, o jogo desenha a aparência anterior e não apaga nada.

## Amigos do salão

O botão Amigos do Ateliê (`scripts/ui/atelier_friends.gd`) veste um amigo de `data/friends.json` com um
perfil. A cópia das camadas fica em `friend_looks`, na ficha do anfitrião, e chega ao outro jogador com
ela. Apagar o perfil depois não muda o amigo. Lugar, passeio, colisão e falas não mudam. O gesto próprio
tem a roupa antiga, então o amigo vestido usa o gesto de usar um item.

## Limites conhecidos

- De roupa casual, valem o cansaço e a ligação da Hora Extra de quem não tem folha própria, e a esquiva
  usa o quadro de andar. As transformações continuam com o desenho delas.
- Nomes de times e marcas precisam de permissão antes de uma versão vendida.
- Falta conferir em celular, com controle e com dois aparelhos.
