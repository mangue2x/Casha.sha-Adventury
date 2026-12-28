extends Node
## EventBus (autoload) — sinais globais para comunicação desacoplada entre módulos.
## Dono: Módulo 01. Para adicionar um sinal, abra PR para develop citando o módulo
## emissor e os ouvintes. Nunca emita sinais de outro módulo "por conveniência".
##
## Regra: sinais descrevem FATOS já validados pelo host (passado), não pedidos.
## Pedidos de jogadores passam por GameSession.submit_intent().

# --- Sessão / rede (emissor: GameSession / Módulo 02)
signal session_mode_changed(mode: int)
signal player_joined(player_id: String)
signal player_left(player_id: String)

# --- Intenções (emissor: GameSession)
signal intent_applied(intent: Dictionary, result: Dictionary)
signal intent_rejected(intent: Dictionary, reason: String)

# --- Módulos (emissor: ModuleRegistry)
signal module_registered(module_id: String, status: String)
signal modules_ready(report: Array)

# --- Save (emissor: SaveManager / Módulo 10)
signal save_completed(kind: String, path: String)
signal save_failed(kind: String, path: String, error: String)
signal save_recovered(kind: String, path: String, source: String)

# --- Mundo (emissor: Módulo 04)
signal region_entered(player_id: String, region_id: String)

# --- Personagem (emissor: Módulo 03)
signal character_created(player_id: String)
signal player_leveled_up(player_id: String, level: int)
signal skills_changed(player_id: String)
## Módulo 03: recompensas das missões pessoais (scripts/character/unlocks.gd).
signal unlock_granted(player_id: String, lineage_id: String, step: String)
signal character_met(player_id: String, lineage_id: String)

# --- Alquimia / inventário (emissor: Módulo 05)
signal inventory_changed(player_id: String)
signal effect_started(player_id: String, effect_id: String, duration_s: float)
signal effect_expired(player_id: String, effect_id: String)

# --- Pesca (emissor: Módulo 04)
signal fish_caught(player_id: String, fish_id: String)

# --- Combate (emissor: Módulo 06)
signal entity_damaged(target_id: String, amount: int, element: String)
signal entity_defeated(target_id: String, by_player_id: String)
signal player_defeated(player_id: String)
signal expedition_completed(player_id: String, expedition_id: String)

## Nota da expedição, de "D" a "S". Quem calcula a nota emite, no host, uma vez
## por jogador; a ferraria entrega o material do chefe e as missões contam.
signal expedition_ranked(player_id: String, expedition_id: String, rank: String)

# --- Ferraria (emissor: Módulo 11)
signal weapon_forged(player_id: String, weapon: Dictionary)
signal forge_used(player_id: String)

# --- Primordiais (emissor: Módulo 07)
signal companion_bonded(player_id: String, species_id: String)
signal pet_adopted(player_id: String, species_id: String)

# --- Quests / narrativa (emissor: Módulo 08)
signal quest_updated(quest_id: String, state: String)
signal memory_recorded(event_id: String)
signal quest_rewarded(player_id: String, reward: Dictionary)

# --- UI (qualquer módulo pode pedir um aviso curto; UI do Módulo 09 exibe)
signal toast_requested(text: String)
