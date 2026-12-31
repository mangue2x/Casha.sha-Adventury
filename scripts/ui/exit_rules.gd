class_name ExitRules
extends RefCounted
## Módulo 09 — o que o menu oferece em cada ambiente e o aviso de cada saída.
## Só textos e tabelas: quem salva e troca de lugar é a cena.
##
## Os fatos chegam em um dicionário montado pela cena:
##   place   id do ambiente, uma chave de EXITS
##   role    "solo", "anfitriao" ou "convidado"
##   friend  nome do anfitrião para o convidado, ou os nomes dos amigos; "" sozinho
##   group   nomes de todos os outros da sala (opcional: sem ele vale friend)
##   many    true com mais de um outro jogador (opcional)
##   trip    resumo da expedição (WorldModule.trip()), ou vazio fora dela
##   unsaved houve progresso depois da última gravação (opcional)

const LEAVE_DUNGEON := "masmorra"
const LEAVE_WORLD := "mundo"
const TO_TITLE := "titulo"
const QUIT := "jogo"
const SKIP_OPENING := "abertura"

## Saídas de cada ambiente. Um lugar novo ao ar livre só precisa de uma linha.
const EXITS := {
	"vila": [LEAVE_WORLD, TO_TITLE],
	"arredores": [LEAVE_WORLD, TO_TITLE],
	"woodlist_old_town": [LEAVE_WORLD, TO_TITLE],
	"masmorra": [LEAVE_DUNGEON, LEAVE_WORLD, TO_TITLE],
	"salao": [TO_TITLE],
	"prologo": [SKIP_OPENING, TO_TITLE],
	"roda": [TO_TITLE],
}
## Lugares da abertura: ainda não há mapa, bolsa nem missões para abrir.
const OPENING := ["prologo", "roda"]
const LABELS := {
	"continuar": "Continuar", "salvar": "Salvar jogo", "ficha": "Ficha", "perfil": "Perfil", "inventario": "Inventário", "armas": "Armas",
	"habilidades": "Habilidades", "missoes": "Missões", "guia": "Guia", "perks": "Elixires ativos", "mapa": "Mapa",
	"configuracoes": "Configurações", "preso": "Estou preso", LEAVE_DUNGEON: "Abandonar", LEAVE_WORLD: "Sair do mundo",
	SKIP_OPENING: "Pular abertura", TO_TITLE: "Tela inicial", QUIT: "Fechar jogo",
}
## Telas de outras entregas: a opção aparece quando o arquivo existir.
const SKILLS := "res://scripts/ui/skills_panel.gd"
const PERKS := "res://scripts/ui/perks_page.gd"


## Fatos do momento, para GameMenu.create().
static func facts(place: String, trip := {}) -> Dictionary:
	var network := ModuleRegistry.get_module("network")
	var role := "solo"
	var others: Array = network.friends()
	if GameSession.mode == GameSession.Mode.CLIENT:
		role = "convidado"
		others = [network.host_id] + others.filter(func(pid: String) -> bool: return pid != network.host_id)
	elif GameSession.mode == GameSession.Mode.HOST:
		role = "anfitriao"
	var names: Array = others.map(func(pid: String) -> String:
		return str(ModuleRegistry.get_module("character").sheet(pid).get("identity", {}).get("name", "seu amigo")))
	var group := listing(names)
	return {"place": place, "role": role, "friend": names[0] if role == "convidado" else group, "group": group,
		"many": names.size() > 1, "trip": trip,
		"unsaved": ModuleRegistry.get_module("save").unsaved()}


## "Bia", "Bia e Caco" ou "Bia, Caco e Dora".
static func listing(names: Array) -> String:
	return "" if names.is_empty() else str(names[0]) if names.size() == 1 else "%s e %s" % [", ".join(names.slice(0, -1)), names[-1]]


## Fechar o jogo agora perderia algo: progresso ainda não gravado, ou a expedição
## em curso, que não continua na volta. O treino não conta.
static func at_risk(facts: Dictionary) -> bool:
	return facts.get("unsaved", false) or not facts.trip.get("done", true)


static func pages(facts: Dictionary) -> Array[String]:
	if facts.place in OPENING:
		return ["continuar", "salvar", "configuracoes"]
	var out: Array[String] = ["continuar", "salvar", "ficha", "perfil", "inventario", "armas"]
	if ResourceLoader.exists(SKILLS):
		out.append("habilidades")
	out.append("missoes")
	out.append("guia")
	if facts.place == "masmorra" and ResourceLoader.exists(PERKS):
		out.append("perks")
	if facts.place != "salao":
		out.append("mapa")
		out.append("preso")
	out.append("configuracoes")
	return out


static func exits(facts: Dictionary, quits := can_quit()) -> Array[String]:
	var out: Array[String] = []
	out.assign(EXITS.get(facts.place, EXITS.vila))
	if quits:
		out.append(QUIT)
	return out


