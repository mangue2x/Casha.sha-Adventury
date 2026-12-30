class_name PerkEffects
extends RefCounted
## Módulo 06 — efeitos das perks da expedição (docs/design/PERKS.md).
## O combate avisa o que aconteceu (golpe, vitória, dano, esquiva) e pergunta os
## bônus. Os números vêm de data/perks.json. Só o host muda estado; tudo some em
## reset(), no fim da expedição.

const MAX_HELPERS := 6         # sombras e caranguejos ao mesmo tempo
const HELPER_SPEED := {"sombra": 84.0, "caranguejo": 60.0}
const HELPER_REACH := 16.0
const HELPER_BEAT := 1.0
const FALL_TIME := 0.5         # queda do cuscuz e voo da banana
const PUDDLE_STEP := 12.0
const HEN_SPEED := 38.0
## Com a potência dobrada, uma forma ainda deixa passar isto do dano.
const LEAST_TAKEN := 0.2
const CATEGORY := "perk"
const CALAMITY := ["fogo", "agua", "terra", "eletricidade", "gelo", "natureza"]

## Coisas em campo: {kind, owner, pos, left, ...}. kind: sombra, caranguejo,
## esfera, sabao, copia, banana ou cuscuz.
var things: Array = []
var synergies := Synergies.new(self)

var _combat: GameModule
var _states: Dictionary = {}  # player_id -> contagens e recargas
var _blasts: Array = []       # explosões à espera do fim do tick
var _rain := 0.0
var _news: Array = []        # avisos que saem no próximo tick


func _init(combat: GameModule) -> void:
	_combat = combat


## Fim da expedição.
func reset() -> void:
	_states.clear()
	_rain = 0.0
	_news.clear()
	leave_floor()


## Troca de andar: fica o que é do jogador, some o que estava no chão.
func leave_floor() -> void:
	things.clear()
	_blasts.clear()
	for s: Dictionary in _states.values():
		s.room = -1
		s.fury = 0


## Contagens de um jogador. Ficam aqui, e não no jogador de combate, para quem
## sai e volta à sala não ganhar outra chance de reviver.
func state(pid: String) -> Dictionary:
	if not _states.has(pid):
		_states[pid] = {"fury": 0, "room": -1, "haste": 0.0, "hot": 0.0, "ready": false, "dodging": false,
			"trail": Vector2.INF, "wall": 0.0, "breakfast": 0.0, "guarded": 0.0, "extended": 0.0, "broken": false, "wave": 0.0, "counts": {}, "rests": {}, "spent": {}}
	return _states[pid]


# --- Consulta


## true se a perk está ativa e serve para este jogador.
func has(pid: String, id: String) -> bool:
	return _combat.blessings.has(id) and Blessings.is_owner(DataRegistry.get_def("perks", id).needs, pid)


static func num(id: String, key: String) -> float:
	return float(DataRegistry.get_def("perks", id).params[key])


## Soma de `key` nas perks da lista que o jogador tem.
func _sum(pid: String, ids: Array, key: String) -> float:
	var out := 0.0
	for id: String in ids:
		if has(pid, id):
			out += num(id, key)
	return out


func _roll(pid: String, id: String) -> bool:
	return has(pid, id) and _combat.rng.randf() * 100.0 < num(id, "chance")


## Conta mais um e avisa quando completa `total`.
func _count(pid: String, id: String, key: String) -> bool:
	if not has(pid, id):
		return false
	var counts: Dictionary = state(pid).counts
	counts[id] = int(counts.get(id, 0)) + 1
	if counts[id] < int(num(id, key)):
		return false
	counts[id] = 0
	return true


## true se a recarga da perk acabou; nesse caso, começa outra.
func _take_rest(pid: String, id: String) -> bool:
	var rests: Dictionary = state(pid).rests
	if not has(pid, id) or rests.get(id, 0.0) > 0.0:
		return false
	rests[id] = num(id, "recharge_s")
	return true


# --- Bônus


