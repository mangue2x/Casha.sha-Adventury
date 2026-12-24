class_name Fusion
extends RefCounted
## Módulo 11 — Fusão Alcoólica: confere o pedido, cobra tudo de uma vez, guarda a
## forja em andamento em inventory.forging e, no fim do minigame, transforma a
## arma base. A forja em andamento sobrevive a fechar o jogo: nada se perde.

const NAME_MIN := 3
const NAME_MAX := 24
## Folga entre o relógio do host e o do aparelho de quem forja, em segundos.
const HASTE := 1.5

var _forge: GameModule
var _started: Dictionary = {}  # player_id -> ms em que a forja começou nesta sessão


func _init(forge: GameModule) -> void:
	_forge = forge


func setup() -> void:
	GameSession.register_handler("forge.fuse", _on_fuse)
	GameSession.register_handler("forge.finish", _on_finish)
	GameSession.register_handler("forge.restyle", _on_restyle)


## Forja em andamento do jogador. Vazio se não houver.
func pending(player_id: String) -> Dictionary:
	return _forge._character().sheet(player_id).get("inventory", {}).get("forging", {})


static func skill(id: String) -> Dictionary:
	return DataRegistry.get_def("weapon_skills", id)


static func order_of(rarity: String) -> int:
	return int(DataRegistry.get_def("forge_rarities", rarity).get("order", -1))


## Por que estas habilidades não cabem juntas nesta raridade, ou "".
static func skills_error(rarity: Dictionary, skills: Array) -> String:
	var slots := 0
	var active := 0
	for i in skills.size():
		var s := skill(str(skills[i]))
		if s.is_empty() or skills.find(skills[i]) != i:
			return "bad_skills"
		if order_of(s.rarity) > int(rarity.order):
			return "skill_too_rare"
		slots += int(s.slots)
		active += int(bool(s.active))
	if active > 1:
		return "two_actives"
	return "no_slots" if slots > int(rarity.slots) else ""


## Elementos presentes: o principal e os que as habilidades pedem.
static func elements_of(element: String, skills: Array) -> Array:
	var out: Array = [] if element == "" else [element]
	for id: String in skills:
		for e: String in skill(id).elements:
			if e not in out:
				out.append(e)
	return out


## Essência (ingrediente da alquimia) de um elemento, ou "".
static func essence_of(element: String) -> String:
	for i in DataRegistry.list_defs("ingredients"):
		if i.element == element:
			return i.id
	return ""


## Tudo que a fusão gasta além das moedas: {item: quantidade}. O elemento
## principal cobre o total; cada elemento a mais troca uma unidade dele.
func cost(player_id: String, rarity: Dictionary, element: String, skills: Array) -> Dictionary:
	var out: Dictionary = rarity.materials.duplicate()
	var kinds := elements_of(element, skills)
	for i in kinds.size():
		out[essence_of(kinds[i])] = maxi(1, int(rarity.essence) - kinds.size() + 1) if i == 0 else 1
	for i in int(rarity.boss_material):
		out[boss_material(player_id)] = 1
	return out


## Material de chefe que vai para a arma: o mais simples que o jogador tiver.
func boss_material(player_id: String) -> String:
	var found := {}
	for m in DataRegistry.list_defs("materials"):
		if not m.has("boss"):
			continue
		var has: bool = _forge._alchemy().count(player_id, m.id) > 0
		if found.is_empty() or (has and (not found.has or int(m.tier) < int(found.tier))):
			found = {"id": m.id, "tier": m.tier, "has": has}
	return found.id


## Dano e durabilidade com uma qualidade de forja, em %.
static func forged(base: Dictionary, rarity: Dictionary, quality: float) -> Dictionary:
	return {"damage": float(base.damage) * (100.0 + float(rarity.damage_pct)) / 100.0 * (100.0 + quality) / 100.0,
		"durability": roundi(float(rarity.durability) * (100.0 + quality) / 100.0)}


