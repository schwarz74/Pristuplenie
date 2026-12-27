class_name WeaponData
extends Resource
## Data-driven specification for a weapon in Pristuplenie.
## Add new weapons by registering another WeaponData instance in GameState.

@export var id: GameConfig.WeaponId = GameConfig.WeaponId.BUTTERFLY_KNIFE
@export var display_name: String = "Weapon"
@export var short_name: String = "WPN"
@export var is_melee: bool = false
@export var is_automatic: bool = false

# Damage & ballistics
@export var damage: float = 25.0
@export var headshot_multiplier: float = 1.6
@export var pellets: int = 1
@export var spread_deg: float = 1.0
@export var max_range: float = 80.0

# Handling & cadence
@export var fire_interval: float = 0.2
@export var reload_time: float = 1.5
@export var recoil_pitch: float = 1.2
@export var recoil_kick: float = 0.08

# Limited pickup ammo (ignored for melee weapons)
@export var mag_size: int = 15
@export var pickup_total_ammo: int = 15
@export var max_total_ammo: int = 60

# Aim / Zoom camera FOV (base hip-fire FOV is 82 deg)
@export var zoom_fov: float = 58.0

# Visual & audio hooks
@export var sound_key: String = "pistol"
@export var pickup_color: Color = Color(0.85, 0.75, 0.35)
@export var tracer_color: Color = Color(1.0, 0.9, 0.55)
@export var bot_preferred_range: float = 16.0