## Dano a mais, em %. Todos somam entre si.
func damage_pct(pid: String) -> float:
	var p: Dictionary = _combat.player(pid)
	var s := state(pid)
	var out := _sum(pid, ["pacto_abismo"], "damage_pct")
	if has(pid, "furia_crescente"):
		out += s.fury * num("furia_crescente", "damage_pct")
	if has(pid, "ultimo_suspiro") and p.hp <= num("ultimo_suspiro", "hp_points"):
		out += num("ultimo_suspiro", "damage_pct")
	if has(pid, "instinto_berserker") and p.shield <= 0.0:
		out += num("instinto_berserker", "damage_pct")
	if s.hot > 0.0:
		out += num("arretado", "damage_pct")
	if has(pid, "alfa_horda") and p.power == "estouro":
		out += num("alfa_horda", "damage_pct")
	if has(pid, "irmaos_guerra") and _ally_near(pid):
		out += num("irmaos_guerra", "damage_pct")
	if has(pid, "ate_o_fim") and _others(pid).any(func(o: String) -> bool: return _combat.player(o).down):
		out += num("ate_o_fim", "damage_pct")
	return out


## Velocidade de ataque a mais, em %.
func haste_pct(pid: String) -> float:
	return Synergies.num("oxente_lascou", "haste_pct") if state(pid).fury > 0 and synergies.has(pid, "oxente_lascou") else 0.0


func weapon_mult(pid: String, w: Dictionary) -> float:
	return 1.0 + _sum(pid, ["canhao_vidro" if w.kind == "projetil" else "colosso"], "damage_pct") / 100.0


## Multiplicador contra esta criatura, para qualquer dano do jogador.
func foe_mult(pid: String, e: Dictionary) -> float:
	if has(pid, "carrasco") and e.hp < e.max_hp * num("carrasco", "below_pct") / 100.0:
		return 1.0 + num("carrasco", "damage_pct") / 100.0
	return 1.0


func crit_mult(pid: String, base: float) -> float:
	return maxf(base, num("precisao_mortal", "crit_mult")) if has(pid, "precisao_mortal") else base


func fury_mult(pid: String) -> float:
	return num("furia_absoluta", "fury_mult") if has(pid, "furia_absoluta") else 1.0


func range_mult(pid: String, w: Dictionary) -> float:
	return 1.0 + _sum(pid, ["lamina_longa"], "range_pct") / 100.0 if w.kind == "corpo" else 1.0


## Multiplicador do dano recebido. As reduções multiplicam entre si, então nunca
## chegam a zero.
func taken_mult(pid: String) -> float:
	var out := 1.0
	for id: String in ["casca_grossa", "corpo_vidro"]:
		if has(pid, id):
			out *= 1.0 + num(id, "taken_pct") / 100.0
	if has(pid, "irmaos_guerra") and _ally_near(pid):
		out *= 1.0 + num("irmaos_guerra", "taken_pct") / 100.0
	for pair: Array in [["wall", "parede_tijolo"], ["breakfast", "cafe_campeoes"], ["guarded", "anjo_da_guarda"]]:
		if state(pid)[pair[0]] > 0.0:
			out *= 1.0 + Synergies.num(pair[1], "taken_pct") / 100.0
	if has(pid, "sucata_reforcada") and _combat.player(pid).power == "robo_lixo":
		out *= 1.0 + num("sucata_reforcada", "taken_pct") / 100.0
	for other: String in _others(pid):
		var o: Dictionary = _combat.player(other)
		if has(other, "protecao_celestial") and o.power == "invocacao" and RacePowers._inside(o, _pos(pid)):
			out *= 1.0 + num("protecao_celestial", "taken_pct") / 100.0
			break
	return out


## Redução de dano da forma. A Sobrecarga Divina a melhora só até LEAST_TAKEN.
func form_taken(p: Dictionary, pct: float) -> float:
	var out := maxf(0.0, 1.0 + pct / 100.0)
	if p.gift_scale > 1.0:
		out = maxf(out, minf(LEAST_TAKEN, maxf(0.0, 1.0 + pct / p.gift_scale / 100.0)))
	return out


## Movimento que vai e vem, em %. O fixo entra nos atributos.
func speed_pct(pid: String) -> float:
	var out := num("sem_freio", "speed_pct") if state(pid).haste > 0.0 else 0.0
	for other: String in _others(pid):
		if has(other, "brega_supremo") and _combat.player(other).copied and _combat.player(other).power != "":
			return out + num("brega_supremo", "speed_pct")
	return out


func regen_mult(pid: String) -> float:
	return 1.0 + _sum(pid, ["instinto_berserker"], "regen_pct") / 100.0


## Escudo máximo: zero depois da Imortalidade Imperfeita.
func shield_lost(pid: String) -> bool:
	return _states.has(pid) and _states[pid].broken


