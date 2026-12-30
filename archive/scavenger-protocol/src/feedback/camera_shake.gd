class_name CameraShake
extends Node

## Offsets a [Camera3D]'s frustum to simulate recoil and impacts.
##
## Drives [member Camera3D.h_offset] and [member Camera3D.v_offset] rather than
## the camera's transform, so it composes with whatever else is positioning the
## camera (a spring arm, an orbit rig) instead of fighting it.
##
## Attach as a child of the camera, or point [member camera_path] at one. Shakes
## are additive: a stronger shake during a weaker one raises the amplitude rather
## than replacing it, and the camera only returns to zero once nothing is shaking.

## Emitted when a shake runs out. Emits once per shake that reaches zero, not
## once per overlapping request.
signal finished

## Camera to offset. Left empty, the nearest [Camera3D] at or above this node is
## used, which is the common case of a shake attached under the camera.
@export var camera_path: NodePath

## Maximum offset in metres at full amplitude. Kept small enough not to expose the
## edge of the frustum.
@export_range(0.0, 1.0, 0.005) var max_offset: float = 0.08

## Offsets below this are treated as finished, so the camera does not jitter
## forever on a value too small to see.
@export_range(0.0, 0.01, 0.001) var idle_threshold: float = 0.001

## Seconds for the amplitude to fall off. Higher feels heavier.
@export_range(0.5, 20.0, 0.1) var decay: float = 4.0

var _amplitude: float = 0.0
var _remaining: float = 0.0
var _camera: Camera3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_camera = _resolve_camera()


## Starts a shake of [param duration] seconds at [param force] strength.
##
## [param force] is a 0-1 multiplier of [member max_offset]. An overlapping shake
## takes the stronger of the two amplitudes and the longer of the two durations,
## so a gunshot during a bigger explosion does not weaken it.
func start(duration: float, force: float = 1.0) -> void:
	_amplitude = maxf(_amplitude, clampf(force, 0.0, 1.0))
	_remaining = maxf(_remaining, maxf(duration, 0.0))


## Stops any shake and returns the camera to zero immediately.
func stop() -> void:
	var was_shaking := _amplitude > 0.0
	_amplitude = 0.0
	_remaining = 0.0

	if _camera != null:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0

	if was_shaking:
		finished.emit()


func _process(delta: float) -> void:
	if _remaining > 0.0:
		_remaining -= delta

	if _amplitude <= 0.0:
		return

	# Exponential decay reads better than a linear ramp and always reaches zero.
	_amplitude = maxf(0.0, _amplitude - delta * (0.05 + _amplitude / decay))

	if _camera == null:
		_camera = _resolve_camera()
		if _camera == null:
			_amplitude = 0.0
			return

	if _amplitude <= idle_threshold:
		stop()
		return

	var offset := _amplitude * max_offset
	_camera.h_offset = _rng.randf_range(-offset, offset)
	_camera.v_offset = _rng.randf_range(-offset, offset)


## Returns the camera this shake drives, caching the result.
##
## Searches up first, since the common arrangement is a shake parented under the
## camera it offsets, then down, then sideways through siblings.
func _resolve_camera() -> Camera3D:
	if not camera_path.is_empty():
		return get_node_or_null(camera_path) as Camera3D

	# CameraShake extends Node, so it is never itself a Camera3D; the search
	# below covers both "shake under the camera" and "camera under the shake".
	#
	# Parent first: a shake is normally a child of the camera.
	var node: Node = get_parent()
	while is_instance_valid(node):
		if node is Camera3D:
			return node as Camera3D
		node = node.get_parent()

	# Otherwise a camera nested under this node.
	return _find_camera(self)


func _find_camera(node: Node) -> Camera3D:
	for child in node.get_children():
		if child is Camera3D:
			return child as Camera3D
		var found := _find_camera(child)
		if found != null:
			return found
	return null
