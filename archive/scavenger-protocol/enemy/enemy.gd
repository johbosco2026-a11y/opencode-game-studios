extends RigidBody3D


const ACCEL: float = 5.0
const DEACCEL: float = 20.0
const MAX_SPEED: float = 2.0
const ROT_SPEED: float = 1.0

var prev_advance: bool = false
var dying: bool = false
var rot_dir: float = 4.0

## Spin to apply on the first physics frame after death. Written by
## [method _queue_death], consumed by [method _apply_death], which is the only
## place holding a [PhysicsDirectBodyState3D].
var _pending_angular_velocity: Vector3 = Vector3.ZERO

@onready var gravity := Vector3(
		ProjectSettings.get_setting("physics/3d/default_gravity") * ProjectSettings.get_setting("physics/3d/default_gravity_vector")
)

@onready var _animation_player := $Enemy/AnimationPlayer as AnimationPlayer
@onready var _ray_floor := $Enemy/Skeleton/RayFloor as RayCast3D
@onready var _ray_wall := $Enemy/Skeleton/RayWall as RayCast3D

## Optional [HurtBox] giving this enemy health and floating damage numbers.
## Absent, the enemy still dies on the first hit the way the demo did.
@onready var _hurt_box := get_node_or_null(^"HurtBox") as HurtBox


func _ready() -> void:
	if _hurt_box == null:
		return

	# A lethal hit arrives through the HurtBox rather than through a physics
	# contact, so the death has to be started from the signal.
	_hurt_box.died.connect(_on_hurt_box_died)


## Starts the death for a hit that carried no contact normal, since a
## [HurtBox] does not know which way the projectile came from.
func _on_hurt_box_died() -> void:
	_queue_death(Vector3.ZERO, Vector3.UP, null)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var delta := state.get_step()
	var lin_velocity := state.get_linear_velocity()
	var grav := state.get_total_gravity()
	# get_total_gravity returns zero for the first few frames, leading to errors.
	if grav.is_zero_approx():
		grav = gravity

	lin_velocity += grav * delta # Apply gravity.
	var up := -grav.normalized()

	if dying:
		# A death queued by the HurtBox signal lands between physics steps, so the
		# pending spin is applied on the next step rather than immediately.
		if _pending_angular_velocity != Vector3.ZERO:
			_apply_death(state)
		state.set_linear_velocity(lin_velocity)
		return

	for i in state.get_contact_count():
		var contact_collider := state.get_contact_collider_object(i)
		var contact_normal := state.get_contact_local_normal(i)

		if is_instance_valid(contact_collider):
			if contact_collider is Projectile and contact_collider.enabled:
				_queue_death(contact_normal, up, contact_collider)
				_apply_death(state)
				return

	var advance: bool = _ray_floor.is_colliding() and not _ray_wall.is_colliding()

	var dir: Vector3 = ($Enemy/Skeleton as Node3D).get_transform().basis.z.normalized()
	var deaccel_dir: Vector3 = dir

	if advance:
		if dir.dot(lin_velocity) < MAX_SPEED:
			lin_velocity += dir * ACCEL * delta
		deaccel_dir = dir.cross(gravity).normalized()
	else:
		if prev_advance:
			rot_dir = 1

		dir = Basis(up, rot_dir * ROT_SPEED * (delta)) * dir
		$Enemy/Skeleton.set_transform(Transform3D().looking_at(-dir, up))

	var dspeed: float = deaccel_dir.dot(lin_velocity)
	dspeed -= DEACCEL * delta
	if dspeed < 0:
		dspeed = 0

	lin_velocity = lin_velocity - deaccel_dir * deaccel_dir.dot(lin_velocity) \
			+ deaccel_dir * dspeed

	state.set_linear_velocity(lin_velocity)
	prev_advance = advance


## Records that a hit landed and how to push this body away from it.
##
## Called both from the contact path in [method _integrate_forces] and from
## [HurtBox.died], so a projectile that deals lethal damage through its HitBox
## explodes exactly like one that physically struck the enemy. The ragdoll itself
## is applied in [method _integrate_forces], which is the only place with a
## [PhysicsDirectBodyState3D] to write through.
func _queue_death(contact_normal: Vector3, up: Vector3, projectile: Projectile) -> void:
	if dying:
		return

	dying = true
	axis_lock_angular_x = false
	axis_lock_angular_y = false
	axis_lock_angular_z = false
	collision_layer = 0

	# Stop the HurtBox too, so a lingering projectile cannot keep damaging a
	# corpse or fire died a second time. Deferred, because this usually runs from
	# inside the HurtBox's own died signal, where monitoring cannot be changed.
	if _hurt_box != null:
		_hurt_box.set_deferred(&"monitoring", false)
		_hurt_box.set_deferred(&"monitorable", false)

	if contact_normal.length_squared() > 0.0:
		_pending_angular_velocity = -contact_normal.cross(up).normalized() * 33.0

	if projectile != null:
		projectile.expire()


## Applies a queued death: ragdoll spin, impact animation, then the explode.
func _apply_death(state: PhysicsDirectBodyState3D) -> void:
	state.set_angular_velocity(_pending_angular_velocity)
	_pending_angular_velocity = Vector3.ZERO

	_animation_player.play(&"impact")
	_animation_player.queue(&"extra/explode")
	$SoundWalkLoop.stop()
	$SoundHit.play()


func _die() -> void:
	queue_free()
