class_name EnemyProjectile
extends Node2D

## Smallest clean host-authoritative projectile foundation for Phase 11's
## Ranged Street Cat. No homing, ricochet, elemental variants, status effects,
## or pooling — one straight-line travel, one hit, then destruction. Host owns
## spawn, movement gameplay state, collision/hit resolution, damage, and
## destruction; clients receive the same spawn parameters once and simulate
## the same deterministic straight-line path purely for presentation, which is
## why no per-frame position RPC exists here.
signal expired
## Emitted synchronously right before queue_free() regardless of destruction
## cause (expiry, hit, or an owning enemy's reset). queue_free() itself is
## deferred, so tests that need to observe "this projectile is going away"
## within the same frame should use this rather than polling the parent's
## child list.
signal destroyed

## Presentation only — empty path keeps the placeholder Visual polygon.
@export var sprite_sheet_path: String = ""
@export var approved_sprite_id: StringName = &""
@export var sprite_row: int = 0
@export var sprite_frame_count: int = 1

@onready var hitbox: HitboxComponent = $Hitbox
@onready var _visual: Polygon2D = get_node_or_null("Visual") as Polygon2D
@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

var velocity: Vector2 = Vector2.ZERO
var facing: float = 1.0
var _attack: AttackData
var _lifespan_remaining: float = 0.0
var _spent: bool = false


func configure(damage: float, knockback: Vector2, hitbox_size: Vector2, new_velocity: Vector2, lifespan: float, activation_id: int) -> void:
	velocity = new_velocity
	facing = signf(velocity.x) if not is_zero_approx(velocity.x) else 1.0
	_lifespan_remaining = lifespan
	_attack = AttackData.new()
	_attack.attack_id = &"enemy_projectile"
	_attack.damage = damage
	_attack.knockback = knockback
	_attack.hitbox_size = hitbox_size
	_attack.hitbox_offset = Vector2.ZERO
	hitbox.configure(self, &"enemies")
	hitbox.activate(_attack, facing, activation_id)
	if _sprite != null and _sprite.sprite_frames != null:
		_sprite.flip_h = facing < 0.0


func _ready() -> void:
	set_multiplayer_authority(NetworkConstants.HOST_PEER_ID)
	hitbox.hit_confirmed.connect(_on_hit_confirmed)
	if _sprite != null and (not approved_sprite_id.is_empty() or not sprite_sheet_path.is_empty()):
		_sprite.sprite_frames = ApprovedSpriteLibrary.frames(approved_sprite_id) if not approved_sprite_id.is_empty() else EnemySpriteSetup.build_single(sprite_sheet_path, sprite_row, sprite_frame_count, 12.0, true)
		_sprite.play("default")
		if _visual != null:
			_visual.visible = false


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	if not multiplayer.is_server():
		return
	_lifespan_remaining -= delta
	hitbox.scan()
	if _lifespan_remaining <= 0.0 and not _spent:
		_spent = true
		expired.emit()
		_destroy.rpc()


func _on_hit_confirmed(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	if not multiplayer.is_server() or _spent:
		return
	_spent = true
	if CombatResultBridge.resolve_enemy_attack_hit(hurtbox, attack, facing_direction):
		var player := hurtbox.combat_owner as PrototypePlayer
		if player != null:
			print("[ENEMY] Projectile hit resolved: name=%s target=%d hp=%d" % [name, player.peer_id, player.health.current_health])
	_destroy.rpc()


@rpc("authority", "call_local", "reliable")
func _destroy() -> void:
	# queue_free() defers the actual removal to end-of-frame, so a caller
	# (e.g. an owning enemy's reset) that destroys this projectile mid-frame
	# cannot rely on the node being gone yet: without this, a same-frame
	# hitbox.scan() from this node's own not-yet-flushed _physics_process
	# could still confirm a hit and deal damage after the projectile was
	# supposed to be invalidated. _spent gates that re-entry and
	# deactivate() stops the hitbox from monitoring at all.
	_spent = true
	hitbox.deactivate()
	destroyed.emit()
	queue_free()
