# Arquitetura — Casha.sha Adventury

Versão do documento: 0.0.1 (Fase 1). Dono: Módulo 01 (núcleo).
Base: GDD V1.2 §9 e §10.

## Princípios

1. **Host autoritativo sempre.** Até no modo solo, o jogo roda como "host de um
   jogador só". Toda ação que muda estado compartilhado vira uma *intenção*
   validada pelo host. Assim o multiplayer da Fase 2 não exige reescrever gameplay.
2. **Lógica separada de apresentação.** Regras ficam em `scripts/<modulo>/`
   e não acessam nós de UI. A UI só lê estado e chama `GameSession.submit_intent()`.
3. **Definição ≠ instância.** `data/*.json` guarda o que *existe* no jogo
   (famílias, regiões, armas). O save guarda o que *aconteceu* (itens obtidos,
   identidade sorteada), referenciando definições por ID estável.
4. **Offline e gratuito.** Sem internet, servidor, banco remoto ou dependência paga.
5. **Versão mínima funcional primeiro**, expandindo por fases.

## Visão geral

```
              ┌─────────────── Autoloads (núcleo, Módulo 01) ───────────────┐
              │ GameLog  EventBus  DataRegistry  SaveManager  GameSession   │
              │                    ModuleRegistry                           │
              └───────────────▲────────────────▲──────────────▲────────────┘
                              │ setup()        │ intents       │ sinais
   ┌──────────┬───────────┬───┴──────┬─────────┴─┬──────────┬──┴───────┐
   │ network  │ character │ world    │ alchemy   │ combat   │ ...      │
   │ (02)     │ (03)      │ (04)     │ (05)      │ (06)     │ 07–10    │
   └──────────┴───────────┴──────────┴───────────┴──────────┴──────────┘
```

### Autoloads (ordem de carregamento)

| Autoload | Arquivo | Papel |
|---|---|---|
| `GameLog` | scripts/core/game_log.gd | Log por canal e nível; buffer para diagnóstico |
| `EventBus` | scripts/core/event_bus.gd | Sinais globais de **fatos** já validados |
| `DataRegistry` | scripts/core/data_registry.gd | Carrega e valida `data/*.json`; consulta por ID |
| `SaveManager` | scripts/save/save_manager.gd | Envelope versionado, gravação atômica, backup, migração |
| `GameSession` | scripts/core/game_session.gd | Modo (SOLO/HOST/CLIENT), `player_id` local, roteamento de intenções |
| `ModuleRegistry` | scripts/core/module_registry.gd | Carrega os módulos, ordena por dependência, roda self-tests |
| `AppLife` | scripts/core/app_life.gd | O jogo saindo da tela e voltando: solta os comandos, salva e avisa as cenas quando já dá para montar telas |
| `Transitions` | scripts/core/transitions.gd | Troca de cena e de área: tela de carregamento, etapas por quadro, bloqueio de comandos |

### Módulos

Cada módulo tem **um** ponto de entrada `scripts/<pasta>/<id>_module.gd` que
estende `GameModule` e está listado em `ModuleRegistry.MANIFEST`.

| ID | Módulo | Pasta | Depende de |
|---|---|---|---|
| core | 01 | scripts/core | — |
| network | 02 | scripts/network | core |
| character | 03 | scripts/character | core |
| world | 04 | scripts/procedural | core, character |
| alchemy | 05 | scripts/alchemy | core, character |
| fishing | — | scripts/fishing | core, character, world, alchemy |
| shops | — | scripts/shops | core, character, world, alchemy |
| forge | 11 | scripts/forge | core, character, world, alchemy |
| combat | 06 | scripts/combat | core, character, alchemy, world, forge |
| quests | 08 | scripts/quests | core, character, world |
| companions | 07 | scripts/companions | core, combat, quests |
| ui | 09 | scripts/ui | core |
| save | 10 | scripts/save | core, character, world |

