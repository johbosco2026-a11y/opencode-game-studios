class_name HurtBox
extends Area3D

## Receives damage from a [HitBox] and tracks the owner's health.
##
## Attach as a child of anything damageable. A [HitBox] detects this area when
## their collision masks overlap, then calls [method take_damage]. Connect to
## [signal hurt] for hit feedback and [signal died] for death handling.
##
## Health values live in [member max_health], which is exported so designers can
## retune in the inspector. Combat tuning that applies to a whole weapon class
## belongs in a [GunConfig] resource instead.

## Emitted after health is reduced, with the amount actually lost.
signal hurt(amount: int)

## Emitted once when health reaches zero. Not emitted again until [method revive].
signal died

## Health lost per hit while [member invulnerability_time] is zero.
@export var max_health: int = 100

## Current health. Read-only from outside; change it with [method take_damage],
## [method heal] or [method revive].
##
## Seeded to [member max_health] in [method _init] and again in [method _ready],
## because exported values are only final once properties are loaded. A box built
## in code that sets [member max_health] after construction must call
## [method _ready] or [method revive] to pick the new maximum up.
var health: int

## Seconds of immunity after taking a hit. Stops a burst of simultaneous
## [HitBox]es from draining all health in a single frame. Zero disables i-frames.
@export_range(0.0, 2.0, 0.05) var invulnerability_time: float = 0.5

## True while [member invulnerability_time] is blocking incoming damage.
var is_invulnerable: bool = false

## Optional [DamageIndicator] used to float damage numbers. Assigned in the
## inspector; unresolved without one, damage still applies.
@export var damage_indicator_path: NodePath

var _invulnerability_remaining: float = 0.0
var _damage_indicator: DamageIndicator


func _init() -> void:
	# Seeded here so a box built in code (and used outside a tree, as the tests
	# do) starts alive rather than at zero health. max_health cannot have been
	# changed yet at _init time, so _ready re-seeds from the exported value.
	health = max_health


func _ready() -> void:
	# max_health is only final once the node's properties are loaded, so this
	# overrides the _init seed with the value the scene actually asked for.
	health = max_health

	if not damage_indicator_path.is_empty():
		_damage_indicator = get_node_or_null(damage_indicator_path) as DamageIndicator


func _physics_process(delta: float) -> void:
	if not is_invulnerable:
		return

	_invulnerability_remaining -= delta
	if _invulnerability_remaining <= 0.0:
		_invulnerability_remaining = 0.0
		is_invulnerable = false


## Applies [param amount] damage, clamped so health never goes below zero.
##
## Ignored while [member is_invulnerable] is true, and ignored once dead, so a
## lingering [HitBox] cannot re-fire [signal died].
func take_damage(amount: int) -> void:
	if is_invulnerable or health <= 0 or amount <= 0:
		return

	var applied: int = mini(amount, health)
	health -= applied
	is_invulnerable = invulnerability_time > 0.0
	_invulnerability_remaining = invulnerability_time

	if _damage_indicator != null:
		_damage_indicator.create_indicator_label(-applied)

	hurt.emit(applied)

	if health <= 0:
		died.emit()


## Restores [param amount] health, clamped to [member max_health].
func heal(amount: int) -> void:
	if amount <= 0:
		return
	health = mini(health + amount, max_health)


## Restores full health and clears i-frames. Call on respawn.
func revive() -> void:
	health = max_health
	is_invulnerable = false
	_invulnerability_remaining = 0.0
