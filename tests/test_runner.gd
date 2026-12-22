extends Node
## Executa todos os tests/unit/test_*.gd. Uso (na raiz do projeto):
##   godot --headless --path . res://tests/test_runner.tscn
## Sai com código 0 (tudo passou) ou 1 (falhas). Com "-- --so=combat,village" roda só
## test_combat.gd e test_village.gd, para dividir a suíte em processos paralelos.

const UNIT_DIR := "res://tests/unit"


func _ready() -> void:
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--so="):
			only = arg.trim_prefix("--so=").split(",")
	var total := 0
	var failures := PackedStringArray()
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--so="):
			only = arg.trim_prefix("--so=").split(",", false)
	for file in DirAccess.get_files_at(UNIT_DIR):
		file = file.trim_suffix(".remap")
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not only.is_empty() and file.trim_prefix("test_").trim_suffix(".gd") not in only:
			continue
		# Script com erro de parse carrega como null: conta como falha em vez de travar.
		var script: Variant = load("%s/%s" % [UNIT_DIR, file])
		if script == null or not (script as GDScript).can_instantiate():
			total += 1
			failures.append("%s: não carregou (erro de script)" % file)
			print("FAIL %s (não carregou)" % file)
			continue
		var instance: Variant = script.new()
		if not (instance is TestCase):
			total += 1
			failures.append("%s: não estende TestCase" % file)
			print("FAIL %s (não estende TestCase)" % file)
			continue
		var suite: TestCase = instance
		for m in suite.get_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			suite.current = "%s::%s" % [file, name]
			var before := suite.failures.size()
			var started := Time.get_ticks_msec()
			suite.call(name)
			print("%s %s (%d ms)" % ["PASS" if suite.failures.size() == before else "FAIL", suite.current, Time.get_ticks_msec() - started])
		failures.append_array(suite.failures)
	for f in failures:
		printerr("  " + f)
	print("RESULTADO: %d testes, %d falhas" % [total, failures.size()])
	get_tree().quit(0 if failures.is_empty() and total > 0 else 1)
