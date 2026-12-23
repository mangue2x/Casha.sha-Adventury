extends Node
## ModuleRegistry (autoload) — carrega os módulos do jogo.
## Dono: Módulo 01. Para um módulo novo, adicione a linha em MANIFEST via PR.

const MANIFEST := [
	"res://scripts/core/core_module.gd",
	"res://scripts/network/network_module.gd",
	"res://scripts/character/character_module.gd",
	"res://scripts/procedural/world_module.gd",
	"res://scripts/alchemy/alchemy_module.gd",
	"res://scripts/fishing/fishing_module.gd",
	"res://scripts/shops/shops_module.gd",
	"res://scripts/forge/forge_module.gd",
	"res://scripts/combat/combat_module.gd",
	"res://scripts/companions/companions_module.gd",
	"res://scripts/quests/quests_module.gd",
	"res://scripts/pets/pets_module.gd",
	"res://scripts/arcade/arcade_module.gd",
	"res://scripts/scenery/scenery_module.gd",
	"res://scripts/transport/transport_module.gd",
	"res://scripts/bora/bora_module.gd",
	"res://scripts/bora/patrons_module.gd",
	"res://scripts/bora/rumors_module.gd",
	"res://scripts/ui/ui_module.gd",
	"res://scripts/save/save_module.gd",
]

var _modules: Dictionary = {}  # id -> GameModule
var _order: Array[String] = []
var _errors: PackedStringArray = []


func _ready() -> void:
	_load_all()
	_setup_in_order()
	EventBus.modules_ready.emit(report())


func get_module(id: String) -> GameModule:
	return _modules.get(id)


func report() -> Array:
	var out: Array = []
	for id in _order:
		out.append(_modules[id].describe())
	return out


func errors() -> PackedStringArray:
	return _errors


## Roda self_test() de todos os módulos. Retorna { id: PackedStringArray(erros) }.
func run_self_tests() -> Dictionary:
	var out := {}
	for id in _order:
		out[id] = _modules[id].self_test()
	return out


func _load_all() -> void:
	for path in MANIFEST:
		var script: Variant = load(path)
		if script == null:
			_err("Não foi possível carregar %s" % path)
			continue
		var mod: Variant = script.new()
		if not (mod is GameModule):
			_err("%s não estende GameModule" % path)
			continue
		if _modules.has(mod.id):
			_err("ID de módulo duplicado: %s" % mod.id)
			continue
		_modules[mod.id] = mod


## Ordenação topológica simples por dependências.
func _setup_in_order() -> void:
	var visiting := {}
	var done := {}
	for id in _modules:
		_visit(id, visiting, done)
	for id in _order:
		_modules[id].setup()
		EventBus.module_registered.emit(id, _modules[id].status_name())
	GameLog.info("modules", "Módulos ativos: %s" % ", ".join(PackedStringArray(_order)))


func _visit(id: String, visiting: Dictionary, done: Dictionary) -> void:
	if done.has(id):
		return
	if visiting.has(id):
		_err("Dependência circular envolvendo %s" % id)
		return
	visiting[id] = true
	for dep in _modules[id].dependencies:
		if not _modules.has(dep):
			_err("%s depende de módulo inexistente %s" % [id, dep])
			continue
		_visit(dep, visiting, done)
	visiting.erase(id)
	done[id] = true
	_order.append(id)


func _err(msg: String) -> void:
	_errors.append(msg)
	GameLog.error("modules", msg)
