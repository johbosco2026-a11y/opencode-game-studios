class_name EnemySpawner
extends Node3D

## Spawns enemies in timed waves inside a marked region of the level.
##
## Attach as a child of the level with a [CollisionShape3D] describing the
## playable volume: every spawned enemy is placed at a random point inside that
## shape. The spawner picks the position rather than the enemy's own spawn
## offsets, so a wave scatters across the arena instead of stacking in one corner.
##
## Waves keep coming until [member max_waves] is reached, so a vertical slice can
## run indefinitely. A wave counts as complete when [member wave_clear_delay]
## passes with fewer than [member enemies_per_wave] enemies alive.

## Scenes this spawner instantiates, chosen at random per enemy. More than one
## entry produces mixed waves.
@export var enemies: Array[PackedScene] = []

## Shape describing the volume enemies may spawn in. The last child is used when
## left empty.
@export var spawn_volume_path: NodePath

## Node new enemies are added to. Left empty, the current scene is used, falling
## back to this spawner's parent. Set it explicitly to spawn somewhere other than
## the level root, such as a dedicated enemies container.
@export var spawn_parent_path: NodePath

## Seconds before the first wave.
@export_range(0.1, 60.0, 0.1) var first_wave_delay: float = 2.5

## Seconds between the start of one wave and the next.
@export_range(0.1, 60.0, 0.1) var wave_interval: float = 6.0

## Enemies per wave.
@export_range(1, 64, 1) var enemies_per_wave: int = 4

## Waves to spawn. Zero or less means endless.
@export var max_waves: int = 0

## Seconds a wave must stay under [member enemies_per_wave] alive before the
## spawner counts it cleared and brings the next wave in early.
@export_range(0.0, 30.0, 0.1) var wave_clear_delay: float = 1.0

## Emitted when a wave starts, with the 1-based wave number.
signal wave_started(wave: int)

## Emitted when a wave is cleared, with the 1-based wave number.
signal wave_cleared(wave: int)

## Enemies currently alive, according to the spawner. Recounted each frame rather
## than tracked by connect/disconnect, so an enemy that frees itself is not
## double-counted.
var _alive: int = 0
var _wave: int = 0
var _time_to_next_wave: float = 0.0
var _time_since_kill: float = 0.0
var _wave_in_progress: bool = false

var _rng := RandomNumberGenerator.new()
var _timer: Timer
var _spawn_volume: CollisionShape3D


func _ready() -> void:
	_rng.randomize()

	_timer = get_node_or_null(^"Timer") as Timer
	if _timer == null:
		_timer = Timer.new()
		_timer.name = "Timer"
		add_child(_timer)
	_timer.one_shot = true
	_timer.timeout.connect(_on_wave_timer_timeout)

	_spawn_volume = get_node_or_null(spawn_volume_path) as CollisionShape3D
	if _spawn_volume == null:
		_spawn_volume = _find_last_collision_shape(self)

	if _spawn_volume == null:
		push_warning("EnemySpawner: no spawn volume found; enemies will spawn at the spawner.")
	elif not (_spawn_volume.shape is BoxShape3D or _spawn_volume.shape is CylinderShape3D \
			or _spawn_volume.shape is SphereShape3D):
		push_warning("EnemySpawner: spawn volume is not a box, cylinder or sphere.")

	if not enemies.is_empty():
		_time_to_next_wave = first_wave_delay
		_timer.start(first_wave_delay)
	else:
		push_warning("EnemySpawner: no enemy scenes assigned; the spawner will do nothing.")


## Kills the current wave's timer and spawns no further enemies.
func stop() -> void:
	if _timer != null:
		_timer.stop()
	_time_to_next_wave = -1.0


## Brings the next wave in immediately, ignoring the interval.
func spawn_wave_now() -> void:
	_spawn_wave()


func _process(delta: float) -> void:
	if _time_to_next_wave < 0.0:
		return

	# A wave is only cleared early once it has actually been reduced below a
	# full complement, so the timer running out mid-wave does not double-spawn.
	if _wave_in_progress and _alive < enemies_per_wave:
		_time_since_kill += delta
		if _time_since_kill >= wave_clear_delay:
			_wave_cleared()
			_begin_countdown(wave_interval)
	else:
		_time_since_kill = 0.0


func _physics_process(_delta: float) -> void:
	_recount_alive()


func _on_wave_timer_timeout() -> void:
	_spawn_wave()
	_begin_countdown(wave_interval)


