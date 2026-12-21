class_name TestCase
extends RefCounted
## Base mínima de testes sem dependências (Fase 1). O Módulo 10 pode migrar
## para GUT (gratuito, MIT) mantendo os mesmos arquivos test_*.gd.
## Cada método que começa com "test_" é executado pelo tests/test_runner.gd.

var failures: PackedStringArray = []
var current := ""


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func check_eq(a: Variant, b: Variant, msg: String = "") -> void:
	if a != b:
		failures.append("%s: esperado %s, obtido %s %s" % [current, str(b), str(a), msg])
