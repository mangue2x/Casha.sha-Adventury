# Testes

## Como rodar

```bash
GODOT=/caminho/godot tools/check.sh     # Linux/macOS
tools\check.bat                         # Windows (defina GODOT antes)
```

Isso executa:
1. `--import` do projeto (detecta erro de script);
2. `res://tests/test_runner.tscn` — testes em `tests/unit/test_*.gd`;
3. `-- --smoke` — a abertura passa para a cena de integração e percorre o caminho completo autoload → módulos → intenção → save → load.

4. `res://tests/transicoes.tscn -- --papel=solo` (e `--papel=abertura`, da tela animada até o título) — percorre as trocas de tela quadro a quadro.
   `--papel=viagem` faz a ida e a volta de ônibus até Igarasselva.
   `res://tests/saidas.tscn` faz o mesmo com o menu e todas as saídas, com os mesmos papéis.
   `res://tests/musica.tscn -- --papel=musica` confere a música do título ao chefe (docs/AUDIO.md).

Para o cooperativo, abra dois processos com pastas de saves diferentes (no Windows,
outro `APPDATA`), um com `--papel=anfitriao` e outro com `--papel=amigo`.
A viagem em dupla usa `--papel=viagem_anfitriao` e `--papel=viagem_amigo`. Com
`--fotos=/pasta` e sem `--headless`, o roteiro salva uma imagem de cada tela.

5. `--max-fps 60 res://tests/prologo.tscn -- --papel=ajuda` — joga a abertura de Nova aventura até andar pela vila.
   Os outros papéis são `pular`, `resgate`, `retomar`, `atalho` e `briga`, este também com `--toque`.

6. `res://tests/estabilidade.tscn` — repete salão, vila, arredores e masmorra e falha se
   objetos ou nós se acumulam.

`res://tests/campanhas.tscn` abre, grava e reabre todas as campanhas da pasta de saves.
Rode sempre com uma cópia dos saves e outro `APPDATA`.

A suíte pode ser dividida em processos: `res://tests/test_runner.tscn -- --so=combat,village`,
e um conjunto demorado pode ser repartido com `--parte=1/3`, `2/3` e `3/3`.
Um nó esquecido fora da árvore conta como falha.

Para criar testes: arquivo `tests/unit/test_<algo>.gd` que `extends TestCase`,
com métodos `test_*` usando `check()` / `check_eq()`.

## Evidência da Fase 1 (2026-12-18)

Ambiente: Godot 4.8.stable.official (6b1d9928d), Linux x86_64, headless e
OpenGL 3 via Xvfb.

| Verificação | Resultado |
|---|---|
| Importação do projeto | sem erros de script |
| Testes unitários | 20 testes, 0 falhas |
| Fumaça da cena de integração | `SMOKE OK — 10 módulos` |
| Captura da cena renderizada | `docs/img/integracao-fase1.png` |
| `player_id` estável entre execuções | igual em execuções seguidas |

Cobertura: IDs, validação de intenção, dedup por `seq`, host força o
`player_id` da conexão, handler recusa trapaça (direção/dt), tipo desconhecido,
10 módulos sem erro, dados do GDD (20 famílias por raridade, chances, bônus,
3 origens, 10 regiões, referências entre tabelas), save ida-e-volta, backup,
recuperação de corrupção, checksum contra adulteração, tipo errado, versão mais
nova, migração, campos do save coletivo, perfil estável.

## Pendentes (precisam de ambiente que não tivemos)

- [ ] Abrir no editor Godot 4.8 no **Windows** e rodar com F5.
- [ ] Rodar `tools\check.bat` no Windows.
- [ ] Exportar APK e abrir em Android (Módulo 10, Fase 2+).
- [x] Exportar para iOS e abrir em um iPhone com iOS 18.1 (2026-12-21, IPA do GitHub Actions instalado pelo Sideloadly).
- [ ] Testes de rede local em dois aparelhos (dois jogos no mesmo computador já passam em `test_network.gd`).
- [ ] Segundo plano em Android e iPhone: minimizar, bloquear a tela e abrir as notificações andando, atacando, numa conversa e numa troca de mapa. Na volta aparece "Jogo pausado", o toque responde e nada fica apertado. Também depois de 1, 5 e 15 minutos fora.
- [ ] Telas de carregamento em Android e iPhone: todas as trocas, dica legível, botão Cancelar no toque, sair e voltar ao jogo no meio do carregamento.
- [ ] Telas de carregamento em dupla com dois aparelhos, incluindo desligar o Wi-Fi durante a troca.
- [ ] Medir FPS, memória e bateria em aparelho real (Módulo 10).

## Checklist obrigatório do GDD §12 (acompanhamento)

| Teste | Fase | Status |
|---|---|---|
| Mesma seed em duas instâncias, 10 regiões, 3 origens, pontos conectados | 2–3 | pendente |
| Personagem reaberto sem mudar identidade; acesso universal; bônus | 2 | contrato pronto (seção `identity`), lógica pendente |
| Criar/editar/consumir/expirar poção sem recurso negativo ou duplicação | 3 | `tests/unit/test_alchemy.gd` |
| Ataque manual, companheiro, raridades, compatibilidade de arma | 3 | pendente |
| Salvar, fechar, reabrir, reconectar amigo sem perda | 2–5 | save base pronto; rede em `tests/unit/test_network.gd` |
| iPhone↔iPhone, Android↔Android, iPhone↔Android; permissões; perda de host | 2, 5 | pendente |
| Controles, áreas seguras, legibilidade, FPS, bateria, memória | 2, 5 | pendente |