func _spawn_wave() -> void:
	if enemies.is_empty():
		return

	_wave += 1
	_wave_in_progress = true
	_time_since_kill = 0.0

	for i in enemies_per_wave:
		var scene: PackedScene = enemies[_rng.randi_range(0, enemies.size() - 1)]
		if scene == null:
			continue
		_spawn_one(scene)

	wave_started.emit(_wave)


func _spawn_one(scene: PackedScene) -> void:
	var parent := _spawn_parent()
	if parent == null:
		push_warning("EnemySpawner: nowhere to spawn into; skipping this enemy.")
		return

	var instance := scene.instantiate() as Node3D
	if instance == null:
		push_warning("EnemySpawner: scene root is not a Node3D; skipping.")
		instance.free()
		return

	# Tagged so _recount_alive can tell spawned enemies from level-placed ones.
	instance.set_meta(&"spawner", self)

	parent.add_child(instance)
	instance.global_position = _random_point_in_volume()

	# Recount immediately so a burst of spawns cannot all register on one frame.
	_recount_alive()


## Node new enemies are added to: the current scene, or failing that the spawner's
## own parent, so a spawner driven outside a running scene still works.
func _spawn_parent() -> Node:
	if not spawn_parent_path.is_empty():
		var explicit := get_node_or_null(spawn_parent_path)
		if explicit != null:
			return explicit

	# get_tree() only reports a tree once this node is inside one, so guard it:
	# _spawn_parent is reachable from tests that drive the spawner directly.
	if not is_inside_tree():
		return null

	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		return tree.current_scene

	return get_parent()


func _begin_countdown(seconds: float) -> void:
	if max_waves > 0 and _wave >= max_waves:
		stop()
		return

	_time_to_next_wave = maxf(seconds, 0.1)
	_timer.start(_time_to_next_wave)


func _wave_cleared() -> void:
	if not _wave_in_progress:
		return
	_wave_in_progress = false
	wave_cleared.emit(_wave)


## Counts live enemies spawned by this spawner, matched by [meta spawner] so
## enemies placed in the level by hand are not counted against a wave.
##
## Walks the whole subtree rather than only the current scene's direct children,
## so a spawner nested under a level container still finds what it spawned.
func _recount_alive() -> void:
	var parent := _spawn_parent()
	if parent == null:
		return

	_alive = _count_tagged(parent, self)


## Recursively counts descendants of [param node] tagged as belonging to
## [param owner]. Skips a node queued for deletion, since it is on its way out.
func _count_tagged(node: Node, owner: Object) -> int:
	var count := 0

	if node != owner and node.has_meta(&"spawner") and node.get_meta(&"spawner") == owner:
		count += 1

	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		count += _count_tagged(child, owner)

	return count


## Returns a random point inside the spawn volume, or the spawner's own position
## when there is no usable volume.
func _random_point_in_volume() -> Vector3:
	if _spawn_volume == null or _spawn_volume.shape == null:
		return global_position

	var shape := _spawn_volume.shape
	var center := _spawn_volume.global_position

	if shape is BoxShape3D:
		var half: Vector3 = (shape as BoxShape3D).size * 0.5
		return center + Vector3(
			_rng.randf_range(-half.x, half.x),
			_rng.randf_range(-half.y, half.y),
			_rng.randf_range(-half.z, half.z)
		)

	if shape is CylinderShape3D:
		var cylinder := shape as CylinderShape3D
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(0.0, cylinder.radius) * sqrt(_rng.randf())
		return center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius) \
				+ Vector3.UP * _rng.randf_range(-cylinder.height * 0.5, cylinder.height * 0.5)

	var sphere := shape as SphereShape3D
	var angle_a := _rng.randf_range(0.0, TAU)
	var angle_b := _rng.randf_range(0.0, PI)
	var length := _rng.randf_range(0.0, sphere.radius)
	var direction := Vector3(
		cos(angle_a) * sin(angle_b),
		cos(angle_b),
		sin(angle_a) * sin(angle_b)
	)
	return center + direction * length


## Returns the deepest [CollisionShape3D] in the subtree, which is the convention
## the tutorial scenes use for an unnamed spawn volume.
func _find_last_collision_shape(node: Node) -> CollisionShape3D:
	var found: CollisionShape3D = null
	for child in node.get_children():
		if child is CollisionShape3D:
			found = child as CollisionShape3D
		var nested := _find_last_collision_shape(child)
		if nested != null:
			found = nested
	return found
