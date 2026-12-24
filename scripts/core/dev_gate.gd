class_name DevGate
extends RefCounted
## Porta do painel de teste (docs/design/PAINEL_DEV.md). O código dele fica em
## res://scripts/dev, que os pacotes públicos não levam. São duas travas: a pasta
## precisa existir, e o jogo precisa vir do editor ou de um pacote com o recurso
## "casha_dev". Sem as duas, não há atalho, gesto nem comando.

const FEATURE := "casha_dev"
const SESSION := "res://scripts/dev/dev_session.gd"
const OVERLAY := "res://scripts/dev/dev_overlay.gd"

## Só para testes: faz o papel de um pacote público.
static var sealed := false


static func allowed() -> bool:
	return not sealed and (OS.has_feature("editor") or OS.has_feature(FEATURE)) \
		and ResourceLoader.exists(SESSION) and ResourceLoader.exists(OVERLAY)


## Comandos do painel, ou null na versão pública.
static func session(combat: GameModule) -> RefCounted:
	return (load(SESSION) as GDScript).new(combat) if allowed() else null


## Atalho, gesto e marca no chão, na cena de exploração.
static func attach(scene: Node) -> void:
	if allowed():
		var overlay: Node = (load(OVERLAY) as GDScript).new()
		overlay.set("scene", scene)
		scene.add_child(overlay)
