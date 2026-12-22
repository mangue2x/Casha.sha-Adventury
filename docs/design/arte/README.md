# Medidas da arte

Nomes, tamanhos, quadros e destino de cada peça de arte do jogo.

| Arquivo | Conteúdo |
|---|---|
| `pecas_vila.json` | construções, objetos, pesca, comidas e moradores da vila |
| `pecas_carregamento.json` | fundos, barra e partículas das telas de carregamento |
| `pecas_masmorras.json` | cenário e criaturas das três masmorras |
| `pecas_resultados.json` | letras do rank, ícones, partículas e sons |

`montar_terreno.py` monta os 47 encaixes de borda a partir de `chao.png` (192x48) e `agua.png` (128x48). Os arquivos `conferir_*.py` conferem tamanho e transparência antes de a arte entrar no jogo. Todos usam Python com Pillow.

A arte da tela de resultados (`assets/ui/resultados` e `assets/audio/resultados`) é provisória. A versão final mantém nomes e tamanhos.