## {rank, quality} para uma nota de 0 a 100. No rank S a qualidade ainda cresce
## com a nota.
static func grade(score: float) -> Dictionary:
	var best := {}
	for r: Dictionary in _rules().ranks:
		if score >= float(r.score):
			best = r
	var quality := float(best.quality)
	if best.has("quality_max"):
		quality = lerpf(quality, float(best.quality_max), (score - float(best.score)) / (100.0 - float(best.score)))
	return {"rank": best.id, "quality": snappedf(quality, 0.1)}


static func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "ferraria")


static func clean_name(raw: Variant) -> String:
	if typeof(raw) != TYPE_STRING:
		return ""
	var name: String = raw.strip_edges()
	if name.length() < NAME_MIN or name.length() > NAME_MAX:
		return ""
	for i in name.length():
		if name.unicode_at(i) < 32:
			return ""
	return name


## Por que esta arma não pode ser a base, ou "".
func base_error(w: Dictionary) -> String:
	if w.is_empty():
		return "not_owned"
	if DataRegistry.get_def("weapons", w.def_id).get("permanent", false):
		return "permanent"  # como os punhos: não se funde, vende nem desmonta
	return "already_fused" if w.get("fused", false) else ""


func _on_fuse(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	if not pending(pid).is_empty():
		return Intent.fail("already_forging")
	var p: Dictionary = intent.payload
	var base: Dictionary = _forge.find(pid, str(p.get("weapon", "")))
	err = base_error(base)
	if err != "":
		return Intent.fail(err)
	var smith: String = _forge.master_for(pid)
	var rarity: Dictionary = _forge.best_rarity(smith)
	var skills: Variant = p.get("skills", [])
	if not skills is Array:
		return Intent.fail("bad_skills")
	err = skills_error(rarity, skills)
	if err != "":
		return Intent.fail(err)
	var element := str(p.get("element", ""))
	if int(rarity.slots) == 0:
		element = ""  # a comum não tem elemento
	elif essence_of(element) == "":
		return Intent.fail("bad_element")
	var name := clean_name(p.get("name", ""))
	if name == "":
		return Intent.fail("bad_name")
	err = _forge._pay(pid, cost(pid, rarity, element, skills), int(rarity.coins))
	if err != "":
		return Intent.fail(err)
	var job := {"weapon": base.instance_id, "rarity": rarity.id, "element": element, "skills": skills.duplicate(), "name": name,
		"seed": _forge.rng.randi_range(1, 1000000), "smith": smith, "maker": _forge._character().sheet(smith).identity.name}
	_forge._character().sheet(pid).inventory["forging"] = job
	_started[pid] = Time.get_ticks_msec()
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "forging": job.duplicate(true)})


