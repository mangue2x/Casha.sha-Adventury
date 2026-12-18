extends Node
## Executa todos os tests/unit/test_*.gd. Uso (na raiz do projeto):
##   godot --headless --path . res://tests/test_runner.tscn
## Sai com código 0 (tudo passou) ou 1 (falhas).

const UNIT_DIR := "res://tests/unit"


func _ready() -> void:
	var total := 0
	var failures := PackedStringArray()
	for file in DirAccess.get_files_at(UNIT_DIR):
		file = file.trim_suffix(".remap")
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: TestCase = load("%s/%s" % [UNIT_DIR, file]).new()
		for m in suite.get_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			suite.current = "%s::%s" % [file, name]
			var before := suite.failures.size()
			suite.call(name)
			print("%s %s" % ["PASS" if suite.failures.size() == before else "FAIL", suite.current])
		failures.append_array(suite.failures)
	for f in failures:
		printerr("  " + f)
	print("RESULTADO: %d testes, %d falhas" % [total, failures.size()])
	get_tree().quit(0 if failures.is_empty() and total > 0 else 1)
