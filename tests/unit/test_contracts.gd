extends TestCase
## Contratos do Módulo 01: IDs, intenções e autoridade.


func test_instance_ids_are_unique_and_valid() -> void:
	var a := Ids.new_id(Ids.PREFIX_PLAYER)
	var b := Ids.new_id(Ids.PREFIX_PLAYER)
	check(a != b, "IDs repetidos")
	check(Ids.is_instance_id(a, Ids.PREFIX_PLAYER), "ID inválido: " + a)
	check(not Ids.is_instance_id(a, Ids.PREFIX_ITEM), "prefixo não confere")
	check(not Ids.is_instance_id("plr_XYZ"), "aceitou ID malformado")


func test_def_ids() -> void:
	check(Ids.is_def_id("julius"), "julius")
	check(Ids.is_def_id("ohbela_city"), "ohbela_city")
	check(not Ids.is_def_id("Ohbela City"), "aceitou espaço/maiúscula")
	check(not Ids.is_def_id("joséres"), "aceitou acento")


func test_intent_validation() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	check_eq(Intent.validate(Intent.make("core.move", pid, 1, {})), "")
	check_eq(Intent.validate("lixo"), "not_a_dictionary")
	check_eq(Intent.validate(Intent.make("Core Move", pid, 1)), "bad_type")
	check_eq(Intent.validate(Intent.make("core.move", "ip_192.168.0.2", 1)), "bad_player_id")
	var old := Intent.make("core.move", pid, 1)
	old.v = 999
	check_eq(Intent.validate(old), "protocol_mismatch")


func test_host_rejects_duplicate_seq_and_forces_sender_id() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var spoofed := Intent.make("core.move", GameSession.local_player_id, 10, {"dir": [0, 1], "dt": 0.05})
	var r1 := GameSession.receive_remote_intent(spoofed, pid)
	check(r1.ok, "primeira intenção deveria passar: %s" % r1)
	check_eq(r1.changes.get("player_id"), pid, "host deve usar o ID da conexão, não o enviado")
	var dup := Intent.make("core.move", pid, 10, {"dir": [0, 1], "dt": 0.05})
	check_eq(GameSession.receive_remote_intent(dup, pid).get("error"), "duplicate_or_old_seq")


func test_move_handler_rejects_cheats() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var r := GameSession.receive_remote_intent(Intent.make("core.move", pid, 1, {"dir": [9, 9], "dt": 0.1}), pid)
	check_eq(r.get("error"), "dir_too_long")
	r = GameSession.receive_remote_intent(Intent.make("core.move", pid, 2, {"dir": [1, 0], "dt": 99.0}), pid)
	check(r.ok and float(r.changes.position[0]) <= 64.0 * 0.1 + 0.001, "dt deveria ser limitado: %s" % r)


func test_unknown_intent_type_rejected() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	check_eq(GameSession.receive_remote_intent(Intent.make("nada.existe", pid, 1), pid).get("error"), "unknown_type")


func test_all_modules_registered_without_errors() -> void:
	check_eq(ModuleRegistry.report().size(), ModuleRegistry.MANIFEST.size())
	check(ModuleRegistry.errors().is_empty(), str(ModuleRegistry.errors()))
	var t := ModuleRegistry.run_self_tests()
	for id in t:
		check(t[id].is_empty(), "%s: %s" % [id, t[id]])
