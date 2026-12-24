# Painel de teste (Dev/Admin)

Serve para testar a jogabilidade sem mexer no save. Só existe no jogo aberto pelo editor e nos pacotes de teste.

## Como abrir

- **Computador:** `Ctrl+Shift+D`. O mesmo atalho fecha.
- **Celular:** cinco toques rápidos (em até 2,5 s) no canto de cima, à esquerda, sobre o nome e os corações.
- O personagem precisa estar na vila ou nos arredores para começar a sessão.

No computador, `tools\testar.bat` abre o jogo com saves separados. Com `tools\testar.bat --toque`, ele mostra os controles do celular.

## Onde existe

| Jogo | Painel |
|---|---|
| Aberto pelo editor ou por `godot --path .` | sim |
| Pacotes `Android teste` e `Windows teste` | sim |
| Pacotes `Android`, `iOS` e `Windows`, que geram a versão pública e a release `teste-celular` | não |

São duas travas (`scripts/core/dev_gate.gd`). A pasta `scripts/dev` fica fora dos pacotes públicos, e o jogo ainda exige o editor ou o recurso `casha_dev`. Sem as duas, não há atalho, gesto nem o comando `dev.command`.

`Android teste` se instala como outro aplicativo, com saves próprios. `Windows teste` usa a mesma pasta de saves do jogo.

## A sessão

- Abre no campo de treino, com as regras que ele já tinha: a ficha é copiada na entrada, o salvamento grava a cópia e a saída a devolve. Não há XP, itens, moedas nem maestria.
- Todos os personagens, passivas, especiais e domínios ficam liberados na ficha emprestada. Ela leva a marca `dev`, que impede liberar personagem no aparelho.
- Reiniciar também volta à ficha de antes.
- Em dupla, só o anfitrião abre o painel e manda. Os comandos de personagem e equipamento valem para ele; limpar, restaurar e as recargas valem para o grupo.

## Regras dos comandos

- **Recarga de teste:** vale para a próxima recarga que começar. Em Zero, tudo fica pronto na hora. Com qualquer recarga de teste, a barra de domínio enche sozinha quando a espera acaba. O domínio continua pedindo nível 10 e um mob na sala.
- **Contador:** os números são os do treino. O reset automático conta o tempo sem causar dano, não o tempo total.
- **Nível:** de 1 a 50. Os atributos sobem e descem pelo crescimento da linhagem.
- **Armas:** vão para a mão sem conferir o nível mínimo.
- **Mobs:** o toque marca o ponto, verde se vale e vermelho se não vale, e o botão Confirmar gera. O anfitrião confere de novo: dentro do campo, chão livre com espaço para o corpo, e a pelo menos 12 px de cada jogador. No máximo 20 vivos.
