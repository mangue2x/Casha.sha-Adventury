#!/usr/bin/env bash
# Verificação completa do projeto (Linux/macOS). Uso: GODOT=/caminho/godot tools/check.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
echo "== Importando projeto"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
echo "== Testes unitários"
"$GODOT" --headless --path . res://tests/test_runner.tscn
echo "== Teste de fumaça da cena de integração"
"$GODOT" --headless --path . -- --smoke
echo "== TUDO OK"
