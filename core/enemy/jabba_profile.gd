class_name JabbaProfile
extends EnemyProfile

## Phase 13 miniboss tuning only. Jabba is not "TankCat HP*5" — this resource
## carries a distinct, authored multi-attack vocabulary rather than a single
## melee_attack. base EnemyProfile.melee_attack is left unused by Jabba.

@export_group("Jabba Attacks")
@export var swat_attack: AttackData
@export var slam_attack: AttackData
@export var charge_attack: AttackData
## Optional 5th damaging move. Leave null unless supported art justifies it —
## the brief explicitly forbids inventing one merely to raise the move count.
@export var fourth_attack: AttackData

@export_group("Jabba Sprite Rows")
## Jabba's supplied sprite set has two distinct attack rows (Slam, Charge)
## rather than the single generic "attack" row base EnemyProfile/
## EnemySpriteSetup assumes for a one-attack standard enemy, so those two
## rows are declared here instead. Base EnemyProfile's sprite_idle_row/
## sprite_walk_row/sprite_hurt_row/sprite_dead_row fields are reused as-is
## for Jabba's idle/walk/hurt/defeat rows.
@export var sprite_slam_row: int = -1
@export var sprite_slam_frames: int = 0
@export var sprite_charge_row: int = -1
@export var sprite_charge_frames: int = 0

@export_group("Attack Selection")
## Player must be at or below this distance for Swat to be selectable.
@export var swat_range: float = 130.0
## Player must be at or below this distance (and above swat_range) for Slam
## to be selectable — a wide mid-range punish.
@export var slam_range: float = 260.0
## Player must be at or above this distance for Charge to be selectable.
@export var charge_min_range: float = 240.0
## Minimum time between two damaging attack activations.
@export var attack_cooldown: float = 0.6
## Duration of the non-damaging Reposition/Turn behaviour.
@export var reposition_duration: float = 0.5
## Horizontal speed applied while Reposition is stepping back.
@export var reposition_speed: float = 70.0
## Horizontal speed while Charge is committed (ACTIVE phase), independent of
## profile.movement_speed and never re-aimed once locked in.
@export var charge_speed: float = 320.0
