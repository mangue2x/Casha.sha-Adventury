class_name CampaignStore
extends RefCounted
## Módulo 10 — campanhas em disco: criar, listar, abrir e gravar.
## Só lida com arquivos; quem guarda o estado da sessão é o SaveModule.

## Final do nome da cópia de uma ficha com poções, feita antes de trocá-las por selos.
const SEALS_COPY := ".antes_dos_selos"
## E da cópia de uma ficha anterior aos desbloqueios, que versões antigas ainda abrem.
const UNLOCKS_COPY := ".antes_dos_desbloqueios"


## Grava uma campanha nova. Retorna { ok, campaign, player, error }.
static func create(player_id: String, world_seed: int) -> Dictionary:
	var cid := Ids.new_id(Ids.PREFIX_CAMPAIGN)
	var campaign := Schema.new_campaign_save(cid, world_seed, player_id)
	var player := Schema.new_player_save(cid, player_id)
	if save(campaign, [player]) != OK:
		return {"ok": false, "error": "write_failed"}
	return {"ok": true, "campaign": campaign, "player": player, "error": ""}


## O jogador é gravado antes da campanha: se algo falhar no meio, a campanha
## antiga continua válida.
static func save(campaign: Dictionary, players: Array) -> Error:
	if not Ids.is_instance_id(str(campaign.get("campaign_id", "")), Ids.PREFIX_CAMPAIGN):
		return ERR_INVALID_DATA  # sem id não há pasta para gravar
	if not campaign.get("checkpoint") is Dictionary:
		campaign["checkpoint"] = {"id": "", "at_unix": 0}
	for p: Dictionary in players:
		var err := SaveManager.write(
			Schema.player_path(campaign.campaign_id, p.player_id), Schema.KIND_PLAYER, p)
		if err != OK:
			return err
	campaign.checkpoint.at_unix = int(Time.get_unix_time_from_system())
	return SaveManager.write(Schema.campaign_path(campaign.campaign_id), Schema.KIND_CAMPAIGN, campaign)


## Abre a campanha e a ficha do jogador. Uma ficha ilegível é erro: nunca é
## trocada por uma nova, para não apagar o personagem.
static func open(campaign_id: String, player_id: String, backup := true) -> Dictionary:
	if not Ids.is_instance_id(campaign_id, Ids.PREFIX_CAMPAIGN):
		return {"ok": false, "error": "bad_campaign_id"}
	var c := SaveManager.read(Schema.campaign_path(campaign_id), Schema.KIND_CAMPAIGN)
	if not c.ok:
		return {"ok": false, "error": c.error}
	var path := Schema.player_path(campaign_id, player_id)
	var player: Dictionary
	if SaveManager.exists(path):
		var p := SaveManager.read(path, Schema.KIND_PLAYER)
		if not p.ok:
			return {"ok": false, "error": p.error}
		player = p.data
		if backup and int(p.get("migrated_from", Schema.SAVE_SCHEMA_VERSION)) < 4 and _keep_copy(path, UNLOCKS_COPY) != OK:
			return {"ok": false, "error": "backup_failed"}
		var before: Dictionary = player.duplicate(true)
		var problems := Seals.migrate(player)
		for problem in problems:
			GameLog.error("save", "Poção sem selo correspondente, mantida como estava: %s" % problem)
		if backup and player != before and not before.inventory.get("shortcuts", []).is_empty() and _keep_copy(path, SEALS_COPY) != OK:
			return {"ok": false, "error": "backup_failed"}
	else:
		player = Schema.new_player_save(campaign_id, player_id)
	return {"ok": true, "campaign": c.data, "player": player, "error": ""}


## Cópia da ficha como era antes de uma mudança. A primeira nunca é trocada.
static func _keep_copy(path: String, suffix: String) -> Error:
	var source := path if FileAccess.file_exists(path) else path + SaveManager.BAK_SUFFIX
	return OK if FileAccess.file_exists(path + suffix) else DirAccess.copy_absolute(source, path + suffix)


## Resumo das campanhas do jogador, da mais recente para a mais antiga.
static func list(player_id: String, directory: String = Schema.CAMPAIGNS_DIR) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(directory):
		return out
	for cid in DirAccess.get_directories_at(directory):
		if not SaveManager.exists(Schema.campaign_path(cid)):
			continue
		var r := open(cid, player_id, false)
		var item := {"campaign_id": cid, "ok": r.ok, "error": r.error, "name": "",
			"level": 1, "region_id": "", "at_unix": 0, "opening": ""}
		if r.ok:
			item.name = str(r.player.identity.get("name", ""))
			item.level = int(r.player.progression.level)
			item.region_id = str(r.player.location.region_id)
			var kept: Variant = r.player.get("journal", {}).get("prologue")
			item.opening = str(kept.get("step", "")) if kept is Dictionary and kept.get("step", "done") != "done" else ""  # no meio da abertura
			item.at_unix = int(r.campaign.checkpoint.at_unix)
		out.append(item)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at_unix > b.at_unix)
	return out
