# Bora Bora: o que mudou e como testar

## Testes automáticos

```
godot --headless --path . res://tests/test_runner.tscn -- --so=bora,bora_shop,bora_delivery
godot --headless --path . res://tests/test_runner.tscn -- --so=network
```

Rode `network` sozinho: ele abre um segundo jogo e falha com o PC ocupado. Use um APPDATA separado para não tocar nos saves de verdade.

| Arquivo | O que confere |
|---|---|
| `test_bora.gd` | 95 rótulos, imagens, mapa das 300 receitas, efeito antigo igual ao novo, passagem do save feita duas vezes |
| `test_bora_shop.gd` | remessas, exclusividade do Cleitinho, compra, recusas, última unidade, bar em todos os mapas com 30 sementes, caminho a pé até a porta |
| `test_bora_delivery.gd` | chegada do José, vaga em todos os andares com 30 sementes, caixa por dificuldade, fechamento em luta |
| `test_network.gd` | dois jogos no mesmo PC, com uma compra e o mesmo pedido repetido |

Telas: `godot --path . --resolution 1280x720 res://tests/captura_bora.tscn -- --pasta=<pasta>`.

## No jogo

1. Abra um save antigo. As poções aparecem como rótulos, com o mesmo efeito e as mesmas cargas.
2. Na vila, siga a placa do aratu, entre no Bora Bora e fale com o Ronaldo e com o Cleitinho.
3. Compre um selo, saia e volte: o estoque continua menor. Ele muda depois de uma expedição concluída.
4. Entre numa masmorra e vença a primeira sala de luta: o José chega de moto.
5. Em dupla, abram a mesma loja e tentem comprar a última unidade: só um paga.

## Onde mexer

- Lugar do bar nos mapas fixos: `data/bars.json`.
- Quantidade, estoque e falas: `data/sellers.json`.
- Rótulos e preços: `data/bora_bora/catalogo_bora.json`, depois `python tools/gera_selos.py`.
- Desenhos: `python tools/sprites/gen_bora.py`.

## Ainda não testado

- Celular de verdade, Android ou iPhone.
- Dois aparelhos pelo Wi-Fi.
- Instalador: só o pacote de dados exportado foi aberto e lido.
- Controle físico: os botões aceitam foco, mas não foram usados com um controle.
