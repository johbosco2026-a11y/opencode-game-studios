class_name Player
extends CharacterBody3D

enum _Anim {
	FLOOR,
	AIR,
}

const CHAR_SCALE := Vector3(0.3, 0.3, 0.3)
const MAX_SPEED: float = 6.0
const TURN_SPEED: float = 40.0
const JUMP_VELOCITY: float = 12.5
const AIR_IDLE_DEACCEL: bool = false
const ACCEL: float = 14.0
const DEACCEL: float = 14.0
const AIR_ACCEL_FACTOR: float = 0.5
const SHARP_TURN_THRESHOLD: float = deg_to_rad(140.0)

var movement_dir := Vector3()
var jumping: bool = false

# Number of coins collected.
var coins: int = 0

@onready var initial_position := position
@onready var gravity: Vector3 = ProjectSettings.get_setting("physics/3d/default_gravity") * \
		ProjectSettings.get_setting("physics/3d/default_gravity_vector")

@onready var _camera := $Target/Camera3D as Camera3D
@onready var _animation_tree := $AnimationTree as AnimationTree

# Fires through a GunConfig instead of the demo's inline bullet spawn, and drives
# the camera shake and muzzle blend. Optional: with no weapon assigned this player
# simply cannot shoot.
@onready var _combat := $Combat as PlayerCombat

## Health and death. Absent, the player cannot be hurt and keeps the demo's
## respawn-only behaviour.
@onready var _hurt_box := get_node_or_null(^"HurtBox") as HurtBox

## Seconds a downed player waits before respawning. Exported so a checkpoint or
## wave rule can lengthen it without a code change.
@export_range(0.0, 5.0, 0.1) var respawn_delay: float = 1.0

## True between [signal died] and the respawn, while input and physics are off.
var is_downed: bool = false

var _respawn_remaining: float = 0.0


func _ready() -> void:
	if _hurt_box == null:
		return

	_hurt_box.died.connect(_on_died)


## Health of the player's [HurtBox], or -1 when the player cannot be hurt.
func health() -> int:
	return -1 if _hurt_box == null else _hurt_box.health


## Teleports the player back to the start, restoring health. Used for falling off
## the map and for death alike.
func respawn() -> void:
	is_downed = false
	_respawn_remaining = 0.0

	position = initial_position
	velocity = Vector3.ZERO
	# We teleported the player, so reset interpolation to stop it sliding in from
	# the old position.
	reset_physics_interpolation()

	if _hurt_box != null:
		_hurt_box.revive()


func _on_died() -> void:
	if is_downed:
		return

	is_downed = true
	_respawn_remaining = respawn_delay
	velocity = Vector3.ZERO
	$SoundHit.play()


