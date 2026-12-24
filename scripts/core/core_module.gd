extends GameModule
## Módulo 01 — Núcleo (contratos, sessão, dados, registro de módulos).
##
## Também contém o handler de REFERÊNCIA "core.move", usado pela cena de
## integração. Ele mostra o padrão que todo handler deve seguir:
## validar entrada do cliente -> aplicar no estado autoritativo -> devolver changes.
## O Módulo 02/04 substituirá por movimento sincronizado real.

const MOVE_SPEED := 64.0      # pixels por segundo
const MAX_DT := 0.1           # impede "teleporte" enviando dt grande

## Estado autoritativo mínimo: player_id -> Vector2
var positions: Dictionary = {}


func _init() -> void:
	id = "core"
	agent = 1
	title = "Arquitetura e integração"
	version = "0.0.1"
	status = Status.READY
	dependencies = []


func setup() -> void:
	GameSession.register_handler("core.move", _on_move)


func _on_move(intent: Dictionary) -> Dictionary:
	var p: Dictionary = intent.payload
	if not (p.has("dir") and p.has("dt")):
		return Intent.fail("missing_fields")
	if typeof(p.dir) != TYPE_ARRAY or (p.dir as Array).size() != 2:
		return Intent.fail("bad_dir")
	var dir := Vector2(float(p.dir[0]), float(p.dir[1]))
	if not dir.is_finite() or dir.length() > 1.01:
		return Intent.fail("dir_too_long")
	var dt := clampf(float(p.dt), 0.0, MAX_DT)
	var pid: String = intent.player_id
	var pos: Vector2 = positions.get(pid, Vector2.ZERO) + dir * MOVE_SPEED * dt
	positions[pid] = pos
	return Intent.ok({"player_id": pid, "position": [pos.x, pos.y]})


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for e in DataRegistry.errors():
		errs.append("data: " + e)
	errs.append_array(_check_chance_sum("family_rarities", "chance_bp"))
	errs.append_array(_check_chance_sum("families", "chance_bp"))
	errs.append_array(_check_chance_sum("regions", "origin_chance_bp", true))
	for r in DataRegistry.list_defs("family_rarities"):
		var total := 0
		for fam in DataRegistry.list_defs("families"):
			total += int(fam.chance_bp) if fam.rarity == r.id else 0
		if total != int(r.chance_bp):
			errs.append("famílias da raridade %s somam %d bp, a raridade tem %d" % [r.id, total, int(r.chance_bp)])
	# Cada família precisa de uma raridade existente.
	for fam in DataRegistry.list_defs("families"):
		if not DataRegistry.has_def("family_rarities", fam.rarity):
			errs.append("família %s com raridade inexistente %s" % [fam.id, fam.rarity])
	if DataRegistry.list_ids("families").size() != 20:
		errs.append("esperadas 20 famílias, há %d" % DataRegistry.list_ids("families").size())
	if DataRegistry.list_ids("regions").size() != 11:
		errs.append("esperadas 11 regiões, há %d" % DataRegistry.list_ids("regions").size())
	return errs


## Probabilidades guardadas em pontos-base (1 bp = 0,01%). Soma deve ser 10000.
func _check_chance_sum(category: String, field: String, only_present := false) -> PackedStringArray:
	var total := 0
	for d in DataRegistry.list_defs(category):
		if only_present and not d.has(field):
			continue
		total += int(d.get(field, 0))
	if total != 10000:
		return PackedStringArray(["%s.%s soma %d bp (esperado 10000)" % [category, field, total]])
	return PackedStringArray()
