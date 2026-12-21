# Casha.sha Adventury

> *O destino escolhe sua origem. A alquimia faz o resto da bagunça.*

RPG mobile original em pixel art 8-bit, top-down, com mundo procedural, combate
automático, alquimia de elixires fictícios, famílias hereditárias, Primordiais
(criaturas elementais) e cooperação **somente por Wi-Fi local**.
Prioridade iOS, suporte Android. Feito em **Godot 4 + GDScript**.

Projeto da **Manguex Development**. Fonte de referência: GDD V1.2 (18/12/2026).

**Política:** gratuito para jogar, sem anúncios, microtransações, passes,
assinaturas, sorteios pagos ou pay-to-win. Orçamento de desenvolvimento R$ 0:
nenhuma dependência paga, servidor, banco remoto ou internet obrigatória.

## Estado atual — v0.21.0 (ícones das passivas)

| O que existe | Status |
|---|---|
| Projeto Godot 4.8, renderizador Compatibility, paisagem, pixels sem filtro | pronto e testado |
| Arquitetura modular com os 10 módulos registrados | pronto (personagem e salvamento em andamento; os demais são *stubs*) |
| Autoloads: `GameLog`, `EventBus`, `DataRegistry`, `SaveManager`, `GameSession`, `ModuleRegistry` | pronto e testado |
| Contratos: IDs estáveis, intenções host-autoritativas, saves versionados | pronto e testado |
| Save com gravação atômica, backup, checksum e migrações | pronto e testado |
| Dados do GDD: 20 famílias, 7 personagens, 7 atributos, 9 classes, 10 regiões, 9 Primordiais, elementos | cadastrado e validado |
| Cena de integração (andar, salvar F5, carregar F9, painel de módulos) | pronto, testado no desktop |
| Menu, campanhas, Ritual da Casha, atributos, experiência e ficha | pronto, com testes automatizados |
| Vila inicial, movimento, esquiva e diálogos | pronto, com testes automatizados |
| Combate automático, 12 armas, 3 criaturas, experiência | pronto, com testes automatizados |
| Inventário, cinco poções editáveis, ingredientes, grimório | pronto, com testes automatizados |
| Masmorra procedural, chefe, missão completa, Primordial Brask | pronto, com testes automatizados |
| Dois jogadores por Wi-Fi local | pronto, com teste automatizado de dois jogos; falta testar em dois aparelhos |
| Demais regiões, chefes e Primordiais etc. | **não implementado** (Fases 2–4) |
| Teste em iPhone/Android | **não realizado** (precisa de aparelho; ver docs/TESTING.md) |

![Cena de integração](docs/img/integracao-fase1.png)

## Como rodar

1. Baixe o **Godot 4.8 estável** (versão padrão, não a .NET) em
   <https://godotengine.org/download>. É gratuito (licença MIT).
2. Abra o Godot → **Importar** → selecione o `project.godot` desta pasta.
3. Aperte **F5** (Executar projeto).
   - Setas/WASD: mover · F5 (no jogo): salvar checkpoint · F9: carregar.

### Verificação automática (sem abrir o editor)

```bash
# Linux/macOS
GODOT=/caminho/para/godot tools/check.sh
```
```bat
:: Windows (use o executável *_console.exe para ver a saída)
set GODOT=C:\Godot\Godot_v4.8-stable_win64_console.exe
tools\check.bat
```

Roda 20 testes unitários + o teste de fumaça da cena de integração. Saída
esperada: `RESULTADO: 20 testes, 0 falhas` e `SMOKE OK — 10 módulos`.

## Estrutura

```
project.godot          configuração (dono: Módulo 01)
assets/                arte e áudio originais (Módulo 09)
data/                  definições de design em JSON (dono por arquivo: campo owner_agent)
scenes/main/           cena principal / integração (Módulo 01)
scenes/<area>/         cenas de cada área (menus, lobby, world, player, inventory, combat)
scripts/core/          núcleo e contratos (Módulo 01)
scripts/network/       Módulo 02 — Multiplayer LAN
scripts/character/     Módulo 03 — Personagem e famílias
scripts/procedural/    Módulo 04 — Mundo procedural
scripts/alchemy/       Módulo 05 — Alquimia e inventário
scripts/combat/        Módulo 06 — Combate e inimigos
scripts/companions/    Módulo 07 — Primordiais
scripts/quests/        Módulo 08 — História e quests
scripts/ui/            Módulo 09 — Interface e áudio
scripts/save/          Módulo 10 — Salvamento e qualidade
tests/                 testes automatizados
tools/                 scripts de verificação
docs/                  arquitetura, contratos, branches, testes
```

## Documentação

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — como os sistemas se comunicam e padrões de código
- [docs/CONTRACTS.md](docs/CONTRACTS.md) — formatos de dados, IDs, intenções e saves
- [docs/BRANCHES.md](docs/BRANCHES.md) — Git, branches por módulo, propriedade de pastas e integração
- [docs/CELULAR.md](docs/CELULAR.md) — como instalar e testar no iPhone e no Android
- [docs/TESTING.md](docs/TESTING.md) — testes feitos, como rodar e testes físicos pendentes
- [CHANGELOG.md](CHANGELOG.md) — histórico por versão

## Roadmap

Fase 1 Fundação (**esta**) → Fase 2 Protótipo (02 LAN, 03 personagem, 04 primeiro
mapa, 09 controles) → Fase 3 Gameplay (05, 06, 07) → Fase 4 Campanha (08) →
Fase 5 Validação (01, 10). Detalhes no GDD §12.

## Limitações conhecidas

- Arte é placeholder original desenhado em código; nenhum asset final ainda.
- Sem multiplayer: `GameSession` já tem o ponto de encaixe (`set_transport`), mas o ENet é da Fase 2.
- O direcional de toque é provisório; o joystick final é da Fase 2 (Módulo 09). O mouse emula toque no desktop.
- Exportação Android/iOS só para teste: APK de debug e IPA sem assinatura (ver docs/CELULAR.md).
- Publicação na App Store exige programa pago da Apple e um Mac: decisão do dono do projeto.
