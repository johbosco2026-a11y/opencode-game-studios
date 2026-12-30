class_name Projectile
extends RigidBody3D

## A [HitBox] that moves, damages what it touches, then retires.
##
## Replaces the demo's [code]bullet.gd[/code], which relied on the enemy polling
## its own contacts for a [code]Bullet[/code] instance. Damage is now declared by
## the projectile and delivered by [HitBox] area detection, so a projectile can
## damage any [HurtBox] on the configured layer rather than only enemies.
##
## The firing [Weapon] writes its [GunConfig] onto [member weapon_config] before
## the projectile can collide, so one projectile scene serves every weapon.

## Set false once the projectile has hit something, so it cannot damage twice on
## its way out of a target.
var enabled: bool = true

## Weapon that fired this. Supplies damage when
## [member HitBox.use_weapon_config] is set.
@export var weapon_config: GunConfig

## Seconds before the projectile frees itself. Zero uses the
## [member GunConfig.bullet_lifetime], and zero there means the projectile's own
## [member life] animation governs.
@export_range(0.0, 30.0, 0.1) var lifetime: float = 0.0

## [HitBox] on this projectile. Left empty, the first [HitBox] among this node's
## children is used, so a projectile scene needs no wiring to be configured.
@export var hit_box_path: NodePath

var _hit_box: HitBox
var _age: float = 0.0


func _ready() -> void:
	_hit_box = get_node_or_null(hit_box_path) as HitBox
	if _hit_box == null:
		_hit_box = _find_hit_box(self)

	if _hit_box != null:
		apply_weapon_config()
		_hit_box.area_entered.connect(_on_hit_box_area_entered)


## Pushes [member weapon_config] onto this projectile's [HitBox].
##
## Called by [method _ready] and again by the firing [Weapon], which assigns the
## config after instantiation. Without the second call a projectile would be built
## with no weapon and deal no damage. Safe to call more than once.
func apply_weapon_config() -> void:
	if _hit_box == null or weapon_config == null:
		return

	_hit_box.weapon_config = weapon_config
	_hit_box.use_weapon_config = true
	_hit_box.damage = weapon_config.damage


## Seconds this projectile has existed, including any time before [method _ready].
func age() -> float:
	return _age


func _physics_process(delta: float) -> void:
	if not enabled:
		return

	_age += delta

	var limit := lifetime
	if limit <= 0.0 and weapon_config != null:
		limit = weapon_config.bullet_lifetime

	if limit > 0.0 and _age >= limit:
		queue_free()


## Disables further damage and tells the [HitBox] to stop monitoring, so the
## projectile passes through whatever it just hit on its way out.
func _on_hit_box_area_entered(area: Area3D) -> void:
	if not enabled:
		return

	if area.has_method(&"take_damage"):
		area.take_damage(_hit_box.damage if _hit_box != null else 0)
		expire()
	elif area is HurtBox and _hit_box != null:
		_hit_box.apply_to(area as HurtBox)
		expire()


## Stops this projectile damaging anything, leaving it to expire on its own
## lifetime or the scene's animation.
func expire() -> void:
	enabled = false
	if _hit_box != null:
		_hit_box.set_active(false)


## Returns the first [HitBox] in the subtree, so an unconfigured projectile scene
## still damages what it touches.
func _find_hit_box(node: Node) -> HitBox:
	for child in node.get_children():
		if child is HitBox:
			return child as HitBox
		var found := _find_hit_box(child)
		if found != null:
			return found
	return null
