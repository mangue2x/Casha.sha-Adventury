extends Node
## Abre, grava e reabre todas as campanhas da pasta de saves e confere que nada se
## perde. Serve para testar campanhas antigas numa versão nova. Uso, sempre com uma
## CÓPIA dos saves e outro APPDATA (ou XDG_DATA_HOME):
##   godot --headless --path . res://tests/campanhas.tscn
## Sai com 0 se tudo deu certo.

## O que nunca pode mudar só por abrir e gravar.
const KEEP := ["identity", "progression", "journal", "inventory", "equipment"]


func _ready() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var save := ModuleRegistry.get_module("save")
	var character := ModuleRegistry.get_module("character")
	var world := ModuleRegistry.get_module("world")
	var pid: String = GameSession.local_player_id
	var problems := PackedStringArray()
	var opened := 0
	for cid in DirAccess.get_directories_at("user://campaigns"):
		if not SaveManager.exists("user://campaigns/%s/campaign.json" % cid):
			continue  # sobra da cena de integração, que só grava fichas
		var r: Dictionary = save.open_campaign(cid)
		if not r.ok:
			problems.append("%s não abriu: %s" % [cid, r.get("error", "?")])
			continue
		opened += 1
		var has_hero: bool = character.has_character(pid)
		if has_hero:
			world.enter_village(pid, str(character.sheet(pid).identity.get("region", "ardor")), int(save.campaign.seed))
			ModuleRegistry.get_module("combat").tick(0.0)
			ModuleRegistry.get_module("alchemy").potions(pid)
			world.leave()
		var before: Dictionary = _kept(character.sheet(pid))
		if save.checkpoint() != OK:
			problems.append("%s não gravou" % cid)
		save.close_campaign()
		r = save.open_campaign(cid)
		if not r.ok or _kept(character.sheet(pid)) != before:
			problems.append("%s mudou depois de gravar e reabrir" % cid)
		print("CAMPANHA %s  %s, nível %s" % [cid, character.sheet(pid).get("identity", {}).get("name", "sem personagem"),
			character.sheet(pid).get("progression", {}).get("level", "-")])
		save.close_campaign()
	for p in problems:
		print("FALHA ", p)
	print("CAMPANHAS %s: %d abertas" % ["OK" if problems.is_empty() else "FALHOU", opened])
	get_tree().quit(0 if problems.is_empty() else 1)


## Passa pelo JSON para comparar números como eles voltam do disco.
func _kept(sheet: Dictionary) -> Dictionary:
	var out := {}
	for key: String in KEEP:
		out[key] = JSON.parse_string(JSON.stringify(sheet.get(key), "", true))
	return out