## Fim do minigame: `trace` são os toques, que o host repete para dar a nota.
func _on_finish(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var job := pending(pid)
	if job.is_empty():
		return Intent.fail("not_forging")
	if _started.has(pid) and Time.get_ticks_msec() - int(_started[pid]) < (ForgeGame.TOTAL - HASTE) * 1000.0:
		return Intent.fail("too_soon")
	var score := ForgeGame.replay(int(job.seed), intent.payload.get("trace"))
	if score < 0.0:
		return Intent.fail("bad_trace")
	var inventory: Dictionary = _forge._character().sheet(pid).inventory
	inventory.erase("forging")
	_started.erase(pid)
	var w := _transform(pid, job, grade(score))
	var levels: int = _forge.made(pid, str(job.smith), w, int(DataRegistry.get_def("forge_rarities", job.rarity).xp))
	return Intent.ok({"player_id": pid, "weapon": w.duplicate(true), "score": roundi(score), "levels": levels})


## A arma base some e a nova ocupa o lugar dela, na bolsa e na mão.
func _transform(player_id: String, job: Dictionary, result: Dictionary) -> Dictionary:
	var owned: Array = _forge.weapons(player_id)
	var base: Dictionary = _forge.find(player_id, job.weapon)
	var numbers := forged(DataRegistry.get_def("weapons", base.def_id), DataRegistry.get_def("forge_rarities", job.rarity), result.quality)
	var w := {"instance_id": Ids.new_id(Ids.PREFIX_ITEM), "def_id": base.def_id, "origin": "fusao", "fused": true,
		"name": job.name, "rarity": job.rarity, "element": job.element, "skills": job.skills, "rank": result.rank,
		"quality": result.quality, "damage": numbers.damage, "durability": numbers.durability, "max_durability": numbers.durability,
		"mastery": 0, "look": {"cor": "cor_" + str(job.element)} if job.element != "" else {}, "maker": job.maker, "maker_id": job.smith, "made_at": int(Time.get_unix_time_from_system())}
	if SmithTrade.plus_of(base) > 0:
		w["plus"] = SmithTrade.plus_of(base)  # o reforço pago não se perde
	owned[owned.find(base)] = w
	var slots: Array = _forge._character().sheet(player_id).equipment.weapons
	for slot in 2:
		if slots[slot] == base.instance_id:
			slots[slot] = w.instance_id
	Trophies.dress(player_id)  # só com a arma nova já na mão
	return w


# --- Personalização


const PARTS := ["modelo", "cor", "cabo", "enfeite", "efeito"]


## Peças que esta arma pode usar numa parte; "" é a original.
static func choices(w: Dictionary, part: String) -> Array:
	var def := DataRegistry.get_def("weapons", w.def_id)
	var out: Array = [""]
	if part == "modelo":
		for other in DataRegistry.list_defs("weapons"):
			if other.id != def.id and other.category == def.category and other.kind == def.kind:
				out.append(other.id)
		return out
	var kinds := elements_of(w.element, w.skills)
	for piece in DataRegistry.list_defs("weapon_looks"):
		if piece.part != part or piece.get("trophy", false) or (piece.has("rank") and piece.rank != w.rank):
			continue
		if not piece.has("elements") or piece.elements.any(func(e: String) -> bool: return e in kinds):
			out.append(piece.id)
	return out


## Preço para mudar nome e visual. A primeira vez é de graça.
static func restyle_cost(w: Dictionary) -> int:
	return int(_rules().restyle_coins) if w.get("styled", false) else 0


func _on_restyle(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var err: String = _forge._counter_error(pid)
	if err != "":
		return Intent.fail(err)
	var w: Dictionary = _forge.find(pid, str(intent.payload.get("weapon", "")))
	if not w.get("fused", false):
		return Intent.fail("not_fused")
	var name := clean_name(intent.payload.get("name", ""))
	if name == "":
		return Intent.fail("bad_name")
	var asked: Variant = intent.payload.get("look")
	if not asked is Dictionary:
		return Intent.fail("bad_look")
	var look := {}
	for part: String in PARTS:
		var piece := str(asked.get(part, ""))
		if piece not in choices(w, part):
			return Intent.fail("bad_look")
		if piece != "":
			look[part] = piece
	if name == w.name and look == w.get("look", {}):
		return Intent.fail("no_change")
	err = _forge._pay(pid, {}, restyle_cost(w))
	if err != "":
		return Intent.fail(err)
	w.merge({"name": name, "look": look, "styled": true}, true)
	EventBus.forge_used.emit(pid)
	return Intent.ok({"player_id": pid, "weapon": w.duplicate(true)})


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for s in DataRegistry.list_defs("weapon_skills"):
		for element: String in s.elements:
			if essence_of(element) == "":
				errs.append("habilidade %s pede um elemento sem essência: %s" % [s.id, element])
		if skills_error(DataRegistry.get_def("forge_rarities", s.rarity), [s.id]) != "":
			errs.append("habilidade %s não cabe na raridade %s" % [s.id, s.rarity])
	for s in DataRegistry.list_defs("weapon_skills"):
		if not ResourceLoader.exists("res://assets/weapons/habilidades/%s.png" % s.id):
			errs.append("habilidade %s sem ícone" % s.id)
	return errs
