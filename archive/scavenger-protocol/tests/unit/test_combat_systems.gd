extends SceneTree

## Headless smoke test for the Phase 1 combat systems.
##
## Run with:
##   godot --headless --path . --script res://tests/unit/test_combat_systems.gd
##
## Builds each system in isolation and asserts the behaviour the vertical slice
## depends on: damage application, i-frames, death, healing, magazine and reload
## state, weapon data loading, and spawner wave pacing. Exits non-zero on failure
## so CI can gate on it.

var _failures: int = 0
var _checks: int = 0

## Set once the suite has run, so [method _process] does it exactly once.
var _ran: bool = false


## Runs the suite on the first processed frame.
##
## Nodes added to [member root] only receive [code]_ready[/code] once the tree is
## live, which happens during the first frame. Running from [method _init] instead
## would leave every [code]@onready[/code] on an instantiated scene null, so the
## scene-wiring tests would fail for reasons unrelated to the wiring.
func _process(_delta: float) -> bool:
	if _ran:
		return false

	_ran = true
	_run_all()

	# True asks the SceneTree to quit once this frame is done; the exit code is
	# already set by quit() in _run_all.
	return true


func _run_all() -> void:
	_run("HurtBox takes damage and reports health", test_hurt_box_damage)
	_run("HurtBox i-frames block a second hit", test_hurt_box_invulnerability)
	_run("HurtBox death fires once", test_hurt_box_death)
	_run("HurtBox heal clamps to max", test_hurt_box_heal)
	_run("HurtBox revive restores health", test_hurt_box_revive)
	_run("HitBox applies its damage to a HurtBox", test_hit_box_applies_damage)
	_run("HitBox inactive deals no damage", test_hit_box_inactive)
	_run("HitBox takes damage from a GunConfig", test_hit_box_weapon_config)
	_run("GunConfig values load from a .tres", test_gun_config_resource)
	_run("Weapon magazine and reload", test_weapon_reload)
	_run("Weapon respects shoot cooldown", test_weapon_cooldown)
	_run("Weapon blocks fire while reloading", test_weapon_blocks_while_reloading)
	_run("DamageIndicator spawns and frees a label", test_damage_indicator)
	_run("EnemySpawner counts a wave and clears it", test_enemy_spawner)
	_run("Projectile stops damaging after expiring", test_projectile_expiry)
	_run("Projectile pushes its GunConfig onto its HitBox", test_projectile_weapon_config)
	_run("HitBox auto_apply damages what enters it", test_hit_box_auto_apply)
	_run("HealthBar follows a HurtBox", test_health_bar_tracks)
	_run("HealthBar follows a revive", test_health_bar_revive)
	_run("Player scene is wired for combat", test_player_scene_wiring)
	_run("Player goes down and respawns with health", test_player_respawn)
	_run("Enemy scene is wired for damage", test_enemy_scene_wiring)
	_run("Combat HUD reports health, ammo and waves", test_combat_hud)
	_run("Collision layers keep an enemy from damaging itself", test_collision_layers)
	_run("CameraShake returns camera offsets to zero", test_camera_shake)
	_run("CameraShake finds its parent camera", test_camera_shake_finds_own_camera)

	_cleanup()

	print("")
	if _failures == 0:
		print("PASS  %d checks, 0 failures" % _checks)
	else:
		printerr("FAIL  %d checks, %d failures" % [_checks, _failures])

	quit(0 if _failures == 0 else 1)


## Frees every node a fixture created, so the engine's exit-time leak report
## reflects the game code rather than the harness.
func _cleanup() -> void:
	for node in _built:
		if is_instance_valid(node):
			node.free()
	_built.clear()


