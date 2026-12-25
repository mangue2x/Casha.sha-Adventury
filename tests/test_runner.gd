extends Node
## Executa todos os tests/unit/test_*.gd. Uso (na raiz do projeto):
##   godot --headless --path . res://tests/test_runner.tscn
## Sai com código 0 (tudo passou) ou 1 (falhas). Com "-- --so=combat,village" roda só
## test_combat.gd e test_village.gd, para dividir a suíte em processos paralelos.
## "--parte=2/3" roda um terço dos testes escolhidos.
## Um nó esquecido fora da árvore também conta como falha.

const UNIT_DIR := "res://tests/unit"

var _part := 0
var _parts := 1
var _seen := -1
var _loose := {}  # nó fora da árvore -> teste em que apareceu


func _ready() -> void:
	var total := 0
	var failures := PackedStringArray()
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--so="):
			only = arg.trim_prefix("--so=").split(",", false)
		elif arg.begins_with("--parte="):
			var part := arg.trim_prefix("--parte=").split("/")
			_part = int(part[0]) - 1
			_parts = maxi(1, int(part[1]))
	Roster.pretend(DataRegistry.list_ids("lineages"), true)  # os bloqueios têm a suíte deles, test_unlocks.gd
	ModuleRegistry.get_module("alchemy").with_kit = true  # começar sem bebidas é assunto de test_drinks.gd
	for file in DirAccess.get_files_at(UNIT_DIR):
		file = file.trim_suffix(".remap")
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not only.is_empty() and file.trim_prefix("test_").trim_suffix(".gd") not in only:
			continue
		Unlocks.lending = Unlocks.LENDING  # test_unlocks.gd desliga o empréstimo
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
		GameSession._last_seq.clear()  # cada suíte numera os pedidos do zero, em qualquer ordem
		ModuleRegistry.get_module("world").leave()  # um mapa deixado aberto por outra suíte não vale nesta
		for m in suite.get_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			_seen += 1
			if _seen % _parts != _part:
				continue
			total += 1
			suite.current = "%s::%s" % [file, name]
			var before := suite.failures.size()
			var loose := Node.get_orphan_node_ids()
			var started := Time.get_ticks_msec()
			await suite.call(name)  # um teste que espera quadros termina antes do próximo
			ModuleRegistry.get_module("scenery").clear()  # quem ficou num cômodo não levaria dano no próximo
			print("%s %s (%d ms)" % ["PASS" if suite.failures.size() == before else "FAIL", suite.current, Time.get_ticks_msec() - started])
			for id: int in Node.get_orphan_node_ids():
				if id not in loose:
					_loose[id] = suite.current
		failures.append_array(suite.failures)
	# O que só esperava queue_free() some agora; o resto foi esquecido fora da árvore.
	for i in 3:
		await get_tree().process_frame
	for id: int in Node.get_orphan_node_ids():
		var node := instance_from_id(id) as Node
		if node != null and node.get_parent() == null:
			failures.append("%s: deixou %s fora da árvore, tamanho %s, script %s" % [_loose.get(id, "?"), node,
				node.size if node is Control else "", node.get_script().resource_path if node.get_script() != null else "nenhum"])
	for f in failures:
		printerr("  " + f)
	print("RESULTADO: %d testes, %d falhas" % [total, failures.size()])
	get_tree().quit(0 if failures.is_empty() and total > 0 else 1)
