class_name CurveTask
extends RefCounted
## Módulo 08 — a espada torta de O Robô Que Só Dá Ré: o minigame da forja, só que o
## golpe certo pega fora do meio.

const AIM := 0.8
const GOOD := 45.0  # nota a partir da qual a lâmina encaixa no câmbio


static func seed_of(player_id: String) -> int:
	return posmod(hash("curva|" + player_id), 100000)


## Nota dos toques repetidos pelo host, ou -1 se eles não fazem sentido.
static func score(player_id: String, trace: Variant) -> float:
	return ForgeGame.replay(seed_of(player_id), trace, AIM)
