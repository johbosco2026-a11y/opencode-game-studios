class_name DamageIndicator
extends Node3D

## Spawns floating damage numbers that drift and fade, then free themselves.
##
## Attach as a child of a [HurtBox] and point that box's
## [member HurtBox.damage_indicator_path] here. Positive values render green
## (healing), negative red (damage), zero grey.
##
## Every label is independent, so a burst of simultaneous hits each get their own
## number.

## [member Font.size] for spawned labels. Large by default because these are read
## at a distance in 3D.
@export_range(8, 512, 1) var font_size: int = 150

## [member Label3D.outline_size]. Half the font size reads as a heavy outline.
@export_range(0, 256, 1) var outline_size: int = 75

## Maximum drift in metres on each axis. Larger spreads overlapping hits apart.
@export_range(0.0, 20.0, 0.1) var label_range: float = 4.0

## Seconds a label takes to drift and fade before freeing.
@export_range(0.1, 10.0, 0.1) var animation_duration: float = 1.5

## Enables [member Label3D.billboard] so labels face the camera.
@export var billboard: bool = true

## Stops labels being hidden by geometry, so they stay readable in cover.
@export var no_depth_test: bool = true

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


## Spawns a label showing [param value] at this node's global position.
##
## [param value] is usually a delta, so pass negative for damage. Returns the
## label so a caller can retint or reparent it.
func create_indicator_label(value: int) -> Label3D:
	var label := _build_label(value)

	add_child(label)

	# global_position is only meaningful inside a tree. Outside one it logs an
	# engine error and returns identity, so fall back to the local position.
	if is_inside_tree():
		label.global_position = global_position
	else:
		label.position = position

	_tween_indicator(label)
	return label


func _build_label(value: int) -> Label3D:
	var label := Label3D.new()
	label.text = str(value)
	label.font_size = font_size
	label.outline_size = outline_size
	label.modulate = _color_for(value)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard \
			else BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = no_depth_test
	return label


## Green for healing, red for damage, grey for neither.
func _color_for(value: int) -> Color:
	if value > 0:
		return Color.GREEN
	if value < 0:
		return Color.RED
	return Color.GRAY


func _tween_indicator(label: Label3D) -> void:
	var tween := create_tween()
	tween.set_parallel(true)

	var drift := Vector3(
		_rng.randf_range(-label_range, label_range),
		_rng.randf_range(-label_range, label_range),
		_rng.randf_range(-label_range, label_range)
	)

	# Drift in the parent's space when outside a tree, in world space inside one.
	# global_position errors on an orphan node, so the property name is chosen
	# rather than computed.
	if is_inside_tree():
		tween.tween_property(label, ^"global_position", label.global_position + drift, \
				animation_duration)
	else:
		tween.tween_property(label, ^"position", label.position + drift, animation_duration)
	tween.tween_property(label, ^"modulate:a", 0.0, animation_duration)
	tween.tween_property(label, ^"outline_modulate:a", 0.0, animation_duration)

	# set_parallel(true) applies to the three tweens above, so the callback is
	# chained to run once they have all finished.
	tween.chain().tween_callback(label.queue_free)
