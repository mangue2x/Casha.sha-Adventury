extends GameModule
## Módulo do Agente 10 — Salvamento, qualidade e builds.
## Fase 1: SaveManager (envelope, gravação atômica, backup, migrações) já existe.
## Próximo: slots por campanha, checkpoints automáticos, testes GUT/CI, exportação.


func _init() -> void:
	id = "save"
	agent = 10
	title = "Salvamento, qualidade e builds"
	version = "0.0.1"
	status = Status.WIP
	dependencies = ["core"]


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var path := "user://_selftest/save_module.json"
	var payload := {"probe": 1}  # JSON relido devolve números como float: use int()
	if SaveManager.write(path, "selftest", payload) != OK:
		errs.append("write falhou")
	else:
		var r := SaveManager.read(path, "selftest")
		if not r.ok or int(r.data.get("probe", 0)) != 1:
			errs.append("read não confere: %s" % r.error)
	return errs
