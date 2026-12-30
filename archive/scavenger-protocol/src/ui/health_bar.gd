class_name HealthBar
extends ProgressBar

## A [ProgressBar] that tracks a [HurtBox] and survives going backwards.
##
## Point [member hurt_box_path] at a [HurtBox] anywhere in the scene tree; the bar
## follows its [signal HurtBox.hurt] and [signal HurtBox.died]. Handles
## [signal HurtBox.hurted] being emitted with the amount lost, and clamps rather
## than letting the value go negative.

## [HurtBox] to display. Resolved on [method _ready] and on demand by
## [method set_hurt_box].
@export var hurt_box_path: NodePath

## Emitted when the tracked [HurtBox] dies. The bar does not reset itself; the
## owner decides whether to respawn or show a death state.
signal died

## Emitted after the bar's value changes, with the new value and the maximum.
##
## Named [code]health_changed[/code] rather than [code]changed[/code] because
## [Range] already has a [code]changed[/code] signal, which this would shadow.
signal health_changed(value: int, maximum: int)

var _hurt_box: HurtBox


func _ready() -> void:
	if not hurt_box_path.is_empty():
		set_hurt_box(get_node_or_null(hurt_box_path) as HurtBox)


## Binds this bar to [param hurt_box], syncing the current value immediately.
##
## Pass null to unbind. Rebinding disconnects from the previous box first, so a
## respawned player can be re-tracked without duplicate signal connections.
func set_hurt_box(hurt_box: HurtBox) -> void:
	if _hurt_box == hurt_box:
		return

	if _hurt_box != null:
		if _hurt_box.hurt.is_connected(_on_hurt):
			_hurt_box.hurt.disconnect(_on_hurt)
		if _hurt_box.died.is_connected(_on_died):
			_hurt_box.died.disconnect(_on_died)

	_hurt_box = hurt_box

	if _hurt_box == null:
		return

	max_value = _hurt_box.max_health
	value = _hurt_box.health

	if not _hurt_box.hurt.is_connected(_on_hurt):
		_hurt_box.hurt.connect(_on_hurt)
	if not _hurt_box.died.is_connected(_on_died):
		_hurt_box.died.connect(_on_died)

	health_changed.emit(value, max_value)


## Sets the bar to [param current] out of [param maximum] without a [HurtBox].
func set_health(current: int, maximum: int) -> void:
	max_value = maxi(maximum, 1)
	value = clampi(current, 0, max_value)
	health_changed.emit(value, max_value)


## Re-reads the tracked [HurtBox] and updates the bar.
##
## The bar follows [signal HurtBox.hurt] and [signal HurtBox.died] on its own, so
## this is only needed after a change that emits neither, such as
## [method HurtBox.revive] on respawn. Does nothing when unbound.
func refresh() -> void:
	if _hurt_box == null:
		return

	max_value = _hurt_box.max_health
	value = clampi(_hurt_box.health, 0, max_value)
	health_changed.emit(value, max_value)


func _on_hurt(_amount: int) -> void:
	value = clampi(_hurt_box.health, 0, max_value)
	health_changed.emit(value, max_value)


func _on_died() -> void:
	# A lethal hit already went through _on_hurt, which reported the value of 0.
	# Emitting again would double-report a single death to anything listening.
	if value != 0:
		value = 0
		health_changed.emit(0, max_value)

	died.emit()
