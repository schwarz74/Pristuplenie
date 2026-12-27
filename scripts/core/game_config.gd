class_name GameConfig
extends RefCounted
## Global constants, enums, and default gameplay tuning values for Pristuplenie.
## Runtime match-tunable defaults live here and are exposed in GameState so
## players can customize them from the Main Menu Gameplay Settings tab.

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
	MP38,
	AK47,
	SAWED_OFF,
	MOSIN,
}

enum ConsumableId {
	CIGARETTE,
	VODKA,
}

enum BotDifficulty {
	EASY,
	NORMAL,
}

# Physics collision layers (bitmasks)
const LAYER_WORLD: int = 1 << 0       # Layer 1: Walls, floors, props
const LAYER_COMBATANT: int = 1 << 1   # Layer 2: Player & Bot CharacterBody3D
const LAYER_PICKUP: int = 1 << 2      # Layer 3: Weapon & Consumable pickups

# LAN networking constants
const DEFAULT_LAN_PORT: int = 7777
const LAN_DISCOVERY_PORT: int = 7778
const LAN_MAGIC_HEADER: String = "PRISTUPLENIE_LAN_V1"

# Default match & player tuning (overridable via Main Menu -> Gameplay Settings)
const MAX_PLAYERS: int = 8
const DEFAULT_BOT_COUNT: int = MAX_PLAYERS - 1 # 7 bots + 1 local player = 8 default
const MIN_BOT_COUNT: int = 0
const MAX_BOT_COUNT: int = 23
const MAX_HEALTH: float = 100.0
const FFA_RESPAWN_TIME: float = 10.0
const FFA_MATCH_DURATION: float = 180.0   # 3 minutes
const TDM_ROUND_DURATION: float = 120.0   # 2 minutes per round
const TDM_ROUNDS_TO_WIN: int = 3          # Best of 5 rounds
const TDM_ROUND_END_DELAY: float = 4.0

# Decreased default pickup spawn rates (longer respawn & sparser initial density)
const WEAPON_RESPAWN_BASE: float = 28.0       # ~22s - 34s
const CONSUMABLE_RESPAWN_BASE: float = 34.0   # ~27s - 41s
const PICKUP_SPAWN_DENSITY: float = 0.70      # 70% of map points start active
const AMMO_MULTIPLIER: float = 1.0
const DEFAULT_BOT_DIFFICULTY: BotDifficulty = BotDifficulty.NORMAL

enum DisplayMode {
	WINDOWED,
	BORDERLESS_WINDOWED,
	FULLSCREEN,
}

# Supported video resolutions for Video Settings dropdown
const VIDEO_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(640, 480),
	Vector2i(800, 600),
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

# Inventory cap: player holds at most ONE consumable (either Cigarette OR Vodka)
const MAX_HELD_CONSUMABLES: int = 1

# Movement tuning (quick-paced retro FPS feel + Counter-Strike style bunnyhop)
const WALK_SPEED: float = 6.8
const SPRINT_SPEED: float = 9.2
const CROUCH_SPEED: float = 3.8
const JUMP_VELOCITY: float = 5.6
const GRAVITY: float = 16.0
const GROUND_ACCEL: float = 11.5
const GROUND_FRICTION: float = 5.8
const GROUND_STOP_SPEED: float = 2.6
const BHOP_AIR_ACCEL: float = 72.0
const BHOP_AIR_SPEED_CAP: float = 1.65
const BHOP_MAX_SPEED: float = 16.8
const BHOP_JUMP_BUFFER: float = 0.12
const BHOP_LAND_GRACE: float = 0.08
const STAND_EYE_HEIGHT: float = 1.58
const CROUCH_EYE_HEIGHT: float = 1.02
const MAX_STEP_HEIGHT: float = 0.36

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
	"Misha_Lada",
	"Kostya_Podyezd",
	"Leha_Kvass",
	"Gena_Khrushch",
	"Borya_Balisong",
	"Vitya_Kiosk",
	"Roma_Garazh",
	"Artyom_Dvor",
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
	"Ofc. Kuznetsov",
	"Sgt. Popov",
	"Lt. Novikov",
	"Cpt. Fedorov",
	"Ofc. Pavlov",
	"Sgt. Stepanov",
	"Lt. Nikolaev",
	"Ofc. Egorov",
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

static func bot_difficulty_display_name(diff: BotDifficulty) -> String:
	match diff:
		BotDifficulty.EASY:
			return "EASY"
		_:
			return "NORMAL"
