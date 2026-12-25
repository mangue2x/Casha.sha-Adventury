class_name TrainingPanel
extends CounterPanel
## Módulo 09 — escolha do alvo de treino, aberta por um boneco da vila. No campo, a
## mesma página troca o alvo, zera os números e leva de volta à vila.

const TEXTS := {
	"boneco_comum": "Fica parado e apanha calado. Bom para medir o dano.",
	"boneco_blindado": "A armadura tira 40% do dano de cada golpe.",
	"boneco_movel": "Vai e volta sobre rodinhas. Bom para treinar a mira.",
	"espadachim_da_bruma": "Inimigo corpo a corpo: chega perto e golpeia.",
	"besteira_de_fuligem": "Inimigo à distância: mantém o espaço e atira.",
}
const ERRORS := {"too_far": "Chegue perto de um boneco de treino da vila.", "host_only": "Em dupla, quem começa o treino é o anfitrião.",
	"not_conquered": "Vença este chefe em uma expedição primeiro.", "busy": "Resolva antes a expedição proposta.",
	"not_training": "O treino já acabou.", "not_in_world": "Espere a área carregar."}

var _training: Training = ModuleRegistry.get_module("combat").training


static func open() -> TrainingPanel:
	var panel := TrainingPanel.new()
	panel.title = "Nada se gasta nem se ganha aqui. Ao sair, tudo volta como antes."
	if panel._training.on():
		panel.tabs["Treino"] = panel._session_rows
	panel.tabs["Bonecos"] = panel._target_rows.bind("boneco")
	panel.tabs["Inimigos"] = panel._target_rows.bind("inimigo")
	panel.tabs["Chefes"] = panel._target_rows.bind("chefe")
	panel.tab = panel.tabs.keys()[0]
	return panel


func _target_rows(kind: String) -> Array:
	var rows: Array = []
	for t: Dictionary in Training.targets(_pid):
		if t.kind != kind:
			continue
		var here: bool = _training.on() and _training.target == t.id
		var row := {"icon": _face(t.id), "title": t.name, "text": TEXTS.get(t.id, "Simulação do chefe, com os golpes dele."),
			"enabled": not here, "button": "Atual" if here else ("Trocar" if _training.on() else "Treinar"),
			"action": order.bind("combat.train", {"target": t.id}, _done, ERRORS)}
		if not t.open:
			row.merge({"icon": null, "title": "Chefe ainda não vencido", "text": "Vença-o em uma expedição para treinar com ele.",
				"enabled": false, "button": "Fechado"}, true)
		rows.append(row)
	return rows


func _session_rows() -> Array:
	var rows: Array = [
		{"title": "Reiniciar treino", "text": "Zera os números do grupo e traz o alvo inteiro de volta.", "button": "Reiniciar",
			"action": order.bind("combat.train_reset", {}, _done, ERRORS)},
		{"title": "Encerrar treino", "text": "O grupo volta para a vila, e cada personagem fica como estava.", "button": "Sair",
			"action": order.bind("combat.train_leave", {}, _done, ERRORS)}]
	for pid: String in ModuleRegistry.get_module("world").player_ids():
		var v := TrainingHud.lines(Training.report(_training.view(pid)))
		rows.append({"title": str(ModuleRegistry.get_module("character").sheet(pid).identity.name),
			"text": "Dano/s %s, total %s, maior golpe %s, críticos %s, combo %s.\nGolpes/s %s, combate %s, elemental %s, cura %s, precisão %s." % Array(v)})
	return rows


## Deu certo: fecha, para o jogador já ver o campo.
func _done(_changes: Dictionary) -> String:
	close()
	return ""


static func _face(id: String) -> Texture2D:
	var def := DataRegistry.get_def("enemies", id)
	if def.behavior == EnemyBase.BEHAVIOR:
		return load("res://assets/enemies/weapons/%s.png" % id)
	var face := AtlasTexture.new()
	face.atlas = Hd.creature("res://assets/creatures/%s.png" % def.sprite)
	var side := face.atlas.get_height()
	var wide := face.atlas.get_width() / 7.0
	face.region = Rect2(0, 0, wide, side)
	if wide < side:  # em pé: a margem mantém a proporção no ícone quadrado
		face.margin = Rect2((side - wide) / 2.0, 0, side - wide, 0)
	return face
