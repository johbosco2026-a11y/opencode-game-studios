class_name CombatHUD
extends CanvasLayer

## Screen-space readout of the player's health, ammunition and the current wave.
##
## Binds to a [Player]'s [HurtBox] and [PlayerCombat] and to an [EnemySpawner], and
## keeps three labels plus a [HealthBar] in sync. Every reference is optional, so
## the same HUD works for a level with waves and one without.
##
## Only presentation lives here: no gameplay values, and no rules about when a
## player dies or a wave ends. Those belong to the [HurtBox], [Weapon] and
## [EnemySpawner] this HUD only reads.

## [Player] to report on. Resolved on [method _ready].
@export var player_path: NodePath

## [EnemySpawner] whose wave number is displayed. Optional.
@export var spawner_path: NodePath

## Seconds between HUD refreshes. The HUD only reads values, so it does not need
## to run every frame.
@export_range(0.02, 1.0, 0.01) var refresh_interval: float = 0.1

## Text shown for the wave label before the spawner reports one.
@export var wave_placeholder: String = "-"

## [HealthBar] to drive. Optional: without one, health is text only.
@export var health_bar_path: NodePath

## Optional [Label] showing [code]"current / max"[/code] health.
@export var health_label_path: NodePath

## Optional [Label] showing [code]"magazine / reserve"[/code] ammunition.
@export var ammo_label_path: NodePath

## Optional [Label] showing the current wave.
@export var wave_label_path: NodePath

var _player: Player
var _hurt_box: HurtBox
var _combat: PlayerCombat
var _health_bar: HealthBar
var _health_label: Label
var _ammo_label: Label
var _wave_label: Label
var _wave: int = 0
var _time_since_refresh: float = 0.0


func _ready() -> void:
	_player = get_node_or_null(player_path) as Player

	if _player != null:
		_hurt_box = _player.get_node_or_null(^"HurtBox") as HurtBox
		_combat = _player.get_node_or_null(^"Combat") as PlayerCombat

	var spawner := get_node_or_null(spawner_path) as EnemySpawner
	if spawner != null:
		spawner.wave_started.connect(_on_wave_started)
		spawner.wave_cleared.connect(_on_wave_cleared)

	_health_bar = get_node_or_null(health_bar_path) as HealthBar
	_health_label = get_node_or_null(health_label_path) as Label
	_ammo_label = get_node_or_null(ammo_label_path) as Label
	_wave_label = get_node_or_null(wave_label_path) as Label

	# Bound first so the bar shows full health before the first refresh, rather
	# than sitting at its default value for up to refresh_interval seconds.
	if _health_bar != null and _hurt_box != null:
		_health_bar.set_hurt_box(_hurt_box)

	_set_wave(0)
	_refresh()


func _process(delta: float) -> void:
	_time_since_refresh += delta
	if _time_since_refresh < refresh_interval:
		return

	_time_since_refresh = 0.0
	_refresh()


## Wave number last reported by the spawner, or 0 before the first wave.
func wave() -> int:
	return _wave


func _on_wave_started(wave: int) -> void:
	_set_wave(wave)


func _on_wave_cleared(_wave_number: int) -> void:
	# The wave stays on screen after being cleared, so the player can see what
	# they just finished. It changes when the next wave starts.
	pass


func _set_wave(value: int) -> void:
	_wave = value
	if _wave_label == null:
		return

	if value <= 0:
		_wave_label.text = wave_placeholder
	else:
		_wave_label.text = "Wave %d" % value


func _refresh() -> void:
	_refresh_health()
	_refresh_ammo()


func _refresh_health() -> void:
	# The bar follows the HurtBox's own signals, but a respawn revives without
	# emitting one, so the HUD pokes it back into sync on every refresh.
	if _health_bar != null and _hurt_box != null:
		_health_bar.refresh()

	if _health_label == null:
		return

	if _hurt_box == null:
		_health_label.text = ""
		return

	_health_label.text = "%d / %d" % [_hurt_box.health, _hurt_box.max_health]


func _refresh_ammo() -> void:
	if _ammo_label == null:
		return

	if _combat == null:
		_ammo_label.text = ""
		return

	# A weapon with no magazine reports -1 from the combat node, which is
	# distinct from a real empty magazine of 0.
	var magazine := _combat.magazine()
	if magazine < 0:
		_ammo_label.text = ""
		return

	_ammo_label.text = "%d / %d" % [magazine, _combat.reserve()]
