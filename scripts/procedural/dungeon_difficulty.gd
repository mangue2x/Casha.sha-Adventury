class_name DungeonDifficulty
extends Resource
## Módulo 04 — uma dificuldade de masmorra. Os números ficam nos arquivos de
## data/difficulty, para balancear sem mexer em código. 1.0 é o valor normal, e o
## recurso sem id é a masmorra sem dificuldade, usada fora da entrada.

const ORDER := ["cerveja", "chicletinho", "destilado"]
const FOLDER := "res://data/difficulty/%s.tres"
const MIN_WINDUP := 0.4   # nenhum golpe avisa por menos tempo que isto

@export var id := ""
@export var title := ""
@export var grade := ""
@export_multiline var text := ""
@export var color := Color.WHITE

@export_group("Inimigos")
@export var enemy_hp := 1.0
@export var enemy_damage := 1.0
@export var enemy_speed := 1.0
@export var enemy_count := 1.0
@export var windup := 1.0
@export var boss_hp := 1.0
@export var elite_pct := 0.0
## Quantos modificadores um elite pode juntar, e quantos elites cabem numa sala.
@export var elite_mods := 1
@export var elite_max := 1
## Quantos atacam o mesmo jogador ao mesmo tempo. Zero usa balance.json.
@export var attackers := 0
## Somado à agressividade, que encurta a espera entre os golpes.
@export var aggression := 0.0
## Multiplica o tempo de reação, a coordenação e a chance de bloquear e esquivar.
@export var reaction := 1.0
@export var skill := 1.0

@export_group("Recompensas")
@export var xp := 1.0
@export var coins := 1.0
@export var materials := 1.0

var _tuned: Dictionary = {}


static func exists(mode: String) -> bool:
	return mode in ORDER


static func of(mode: String) -> DungeonDifficulty:
	return load(FOLDER % mode) if exists(mode) else DungeonDifficulty.new()


## Definição da criatura já com os números desta dificuldade. A original não muda.
func tune(def: Dictionary) -> Dictionary:
	if id == "":
		return def
	if not _tuned.has(def.id):
		_tuned[def.id] = _tune(def.duplicate(true))
	return _tuned[def.id]


func hp_mult(def: Dictionary) -> float:
	return boss_hp if def.behavior == "chefe" else enemy_hp


func _tune(def: Dictionary) -> Dictionary:
	def.damage = float(def.damage) * enemy_damage
	def.speed = float(def.speed) * enemy_speed
	def.windup = _warning(def.windup)
	if not def.has("ai"):  # nos humanoides, a agressividade já encurta a espera
		def.cooldown = float(def.cooldown) * (1.0 - aggression)
	for m: Dictionary in def.get("moves", []):
		for key: String in ["windup", "delay"]:
			if m.has(key):
				m[key] = _warning(m[key])
	if def.has("ai"):
		def.ai.aggression = clampf(float(def.ai.aggression) + aggression, 0.0, 1.0)
		def.ai.reaction = float(def.ai.reaction) * reaction
		def.ai.coordination = clampf(float(def.ai.coordination) * skill, 0.0, 1.0)
		for key: String in ["dodge_pct", "block_pct"]:
			def.ai[key] = minf(60.0, float(def.ai[key]) * skill)
	return def


## O aviso muda com a dificuldade, mas nunca fica curto demais para reagir.
func _warning(seconds: float) -> float:
	return maxf(minf(MIN_WINDUP, seconds), seconds * windup)


## Linhas da consulta: [nome, valor].
func modifiers() -> Array:
	return [["Vida dos inimigos", _pct(enemy_hp)], ["Dano dos inimigos", _pct(enemy_damage)],
		["Velocidade", _pct(enemy_speed)], ["Quantidade", _pct(enemy_count)], ["Tempo de aviso", _pct(windup)],
		["Vida dos chefes", _pct(boss_hp)], ["Chance de elite", "%d%%" % roundi(elite_pct)], ["Atacam juntos", "até %d" % attackers]]


func rewards() -> Array:
	return [["XP", _pct(xp)], ["Moedas", _pct(coins)], ["Materiais", _pct(materials)]]


static func _pct(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)
