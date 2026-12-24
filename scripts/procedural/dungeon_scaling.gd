class_name DungeonScaling
extends RefCounted
## Módulo 04 — quanto a masmorra muda com o tamanho do grupo. Todos os números
## ficam em data/dungeon_scaling.json e valem por cima do solo da dificuldade
## escolhida. Trio e quarteto já têm contas, mas a rede continua em dois.

const MAX_PARTY := 4

static var _bosses: Dictionary = {}


static func size_of(players: int) -> int:
	return clampi(players, 1, MAX_PARTY)


## Valor da tabela para este grupo: número ou [mínimo, máximo].
static func value(key: String, players: int) -> Variant:
	return DataRegistry.get_def("dungeon_scaling", key).by_party[size_of(players) - 1]


## Multiplicador: 1.0 no solo.
static func mult(key: String, players: int) -> float:
	return float(value(key, players)) / 100.0


static func limit(key: String, players: int) -> int:
	return int(value(key, players))


static func waves(size_group: String, players: int) -> Vector2i:
	var span: Array = value("waves_" + size_group, players)
	return Vector2i(int(span[0]), int(span[1]))


## Criaturas de uma sala inteira, antes da dificuldade e do grupo.
static func solo(size_group: String) -> int:
	return int(DataRegistry.get_def("dungeon_scaling", "solo")[size_group])


## "boss", "subboss", "elite" ou "enemy", para achar a linha da tabela.
static func rank_of(def: Dictionary, rank := "") -> String:
	if def.get("behavior", "") == "chefe":
		if _bosses.is_empty():
			for trip in DataRegistry.list_defs("expeditions"):
				_bosses[trip.boss] = true
		return "boss" if _bosses.has(def.id) else "subboss"
	return "elite" if rank == "elite" else "enemy"


static func hp(rank: String, players: int) -> float:
	return mult(rank + "_hp", players)


static func damage(rank: String, players: int) -> float:
	return mult("boss_damage" if rank in ["boss", "subboss"] else "enemy_damage", players)


## Parte do prêmio de cada criatura, para o prêmio de cada jogador na sala
## inteira seguir a linha "reward" sem crescer com a quantidade de criaturas.
static func share(rank: String, players: int, in_waves: bool) -> float:
	var out := mult("reward", players)
	if rank in ["enemy", "elite"]:
		out /= mult("enemies", players)
		if in_waves:
			out *= float(DataRegistry.get_def("dungeon_scaling", "waves_share").pct) / 100.0
	return out


## Tamanho da sala para este grupo. A área cresce pela tabela, e cada lado, pela
## raiz dela.
static func extent(cells: Vector2i, players: int) -> Vector2i:
	return Vector2i((Vector2(cells) * sqrt(mult("room_area", players))).round())


## Parede interna de um formato, acompanhando o tamanho da sala.
static func cut(hole: Rect2i, players: int) -> Rect2i:
	var from := extent(hole.position, players)
	return Rect2i(from, (extent(hole.end, players) - from).max(Vector2i.ONE))