func _physics_process(delta: float) -> void:
	if is_downed:
		# A downed player hangs in place, then returns to the start.
		_respawn_remaining -= delta
		if _respawn_remaining <= 0.0:
			respawn()
		return

	if Input.is_action_pressed(&"reset_position") or global_position.y < -12:
		# Player hit the reset button or fell off the map.
		respawn()

	# Update coin count and its "parallax" copies.
	# This gives text a pseudo-3D appearance while still using Label3D instead of the more limited TextMesh.
	%CoinCount.text = str(coins)
	%CoinCount.get_node(^"Parallax").text = str(coins)
	%CoinCount.get_node(^"Parallax2").text = str(coins)
	%CoinCount.get_node(^"Parallax3").text = str(coins)
	%CoinCount.get_node(^"Parallax4").text = str(coins)

	velocity += gravity * delta

	var anim := _Anim.FLOOR

	var vertical_velocity := velocity.y
	var horizontal_velocity := Vector3(velocity.x, 0, velocity.z)

	var horizontal_direction := horizontal_velocity.normalized()
	var horizontal_speed := horizontal_velocity.length()

	# Player input.
	var cam_basis := _camera.get_global_transform().basis
	var movement_vec2 := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var movement_direction := cam_basis * Vector3(movement_vec2.x, 0, movement_vec2.y)
	movement_direction.y = 0
	movement_direction = movement_direction.normalized()

	var jump_attempt := Input.is_action_pressed(&"jump")

	if is_on_floor():
		var sharp_turn := horizontal_speed > 0.1 and \
				acos(movement_direction.dot(horizontal_direction)) > SHARP_TURN_THRESHOLD

		if movement_direction.length() > 0.1 and not sharp_turn:
			if horizontal_speed > 0.001:
				horizontal_direction = adjust_facing(
						horizontal_direction,
						movement_direction,
						delta,
						1.0 / horizontal_speed * TURN_SPEED,
						Vector3.UP
					)
			else:
				horizontal_direction = movement_direction

			if horizontal_speed < MAX_SPEED:
				horizontal_speed += ACCEL * delta
		else:
			horizontal_speed -= DEACCEL * delta
			if horizontal_speed < 0:
				horizontal_speed = 0

		horizontal_velocity = horizontal_direction * horizontal_speed

		var mesh_xform := ($Player/Skeleton as Node3D).get_transform()
		var facing_mesh := -mesh_xform.basis[0].normalized()
		facing_mesh = (facing_mesh - Vector3.UP * facing_mesh.dot(Vector3.UP)).normalized()

		if horizontal_speed > 0:
			facing_mesh = adjust_facing(
					facing_mesh,
					movement_direction,
					delta,
					1.0 / horizontal_speed * TURN_SPEED,
					Vector3.UP
				)
		var m3 := Basis(
				-facing_mesh,
				Vector3.UP,
				-facing_mesh.cross(Vector3.UP).normalized()
			).scaled(CHAR_SCALE)

		$Player/Skeleton.set_transform(Transform3D(m3, mesh_xform.origin))

		if not jumping and jump_attempt:
			vertical_velocity = JUMP_VELOCITY
			jumping = true
			$SoundJump.play()

	else:
		anim = _Anim.AIR

		if movement_direction.length() > 0.1:
			horizontal_velocity += movement_direction * (ACCEL * AIR_ACCEL_FACTOR * delta)
			if horizontal_velocity.length() > MAX_SPEED:
				horizontal_velocity = horizontal_velocity.normalized() * MAX_SPEED
		elif AIR_IDLE_DEACCEL:
			horizontal_speed = horizontal_speed - (DEACCEL * AIR_ACCEL_FACTOR * delta)
			if horizontal_speed < 0:
				horizontal_speed = 0
			horizontal_velocity = horizontal_direction * horizontal_speed

		if Input.is_action_just_released(&"jump") and velocity.y > 0.0:
			# Reduce jump height if releasing the jump key before reaching the apex.
			vertical_velocity *= 0.7

	if jumping and vertical_velocity < 0:
		jumping = false

	velocity = horizontal_velocity + Vector3.UP * vertical_velocity

	if is_on_floor():
		movement_dir = velocity

	move_and_slide()

	# Reads the trigger and fires through the weapon's GunConfig. The muzzle
	# blend and camera shake are handled there.
	if _combat != null:
		_combat.handle_input()

	if is_on_floor():
		# How much the player should be blending between the "idle" and "walk/run" animations.
		_animation_tree[&"parameters/run/blend_amount"] = horizontal_speed / MAX_SPEED

		# How much the player should be running (as opposed to walking). 0.0 = fully walking, 1.0 = fully running.
		_animation_tree[&"parameters/speed/blend_amount"] = minf(1.0, horizontal_speed / (MAX_SPEED * 0.5))

	_animation_tree[&"parameters/state/blend_amount"] = anim
	_animation_tree[&"parameters/air_dir/blend_amount"] = clampf(-velocity.y / 4 + 0.5, 0, 1)


func adjust_facing(facing: Vector3, target: Vector3, step: float, adjust_rate: float, \
		current_gn: Vector3) -> Vector3:
	var normal := target
	var t := normal.cross(current_gn).normalized()

	var x := normal.dot(facing)
	var y := t.dot(facing)

	var ang := atan2(y,x)

	if absf(ang) < 0.001:
		return facing

	var s := signf(ang)
	ang = ang * s
	var turn := ang * adjust_rate * step
	var a: float
	if ang < turn:
		a = ang
	else:
		a = turn
	ang = (ang - a) * s

	return (normal * cos(ang) + t * sin(ang)) * facing.length()