func _run(label: String, test: Callable) -> void:
	_checks += 1
	var before := _failures
	test.call()
	if _failures == before:
		print("  ok    %s" % label)
	else:
		printerr("  FAIL  %s" % label)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("        assertion failed: %s" % message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual == expected:
		return
	_failures += 1
	printerr("        expected %s, got %s (%s)" % [str(expected), str(actual), message])


# --- fixtures -----------------------------------------------------------------

## Nodes built by the fixtures, freed when the run ends so the engine does not
## report leaked ObjectDB instances.
var _built: Array[Node] = []


## A HurtBox on its own physics layer, with no shape needed for the assertions.
##
## [method HurtBox._ready] runs immediately after construction, so max_health is
## applied here; health is re-seeded from it.
func _make_hurt_box(health: int = 100, iframes: float = 0.0) -> HurtBox:
	var box := HurtBox.new()
	box.max_health = health
	box.invulnerability_time = iframes
	box.health = health
	_built.append(box)
	return box


func _make_hit_box(damage: int = 10) -> HitBox:
	var box := HitBox.new()
	box.damage = damage
	_built.append(box)
	return box


## A Weapon carrying [param config], with the parts the assertions touch resolved.
func _make_weapon(config: GunConfig) -> Weapon:
	var weapon := Weapon.new()
	weapon.config = config
	weapon._ready()
	_built.append(weapon)
	return weapon


# --- tests --------------------------------------------------------------------

func test_hurt_box_damage() -> void:
	var box := _make_hurt_box(100, 0.0)

	box.take_damage(30)
	_assert_eq(box.health, 70, "health after 30 damage")

	# Damage is clamped so it cannot overshoot into negative health.
	box.take_damage(999)
	_assert_eq(box.health, 0, "health clamps at zero")

	# Zero and negative damage are ignored rather than healing.
	box.revive()
	box.take_damage(0)
	_assert_eq(box.health, 100, "zero damage ignored")
	box.take_damage(-20)
	_assert_eq(box.health, 100, "negative damage ignored")


func test_hurt_box_invulnerability() -> void:
	var box := _make_hurt_box(100, 0.5)
	var died_count := [0]
	box.died.connect(func(): died_count[0] += 1)

	box.take_damage(40)
	_assert_eq(box.health, 60, "first hit lands")
	_assert(box.is_invulnerable, "invulnerable after a hit")

	box.take_damage(40)
	_assert_eq(box.health, 60, "second hit is blocked while invulnerable")


func test_hurt_box_death() -> void:
	var box := _make_hurt_box(20, 0.0)
	var died_count := [0]
	var hurt_count := [0]
	box.died.connect(func(): died_count[0] += 1)
	box.hurt.connect(func(_amount: int): hurt_count[0] += 1)

	box.take_damage(20)
	_assert_eq(box.health, 0, "health reaches zero")
	_assert_eq(died_count[0], 1, "died emitted once")
	_assert_eq(hurt_count[0], 1, "hurt emitted once")

	# Further damage while dead must not re-emit died.
	box.take_damage(10)
	_assert_eq(died_count[0], 1, "died does not re-fire after death")
	_assert_eq(hurt_count[0], 1, "hurt does not fire while dead")


func test_hurt_box_heal() -> void:
	var box := _make_hurt_box(100, 0.0)
	box.take_damage(40)
	box.heal(25)
	_assert_eq(box.health, 85, "heal adds health")

	# Heals past max clamp rather than overflow.
	box.heal(999)
	_assert_eq(box.health, 100, "heal clamps to max_health")

	# Negative and zero heals are ignored.
	box.heal(-50)
	_assert_eq(box.health, 100, "negative heal ignored")


func test_hurt_box_revive() -> void:
	var box := _make_hurt_box(50, 0.5)
	box.take_damage(50)
	_assert_eq(box.health, 0, "dead before revive")

	box.revive()
	_assert_eq(box.health, 50, "revive restores health")
	_assert(not box.is_invulnerable, "revive clears i-frames")

	# Damage lands again after a revive.
	box.take_damage(10)
	_assert_eq(box.health, 40, "damage applies after revive")


func test_hit_box_applies_damage() -> void:
	var target := _make_hurt_box(100, 0.0)
	var hitter := _make_hit_box(25)

	hitter.apply_to(target)
	_assert_eq(target.health, 75, "HitBox damage reaches the HurtBox")


func test_hit_box_inactive() -> void:
	var target := _make_hurt_box(100, 0.0)
	var hitter := _make_hit_box(25)

	hitter.set_active(false)
	_assert(not hitter.monitoring, "inactive HitBox stops monitoring")
	hitter.apply_to(target)
	_assert_eq(target.health, 100, "inactive HitBox deals no damage")

	hitter.set_active(true)
	_assert(hitter.monitoring, "re-enabled HitBox monitors again")


func test_hit_box_weapon_config() -> void:
	var config := GunConfig.new()
	config.damage = 55

	var hitter := _make_hit_box(1)
	hitter.weapon_config = config
	hitter.use_weapon_config = true

	# _ready applies the config, so call it the way the engine would.
	hitter._ready()

	_assert_eq(hitter.damage, 55, "damage comes from the GunConfig")


func test_gun_config_resource() -> void:
	var config := load("res://src/weapons/service_rifle.tres") as GunConfig
	_assert(config != null, "service_rifle.tres loads as a GunConfig")
	if config == null:
		return

	_assert_eq(config.damage, 34, "damage")
	_assert_eq(config.magazine_size, 12, "magazine_size")
	_assert_eq(config.shoot_cooldown, 0.25, "shoot_cooldown")
	_assert(config.bullet_scene != null, "bullet scene assigned")
	_assert_eq(config.bullet_speed, 45.0, "bullet_speed")

	var heavy := load("res://src/weapons/heavy_cannon.tres") as GunConfig
	_assert(heavy != null, "heavy_cannon.tres loads")
	_assert_eq(heavy.damage, 70, "heavy damage")
	_assert_eq(heavy.magazine_size, 4, "heavy magazine is smaller than the rifle's")


func test_weapon_reload() -> void:
	var config := GunConfig.new()
	config.magazine_size = 4
	config.reserve_ammo = 12
	config.reload_time = 0.0  # instant, so no timer advance is needed

	var weapon := _make_weapon(config)
	weapon._ready()
	_assert_eq(weapon.magazine, 4, "magazine starts full")
	_assert_eq(weapon.reserve, 12, "reserve starts full")

	weapon.try_fire()
	_assert_eq(weapon.magazine, 3, "firing consumes a round")

	weapon.start_reload()
	_assert_eq(weapon.magazine, 4, "reload refills the magazine")
	_assert_eq(weapon.reserve, 11, "reload draws from the reserve")

	# Reloading an already full magazine is a no-op, so a held reload key does
	# not drain the reserve.
	weapon.start_reload()
	_assert_eq(weapon.reserve, 11, "reload at full magazine does not consume reserve")


func test_weapon_cooldown() -> void:
	var config := GunConfig.new()
	config.magazine_size = 10
	config.shoot_cooldown = 5.0
	config.reload_time = 0.0

	var weapon := _make_weapon(config)
	weapon._ready()

	_assert(weapon.try_fire(), "first shot succeeds")
	_assert(not weapon.try_fire(), "second shot is blocked by cooldown")
	_assert_eq(weapon.magazine, 9, "only one round was consumed")


func test_weapon_blocks_while_reloading() -> void:
	var config := GunConfig.new()
	config.magazine_size = 2
	config.reserve_ammo = 8
	config.reload_time = 10.0
	config.shoot_cooldown = 0.0

	var weapon := _make_weapon(config)
	weapon._ready()

	weapon.try_fire()
	weapon.try_fire()
	_assert_eq(weapon.magazine, 0, "magazine emptied")
	_assert_eq(weapon.reserve, 8, "reserve untouched while firing")

	weapon.start_reload()
	_assert(weapon.is_reloading, "reloading")
	_assert(not weapon.try_fire(), "cannot fire while reloading")
	_assert_eq(weapon.magazine, 0, "no rounds consumed during a reload")


func test_damage_indicator() -> void:
	var indicator := DamageIndicator.new()
	indicator.animation_duration = 0.05
	root.add_child(indicator)

	var label := indicator.create_indicator_label(-25)
	_assert(label != null, "a label is created")
	_assert_eq(label.text, "-25", "label shows the damage value")
	_assert_eq(label.modulate, Color.RED, "negative values render red")
	_assert_eq(indicator.get_child_count(), 1, "label is parented to the indicator")

	var heal_label := indicator.create_indicator_label(40)
	_assert_eq(heal_label.modulate, Color.GREEN, "positive values render green")

	indicator.queue_free()


func test_enemy_spawner() -> void:
	# A packed scene with a Node3D root, so instantiate() yields spawnable nodes.
	var template := Node3D.new()
	template.name = "Enemy"
	var packed := PackedScene.new()
	_assert(packed.pack(template) == OK, "template packs into a PackedScene")

	# The spawner is added to the tree under a container, standing in for a
	# current_scene, and drives its own wave logic.
	var container := Node3D.new()
	container.name = "Level"
	root.add_child(container)

	var spawner := EnemySpawner.new()
	spawner.name = "EnemySpawner"
	spawner.enemies = [packed]
	spawner.enemies_per_wave = 3
	spawner.first_wave_delay = 0.05
	spawner.wave_interval = 0.05
	spawner.wave_clear_delay = 0.05
	spawner.max_waves = 1
	container.add_child(spawner)

	# Pointed at the container explicitly, because a SceneTree script has no
	# current_scene for the spawner to fall back on.
	spawner.spawn_parent_path = NodePath("..")

	# A shared dict rather than captured locals: a lambda captures by value, so
	# appending to a captured Array would not be visible here.
	var log := {"started": [] as Array[int], "cleared": [] as Array[int]}
	spawner.wave_started.connect(func(wave: int): log["started"].append(wave))
	spawner.wave_cleared.connect(func(wave: int): log["cleared"].append(wave))

	spawner.spawn_wave_now()
	_assert_eq(log["started"].size(), 1, "one wave started")
	_assert_eq(log["started"][0], 1, "wave numbering starts at 1")
	_assert_eq(_count_spawned(container, spawner), 3, "a full wave was spawned")

	# A wave is only cleared once it drops below a full complement and the clear
	# delay passes, so a full wave standing does not count as cleared.
	spawner._process(1.0)
	_assert_eq(log["cleared"].size(), 0, "a full wave is not cleared")

	# Free the wave's enemies the way a real kill would. The spawner skips nodes
	# already queued for deletion, so the count drops without waiting a frame.
	for child in container.get_children():
		if child != spawner:
			child.queue_free()

	spawner._recount_alive()
	_assert_eq(spawner._alive, 0, "freed enemies leave the alive count")

	for i in 20:
		spawner._process(0.05)

	_assert_eq(log["cleared"].size(), 1, "clearing the wave emits wave_cleared")
	_assert_eq(log["cleared"][0], 1, "cleared wave number matches")

	# max_waves is 1, so no further wave is scheduled.
	_assert_eq(spawner._time_to_next_wave, -1.0, "spawner stops after max_waves")

	container.queue_free()
	template.free()


## Counts direct children of [param parent] tagged as spawned by [param spawner].
func _count_spawned(parent: Node, spawner: Object) -> int:
	var count := 0
	for child in parent.get_children():
		if child.has_meta(&"spawner") and child.get_meta(&"spawner") == spawner:
			count += 1
	return count


func test_projectile_expiry() -> void:
	var projectile := Projectile.new()
	projectile.name = "Projectile"

	var hit_box := HitBox.new()
	hit_box.name = "HitBox"
	hit_box.damage = 20
	projectile.add_child(hit_box)

	# Added to the tree so _ready resolves the HitBox and Area3D monitoring is
	# live, then driven manually since SceneTree._init has no frames of its own.
	root.add_child(projectile)
	projectile._ready()

	_assert(projectile.enabled, "a fresh projectile is enabled")
	_assert(hit_box.monitoring, "a fresh projectile monitors")

	projectile.expire()
	_assert(not projectile.enabled, "expire disables the projectile")
	_assert(not hit_box.monitoring, "expire stops the HitBox monitoring")

	# An expired projectile must not damage anything, even if it is still
	# touching a target.
	var target := _make_hurt_box(100, 0.0)
	projectile._on_hit_box_area_entered(target)
	_assert_eq(target.health, 100, "an expired projectile deals no damage")

	# Lifetime queues the projectile for deletion once it passes the limit.
	# queue_free is deferred to the end of the frame, and a SceneTree script
	# drives no frames of its own, so the queueing flag is what can be checked.
	var timed := Projectile.new()
	timed.lifetime = 0.5
	root.add_child(timed)
	timed._ready()

	for i in 60:
		timed._physics_process(0.02)
		if timed.is_queued_for_deletion():
			break

	_assert(timed.is_queued_for_deletion(), "lifetime frees the projectile")
	_assert(timed.age() >= 0.5, "age accumulated to the lifetime")

	# A projectile with no lifetime limit outlives the same span.
	var endless := Projectile.new()
	endless.lifetime = 0.0
	root.add_child(endless)
	endless._ready()

	for i in 60:
		endless._physics_process(0.02)

	_assert(not endless.is_queued_for_deletion(), "a zero lifetime never expires on its own")
	endless.queue_free()

	projectile.queue_free()


## A projectile instantiated by a Weapon has its config assigned after _ready has
## already run, so apply_weapon_config must be re-callable and must find the
## HitBox on its own.
func test_projectile_weapon_config() -> void:
	var config := GunConfig.new()
	config.damage = 33

	var hit_box := HitBox.new()
	hit_box.name = "HitBox"

	var projectile := Projectile.new()
	projectile.add_child(hit_box)
	root.add_child(projectile)

	projectile._ready()
	_assert_eq(hit_box.damage, 10, "an unarmed projectile keeps the default damage")

	# What Weapon._spawn_projectile does once the instance is in the tree.
	projectile.weapon_config = config
	projectile.apply_weapon_config()
	_assert_eq(hit_box.weapon_config, config, "the HitBox reads the firing config")
	_assert_eq(hit_box.damage, 33, "damage is re-read from the config")

	projectile.queue_free()


## An enemy body is the damage source, so its HitBox applies on overlap without
## an external caller.
func test_hit_box_auto_apply() -> void:
	var target := _make_hurt_box(100, 0.0)

	var box := HitBox.new()
	box.auto_apply = true
	box.damage = 15
	root.add_child(box)
	box._ready()

	box._on_area_entered(target)
	_assert_eq(target.health, 85, "auto_apply damaged the entered HurtBox")

	# An inactive box stays inert even with auto_apply on.
	target.revive()
	box.set_active(false)
	box._on_area_entered(target)
	_assert_eq(target.health, 100, "an inactive auto_apply box deals no damage")

	# Anything that is not a HurtBox is ignored.
	box.set_active(true)
	box._on_area_entered(Area3D.new())
	_assert_eq(target.health, 100, "a plain Area3D is ignored")

	box.queue_free()


func test_health_bar_tracks() -> void:
	var hurt_box := _make_hurt_box(80, 0.0)

	var bar := HealthBar.new()
	_built.append(bar)
	bar._ready()
	bar.set_hurt_box(hurt_box)

	_assert_eq(bar.max_value, 80, "the bar adopts the HurtBox maximum")
	_assert_eq(bar.value, 80, "the bar starts at the current health")

	var seen: Array[int] = []
	bar.health_changed.connect(func(value: int, _maximum: int): seen.append(value))

	hurt_box.take_damage(30)
	_assert_eq(bar.value, 50, "the bar follows damage")

	hurt_box.take_damage(999)
	_assert_eq(bar.value, 0, "the bar clamps at zero rather than going negative")
	_assert_eq(seen, [50, 0], "health_changed reported both updates")

	# Rebinding to the same box must not duplicate the connection.
	bar.set_hurt_box(hurt_box)
	seen.clear()
	hurt_box.revive()
	hurt_box.take_damage(10)
	_assert_eq(seen.size(), 1, "rebinding the same HurtBox does not double-report")


func test_health_bar_revive() -> void:
	var hurt_box := _make_hurt_box(50, 0.0)
	hurt_box.invulnerability_time = 0.0

	var bar := HealthBar.new()
	_built.append(bar)
	bar._ready()
	bar.set_hurt_box(hurt_box)

	hurt_box.take_damage(50)
	_assert_eq(hurt_box.health, 0, "the target is dead")
	_assert_eq(bar.value, 0, "the bar empties on death")

	# The bar follows a revive without being rebound, which is what a respawn
	# does: the same HurtBox comes back to life.
	hurt_box.revive()
	bar.refresh()
	_assert_eq(bar.value, 50, "the bar refills on revive")

	# Without a HurtBox the bar still works as a plain readout.
	var standalone := HealthBar.new()
	_built.append(standalone)
	standalone._ready()
	standalone.set_health(3, 7)
	_assert_eq(standalone.value, 3, "set_health applies without a HurtBox")
	_assert_eq(standalone.max_value, 7, "set_health sets the maximum")


## The player scene must arrive with the combat, hurt, weapon and shake nodes the
## integration depends on, since a missing one fails silently at runtime.
func test_player_scene_wiring() -> void:
	var scene: PackedScene = load("res://player/player.tscn")
	_assert(scene != null, "player.tscn loads")
	if scene == null:
		return

	var player := scene.instantiate() as Player
	root.add_child(player)

	_assert(player.get_node_or_null(^"Combat") is PlayerCombat, "the player drives a PlayerCombat")
	_assert(player.get_node_or_null(^"HurtBox") is HurtBox, "the player has a HurtBox")

	var combat := player.get_node_or_null(^"Combat") as PlayerCombat
	var weapon := combat.get_node_or_null(^"Weapon") as Weapon
	_assert(weapon != null, "the combat node carries a Weapon")
	if weapon != null:
		_assert(weapon.config != null, "the weapon has a GunConfig")
		_assert(weapon.magazine > 0, "the magazine starts loaded")
		_assert(weapon.bullet_scene != null, "the weapon spawns the bullet scene")

	var shake := player.get_node_or_null(^"Target/Camera3D/CameraShake") as CameraShake
	_assert(shake != null, "the camera carries a CameraShake")

	player.queue_free()


## Death must stop input and restore the player, with health intact, afterwards.
func test_player_respawn() -> void:
	var scene: PackedScene = load("res://player/player.tscn")
	if scene == null:
		_assert(false, "player.tscn loads")
		return

	var player := scene.instantiate() as Player
	root.add_child(player)
	player.respawn_delay = 0.0

	var hurt_box := player.get_node_or_null(^"HurtBox") as HurtBox
	if hurt_box == null:
		_assert(false, "the player has a HurtBox")
		player.queue_free()
		return

	var start := player.global_position
	player.global_position = start + Vector3(0.0, 5.0, 0.0)
	_assert_eq(player.health(), 100, "the player starts at full health")

	# A lethal hit, the way an enemy body would deliver it.
	var attacker := HitBox.new()
	attacker.damage = 999
	attacker.auto_apply = true
	root.add_child(attacker)
	attacker._ready()
	attacker._on_area_entered(hurt_box)
	attacker.queue_free()

	_assert_eq(hurt_box.health, 0, "the player died")
	_assert(player.is_downed, "the player is downed")
	_assert_eq(player.velocity, Vector3.ZERO, "a downed player stops moving")

	# respawn_delay is zero, so the next physics tick brings the player back.
	player._physics_process(0.016)

	_assert(not player.is_downed, "the player is back up")
	_assert_eq(player.global_position.distance_to(start), 0.0, "the player returned to the start")
	_assert_eq(player.health(), 100, "the player respawns with full health")
	_assert(not hurt_box.is_invulnerable, "respawning clears i-frames")

	player.queue_free()


## The enemy scene must carry both halves of the damage contract: something to
## take damage, and something to deal it.
func test_enemy_scene_wiring() -> void:
	var scene: PackedScene = load("res://enemy/enemy.tscn")
	_assert(scene != null, "enemy.tscn loads")
	if scene == null:
		return

	var enemy := scene.instantiate()
	root.add_child(enemy)

	var hurt_box := enemy.get_node_or_null(^"HurtBox") as HurtBox
	_assert(hurt_box != null, "the enemy has a HurtBox")
	if hurt_box != null:
		# One hit kills, preserving the demo's feel.
		_assert_eq(hurt_box.max_health, 1, "an enemy dies in one hit")
		_assert_eq(hurt_box.invulnerability_time, 0.0, "enemy hits are not i-framed")

	var hit_box := enemy.get_node_or_null(^"HitBox") as HitBox
	_assert(hit_box != null, "the enemy has a HitBox")
	if hit_box != null:
		_assert(hit_box.auto_apply, "the enemy body applies its own damage")
		_assert(hit_box.damage > 0, "the enemy deals damage")
		_assert(hit_box.collision_mask != 0, "the enemy HitBox detects a layer")

	enemy.queue_free()


## The HUD must reflect the systems it reads rather than showing placeholders, and
## must survive a respawn without being rebound.
func test_combat_hud() -> void:
	var level := Node3D.new()
	level.name = "Level"
	root.add_child(level)

	var player_scene: PackedScene = load("res://player/player.tscn")
	var player := player_scene.instantiate() as Player
	player.name = "Player"
	level.add_child(player)

	var spawner := EnemySpawner.new()
	spawner.name = "EnemySpawner"
	level.add_child(spawner)

	var hud_scene: PackedScene = load("res://src/ui/combat_hud.tscn")
	_assert(hud_scene != null, "combat_hud.tscn loads")
	if hud_scene == null:
		level.queue_free()
		return

	var hud := hud_scene.instantiate() as CombatHUD
	level.add_child(hud)

	var hurt_box := player.get_node_or_null(^"HurtBox") as HurtBox
	var health_label := hud.get_node_or_null(
			hud.health_label_path) as Label
	var ammo_label := hud.get_node_or_null(hud.ammo_label_path) as Label
	var wave_label := hud.get_node_or_null(hud.wave_label_path) as Label

	_assert(hurt_box != null, "the HUD's player has a HurtBox")
	_assert(health_label != null and ammo_label != null and wave_label != null,
			"the HUD scene has all three labels")

	if hurt_box == null or health_label == null or ammo_label == null or wave_label == null:
		level.queue_free()
		return

	hud._refresh()
	_assert_eq(health_label.text, "100 / 100", "the HUD shows full health on the first refresh")

	hurt_box.take_damage(40)
	hud._refresh()
	_assert_eq(health_label.text, "60 / 100", "the HUD follows damage")

	# A respawn revives without emitting hurt, so the HUD must re-read on refresh.
	hurt_box.revive()
	hud._refresh()
	_assert_eq(health_label.text, "100 / 100", "the HUD follows a revive")

	var combat := player.get_node_or_null(^"Combat") as PlayerCombat
	_assert(combat != null, "the HUD's player has a PlayerCombat")
	if combat != null:
		var weapon := combat.get_node_or_null(^"Weapon") as Weapon
		_assert(weapon != null, "the combat node has a Weapon")
		if weapon != null:
			_assert_eq(ammo_label.text, "%d / %d" % [weapon.magazine, weapon.reserve],
					"the HUD shows the magazine and reserve")

	# A wave number only appears once the spawner reports one.
	_assert_eq(wave_label.text, hud.wave_placeholder, "the wave is a placeholder before wave 1")
	spawner.wave_started.emit(1)
	_assert_eq(hud.wave(), 1, "the HUD recorded the wave")
	_assert_eq(wave_label.text, "Wave 1", "the HUD shows the wave number")
	spawner.wave_started.emit(2)
	_assert_eq(wave_label.text, "Wave 2", "the HUD follows later waves")

	level.queue_free()


## An enemy's body and its own HurtBox occupy the same space, so if the enemy
## HitBox and HurtBox shared a layer the enemy would damage itself on spawn. The
## layers must separate "things I hit" from "things that hit me".
func test_collision_layers() -> void:
	var player_scene: PackedScene = load("res://player/player.tscn")
	var enemy_scene: PackedScene = load("res://enemy/enemy.tscn")

	var player := player_scene.instantiate() as Player
	var enemy := enemy_scene.instantiate()
	root.add_child(player)
	root.add_child(enemy)

	var player_hurt := player.get_node_or_null(^"HurtBox") as HurtBox
	var enemy_hurt := enemy.get_node_or_null(^"HurtBox") as HurtBox
	var enemy_hit := enemy.get_node_or_null(^"HitBox") as HitBox
	var bullet_scene: PackedScene = load("res://player/bullet/bullet.tscn")
	var bullet := bullet_scene.instantiate()
	var bullet_hit := bullet.get_node_or_null(^"HitBox") as HitBox

	_assert(player_hurt != null and enemy_hurt != null, "both sides have a HurtBox")
	_assert(enemy_hit != null, "the enemy has a HitBox")
	_assert(bullet_hit != null, "the bullet has a HitBox")
	if player_hurt == null or enemy_hurt == null or enemy_hit == null or bullet_hit == null:
		player.queue_free()
		enemy.queue_free()
		return

	# collision_layer and collision_mask are already bitmasks in Godot, so they
	# are combined with a bitwise AND directly. No shift: the editor's "layer 3"
	# is the value 4, not 2.
	var enemy_hurt_layer: int = enemy_hurt.collision_layer
	var player_hurt_layer: int = player_hurt.collision_layer

	# The enemy's own HurtBox must be invisible to its own HitBox, or the enemy
	# damages itself the moment it spawns.
	_assert_eq(enemy_hit.collision_mask & enemy_hurt_layer, 0,
			"an enemy HitBox does not detect its own HurtBox")

	# The enemy's HitBox must still reach the player, or contact damage is dead.
	_assert(enemy_hit.collision_mask & player_hurt_layer != 0,
			"an enemy HitBox detects the player")

	# Projectiles must reach both, or shooting stops working.
	_assert(bullet_hit.collision_mask & enemy_hurt_layer != 0,
			"a projectile detects an enemy HurtBox")
	_assert(bullet_hit.collision_mask & player_hurt_layer != 0,
			"a projectile can also hit the player")

	player.queue_free()
	enemy.queue_free()
	bullet.free()


func test_camera_shake() -> void:
	var camera := Camera3D.new()
	camera.name = "Camera3D"

	var shake := CameraShake.new()
	shake.name = "CameraShake"
	shake.decay = 0.5
	shake.idle_threshold = 0.001
	shake.camera_path = NodePath("../Camera3D")

	camera.add_child(shake)
	root.add_child(camera)

	shake._ready()
	shake.start(0.5, 1.0)
	_assert(shake._amplitude > 0.0, "shake started")

	# Run the shake to completion.
	for i in 60:
		shake._process(0.05)

	_assert_eq(shake._amplitude, 0.0, "amplitude decays to zero")
	_assert_eq(camera.h_offset, 0.0, "h_offset returns to zero")
	_assert_eq(camera.v_offset, 0.0, "v_offset returns to zero")

	# A second shake during a running one takes the stronger amplitude rather
	# than replacing it, so a gunshot cannot weaken an explosion.
	shake.start(0.2, 0.5)
	shake.start(0.2, 0.2)
	_assert_eq(shake._amplitude, 0.5, "overlapping shake keeps the stronger force")
	_assert_eq(shake._remaining, 0.2, "overlapping shake keeps the longer duration")

	# stop() returns the camera to zero immediately, mid-shake.
	shake._process(0.016)
	shake.stop()
	_assert_eq(camera.h_offset, 0.0, "stop resets h_offset")
	_assert_eq(camera.v_offset, 0.0, "stop resets v_offset")
	_assert_eq(shake._amplitude, 0.0, "stop clears the amplitude")

	camera.queue_free()


func test_camera_shake_finds_own_camera() -> void:
	# No camera_path: the shake must find the camera it is parented under.
	var camera := Camera3D.new()
	camera.name = "Camera3D"

	var shake := CameraShake.new()
	camera.add_child(shake)
	root.add_child(camera)

	shake._ready()
	_assert(shake._camera == camera, "shake resolves its parent camera without a path")

	camera.queue_free()
