class_name PrologueModule
extends GameModule
## Módulo 07 — a abertura de Nova aventura: do quarto até a primeira saída da
## casa da Tia Branca. Aqui fica só o que o save precisa saber; as cenas estão em
## prologue_scene.gd (o mundo real) e em village_scene.gd (a briga e o despertar).
##
## Na ficha: journal.prologue = {step, reply, blackouts, last, woke}. Ficha sem o
## campo é de antes da abertura, ou de quem entrou na sala de um amigo, e vale
## como quem já terminou.
##   step       quarto, rua, roda, bar, casa ou done
##   reply      índice da resposta no grupo; só existe depois dela
##   blackouts  apagões que já começaram
##   last       amigo da conversa do último apagão
##   woke       true depois do primeiro despertar: as batidas não se repetem

const STEPS: Array[String] = ["quarto", "rua", "roda", "bar", "casa", "done"]
const RIVAL := "mendigo_da_roda"
const POOL_FRIEND := "nicolas_sousa"
const LAST_BLACKOUT := 4

## A próxima entrada na cena é o grupo andando para dentro do bar. Não vai ao disco.
var walk_in := false


func _init() -> void:
	id = "prologue"
	agent = 7
	title = "Abertura da aventura"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "combat"]


func setup() -> void:
	GameSession.register_handler("prologue.begin", _on_begin)
	GameSession.register_handler("prologue.reply", _on_reply)
	GameSession.register_handler("prologue.advance", _on_advance)
	GameSession.register_handler("prologue.blackout", _on_blackout)
	GameSession.register_handler("prologue.wake", _on_wake)
	GameSession.register_handler("prologue.skip", _on_skip)
	GameSession.register_handler("prologue.finish", _on_finish)


static func def(entry: String) -> Dictionary:
	return DataRegistry.get_def("prologue", entry)


## O que está guardado, ou {} para quem não passa pela abertura.
func state(pid: String) -> Dictionary:
	var kept: Variant = _character().sheet(pid).get("journal", {}).get("prologue")
	return kept if kept is Dictionary else {}


func step(pid: String) -> String:
	var now := str(state(pid).get("step", "done"))
	return now if now in STEPS else "done"


## true do quarto até a escolha de classe.
func active(pid: String) -> bool:
	return step(pid) != "done"


## true enquanto o personagem ainda está no mundo real: a cena é a da abertura.
func before_village(pid: String) -> bool:
	return step(pid) not in ["casa", "done"]


## A briga acabou: o grupo entra no bar andando quando a cena abrir. Passo de uma
## troca de tela, que roda depois de a cena da briga sair e devolver a ficha.
func leave_brawl() -> void:
	GameSession.request("prologue.advance", {"to": "bar"}, func(r: Dictionary) -> void: walk_in = r.ok)


func _on_begin(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if GameSession.mode != GameSession.Mode.SOLO:
		return Intent.fail("solo_only")
	if not _character().ritual_pending(pid) or not state(pid).is_empty():
		return Intent.fail("not_new")
	_character().sheet(pid).journal["prologue"] = {"step": "quarto", "blackouts": 0, "last": ""}
	return _saved()


## Só a primeira resposta vale.
func _on_reply(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var option: Variant = intent.payload.get("option")
	if step(pid) != "quarto" or state(pid).has("reply"):
		return Intent.fail("already_replied")
	if not (option is int or option is float) or int(option) not in range(def("celular").replies.size()):
		return Intent.fail("bad_option")
	state(pid)["reply"] = int(option)
	return _saved()


## Um passo por vez, e só até o bar. O resto tem pedido próprio.
func _on_advance(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var to := str(intent.payload.get("to", ""))
	var next := STEPS.find(step(pid)) + 1
	if to not in ["rua", "roda", "bar"] or STEPS.find(to) != next:
		return Intent.fail("bad_step")
	if to == "rua" and not state(pid).has("reply"):
		return Intent.fail("no_reply")
	state(pid)["step"] = to
	return _saved()


## Começa o apagão `n`. O número impede que um toque repetido conte dois. O primeiro
## é do brinde; os outros pedem `met`, duas pessoas diferentes com quem se falou, e
## quem acorda o personagem é sorteado entre as demais.
func _on_blackout(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var now := state(pid)
	if step(pid) != "bar":
		return Intent.fail("bad_step")
	var n := int(now.get("blackouts", 0)) + 1
	if int(intent.payload.get("n", 0)) != n:
		return Intent.fail("already_counted")
	var met: Variant = intent.payload.get("met", [])
	if n > 1 and not _two_friends(met):
		return Intent.fail("bad_friend")
	now["blackouts"] = n
	now["last"] = POOL_FRIEND if n == 1 else draw(met)
	if n >= LAST_BLACKOUT:
		now["step"] = "casa"
	var done := _saved()
	done.changes = {"blackouts": n, "friend": now.last}
	return done


static func _two_friends(met: Variant) -> bool:
	return met is Array and met.size() == 2 \
		and met.all(func(f: Variant) -> bool: return f is String and DataRegistry.has_def("friends", f)) and met[0] != met[1]


## Um amigo qualquer do bar, menos quem acabou de falar.
static func draw(but: Array) -> String:
	var others: Array = def("lugar_bar").friends.map(func(f: Array) -> String: return f[0]).filter(func(f: String) -> bool: return f not in but)
	return others.pick_random()


func _on_wake(intent: Dictionary) -> Dictionary:
	if step(intent.player_id) != "casa":
		return Intent.fail("bad_step")
	state(intent.player_id)["woke"] = true
	return _saved()


## Pular leva ao despertar: a Tia Branca e a escolha de classe continuam.
func _on_skip(intent: Dictionary) -> Dictionary:
	if not before_village(intent.player_id):
		return Intent.fail("bad_step")
	state(intent.player_id)["step"] = "casa"
	return _saved()


## A classe confirmada na porta encerra a abertura.
func _on_finish(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if step(pid) != "casa":
		return Intent.fail("bad_step")
	if ModuleRegistry.get_module("combat").classes.current(pid) == "":
		return Intent.fail("no_class")
	state(pid)["step"] = "done"
	return _saved()


func _saved() -> Dictionary:
	ModuleRegistry.get_module("save").checkpoint()
	return Intent.ok()


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for f: Array in def("lugar_bar").get("friends", []) + def("roda").get("crowd", []):
		if not DataRegistry.has_def("friends", f[0]):
			errs.append("amigo desconhecido na abertura: %s" % f[0])
	if not DataRegistry.has_def("enemies", RIVAL):
		errs.append("falta o oponente da roda")
	return errs
