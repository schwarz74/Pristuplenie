class_name GameConfig
extends RefCounted
## Global constants, enums, and gameplay tuning values for Pristuplenie.
## Keep shared identifiers here so new weapons, consumables, maps, or modes
## can be added in one place without magic strings scattered through the project.

enum GameMode {
	FREE_FOR_ALL,
	TEAM_DEATHMATCH,
}

enum Team {
	NONE,
	GOPNIKS,
	COPS,
}

enum WeaponId {
	BUTTERFLY_KNIFE,
	POLICE_BATON,
	M9_BERETTA,
	AK47,
	SAWED_OFF,
	MOSIN,
}

enum ConsumableId {
	CIGARETTE,
	VODKA,
}

# Physics collision layers (bitmasks)
const LAYER_WORLD: int = 1 << 0       # Layer 1: Walls, floors, props
const LAYER_COMBATANT: int = 1 << 1   # Layer 2: Player & Bot CharacterBody3D
const LAYER_PICKUP: int = 1 << 2      # Layer 3: Weapon & Consumable pickups

# Player & combatant baseline constants
const MAX_PLAYERS: int = 8
const MAX_HEALTH: float = 100.0
const FFA_RESPAWN_TIME: float = 10.0
const FFA_MATCH_DURATION: float = 180.0   # 3 minutes
const TDM_ROUND_DURATION: float = 120.0   # 2 minutes per round
const TDM_ROUNDS_TO_WIN: int = 3          # Best of 5 rounds
const TDM_ROUND_END_DELAY: float = 4.0

# Pickup respawn intervals (seconds)
const WEAPON_PICKUP_RESPAWN_MIN: float = 14.0
const WEAPON_PICKUP_RESPAWN_MAX: float = 22.0
const CONSUMABLE_PICKUP_RESPAWN_MIN: float = 16.0
const CONSUMABLE_PICKUP_RESPAWN_MAX: float = 26.0

# Inventory caps for consumables
const MAX_CIGARETTES: int = 2
const MAX_VODKA: int = 1

# Movement tuning (quick-paced retro FPS feel)
const WALK_SPEED: float = 6.8
const SPRINT_SPEED: float = 9.2
const CROUCH_SPEED: float = 3.8
const JUMP_VELOCITY: float = 5.4
const GRAVITY: float = 16.0
const STAND_EYE_HEIGHT: float = 1.58
const CROUCH_EYE_HEIGHT: float = 1.02

# Authentic Russian nicknames for bots
const GOPNIK_NAMES: Array[String] = [
	"Sanya_99",
	"Dimon_Adidas",
	"Vovan_Semki",
	"Kolyan_Cheeki",
	"Slavik_Dvor",
	"Pasha_Zhiguli",
	"Tolyan_Breeki",
	"Zheka_Track",
]

const COP_NAMES: Array[String] = [
	"Sgt. Petrov",
	"Lt. Volkov",
	"Ofc. Sokolov",
	"Cpt. Morozov",
	"Sgt. Orlov",
	"Ofc. Lebedev",
	"Lt. Kozlov",
	"Sgt. Smirnov",
]

static func team_display_name(team: Team) -> String:
	match team:
		Team.GOPNIKS:
			return "GOPNIKS"
		Team.COPS:
			return "RUSSIAN COPS"
		_:
			return "FREE FOR ALL"

static func team_color(team: Team) -> Color:
	match team:
		Team.GOPNIKS:
			return Color(0.95, 0.58, 0.18)
		Team.COPS:
			return Color(0.28, 0.58, 0.96)
		_:
			return Color(0.88, 0.85, 0.72)

static func mode_display_name(mode: GameMode) -> String:
	match mode:
		GameMode.FREE_FOR_ALL:
			return "FREE FOR ALL"
		GameMode.TEAM_DEATHMATCH:
			return "TEAM DEATHMATCH"
		_:
			return "UNKNOWN"
