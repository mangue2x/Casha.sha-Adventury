#!/usr/bin/env bash
# Verificação completa do projeto (Linux/macOS). Uso: GODOT=/caminho/godot tools/check.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

# Erro de script em tempo de execução não muda o código de saída do Godot,
# então a saída também é conferida.
run() {
  "$GODOT" --headless --path . "$@" 2>&1 | tee "$LOG"
  if grep -q "SCRIPT ERROR" "$LOG"; then
    echo "FAIL erro de script na saída acima"
    return 1
  fi
}

echo "== Importando projeto"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
echo "== Testes unitários"
run res://tests/test_runner.tscn
echo "== Teste de fumaça da cena de integração"
run -- --smoke
echo "== Abertura do jogo"
run --quit-after 60
echo "== TUDO OK"
