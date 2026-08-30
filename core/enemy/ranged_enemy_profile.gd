class_name RangedEnemyProfile
extends EnemyProfile

## Extends the shared EnemyProfile schema with the small amount of additional
## data the Ranged Street Cat's spacing/projectile behaviour needs. Nothing
## here duplicates EnemyProfile's fields.
@export_group("Ranged")
@export var preferred_range_min: float = 180.0
@export var preferred_range_max: float = 320.0
@export var ranged_attack: AttackData
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 420.0
@export var projectile_lifespan: float = 1.6
