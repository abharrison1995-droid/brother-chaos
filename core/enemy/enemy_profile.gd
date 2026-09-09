class_name EnemyProfile
extends Resource

## Phase 10 tuning only. This is not a general enemy catalogue schema.
@export var max_health: int = 110
@export var movement_speed: float = 135.0
@export var acceleration: float = 900.0
@export var detection_range: float = 420.0
@export var attack_range: float = 58.0
@export var target_switch_hysteresis: float = 42.0
@export var hit_reaction_duration: float = 0.18
@export var maximum_launches_before_resistance: int = 3
@export var respawn_delay: float = 2.0
@export var melee_attack: AttackData

## Multiplies incoming attack.knockback (not launch_force) on receive_authoritative_hit.
## Default 1.0 reproduces exact Phase 10 behaviour. This is the narrow, data-driven
## archetype-level interruption-resistance knob asked for in the Phase 11 brief —
## not a poise/posture/stagger system. It never affects Upperclaw's launch_force.
@export var knockback_resistance: float = 1.0

## Whether Attack.launch_force can vertically launch this archetype at all.
## Default true reproduces Phase 10/11 behaviour for every existing enemy.
## Jabba the Cat (Phase 13) sets this false so ordinary Upperclaw hits still
## damage/knock him back but never toss his body into the air, per his
## "large, heavy, non-launchable" identity — a defender-side capability, not
## a special-cased check against the attacker.
@export var launchable: bool = true

## Presentation only — never read by gameplay/AI code. Empty path keeps the
## Phase 10 debug-rectangle-only presentation exactly as before. When set, a
## master spritesheet (128x128 cells, standard player-style layout) drives an
## AnimatedSprite2D purely from observed gameplay state (see
## BasicMeleeEnemy._update_presentation). Row/frame-count assignment is data so
## an artist can retune it without touching gameplay code; it never influences
## timing, damage, or collision.
@export_group("Presentation")
@export var approved_sprite_id: StringName = &""
@export var sprite_sheet_path: String = ""
@export var sprite_idle_row: int = 0
@export var sprite_idle_frames: int = 8
@export var sprite_walk_row: int = 1
@export var sprite_walk_frames: int = 8
@export var sprite_attack_row: int = 2
@export var sprite_attack_frames: int = 6
@export var sprite_hurt_row: int = 3
@export var sprite_hurt_frames: int = 4
@export var sprite_dead_row: int = 4
@export var sprite_dead_frames: int = 6