Ciclo de vida: `_init()` declara id/dependências → `setup()` registra handlers
de intenção e ouvintes do EventBus → `self_test()` checa o básico (roda no boot
da cena de integração e nos testes).

## Comunicação entre sistemas

Três canais, cada um com um uso:

| Canal | Quando usar | Exemplo |
|---|---|---|
| **Intenção** (`GameSession.submit_intent`) | O jogador *quer* mudar estado compartilhado | `alchemy.craft`, `inventory.trade`, `combat.dodge` |
| **Sinal** (`EventBus`) | Avisar que algo *aconteceu* (já validado) | `effect_expired`, `companion_bonded` |
| **Consulta** (`DataRegistry`, `ModuleRegistry.get_module(id)`) | Ler definições ou estado | `DataRegistry.get_def("families", "julius")` |

Proibido: um módulo chamar funções internas de outro, mexer em nós de cena de
outro módulo, ou emitir sinais que pertencem a outro módulo.

### Fluxo de uma intenção

```
Toque/teclado → UI → GameSession.submit_intent("alchemy.craft", payload)
   SOLO/HOST:  _apply() → Intent.validate() → dedup por seq → handler do módulo
   CLIENT:     transporte (Módulo 02) envia ao host
               host: GameSession.receive_remote_intent(intent, sender_player_id)
handler → Intent.ok(changes) ou Intent.fail("codigo")
   → EventBus.intent_applied / intent_rejected → (Fase 2) host replica changes aos clientes
```

Regras do handler (ver `core_module.gd::_on_move` como referência):
- nunca confie no cliente: valide tipos, limites, distâncias, cooldowns, quantidades;
- `player_id` vem da conexão (o host sobrescreve), nunca do payload;
- consuma recursos **somente** se a operação inteira for válida (sem estado parcial);
- devolva códigos de erro curtos em snake_case.

## Persistência

Ver `docs/CONTRACTS.md`. Resumo: perfil local (`user://profile.json`) com
`player_id` estável; por campanha, um save coletivo (`campaign.json`, autoridade
do host) e um save individual por jogador (`players/<player_id>.json`).
Todo arquivo usa o envelope com `schema_version` e checksum.

## Padrões de programação

- GDScript com tipagem estática (`var x: int`, `-> void`). Sem avisos no editor.
- Indentação com TAB; `snake_case` para funções/variáveis, `PascalCase` para
  `class_name`, `UPPER_CASE` para constantes.
- Comentários e documentação em português; identificadores em inglês.
- Autoloads **não** têm `class_name` (evita conflito de nome global).
- Prefira `RefCounted` para lógica pura (testável sem cena); `Node` só quando
  precisar de árvore/processamento.
- Números lidos de JSON chegam como `float`: converta com `int()` ao usar.
- Aleatoriedade de gameplay com `RandomNumberGenerator` semeado (determinismo).
  `randi()` global só para coisas cosméticas.
- Probabilidades em pontos-base inteiros (`chance_bp`, 10000 = 100%).
- Pixel art: filtro *nearest* já é padrão; não habilite suavização.
- Desempenho mobile: evite `_process` em muitos nós; prefira sinais e timers;
  nada de alocação pesada por quadro.

## Decisões de arquitetura (registro)

| # | Decisão | Motivo |
|---|---|---|
| 1 | Godot 4.8 stable, Compatibility | GDD §10; roda em iOS/Android antigos e GPU integrada |
| 2 | Solo = host local | Um caminho de código só; facilita multiplayer |
| 3 | Intenções como `Dictionary` | Serializa direto em RPC e JSON |
| 4 | Dados em JSON (não `.tres`) | Diff legível no Git, editável fora do Godot. Módulos podem criar Resources em cima, carregando do JSON |
| 5 | Testes sem dependência na Fase 1 | Zero download; GUT (MIT) pode ser adotado pelo Módulo 10 sem mudar os testes |
| 6 | Checksum SHA-256 no save | Detecta corrupção e edição manual; não é criptografia |
