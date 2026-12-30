class_name Weapon
extends Node3D

## Data-driven weapon: fires a [GunConfig] at a [HitBox], tracks the magazine,
## and reloads.
##
## All tuning lives in [member config]. The node holds no hardcoded weapon
## numbers, so a new gun is a new [code].tres[/code] file rather than new code.
##
## [codeblock]
## Weapon
##  |- HitBox        (Area3D, reads damage from config)
##  |- Muzzle        (Marker3D, spawns the projectile)
##  |- Sound         (AudioStreamPlayer)
##  |- ReloadTimer   (Timer)
## [/codeblock]

## Emitted on every shot, with the muzzle [Marker3D] so the caller can spawn
## effects.
signal fired(muzzle: Node3D)

## Emitted when a reload starts.
signal reload_started(duration: float)

## Emitted when a reload finishes and rounds are back in the magazine.
signal reload_finished

## Emitted when a shot is refused. [param reason] is one of
## [code]"reloading"[/code], [code]"empty"[/code], [code]"cooldown"[/code].
signal fire_blocked(reason: String)

## The weapon's tuning. Required.
@export var config: GunConfig

## Optional [HitBox] that reads [member GunConfig.damage]. When absent, this node
## damages overlapping HurtBoxes directly using [member GunConfig.damage].
@export var hit_box_path: NodePath

## Projectile scene. Falls back to [member GunConfig.bullet_scene]; if neither is
## set the weapon hitscan, damaging anything inside [member range].
@export var bullet_scene_override: PackedScene

## Scene spawned at the muzzle. Falls back to [member GunConfig.bullet_scene].
@export var bullet_scene: PackedScene

## How far a hitscan reaches, in metres. Only used when no projectile is spawned.
@export_range(0.1, 200.0, 0.1) var range: float = 100.0

## Rounds currently in the magazine.
var magazine: int

## Rounds available outside the magazine.
var reserve: int

## True while a reload is in progress.
var is_reloading: bool = false

## Rounds left before the next shot is allowed.
var _cooldown_remaining: float = 0.0

## Seconds left in the current reload.
var _reload_remaining: float = 0.0

var _hit_box: HitBox
var _muzzle: Node3D
var _sound: AudioStreamPlayer


func _ready() -> void:
	if config == null:
		push_error("Weapon: no GunConfig assigned; the weapon will not fire.")
		set_physics_process(false)
		return

	bullet_scene = bullet_scene_override if bullet_scene_override != null \
			else config.bullet_scene

	_hit_box = get_node_or_null(hit_box_path) as HitBox
	# NodePath, not StringName: get_node_or_null only resolves a NodePath.
	_muzzle = get_node_or_null(^"Muzzle") as Node3D
	_sound = get_node_or_null(^"Sound") as AudioStreamPlayer

	magazine = config.magazine_size
	reserve = config.reserve_ammo

	_refresh_hit_box()