func help_time(pid: String, base: float) -> float:
	return base * (1.0 - num("medico_campo", "pct") / 100.0) if has(pid, "medico_campo") else base


## Velocidade da criatura perto de quem tem Gravidade Pesada.
func enemy_speed(pos: Vector2) -> float:
	if not _combat.blessings.has("gravidade_pesada"):
		return 1.0
	for pid: String in _alive():
		if _pos(pid).distance_to(pos) <= num("gravidade_pesada", "radius"):
			return 1.0 - num("gravidade_pesada", "slow_pct") / 100.0
	return 1.0


# --- Poder de Raça


func power_scale(pid: String) -> float:
	return num("sobrecarga_divina", "power_mult") if has(pid, "sobrecarga_divina") else 1.0


func copy_pct(pid: String, base: float) -> float:
	return num("malandro_nato", "copy_pct") if has(pid, "malandro_nato") else base


## Primeiro os segundos a mais, depois os percentuais, que somam entre si.
func power_time(pid: String, power: String, base: float) -> float:
	state(pid).extended = 0.0
	state(pid).wave = 0.0
	if power == "choro" and has(pid, "chororo"):
		base += num("chororo", "seconds")
	return base * (1.0 + _sum(pid, ["ascensao", "eterno_cansaco"], "duration_pct") / 100.0)


func power_range(pid: String, power: String, base: float) -> float:
	var id: String = {"choro": "birra", "invocacao": "milagre"}.get(power, "")
	return base * (1.0 + num(id, "range_pct") / 100.0) if id != "" and has(pid, id) else base


func recharge_mult(pid: String) -> float:
	var out := 1.0
	for id: String in ["sangue_divino", "sobrecarga_divina"]:
		if has(pid, id):
			out *= 1.0 + num(id, "recharge_pct") / 100.0
	return out


# --- Primordial


func companion_off() -> bool:
	return _combat.blessings.has("reino_sombras")


func companion_mult(pid: String) -> float:
	var p: Dictionary = _combat.player(pid)
	var out := _sum(pid, ["elo_espiritual"], "companion_pct")
	if p.power != "" and RacePowers.calling(p) <= 0.0:
		out += _sum(pid, ["conexao_ancestral"], "companion_pct")
	return 1.0 + out / 100.0


# --- Recompensas


## Moedas para o jogador. A parte quebrada vira moeda inteira por sorteio.
func give_coins(pid: String, amount: float, from_enemy: bool) -> int:
	if from_enemy:
		amount *= 1.0 + _sum(pid, ["mao_de_ouro"], "coins_pct") / 100.0
	var whole := CharacterRules.round_damage(amount, _combat.rng.randf())
	if has(pid, "midas"):
		whole *= int(num("midas", "coins_mult"))
	_character().add_coins(pid, whole)
	_combat.run.earned(pid, whole)
	return whole


## Pontos a mais no sorteio da raridade das armas achadas.
func treasure_pct() -> float:
	return num("cacador_tesouros", "rare_pct") if _combat.blessings.has("cacador_tesouros") else 0.0


func materials(amount: int) -> int:
	var many: float = amount * _combat.difficulty().materials
	if _combat.blessings.has("mochileiro"):
		many *= 1.0 + num("mochileiro", "materials_pct") / 100.0
	return amount if many == amount else CharacterRules.round_damage(many, _combat.rng.randf())


# --- Escolha e ressurreição


## A escolha pode vir com o jogo pausado, fora do tick; o aviso espera por ele.
func announce(fact: Dictionary) -> void:
	_news.append(fact)


func granted(pid: String, id: String) -> void:
	synergies.granted(pid, id)
	var p: Dictionary = _combat.player(pid)
	if id == "coracao_divino" and not p.is_empty() and not p.down:
		p.hp = float(p.max_hp)


## true se este jogador ainda pode voltar da morte sozinho.
func can_revive(pid: String) -> bool:
	return (has(pid, "imortalidade_imperfeita") and not state(pid).spent.has("imortalidade_imperfeita")) \
		or (_character().power(pid) == "invocacao" and float(RacePowers.owned(pid).mods.rise_points) > 0.0 and not _combat.player(pid).get("risen", false))


