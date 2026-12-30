class_name PlayerCombat
extends Node

## Wires a [Weapon] to the player's input, camera shake and muzzle feedback.
##
## A drop-in replacement for the demo's inline shooting code in
## [code]player.gd[/code]: assign [member weapon_path], and the player fires
## through a [GunConfig] instead of hardcoded constants.
##
## The camera is found by walking up from the weapon, so this works whether the
## weapon sits under the player or under the camera rig. Weapon values live in the
## [GunConfig] resource, not in this script.

## The weapon this node drives. Unarmed when null.
@export var weapon_path: NodePath

## Seconds a shot's camera shake lasts.
@export_range(0.0, 1.0, 0.01) var shake_duration: float = 0.08

## Shot shake strength, 0-1 of the [CameraShake]'s own [member CameraShake.max_offset].
@export_range(0.0, 1.0, 0.01) var shake_force: float = 0.35

## Optional [CameraShake]. Found by name under the camera when left empty.
@export var camera_shake_path: NodePath

## Optional [AnimationTree] whose gun blend is driven by the weapon's muzzle
## timing. The demo's player has one at [code]AnimationTree[/code].
@export var animation_tree_path: NodePath

## Optional [AudioStreamPlayer] played on a blocked shot, so a dry magazine
## still gives feedback.
@export var dry_fire_sound_path: NodePath

var _weapon: Weapon
var _camera_shake: CameraShake
var _animation_tree: AnimationTree
var _dry_fire_sound: AudioStreamPlayer
var _muzzle_blend: float = 0.0
var _prev_shoot: bool = false


func _ready() -> void:
	_weapon = get_node_or_null(weapon_path) as Weapon
	_camera_shake = get_node_or_null(camera_shake_path) as CameraShake
	_animation_tree = get_node_or_null(animation_tree_path) as AnimationTree
	_dry_fire_sound = get_node_or_null(dry_fire_sound_path) as AudioStreamPlayer

	if _camera_shake == null:
		_camera_shake = _find_camera_shake(self)

	if _weapon != null:
		_weapon.fired.connect(_on_fired)
		_weapon.fire_blocked.connect(_on_fire_blocked)


## Call from the player's physics tick to read the trigger.
##
## Honours semi-automatic weapons: a weapon with
## [member GunConfig.burst_interval] at zero fires once per press, otherwise while
## held at the weapon's own rate.
func handle_input() -> void:
	if _weapon == null:
		return

	var shoot := Input.is_action_pressed(&"shoot")

	# A weapon with no magazine cannot dry-fire, so the reload action would
	# otherwise sit unused.
	var wants_magazine: bool = _weapon.config != null and _weapon.config.magazine_size > 0
	var wants_reload: bool = wants_magazine and Input.is_action_just_pressed(&"reload")

	if wants_reload:
		_weapon.start_reload()
	elif _weapon.config != null and _weapon.config.burst_interval <= 0.0:
		# Semi-automatic: one shot per press.
		if shoot and not _prev_shoot:
			_weapon.try_fire()
	elif shoot:
		_weapon.try_fire()

	_prev_shoot = shoot


## Starts a reload on the bound weapon. No-op when unarmed.
func reload() -> void:
	if _weapon != null:
		_weapon.start_reload()


## Rounds left in the magazine, or -1 when unarmed.
func magazine() -> int:
	return -1 if _weapon == null else _weapon.magazine


## Rounds available outside the magazine, or -1 when unarmed.
func reserve() -> int:
	return -1 if _weapon == null else _weapon.reserve


func _process(delta: float) -> void:
	_update_muzzle_blend(delta)


## Decays the muzzle blend and pushes it to the [AnimationTree], matching the demo's
## original decay of 0.97 per frame at 60 fps.
func _update_muzzle_blend(delta: float) -> void:
	if _animation_tree == null or _weapon == null or _weapon.config == null:
		return

	if _muzzle_blend > 0.0:
		_muzzle_blend = maxf(0.0, _muzzle_blend - delta * 3.0)
		_animation_tree.set(&"parameters/gun/blend_amount", \
				clampf(_muzzle_blend * _weapon.config.muzzle_scale, 0.0, 1.0))


func _on_fired(muzzle: Node3D) -> void:
	if _weapon.config == null:
		return

	_muzzle_blend = _weapon.config.muzzle_time

	if _camera_shake != null:
		_camera_shake.start(shake_duration, shake_force)


func _on_fire_blocked(reason: String) -> void:
	if reason == "empty" and _dry_fire_sound != null and _dry_fire_sound.stream != null:
		_dry_fire_sound.play()


## Finds the nearest [CameraShake] in the subtree, so a shake parented under the
## camera is picked up without wiring a NodePath.
func _find_camera_shake(node: Node) -> CameraShake:
	for child in node.get_children():
		if child is CameraShake:
			return child as CameraShake
		var found := _find_camera_shake(child)
		if found != null:
			return found
	return null
