class_name Crest
extends RefCounted
## Módulo 09 — brasões das famílias, desenhados por tools/sprites/brasoes.gd em
## três tamanhos: 16 (listas e telas de jogo), 32 (fichas) e 64 (ritual).

const SIZES := [16, 32, 64]


static func of(family: String, side: int) -> Texture2D:
	var path := "res://assets/ui/brasoes/%d/%s.png" % [side, family]
	return load(path) if ResourceLoader.exists(path) else null
