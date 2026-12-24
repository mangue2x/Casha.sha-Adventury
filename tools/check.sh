#!/usr/bin/env bash
# Verificação completa do projeto (Linux/macOS). Uso: GODOT=/caminho/godot tools/check.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOG="$(mktemp)"
SAVES="$(mktemp -d)"
trap 'rm -rf "$LOG" "$SAVES"' EXIT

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
run --quit-after 60 res://scenes/menus/abertura.tscn
# Do jeito que o jogador abre: os módulos carregam com a animação andando.
run -- --ate-o-titulo
grep -q "ABERTURA OK" "$LOG"
echo "== Trocas de tela"
# O roteiro cria campanhas: usa uma pasta de saves separada.
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/transicoes.tscn -- --papel=abertura
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/transicoes.tscn -- --papel=solo
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/transicoes.tscn -- --papel=viagem
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/segundo_plano.tscn -- --papel=fundo --toque
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/segundo_plano.tscn -- --papel=fundo_luta --toque
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/musica.tscn -- --papel=musica
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/ceu.tscn -- --papel=ceu
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/banda.tscn -- --papel=banda
echo "== Abertura da aventura"
for papel in ajuda pular resgate retomar atalho briga "briga --toque"; do
  # shellcheck disable=SC2086 -- "briga --toque" são dois argumentos
  HOME="$SAVES" XDG_DATA_HOME="$SAVES" run --max-fps 60 res://tests/prologo.tscn -- --papel=$papel
done
echo "== Estabilidade"
HOME="$SAVES" XDG_DATA_HOME="$SAVES" run res://tests/estabilidade.tscn
echo "== TUDO OK"