## Última defesa depois do Poder de Raça. Retorna true se o jogador não cai.
func survives(pid: String) -> bool:
	var p: Dictionary = _combat.player(pid)
	var s := state(pid)
	if has(pid, "segunda_chance") and not s.spent.has("segunda_chance"):
		s.spent["segunda_chance"] = true
		p.hp = minf(p.max_hp, num("segunda_chance", "points"))
		_combat.notice(_pos(pid), "Segunda chance!")
		return true
	if has(pid, "imortalidade_imperfeita") and not s.spent.has("imortalidade_imperfeita"):
		s.spent["imortalidade_imperfeita"] = true
		s.broken = true
		p.hp = float(p.max_hp)
		_combat.grow(pid)
		_combat.notice(_pos(pid), "Voltei, mas sem escudo!")
		revived(pid)
		return true
	return false


## Voltou da morte, sozinho ou com ajuda.
func revived(pid: String) -> void:
	if has(pid, "fenix"):
		var p: Dictionary = _combat.player(pid)
		p.grace = maxf(p.grace, num("fenix", "seconds"))
		_blast(pid, _pos(pid), "fenix", "fogo")


## `pid` levantou `ally`.
func helped(pid: String, ally: String) -> void:
	if not synergies.has(pid, "anjo_da_guarda"):
		return
	var a: Dictionary = _combat.player(ally)
	a.shield = minf(a.max_shield, a.shield + Synergies.num("anjo_da_guarda", "shield"))
	state(ally).guarded = Synergies.num("anjo_da_guarda", "seconds")


# --- Fatos do combate


## Um ataque do jogador saiu na direção de `to`. Retorna o multiplicador dele.
func attacked(pid: String, to: Vector2) -> float:
	var s := state(pid)
	if _count(pid, "banana_cosmica", "attacks"):
		things.append({"kind": "banana", "owner": pid, "pos": _pos(pid), "from": _pos(pid), "to": to, "left": FALL_TIME})
	if not s.ready:
		return 1.0
	s.ready = false
	return 1.0 + _sum(pid, ["reflexo_perfeito"], "damage_pct") / 100.0


func extra_shot(pid: String) -> bool:
	return _roll(pid, "tiro_duplo")


func bounces(pid: String) -> int:
	return int(_sum(pid, ["ricochete"], "bounces")) + (int(Synergies.num("bala_perdida", "bounces")) if synergies.has(pid, "bala_perdida") else 0)


func freeze(pid: String) -> float:
	return num("congelamento", "seconds") if _roll(pid, "congelamento") else 0.0


## Depois de um golpe de arma que não derrubou a criatura.
func burn(pid: String, e: Dictionary, crit: bool) -> void:
	var seconds := num("combustao", "seconds") if crit and has(pid, "combustao") else 0.0
	if _roll(pid, "inferno"):
		seconds = maxf(seconds, num("inferno", "seconds"))
	if seconds > 0.0:
		_combat.wound(e, pid, "queimadura", "fogo", seconds)
		if synergies.has(pid, "sol_meio_dia"):
			for other: Dictionary in _near(e.pos, Synergies.num("sol_meio_dia", "radius"), 99, e.id):
				_combat.wound(other, pid, "queimadura", "fogo", seconds)


## O golpe congelou a criatura: na Tempestade Polar, ela solta um raio.
func froze(pid: String, e: Dictionary) -> void:
	if not synergies.has(pid, "tempestade_polar"):
		return
	for other: Dictionary in _near(e.pos, Synergies.num("tempestade_polar", "radius"), int(Synergies.num("tempestade_polar", "targets")), e.id):
		_combat.events.append({"type": "arc", "pos": e.pos, "points": [e.pos, other.pos], "element": "eletricidade"})
		_strike(pid, other, Synergies.num("tempestade_polar", "points") * _combat.damage_mult(pid, false), "eletricidade")


## Depois de um golpe de arma, com a criatura de pé ou não.
func landed(pid: String, e: Dictionary, crit: bool, raw: float) -> void:
	if crit and _roll(pid, "efeito_domino"):
		for other: Dictionary in _near(e.pos, num("efeito_domino", "radius"), 1, e.id):
			_strike(pid, other, raw * num("efeito_domino", "part_pct") / 100.0, "")
	if _roll(pid, "corrente_eletrica"):
		for other: Dictionary in _near(e.pos, num("corrente_eletrica", "radius"), int(num("corrente_eletrica", "targets"))):
			_strike(pid, other, num("corrente_eletrica", "points") * _combat.damage_mult(pid, false), "eletricidade")
	if e.state != _combat.State.DEFEATED and _is_common(e) and e.hen <= 0.0 and _roll(pid, "galinha"):
		e.hen = num("galinha", "seconds")
		_combat._set_state(e, _combat.State.CHASE)
		_combat.notice(e.pos, "Có!")