## O iPhone não deixa um jogo se fechar sozinho.
static func can_quit() -> bool:
	return not (OS.has_feature("ios") or OS.has_feature("web"))


static func icon(id: String) -> Texture2D:
	match id:
		"continuar":
			return load("res://assets/ui/seta_direita.png")
		"habilidades":
			return MenuKit.stat_icon(9)
		"armas":
			return ForgePanel.weapon_icon(DataRegistry.get_def("weapons", "espada"))
		"perks":
			return MenuKit.icon("alquimia")
		"ficha":
			return load("res://assets/ui/retrato_24.png")
		"guia":
			return load("res://assets/ui/icone_text_speed.png")
		"perfil":
			return MenuKit.icon("memorias")
		LEAVE_DUNGEON:
			return MenuKit.stat_icon(1)
		LEAVE_WORLD:
			return MenuKit.portal()
		SKIP_OPENING:
			return load("res://assets/ui/seta_direita.png")
		TO_TITLE:
			return load("res://assets/ui/seta_esquerda.png")
		"preso":
			return load("res://assets/ui/icone_tap_walk.png")
		QUIT:
			return MenuKit.icon("jogo")
	return MenuKit.icon(id)


## Caixa de confirmação de uma saída (ver ConfirmBox).
static func question(kind: String, facts: Dictionary) -> Dictionary:
	var host: bool = facts.role == "anfitriao" and facts.friend != ""
	var ends_session: bool = host and kind in [TO_TITLE, QUIT]
	var title: String = LABELS[kind] + "?"
	if ends_session:
		title = "Encerrar sessão cooperativa?"
	elif kind == LEAVE_DUNGEON and facts.trip.get("training", false):
		title = "Encerrar o treino?"
	elif kind == LEAVE_DUNGEON and not facts.trip.done:
		title = "Abandonar a masmorra?"
	var out := {"icon": icon(kind), "title": title, "text": "\n".join(_lines(kind, facts, host))}
	if kind == QUIT:
		out.merge({"confirm": "Salvar e sair", "cancel": "Continuar"})
		if facts.get("unsaved", false):
			out.text = "Você tem progresso que ainda não foi salvo.\n" + out.text
	return out


static func _lines(kind: String, facts: Dictionary, host: bool) -> PackedStringArray:
	var out := PackedStringArray()
	var guest: bool = facts.role == "convidado"
	var trip: Dictionary = facts.trip
	var many: bool = facts.get("many", false)
	var together: String = "O grupo sai junto: %s também %s para a vila." % [facts.get("group", facts.friend), "voltam" if many else "volta"]
	if facts.place in OPENING:
		out.append("Você acorda direto na casa da Tia Branca e escolhe a classe ao sair." if kind == SKIP_OPENING \
			else "O progresso é salvo antes de sair. Na volta, a abertura continua de onde parou.")
		return out
	if trip.get("training", false):
		out.append("O treino termina, e o personagem volta como estava antes dele.")
		if kind == LEAVE_DUNGEON:
			if facts.friend != "":
				out.append(together)
			return out
		trip = {}
	if not trip.is_empty():
		out.append("%s, andar %d de %d" % [trip.name, trip.floor, trip.floors])
		out.append("Tempo: %s     Salas concluídas: %d" % [MenuKit.clock(trip.time), trip.rooms])
		out.append("")
		if kind == LEAVE_DUNGEON:
			out.append("A expedição já foi concluída." if trip.done else "A expedição termina aqui, sem contar como concluída.")
			out.append("Os elixires da expedição se perdem. Itens, moedas e experiência ficam com você.")
			if facts.friend != "":
				out.append(together)
			return out
		if guest:
			out.append("Você deixa a expedição, e %s continua nela." % facts.friend)
		else:
			out.append("A expedição termina e os elixires se perdem. Itens, moedas e experiência ficam com você.")
	if host and kind in [TO_TITLE, QUIT]:
		out.append(("%s serão desconectados. Os personagens deles ficam guardados nesta campanha." if many \
			else "%s será desconectado. O personagem dele fica guardado nesta campanha.") % facts.friend)
	elif host:
		out.append("%s %s ao salão com você, e a sala continua aberta." % [facts.friend, "voltam" if many else "volta"])
	elif guest and kind == LEAVE_WORLD:
		out.append("A partida de %s continua, e você pode voltar pelo portal." % facts.friend)
	elif guest:
		out.append("Você sai da sala. A partida de %s continua, com o seu personagem guardado lá." % facts.friend)
	out.append("O progresso é salvo antes de sair.")
	if facts.place != "salao":
		out.append("Na volta, você começa na vila.")
	return out


static func save_error() -> Dictionary:
	return {"icon": MenuKit.icon("salvar"), "title": "Erro ao salvar",
		"text": "Não foi possível gravar o progresso. Veja se há espaço livre no aparelho.\n"
			+ "Quem sai sem salvar perde o que aconteceu desde o último salvamento.",
		"confirm": "Tentar de novo", "cancel": "Continuar", "other": "Sair sem salvar"}
