# Git, branches e integração

## Branches

| Branch | Uso | Quem faz merge |
|---|---|---|
| `main` | Somente versões estáveis e marcadas (tags `vX.Y.Z`) | Agente 01 |
| `develop` | Integração contínua; sempre executável | Agente 01 |
| `agent/02-multiplayer` | Agente 02 | PR → develop |
| `agent/03-personagem` | Agente 03 | PR → develop |
| `agent/04-mundo` | Agente 04 | PR → develop |
| `agent/05-alquimia` | Agente 05 | PR → develop |
| `agent/06-combate` | Agente 06 | PR → develop |
| `agent/07-primordiais` | Agente 07 | PR → develop |
| `agent/08-narrativa` | Agente 08 | PR → develop |
| `agent/09-design` | Agente 09 | PR → develop |
| `agent/10-qualidade` | Agente 10 | PR → develop |

Tarefas maiores podem usar sub-branches `agent/05-alquimia/editor-pocoes`.

## Propriedade de pastas

Cada agente altera **somente** as suas pastas. Mudança fora delas = PR com
aprovação do Agente 01.

| Agente | Pode alterar |
|---|---|
| 01 | `project.godot`, `scripts/core/`, `scenes/main/`, `docs/`, `tools/`, `tests/test_runner.*`, `tests/test_case.gd` |
| 02 | `scripts/network/`, `scenes/lobby/` |
| 03 | `scripts/character/`, `data/attributes.json`, `races.json`, `family_rarities.json`, `families.json`, `classes.json` |
| 04 | `scripts/procedural/`, `scenes/world/`, `data/regions.json` |
| 05 | `scripts/alchemy/`, `scenes/inventory/`, `data/elements.json`, `recipes.json`, `items.json`, `weapons.json` |
| 06 | `scripts/combat/`, `scenes/combat/`, `data/enemies.json` |
| 07 | `scripts/companions/`, `data/companions.json` |
| 08 | `scripts/quests/`, `data/quests.json`, `data/npcs.json` |
| 09 | `scripts/ui/`, `assets/`, `scenes/menus/`, `scenes/player/` (visual) |
| 10 | `scripts/save/`, `tests/unit/test_save.gd`, CI, presets de exportação |

Todos podem adicionar testes em `tests/unit/test_<modulo>.gd`.

## Fluxo de trabalho

1. `git checkout develop && git pull`
2. `git checkout -b agent/05-alquimia` (ou atualize a sua: `git merge develop`)
3. Commits pequenos, mensagem `[A05] alquimia: cria editor de poções`
4. Antes do PR: `tools/check.sh` (ou `.bat`) tem que terminar em `TUDO OK`
5. PR para `develop` com: o que mudou, como testou, limitações, dependências novas
6. Agente 01 revisa, resolve conflitos, roda a verificação e faz o merge
7. Ao fim de cada versão do roadmap: merge `develop` → `main` + tag `v0.X.0`

## Regras de integração

- Nenhuma dependência paga, serviço externo ou internet obrigatória.
- Addon novo (ex.: GUT, Dialogic) só com licença livre registrada no CHANGELOG
  e aprovação do Agente 01; vai em `addons/`.
- Mudou contrato (`scripts/core/contracts/`, save, protocolo)? Incremente a
  versão em `Schema`, escreva migração e teste.
- Não declare pronto sem teste. Registre no CHANGELOG o que foi e o que não foi testado.

## Versões e commits

Cada entrega do roadmap vira uma tag. Fase 1 = `v0.0.1-fundacao`.