## A criatura foi empurrada de `from` até onde está. Quem estava na frente apanha.
func pushed(pid: String, e: Dictionary, from: Vector2, push: Vector2) -> void:
	if push.length() < 4.0 or not has(pid, "rebote"):
		return
	for other: Dictionary in _standing():
		if other.id == e.id or (other.pos - from).dot(push) <= 0.0:
			continue
		var point := Geometry2D.get_closest_point_to_segment(other.pos, from, from + push)
		if point.distance_to(other.pos) <= _combat._radius(e) + _combat._radius(other):
			_strike(pid, other, num("rebote", "points") * _combat.damage_mult(pid, false), "")


## Vitória deste jogador.
func won(pid: String, e: Dictionary) -> void:
	var p: Dictionary = _combat.player(pid)
	var s := state(pid)
	if has(pid, "furia_crescente"):
		s.fury = mini(int(num("furia_crescente", "max")), s.fury + 1)
	if has(pid, "sem_freio"):
		s.haste = num("sem_freio", "seconds")
	if _count(pid, "vampirismo", "kills"):
		_mend(p, num("vampirismo", "points"))
	if p.hp <= Synergies.num("cabra_da_peste", "hp_points") and synergies.has(pid, "cabra_da_peste"):
		s.counts["cabra_da_peste"] = int(s.counts.get("cabra_da_peste", 0)) + 1
		if s.counts["cabra_da_peste"] >= int(Synergies.num("cabra_da_peste", "kills")):
			s.counts["cabra_da_peste"] = 0
			_mend(p, Synergies.num("cabra_da_peste", "points"))
	if _count(pid, "escudo_vampirico", "kills"):
		p.shield = minf(p.max_shield, p.shield + num("escudo_vampirico", "points"))
	if has(pid, "frenesi") and p.power == "":
		_combat._powers.shorten_rest(p, num("frenesi", "seconds"))
	for pair: Array in [["reciclagem", "robo_lixo"], ["cacada_selvagem", "estouro"]]:
		if p.power == pair[1] and has(pid, pair[0]):
			var more := minf(num(pair[0], "seconds"), num(pair[0], "max_s") - s.extended)
			s.extended += more
			p.power_time = RacePowers.time_of(p) + more
			p.power_left += more
	if _count(pid, "arretado", "kills"):
		s.hot = num("arretado", "seconds")
		_combat.notice(_pos(pid), "Arretado!")
		_breakfast(pid)
	if _count(pid, "buraco_negro", "kills"):
		things.append({"kind": "esfera", "owner": pid, "pos": e.pos, "left": num("buraco_negro", "seconds")})
	if _roll(pid, "explosao_cadeia"):
		_blast(pid, e.pos, "explosao_cadeia", e.def.element)
	for id: String in ["exercito_sombras", "reino_sombras"]:
		if _roll(pid, id):
			_call("sombra", pid, e.pos, id)
	_calamity(pid, p, s, e)


## Sem escudo para pagar, a Calamidade espera pronta.
func _calamity(pid: String, p: Dictionary, s: Dictionary, e: Dictionary) -> void:
	if not has(pid, "calamidade"):
		return
	var need := int(num("calamidade", "kills"))
	var price := num("calamidade", "shield_points")
	s.counts["calamidade"] = mini(need, int(s.counts.get("calamidade", 0)) + 1)
	if s.counts["calamidade"] >= need and p.shield >= price:
		s.counts["calamidade"] = 0
		p.shield -= price
		_blast(pid, e.pos, "calamidade", CALAMITY[_combat.rng.randi_range(0, CALAMITY.size() - 1)])


## Elite, subchefe ou chefe derrotado: vale para o grupo, não só para quem deu o
## último golpe.
func rank_won(rank: String) -> void:
	for pid: String in _alive():
		var p: Dictionary = _combat.player(pid)
		if rank == "elite" and has(pid, "balao_papai"):
			p.shield = float(p.max_shield)
			_combat.notice(_pos(pid), "Papai trouxe escudo!")
		if (rank == "subchefe" and has(pid, "despertar")) or (rank == "chefe" and has(pid, "oxe_voltei")):
			_combat._powers.shorten_rest(p, p.power_rest)
		if rank == "chefe" and has(pid, "oxe_voltei"):
			p.hp = float(p.max_hp)
			p.shield = float(p.max_shield)


