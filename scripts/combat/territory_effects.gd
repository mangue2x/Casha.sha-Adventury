extends RefCounted
## Agenda em segundos inteiros. Entrada = 0. O combate resolve alvos e dano.
const RELICS := ["mendigo", "peludinho", "mariapolus", "taroba", "crianca", "clt"]
const FORMS := ["lobisomem", "gorila", "sapo"]


static func events(lineage: String, second: int) -> Dictionary:
	var out := {}
	if second < 0 or second > 60:
		return out
	match lineage:
		"mendigo":
			if second == 0:
				out.robots = 3
		"crianca":
			if second == 0:
				out.mother = true
			elif second % 2 == 0:
				out.radial = true
		"clt":
			if second == 0:
				out.execute_below = 0.2
		"taroba":
			if second == 0:
				out.root_seconds = 3
			else:
				out.burn = 0.02
				if second % 15 == 0:
					out.swords = 0.05
					out.execute_below = 0.2
		"peludinho":
			if second == 0:
				out.wolves = 5
			if second % 10 == 0 and second < 60:
				out.form = FORMS[floori(second / 10.0) % 3]
				out.bonus_form = "lobisomem"
			if second > 0 and second % 8 == 0:
				out.fear_seconds = 3
		"mariapolus":
			if second == 0:
				out.seraphs = 3
			else:
				if second % 8 == 0:
					out.trumpet = floori(second / 8.0)
				if second % 10 == 0:
					out.hearts = 1
					out.revive_hearts = 1
		"ratao":
			if second > 0:
				out.plague_current = 0.01
			if second % 10 == 0 and second < 60:
				out.relic = RELICS[floori(second / 10.0)]
	return out


static func infernal_damage(fraction: float, hp: float, maximum: float, common: bool) -> float:
	return fraction * (maximum if common else hp)


static func execute(hp: float, maximum: float, common: bool) -> bool:
	return common and hp > 0 and hp < maximum * 0.2
