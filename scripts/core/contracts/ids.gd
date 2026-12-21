class_name Ids
extends RefCounted
## IDs estáveis. Dono: Módulo 01. (GDD §10: "Usar IDs estáveis".)
##
## Dois tipos:
## 1. ID de DEFINIÇÃO (dados de design): snake_case ASCII, ex. "julius",
##    "ardor", "elixir_do_sapao". Nunca muda depois de publicado.
## 2. ID de INSTÂNCIA (gerado em jogo): "<prefixo>_<16 hex>", ex.
##    "plr_9f2c...". Prefixos oficiais abaixo.

const PREFIX_PLAYER := "plr"
const PREFIX_CAMPAIGN := "cmp"
const PREFIX_ITEM := "itm"
const PREFIX_COMPANION := "cmn"
const PREFIX_ENTITY := "ent"
const PREFIX_EVENT := "evt"

const PREFIXES := [PREFIX_PLAYER, PREFIX_CAMPAIGN, PREFIX_ITEM, PREFIX_COMPANION, PREFIX_ENTITY, PREFIX_EVENT]

static var _def_regex: RegEx
static var _inst_regex: RegEx


## Gera um ID de instância aleatório criptograficamente forte (offline).
static func new_id(prefix: String) -> String:
	assert(prefix in PREFIXES, "Prefixo de ID desconhecido: %s" % prefix)
	var bytes := Crypto.new().generate_random_bytes(8)
	return "%s_%s" % [prefix, bytes.hex_encode()]


static func is_instance_id(id: String, prefix: String = "") -> bool:
	if _inst_regex == null:
		_inst_regex = RegEx.create_from_string("^([a-z]{3})_[0-9a-f]{16}$")
	var m := _inst_regex.search(id)
	if m == null:
		return false
	if prefix != "":
		return m.get_string(1) == prefix
	return m.get_string(1) in PREFIXES


static func is_def_id(id: String) -> bool:
	if _def_regex == null:
		_def_regex = RegEx.create_from_string("^[a-z][a-z0-9_]{1,63}$")
	return _def_regex.search(id) != null