func room_won(kind: String) -> void:
	for pid: String in _alive():
		var p: Dictionary = _combat.player(pid)
		_mend(p, _sum(pid, ["folego_renovado"], "points"))
		if kind == "elite" and has(pid, "decimo_terceiro"):
			_mend(p, num("decimo_terceiro", "points"))
			_combat.notice(_pos(pid), "Décimo terceiro!")


func dodged_hit(pid: String) -> void:
	if has(pid, "reflexo_perfeito"):
		state(pid).ready = true


## true se o Primordial entrou na frente do golpe.
func intercepts(pid: String) -> bool:
	if companion_off() or ModuleRegistry.get_module("companions").active(pid) == "" or not _take_rest(pid, "guardiao_fiel"):
		return false
	_combat.notice(_pos(pid), "O Primordial defendeu!")
	return true


## Dano de verdade, que passou das poções. `shield_before` é o escudo de antes.
func hurt(pid: String, shield_before: float) -> void:
	var p: Dictionary = _combat.player(pid)
	if has(pid, "contra_ataque"):
		_blast(pid, _pos(pid), "contra_ataque", "")
	if _take_rest(pid, "visse"):
		_combat.notice(_pos(pid), "Visse?!")
		for e: Dictionary in _near(_pos(pid), num("visse", "radius"), 99):
			_combat.push(e, pid, _pos(pid).direction_to(e.pos) * num("visse", "push"))
	if _roll(pid, "mao_de_vaca"):
		_combat.notice(_pos(pid), "+%d moedas" % give_coins(pid, num("mao_de_vaca", "coins"), false))
	if shield_before > 0.0 and p.shield <= 0.0:
		if _take_rest(pid, "escudo_emergencia"):
			p.grace = maxf(p.grace, num("escudo_emergencia", "seconds"))
			_combat.notice(_pos(pid), "Escudo de emergência!")
		if synergies.has(pid, "parede_tijolo"):
			state(pid).wall = Synergies.num("parede_tijolo", "seconds")
		if _take_rest(pid, "caranguejao"):
			_call("caranguejo", pid, _pos(pid), "caranguejao")


# --- Passo do tempo


func tick_player(pid: String, p: Dictionary, dt: float) -> void:
	var s := state(pid)
	s.haste = maxf(0.0, s.haste - dt)
	for key: String in ["hot", "wall", "breakfast", "guarded"]:
		s[key] = maxf(0.0, s[key] - dt)
	for id: String in s.rests:
		s.rests[id] = maxf(0.0, s.rests[id] - dt)
	_track_room(pid, s)
	_track_dodge(pid, s)
	if p.power == "hexu" and has(pid, "hexu_supremo") and not RacePowers.form(p).is_empty():
		s.wave += dt
		if s.wave >= num("hexu_supremo", "every_s"):
			s.wave = 0.0
			_blast(pid, _pos(pid), "hexu_supremo", "sombra")


## A Fúria Crescente zera ao entrar em outra sala. Corredor não conta.
func _track_room(pid: String, s: Dictionary) -> void:
	var dungeon := _world().map as DungeonMap
	if dungeon == null:
		return
	var cell := VillageMap.cell_of(_pos(pid))
	for i in dungeon.rooms.size():
		if dungeon.rooms[i].rect.has_point(cell):
			if i != s.room:
				s.room = i
				s.fury = 0
			return


func _track_dodge(pid: String, s: Dictionary) -> void:
	var now: bool = _world().is_dodging(pid)
	var pos := _pos(pid)
	if now and not s.dodging:
		s.trail = Vector2.INF
		var copy := num("molejo", "seconds") if has(pid, "molejo") else 0.0
		if synergies.has(pid, "ninguem_me_pega"):
			copy += Synergies.num("ninguem_me_pega", "seconds")
		if copy > 0.0:
			things = things.filter(func(t: Dictionary) -> bool: return t.kind != "copia" or t.owner != pid)
			things.append({"kind": "copia", "owner": pid, "pos": pos, "left": copy})
	elif s.dodging and not now and has(pid, "passo_fantasma"):
		var p: Dictionary = _combat.player(pid)
		p.grace = maxf(p.grace, num("passo_fantasma", "seconds"))
	s.dodging = now
	if now and has(pid, "pe_de_sabao") and s.trail.distance_to(pos) >= PUDDLE_STEP:
		s.trail = pos
		things.append({"kind": "sabao", "owner": pid, "pos": pos, "left": num("pe_de_sabao", "seconds"), "hit": {}})


