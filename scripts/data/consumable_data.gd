class_name ConsumableData
extends Resource
## Data-driven specification for healing consumables (Cigarettes, Vodka, etc.).

@export var id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE
@export var display_name: String = "Consumable"
@export var short_name: String = "ITEM"
@export var heal_amount: float = 25.0
@export var use_duration: float = 1.5
@export var move_speed_multiplier: float = 0.8
@export var sound_key: String = "cigarette"
@export var pickup_color: Color = Color(0.85, 0.35, 0.25)
@export var description: String = ""