func _physics_process(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		_cooldown_remaining -= delta

	if is_reloading:
		_reload_remaining -= delta
		if _reload_remaining <= 0.0:
			_finish_reload()


## Attempts to fire once.
##
## Returns true if a shot happened. Refuses while reloading, on an empty
## magazine (triggering a reload instead), or during the cooldown window.
func try_fire() -> bool:
	if config == null:
		return false

	if is_reloading:
		fire_blocked.emit("reloading")
		return false

	if _cooldown_remaining > 0.0:
		fire_blocked.emit("cooldown")
		return false

	if magazine <= 0:
		fire_blocked.emit("empty")
		if config.reload_time > 0.0:
			start_reload()
		return false

	magazine -= 1
	_cooldown_remaining = config.shoot_cooldown

	_spawn_projectile()
	fired.emit(_muzzle)

	if _sound != null and _sound.stream != null:
		_sound.play()

	# A dry magazine after this shot reloads on the next trigger pull, not
	# instantly, so the player sees the counter hit zero.
	return true


## Starts a reload if there is something to load and one is not already running.
func start_reload() -> void:
	if config == null or is_reloading:
		return

	if magazine >= config.magazine_size:
		return

	if reserve <= 0 and magazine > 0:
		return

	if config.reload_time <= 0.0:
		_finish_reload()
		return

	is_reloading = true
	_reload_remaining = config.reload_time

	if _hit_box != null:
		_hit_box.set_active(false)

	reload_started.emit(config.reload_time)


## Moves rounds from the reserve into the magazine and re-arms the HitBox.
func _finish_reload() -> void:
	is_reloading = false
	_reload_remaining = 0.0

	var needed: int = config.magazine_size - magazine
	var loaded: int = mini(needed, reserve)
	magazine += loaded
	reserve -= loaded

	_refresh_hit_box()
	reload_finished.emit()


## Spawns the projectile and applies this weapon's damage to it, if any.
func _spawn_projectile() -> void:
	var projectile: Node3D = null

	if bullet_scene != null:
		projectile = bullet_scene.instantiate() as Node3D

	if projectile == null:
		_hitscan()
		return

	# Spawn at the muzzle when one exists, otherwise at this node.
	var spawn_point: Node3D = _muzzle if _muzzle != null else self
	projectile.set_transform(spawn_point.get_global_transform().orthonormalized())
	get_parent().add_child(projectile)

	# The projectile must know which config fired it, both for its own damage
	# and for its lifetime fallback. Assigned after add_child, so the instance
	# is inside the tree and its _ready has already run.
	if projectile is Projectile:
		var shot := projectile as Projectile
		shot.weapon_config = config
		shot.apply_weapon_config()

	# A projectile that is itself a HitBox, rather than carrying one, reads its
	# damage from the config directly.
	var projectile_hit_box := projectile as HitBox
	if projectile_hit_box != null:
		projectile_hit_box.weapon_config = config
		projectile_hit_box.use_weapon_config = true
		projectile_hit_box.damage = config.damage

	# The shooter must not be hit by its own projectile. Walking up finds the
	# player's CharacterBody3D, since a Weapon is a plain Node3D with no RID.
	var shooter := get_parent()
	while is_instance_valid(shooter) and not (shooter is CollisionObject3D):
		shooter = shooter.get_parent()

	if shooter is CollisionObject3D:
		projectile.add_collision_exception_with(shooter as CollisionObject3D)

	# The HitBox is a sibling under the same body, so exclude it too.
	if _hit_box != null:
		projectile.add_collision_exception_with(_hit_box)

	if projectile is RigidBody3D and config.bullet_speed > 0.0:
		var direction := spawn_point.get_global_transform().basis[2].normalized()
		(projectile as RigidBody3D).linear_velocity = direction * config.bullet_speed


## Damages the first HurtBox along the muzzle's forward axis.
##
## Uses the HitBox's own shape when one is assigned, so the shot is blocked by
## walls and reaches exactly as far as the collider. Falls back to a ray from the
## muzzle when there is no HitBox.
func _hitscan() -> void:
	if _muzzle == null:
		return

	var space := get_world_3d().direct_space_state
	var origin := _muzzle.global_position
	var forward := -_muzzle.global_transform.basis.z

	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * range, 0xFFFFFFFF)
	query.collide_with_areas = true
	query.exclude = _self_and_hit_box_rids()

	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return

	var target: Object = hit.get("collider")
	var hurt_box := target as HurtBox
	if hurt_box != null:
		hurt_box.take_damage(config.damage)
	elif target.has_method(&"take_damage"):
		target.call(&"take_damage", config.damage)


## RIDs the ray must ignore: this weapon's own HitBox and the body holding it, so
## a muzzle inside a collider does not hit itself.
func _self_and_hit_box_rids() -> Array[RID]:
	var rids: Array[RID] = []

	if _hit_box != null:
		rids.append(_hit_box.get_rid())

	# Walk up to the CollisionObject3D that actually carries a physics body. A
	# Weapon is a plain Node3D, so it has no RID of its own.
	var node: Node = self
	while is_instance_valid(node):
		if node is CollisionObject3D:
			rids.append((node as CollisionObject3D).get_rid())
			break
		node = node.get_parent()

	return rids


## Re-arms the HitBox after a reload, and syncs its damage from the config.
func _refresh_hit_box() -> void:
	if _hit_box == null:
		return
	_hit_box.weapon_config = config
	_hit_box.use_weapon_config = config != null
	if config != null:
		_hit_box.damage = config.damage
	_hit_box.set_active(not is_reloading)
