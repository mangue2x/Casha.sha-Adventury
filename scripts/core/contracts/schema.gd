class_name Schema
extends RefCounted
## Versões e formatos oficiais dos contratos de dados. Dono: Módulo 01.
## Qualquer mudança incompatível em um formato salvo ou trafegado em rede
## EXIGE incrementar a versão correspondente e registrar migração
## (ver docs/CONTRACTS.md e scripts/save/save_migrations.gd).

## Versão do jogo exibida ao jogador e checada no lobby.
const GAME_VERSION := "0.296.0"
## Versão do formato dos saves (envelope + conteúdo).
const SAVE_SCHEMA_VERSION := 4
## Versão do gerador procedural (Módulo 04). Seeds só reproduzem o mesmo mundo
## com a mesma versão do gerador.
const GENERATOR_VERSION := 4
## Mantém o sorteio existente quando só as regras de ocupação mudam.
const WORLD_SEED_SALT := 3
## Versão do protocolo de rede (Módulo 02). Host recusa clientes divergentes.
const PROTOCOL_VERSION := 136
## Versão dos arquivos em data/*.json.
const DATA_SCHEMA_VERSION := 1

## Tipos de save.
const KIND_PROFILE := "profile"
const KIND_PLAYER := "player"
const KIND_CAMPAIGN := "campaign"

## Caminhos de persistência (sempre em user://, nunca em res://).
const PROFILE_PATH := "user://profile.json"
const CAMPAIGNS_DIR := "user://campaigns"


static func campaign_dir(campaign_id: String) -> String:
	return "%s/%s" % [CAMPAIGNS_DIR, campaign_id]


static func campaign_path(campaign_id: String) -> String:
	return "%s/campaign.json" % campaign_dir(campaign_id)


static func player_path(campaign_id: String, player_id: String) -> String:
	return "%s/players/%s.json" % [campaign_dir(campaign_id), player_id]


## Perfil local do dispositivo: guarda o ID estável do jogador.
static func new_profile(player_id: String) -> Dictionary:
	return {
		"player_id": player_id,
		"display_name": "",
		# Módulo 03 — personagens fixos liberados para aventuras novas (roster.gd).
		"characters": [],
		"settings": {
			"music_volume": 0.8,
			"sfx_volume": 0.8,
			"text_scale": 1.0,
			"muted": false,
		},
	}


## Save INDIVIDUAL do jogador por campanha (GDD §9). Cada seção pertence a um
## módulo; o módulo dono preenche e valida os campos da sua seção.
static func new_player_save(campaign_id: String, player_id: String) -> Dictionary:
	return {
		"campaign_id": campaign_id,
		"player_id": player_id,
		# Módulo 03 — identidade permanente (gravada uma única vez).
		"identity": {},
		# Módulo 03 — XP, nível, atributos, maestria.
		"progression": {"level": 1, "xp": 0, "attributes": {}, "mastery": {}},
		# Módulo 03 — recompensas das missões pessoais (scripts/character/unlocks.gd).
		"unlocks": Unlocks.blank(),
		# Módulo 05 — itens como INSTÂNCIAS (instance_id + def_id + estado).
		# Módulo 11 — weapons: uma instância por arma; equipment.weapons aponta para elas.
		# stored: as armas guardadas no baú.
		# armor: uma instância por peça de armadura; equipment.armor aponta para elas por espaço.
		"inventory": {"items": [], "shortcuts": [], "weapons": [], "stored": [], "armor": []},
		"equipment": {},
		"grimoire": {"recipes": []},
		"active_effects": [],
		# Módulo 07 — Primordiais.
		"companions": {"active": "", "reserve": [], "sanctuary": []},
		# Módulo 07 — pets, na vaga própria. Fichas antigas ganham ao adotar o primeiro.
		"pets": {"active": "", "team": [], "owned": {}},
		# Módulo 08 — arcade: recordes, medalhas, título usado e decorações guardadas.
		"arcade": {"records": {}, "medals": {}, "title": "", "hidden": []},
		# Módulo 04 — coisas escondidas que o personagem já achou.
		"secrets": [],
		# Módulo 08 — diário pessoal / Livro de Memórias.
		"journal": {"biography": "", "memories": [], "decisions": []},
		# Módulo 04 / 10 — último ponto seguro.
		"location": {"region_id": "", "position": [0, 0], "checkpoint_id": ""},
	}


## Save COLETIVO da campanha (GDD §9). O host é a fonte oficial.
static func new_campaign_save(campaign_id: String, world_seed: int, host_player_id: String) -> Dictionary:
	return {
		"campaign_id": campaign_id,
		"seed": world_seed,
		"generator_version": GENERATOR_VERSION,
		"chapter": "o_despertar",
		"difficulty": "normal",
		"host_player_id": host_player_id,
		"participants": [host_player_id],
		# Módulo 04 — regiões descobertas e alterações persistidas do mundo.
		"regions": {},
		"world_changes": {},
		# Módulo 08 — quests coletivas, chefes e eventos.
		"quests": {},
		"bosses": {},
		"events": [],
		"checkpoint": {"id": "", "at_unix": 0},
	}