## Fim do tick: o que está em campo anda, e as explosões saem.
func tick(dt: float) -> void:
	for fact: Dictionary in _news:
		_combat.events.append(fact.merged({"pos": _pos(fact.player)}))
	_news.clear()
	_tick_rain(dt)
	for t: Dictionary in things:
		t.left -= dt
		if _combat.player(t.owner).is_empty():
			t.left = -1.0
			continue
		match t.kind:
			"sombra", "caranguejo":
				_tick_helper(t, dt)
			"esfera":
				_pull(t, dt)
			"sabao":
				_slip(t)
			"banana":
				t.pos = t.from.lerp(t.to, clampf(1.0 - t.left / FALL_TIME, 0.0, 1.0))
				if t.left <= 0.0:
					_blast(t.owner, t.to, "banana_cosmica", "caos")
			"cuscuz":
				if t.left <= 0.0:
					_blast(t.owner, t.pos, "chuva_cuscuz", "luz")
	things = things.filter(func(t: Dictionary) -> bool: return t.left > 0.0)
	var now := _blasts
	_blasts = []  # o que estourar agora só espalha no próximo tick
	for b: Dictionary in now:
		_resolve(b)


func _tick_rain(dt: float) -> void:
	var group := _alive()
	if group.is_empty() or not _combat.blessings.has("chuva_cuscuz"):
		return
	_rain += dt
	if _rain < num("chuva_cuscuz", "every_s"):
		return
	var targets := _near(_pos(group[0]), 200.0, int(num("chuva_cuscuz", "amount")))
	if targets.is_empty():
		return  # espera a próxima luta
	_rain = 0.0
	_combat.notice(_pos(group[0]), "Chuva de cuscuz!")
	for pid: String in group:
		_breakfast(pid)
	for e: Dictionary in targets:
		things.append({"kind": "cuscuz", "owner": group[0], "pos": e.pos, "left": FALL_TIME})


func _call(kind: String, pid: String, pos: Vector2, id: String) -> void:
	var helpers := things.filter(func(t: Dictionary) -> bool: return HELPER_SPEED.has(t.kind))
	if helpers.size() >= MAX_HELPERS:
		return
	var time := num(id, "seconds")
	var points := num(id, "points")
	if kind == "sombra" and synergies.has(pid, "corte_das_trevas"):
		time += Synergies.num("corte_das_trevas", "seconds")
		points *= 1.0 + Synergies.num("corte_das_trevas", "damage_pct") / 100.0
	things.append({"kind": kind, "owner": pid, "pos": pos, "left": time, "beat": 0.0, "points": points})


func _breakfast(pid: String) -> void:
	if synergies.has(pid, "cafe_campeoes"):
		state(pid).breakfast = Synergies.num("cafe_campeoes", "seconds")
		_combat.notice(_pos(pid) + Vector2(0, -12), "Café da manhã!")


func _tick_helper(t: Dictionary, dt: float) -> void:
	t.beat = maxf(0.0, t.beat - dt)
	var target: String = _combat.nearest_enemy(t.pos, 140.0)
	var goal: Vector2 = _combat.enemies[target].pos if target != "" else _pos(t.owner)
	var reach: float = HELPER_REACH + (_combat._radius(_combat.enemies[target]) if target != "" else 8.0)
	var distance: float = t.pos.distance_to(goal)
	if distance > reach:
		t.pos = _world().slide(t.pos, t.pos.direction_to(goal) * minf(HELPER_SPEED[t.kind] * dt, distance - reach))
	elif target != "" and t.beat <= 0.0:
		t.beat = HELPER_BEAT
		_strike(t.owner, _combat.enemies[target], t.points * _combat.damage_mult(t.owner, false),
			"sombra" if t.kind == "sombra" else "agua")


