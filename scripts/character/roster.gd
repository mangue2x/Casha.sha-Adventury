class_name Roster
extends RefCounted
## Módulo 03 — personagens fixos que este aparelho já liberou. Cada aventura tem um
## personagem só, escolhido ao criá-la; por isso a liberação fica no perfil e vale
## para as próximas. O Personalizável não entra na lista: ele está sempre livre.

const KEY := "characters"
## Marca do perfil que já passou pelo novo bloqueio (v0.296.0): só fica liberado quem
## foi ganho em missão ou de um chefe. A lista antiga fica guardada em BEFORE.
const RULE := "characters_rule"
const RULE_NOW := 2
const BEFORE := "characters_before"

## Só nos testes: a lista deste aparelho vale também para os outros jogadores.
static var everyone := false

static var _list: Array = []
static var _loaded := false


static func list() -> Array:
	if not _loaded:
		_loaded = true
		_list = _read()
	return _list


static func has(lineage: String) -> bool:
	return lineage in list()


## Libera um personagem para as próximas aventuras.
static func release(lineage: String) -> void:
	if has(lineage) or not DataRegistry.has_def("lineages", lineage):
		return
	_list.append(lineage)
	_write()


## Troca a lista só na memória. Para os testes; null volta a ler o perfil.
static func pretend(ids: Variant, for_everyone := false) -> void:
	everyone = for_everyone
	_loaded = ids != null
	_list = (ids as Array).duplicate() if ids != null else []


## Só ids que existem, sem repetir. Também serve para a lista que vem pela rede.
static func clean(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for id: Variant in raw:
			if id is String and DataRegistry.has_def("lineages", id) and id not in out:
				out.append(id)
	return out


## O que uma ficha prova que a pessoa já liberou: a quarta recompensa. Jogar com um
## personagem pronto de antes do bloqueio não prova nada, nem uma sessão de teste.
static func proven(sheet: Dictionary) -> Array:
	if sheet.has("dev"):
		return []
	return clean(Array(DataRegistry.list_ids("lineages")).filter(func(id: String) -> bool: return Unlocks.has(sheet, id, "personagem")))


static func learn(sheet: Dictionary) -> void:
	for id: String in proven(sheet):
		release(id)


## Perfil de antes do novo bloqueio: fica só com quem as aventuras guardadas neste
## aparelho provam que foi ganho. As aventuras em si continuam como estão.
static func _read() -> Array:
	var profile := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	if profile.ok and profile.data.get(KEY) is Array and int(profile.data.get(RULE, 0)) >= RULE_NOW:
		return clean(profile.data[KEY])
	var out: Array = []
	if DirAccess.dir_exists_absolute(Schema.CAMPAIGNS_DIR):
		for cid in DirAccess.get_directories_at(Schema.CAMPAIGNS_DIR):
			var path := Schema.player_path(cid, GameSession.local_player_id)
			if not SaveManager.exists(path):
				continue
			var sheet := SaveManager.read(path, Schema.KIND_PLAYER)
			if sheet.ok:
				for id: String in proven(sheet.data):
					if id not in out:
						out.append(id)
	_list = out
	_write()
	return out


static func _write() -> void:
	var profile := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	if not profile.ok:
		return  # um perfil ilegível ou mais novo nunca é trocado
	if int(profile.data.get(RULE, 0)) < RULE_NOW:
		if not profile.data.get(KEY, []).is_empty():
			profile.data[BEFORE] = profile.data[KEY]
		profile.data[RULE] = RULE_NOW
	profile.data[KEY] = _list.duplicate()
	if SaveManager.write(Schema.PROFILE_PATH, Schema.KIND_PROFILE, profile.data) != OK:
		GameLog.error("character", "Não foi possível gravar os personagens liberados")
