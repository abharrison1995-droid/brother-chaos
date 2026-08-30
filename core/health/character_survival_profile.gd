class_name CharacterSurvivalProfile
extends Resource

## Prototype-only survival tuning. These are intentionally not final canon.
@export_category("Health")
@export var max_health: int = 100

@export_category("Downed")
@export var crawl_speed: float = 80.0
@export var knockback_lock_duration: float = 0.22
