class_name ForgeGame
extends RefCounted
## Módulo 11 — minigame da forja, sem tela. Com a mesma semente e os mesmos
## toques, o resultado é sempre o mesmo: o jogador joga no aparelho dele e o
## host repete os toques para calcular a nota.
##
## Duas coisas ao mesmo tempo: segurar o fole para manter a temperatura na faixa
## e martelar uma vez por rodada, quando o marcador passa pelo meio.

enum { PRESS, RELEASE, STRIKE }

const STEP := 1.0 / 60.0
const ROUNDS := 5
const LEAD := 1.0         # aquecimento antes da primeira rodada; não vale nota
const ROUND_TIME := 2.4
const TOTAL := LEAD + ROUNDS * ROUND_TIME
const TICKS := int(TOTAL * 60.0)
const HEAT_UP := 40.0
const HEAT_DOWN := 26.0
const HALF_ZONE := 13.0
const COLD_STRIKE := 0.6  # martelar fora da temperatura vale menos
const PERFECT := 0.07     # distância do meio que ainda conta como perfeita
const MISS := 0.4
const MAX_EVENTS := 240

var tick := 0
var heat := 40.0
var blowing := false
var strikes: Array[float] = []  # acerto de cada rodada, de 0 a 1; -1 = ainda não bateu
## Toques até agora, cada um em um número: tick * 3 + tipo.
var trace: Array[int] = []

## Onde o martelo acerta em cheio, na faixa de 0 a 1.
var aim := 0.5

var _phase := 0.0
var _good_ticks := 0


func _init(forge_seed: int, target := 0.5) -> void:
	aim = target
	_phase = float(posmod(forge_seed, 1000)) / 1000.0 * TAU
	for i in ROUNDS:
		strikes.append(-1.0)


func time() -> float:
	return tick * STEP


func over() -> bool:
	return tick >= TICKS


## Rodada atual, ou -1 durante o aquecimento.
func round_index() -> int:
	return -1 if time() < LEAD else mini(ROUNDS - 1, int((time() - LEAD) / ROUND_TIME))


## Meio da faixa de temperatura, que passeia devagar.
func zone() -> float:
	return 58.0 + 16.0 * sin(time() * 0.8 + _phase)


func in_zone() -> bool:
	return absf(heat - zone()) <= HALF_ZONE


## Posição do marcador do martelo, de 0 a 1. Cada rodada é um pouco mais rápida.
func marker() -> float:
	var at := round_index()
	if at < 0:
		return 0.0
	return pingpong((time() - LEAD - at * ROUND_TIME) * (1.0 + at * 0.12) * 1.2, 1.0)


## Registra um toque do jogador neste instante.
func press(kind: int) -> void:
	if over() or trace.size() >= MAX_EVENTS:
		return
	trace.append(tick * 3 + kind)
	_apply(kind)


func _apply(kind: int) -> void:
	match kind:
		PRESS:
			blowing = true
		RELEASE:
			blowing = false
		STRIKE:
			var at := round_index()
			if at >= 0 and strikes[at] < 0.0:
				var miss := absf(marker() - aim)
				strikes[at] = clampf(1.0 - (miss - PERFECT) / (MISS - PERFECT), 0.0, 1.0) * (1.0 if in_zone() else COLD_STRIKE)


func advance() -> void:
	if over():
		return
	heat = clampf(heat + (HEAT_UP if blowing else -HEAT_DOWN) * STEP, 0.0, 100.0)
	tick += 1
	if time() >= LEAD and in_zone():
		_good_ticks += 1


## Nota de 0 a 100: metade pela temperatura, metade pelo martelo.
func score() -> float:
	var hits := 0.0
	for s in strikes:
		hits += maxf(0.0, s)
	return 50.0 * minf(1.0, _good_ticks / ((TOTAL - LEAD) * 60.0)) + 50.0 * hits / ROUNDS


## Repete os toques recebidos. Retorna a nota, ou -1 se eles não fazem sentido.
static func replay(forge_seed: int, raw: Variant, target := 0.5) -> float:
	if not raw is Array or raw.size() > MAX_EVENTS:
		return -1.0
	var game := ForgeGame.new(forge_seed, target)
	var last := 0
	for entry: Variant in raw:
		if typeof(entry) not in [TYPE_INT, TYPE_FLOAT] or int(entry) < last or int(entry) >= TICKS * 3:
			return -1.0
		last = int(entry)
		while game.tick < floori(last / 3.0):
			game.advance()
		game._apply(last % 3)
	while not game.over():
		game.advance()
	return game.score()
