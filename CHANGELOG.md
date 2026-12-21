# Changelog

Formato: uma seção por versão; cada módulo registra mudanças, limitações e testes.

## develop (não lançado)

- Base de sprites dos personagens v0.1: 8 folhas 16x16 (4 direções x 6 quadros) em `assets/characters/`, `CharacterSpriteBuilder` (SpriteFrames), 5 testes, gerador em `tools/sprites/` (Python + Pillow, opcional). Revisado e integrado pelo módulo 01.
- Runner de testes: arquivo de teste com erro de script agora conta como falha em vez de travar.
- Celular: direcional de toque, botões Salvar/Carregar e geração automática do IPA (sem assinatura) e do APK de debug. Guia em `docs/CELULAR.md`.
- Testado: Godot 4.8 Linux headless, 25 testes, 0 falhas; fumaça OK.
- Limitação: os testes de sprite leem os PNG direto do disco, então rodam a partir do código-fonte, não de um build exportado.

## v0.0.1 — Fase 1: Fundação (Módulo 01) — 2026-12-18

### Adicionado
- Projeto Godot 4.8 (Compatibility, 640×360 escalado, paisagem, filtro *nearest*, snap de pixel).
- Mapa de input: mover (WASD/setas), esquiva, interagir, especial, poções 1–4, debug F5/F9.
- Autoloads: GameLog, EventBus, DataRegistry, SaveManager, GameSession, ModuleRegistry.
- Contratos: `Schema` (versões e formatos de save), `Ids` (IDs estáveis), `Intent` (ações host-autoritativas), `GameModule` (interface de módulo).
- 10 módulos registrados (core pronto, save em andamento, demais stubs).
- SaveManager: envelope versionado, checksum SHA-256, gravação atômica (.tmp → rename), backup (.bak), recuperação, migrações.
- Perfil local com `player_id` estável (não depende de IP).
- Dados do GDD em `data/`: atributos, elementos, raças, raridades, 20 famílias, classes, 10 regiões, Primordiais.
- Cena de integração com movimento via intenção autoritativa, save/load e painel de módulos.
- Testes: 20 testes unitários + teste de fumaça (`tools/check.sh` / `tools/check.bat`).
- Documentação: README, arquitetura, contratos, branches, testes.

### Testado
- Godot 4.8 stable (Linux, headless e com renderização OpenGL via Xvfb): importação sem erros, 20/20 testes, fumaça OK, captura de tela.

### Não testado
- Windows (máquina do desenvolvedor), Android, iOS.