func _pull(t: Dictionary, dt: float) -> void:
	for e: Dictionary in _near(t.pos, num("buraco_negro", "radius"), 99):
		var step := minf(num("buraco_negro", "pull") * dt * float(e.def.get("push_pct", 100)) / 100.0, t.pos.distance_to(e.pos))
		e.pos = _world().slide(e.pos, e.pos.direction_to(t.pos) * step)


## Cada poça derruba a mesma criatura uma vez só.
func _slip(t: Dictionary) -> void:
	for e: Dictionary in _standing():
		if not t.hit.has(e.id) and t.pos.distance_to(e.pos) <= num("pe_de_sabao", "radius") + _combat._radius(e):
			t.hit[e.id] = true
			_combat._set_state(e, _combat.State.STUNNED, num("pe_de_sabao", "stun_s") * float(e.def.get("stun_pct", 100)) / 100.0)


## Cópia dançante que distrai a criatura: {id, pos, distance, decoy}, ou vazio.
func decoy_for(e: Dictionary) -> Dictionary:
	for t: Dictionary in things:
		if t.kind == "copia" and t.left > 0.0:
			var distance: float = e.pos.distance_to(t.pos)
			if distance <= num("molejo", "radius") and _world().map.has_sight(e.pos, t.pos):
				return {"id": t.owner, "pos": t.pos, "distance": distance, "decoy": true}
	return {}


## Galinha foge e não ataca. Retorna true enquanto durar.
func tick_hen(e: Dictionary, foe: Dictionary, dt: float) -> bool:
	if e.hen <= 0.0:
		return false
	e.hen = maxf(0.0, e.hen - dt)
	var away: Vector2 = foe.pos.direction_to(e.pos) if not foe.is_empty() and foe.pos != e.pos else e.dir
	e.dir = away.rotated(sin(e.hen * 6.0) * 0.8)
	e.pos = _world().slide(e.pos, e.dir * HEN_SPEED * dt)
	return true


# --- Peças


## Explosão com os números da perk `id`. Sai no fim do tick.
func _blast(pid: String, pos: Vector2, id: String, element: String) -> void:
	_blasts.append({"by": pid, "pos": pos, "id": id, "element": element})


func _resolve(b: Dictionary) -> void:
	if _combat.player(b.by).is_empty():
		return
	var params: Dictionary = DataRegistry.get_def("perks", b.id).params
	_combat.events.append({"type": "drink", "pos": b.pos, "amount": 0, "crit": false, "element": b.element, "radius": float(params.radius)})
	for e: Dictionary in _near(b.pos, float(params.radius), 99):
		_strike(b.by, e, float(params.points) * _combat.damage_mult(b.by, false), b.element,
			b.pos.direction_to(e.pos) * float(params.get("push", 0)))


## Dano de perk não dispara as perks de golpe; só as de vitória.
func _strike(pid: String, e: Dictionary, raw: float, element: String, push := Vector2.ZERO) -> void:
	_combat.strike(e, pid, {"raw": raw, "crit": false, "element": element, "push": push, "stun": 0.0, "category": CATEGORY})


## Cura fixa, sem o bônus de Espírito, como a do Vale-Refeição.
func _mend(p: Dictionary, points: float) -> void:
	if not p.down:
		p.hp = minf(p.max_hp, p.hp + points)


func _standing() -> Array:
	return _combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.state != _combat.State.DEFEATED)


## Até `amount` criaturas de pé, à vista e mais próximas do ponto.
func _near(pos: Vector2, radius: float, amount: int, except := "") -> Array:
	var out := _standing().filter(func(e: Dictionary) -> bool:
		return e.id != except and pos.distance_to(e.pos) <= radius + _combat._radius(e) and _world().map.has_sight(pos, e.pos))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return pos.distance_to(a.pos) < pos.distance_to(b.pos))
	return out.slice(0, amount)


func _is_common(e: Dictionary) -> bool:
	return e.rank == "" and not e.def.get("elite", false)


func _others(pid: String) -> Array:
	return _world().player_ids().filter(func(o: String) -> bool: return o != pid and not _combat.player(o).is_empty())


func _alive() -> Array:
	return _world().player_ids().filter(func(o: String) -> bool: return not _combat.player(o).get("down", true))


func _ally_near(pid: String) -> bool:
	return _others(pid).any(func(o: String) -> bool:
		return not _combat.player(o).down and _pos(pid).distance_to(_pos(o)) <= num("irmaos_guerra", "radius"))


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
