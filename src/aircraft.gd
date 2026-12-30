class_name Aircraft
extends Node3D
## Semi-realistic twin-engine GA flight model + Seneca V visual rig.

signal engine_failed(side: int)
signal took_off
signal touched_down(vertical_fpm: float, bank_deg: float)
signal gear_toggled(down: bool)

const MODEL_PATH := "res://assets/models/aircraft/seneca_v.glb"

const RHO := 1.225
const MASS := 1900.0
const WING_AREA := 18.5
const CL0 := 0.25
const CL_ALPHA := 5.8
const CL_MAX := 1.85
const CD0 := 0.032
const K_INDUCED := 0.05
const THRUST_MAX := 6600.0
const THRUST_POWER := 250000.0
const GRAVITY := 9.81
const V_ROTATE := 38.0
const GROUND_Y := 0.06

var velocity := Vector3.ZERO
var ang_vel := Vector3.ZERO

var throttle_l := 0.0
var throttle_r := 0.0
var rpm_l := 0.0
var rpm_r := 0.0
var engines_on := [true, true]
var failed_engine := -1

var flaps := 0.0
var gear_down := true
var brakes := false

var on_ground := true
var stall := false
var controls_enabled := true

var agl := 0.0
var airspeed_kt := 0.0
var ground_speed_kt := 0.0
var vertical_fpm := 0.0
var heading_deg := 0.0
var pitch_deg := 0.0
var bank_deg := 0.0
var altitude_ft := 0.0
var ground_surface := "asphalt"

var _heading := 0.0
var _was_ground := true
var _air_time := 0.0
var _ground_y := GROUND_Y
var _ground_normal := Vector3.UP

var visual: Node3D
var _prop_pivots := []
var _prop_discs := []
var _blades := []
var _spin_angle := 0.0
var _turbulence_clock := 0.0
var _vortex_nodes: Array[MeshInstance3D] = []

func _ready() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	visual.rotation.y = PI
	add_child(visual)

	var packed: PackedScene = load(MODEL_PATH)
	if packed == null:
		push_error("Aircraft model missing: " + MODEL_PATH)
		return
	var model := packed.instantiate()
	visual.add_child(model)
	_setup_props(model)
	_setup_vortices()
	_reset_ground_visual()

func _setup_vortices() -> void:
	for side in [-1.0, 1.0]:
		var tip := MeshInstance3D.new()
		tip.name = "WingtipVortex"
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.035
		mesh.bottom_radius = 0.035
		mesh.height = 7.0
		tip.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.76, 0.83, 0.9, 0.15)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tip.material_override = mat
		tip.position = Vector3(side * 5.1, 0.0, 0.6)
		add_child(tip)
		_vortex_nodes.append(tip)

func _setup_props(model: Node) -> void:
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	for side in ["L", "R"]:
		var blades := []
		var spinner: MeshInstance3D = null
		for mi in meshes:
			var n: String = mi.name
			if n.begins_with("Prop_%s_blade" % side):
				blades.append(mi)
			elif n == "Spinner_%s" % side:
				spinner = mi
		if blades.is_empty():
			continue
		# The prop axis is the spinner centre, NOT the first blade's centre.
		var center := Vector3.ZERO
		if spinner and spinner.mesh:
			center = spinner.global_transform * spinner.mesh.get_aabb().get_center()
		else:
			for b in blades:
				center += b.global_transform * b.mesh.get_aabb().get_center()
			center /= float(blades.size())
		var parent: Node = blades[0].get_parent()
		var pivot := Node3D.new()
		pivot.name = "PropPivot_%s" % side
		parent.add_child(pivot)
		pivot.global_position = center
		for b in blades:
			b.reparent(pivot, true)
		_prop_pivots.append(pivot)
		_blades.append_array(blades)
		# motion-blur disc
		var disc := MeshInstance3D.new()
		disc.name = "PropDisc_%s" % side
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.98
		cyl.bottom_radius = 0.98
		cyl.height = 0.02
		disc.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.12, 0.13, 0.16)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		disc.material_override = mat
		parent.add_child(disc)
		disc.global_position = center
		disc.rotation.x = PI * 0.5
		_prop_discs.append(disc)

func _reset_ground_visual() -> void:
	pass

func reset_state(pos: Vector3, basis: Basis) -> void:
	global_transform = Transform3D(basis.orthonormalized(), pos)
	velocity = Vector3.ZERO
	ang_vel = Vector3.ZERO
	throttle_l = 0.0
	throttle_r = 0.0
	rpm_l = 0.0
	rpm_r = 0.0
	engines_on = [true, true]
	failed_engine = -1
	flaps = 0.0
	gear_down = true
	brakes = false
	on_ground = true
	_was_ground = true
	_air_time = 0.0
	stall = false
	var fwd := -basis.z
	_heading = atan2(fwd.x, -fwd.z)

func fail_engine(side: int) -> void:
	if failed_engine >= 0:
		return
	failed_engine = side
	engines_on[side] = false
	emit_signal("engine_failed", side)

func toggle_flaps(delta_step: float) -> void:
	flaps = clampf(snappedf(flaps + delta_step, 0.33), 0.0, 1.0)

func toggle_gear() -> void:
	gear_down = not gear_down
	emit_signal("gear_toggled", gear_down)

func _sample_ground() -> void:
	var world := get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	if space == null:
		return
	var from := global_position + Vector3.UP * 4000.0
	var to := global_position - Vector3.UP * 60.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		_ground_y = GROUND_Y
		_ground_normal = Vector3.UP
		ground_surface = "asphalt"
		return
	_ground_y = hit.position.y
	_ground_normal = hit.normal
	var collider: Object = hit.collider
	if collider != null and collider.has_meta("surface"):
		ground_surface = String(collider.get_meta("surface"))
	else:
		ground_surface = "grass"

func _physics_process(dt: float) -> void:
	if not controls_enabled:
		return

	var pitch_in := Input.get_action_strength("pitch_up") - Input.get_action_strength("pitch_down")
	var roll_in := Input.get_action_strength("roll_right") - Input.get_action_strength("roll_left")
	var yaw_in := Input.get_action_strength("yaw_right") - Input.get_action_strength("yaw_left")
	var thr_in := Input.get_action_strength("throttle_up") - Input.get_action_strength("throttle_down")
	brakes = Input.is_action_pressed("brakes")

	throttle_l = clampf(throttle_l + thr_in * 0.55 * dt, 0.0, 1.0)
	throttle_r = clampf(throttle_r + thr_in * 0.55 * dt, 0.0, 1.0)

	var tgt_l := throttle_l if engines_on[0] else 0.0
	var tgt_r := throttle_r if engines_on[1] else 0.0
	rpm_l = lerpf(rpm_l, tgt_l, 1.0 - exp(-1.8 * dt))
	rpm_r = lerpf(rpm_r, tgt_r, 1.0 - exp(-1.8 * dt))

	# visual props
	var spin := (rpm_l + rpm_r) * 26.0
	_spin_angle = fmod(_spin_angle + spin * dt, TAU)
	for p in _prop_pivots:
		p.rotation.z = _spin_angle
	var disc_alpha := clampf(((rpm_l + rpm_r) * 0.5 - 0.25) * 0.7, 0.0, 0.22)
	for d in _prop_discs:
		var m: StandardMaterial3D = d.material_override
		m.albedo_color.a = disc_alpha

	var b := global_transform.basis.orthonormalized()
	var fwd := -b.z
	var up := b.y
	var right := b.x

	var speed := velocity.length()
	ground_speed_kt = Vector2(velocity.x, velocity.z).length() * 1.94384
	var vdir := velocity / maxf(speed, 0.0001)

	var vb := b.transposed() * velocity
	var fwd_speed := -vb.z
	var aoa := 0.0
	if speed > 2.0 and fwd_speed > 0.5:
		aoa = atan2(-vb.y, fwd_speed)

	var cl := CL0 + flaps * 0.55 + CL_ALPHA * aoa
	var cl_limit := CL_MAX + flaps * 0.3
	stall = absf(aoa) > deg_to_rad(16.0) and speed > 7.0 and not on_ground
	if stall:
		cl = clampf(cl, -0.9, 0.9)
	cl = clampf(cl, -cl_limit, cl_limit)

	var q := 0.5 * RHO * speed * speed
	var lift := q * WING_AREA * cl
	var cd := CD0 + K_INDUCED * cl * cl + flaps * 0.02
	if gear_down:
		cd += 0.012
	var drag := q * WING_AREA * cd
	var thrust := 0.0
	var rpm_mix := (rpm_l + rpm_r) * 0.5
	if rpm_mix > 0.01:
		thrust = minf(THRUST_MAX * rpm_mix, THRUST_POWER * rpm_mix / maxf(speed, 8.0))

	var force := Vector3.ZERO
	force += fwd * thrust
	force += up * lift
	if speed > 0.1:
		force -= vdir * drag
	force += Vector3.DOWN * (MASS * GRAVITY)
	force -= right * (vb.x * 95.0)

	velocity += (force / MASS) * dt
	_turbulence_clock += dt
	if speed > 26.0:
		var wake := clampf((speed - 26.0) / 38.0, 0.0, 1.0)
		velocity += Vector3(sin(_turbulence_clock * 0.7), sin(_turbulence_clock * 1.1), cos(_turbulence_clock * 0.55)) * wake * 0.10 * dt
	for vortex in _vortex_nodes:
		vortex.visible = speed > 22.0 and not on_ground
		vortex.scale.z = clampf((speed - 22.0) / 32.0, 0.0, 1.0)

	var prev_vy := velocity.y
	global_position += velocity * dt

	_sample_ground()
	var contact := global_position.y <= _ground_y + 0.005
	if contact:
		global_position.y = _ground_y
		if velocity.y < 0.0:
			velocity.y = 0.0
		on_ground = true
		var hs := Vector2(velocity.x, velocity.z)
		var decel := 3.5 if brakes else 0.18
		if not brakes:
			match ground_surface:
				"grass":
					decel = 1.6
				"water":
					decel = 3.0
				"asphalt":
					decel = 0.12
		var new_len := maxf(hs.length() - decel * dt, 0.0)
		if hs.length() > 0.001:
			hs = hs.normalized() * new_len
		velocity.x = hs.x
		velocity.z = hs.y
	else:
		on_ground = false

	if on_ground:
		var spd := Vector2(velocity.x, velocity.z).length()
		if spd > 0.5:
			var asym_yaw := 0.0
			if failed_engine >= 0:
				var live := rpm_r if failed_engine == 0 else rpm_l
				asym_yaw = (0.18 if failed_engine == 1 else -0.18) * live
			_heading += (yaw_in * 0.55 + asym_yaw) * clampf(spd / 12.0, 0.0, 1.0) * dt
		var pitch_ground := 0.0
		if spd > 30.0:
			pitch_ground = clampf(pitch_in, 0.0, 1.0) * deg_to_rad(12.0) \
				* clampf((spd - 30.0) / 6.0, 0.0, 1.0)
		var tf := Vector3(sin(_heading) * cos(pitch_ground), sin(pitch_ground),
			-cos(_heading) * cos(pitch_ground))
		var tb := Basis.looking_at(tf, Vector3.UP)
		var k := 1.0 - exp(-6.0 * dt)
		global_transform.basis = global_transform.basis.slerp(tb, k).orthonormalized()
		# keep the nose pointed along ground track without losing speed
		if spd > 0.2:
			var horiz := Vector2(velocity.x, velocity.z)
			var tdir := Vector2(tf.x, tf.z).normalized()
			var ndir := (horiz / spd).lerp(tdir, clampf(dt * 3.0, 0.0, 1.0)).normalized()
			velocity.x = ndir.x * spd
			velocity.z = ndir.y * spd
	else:
		var pitch_rate := pitch_in * clampf(0.35 + q * 0.0012, 0.35, 1.1)
		var roll_rate := -roll_in * clampf(0.7 + q * 0.0035, 0.7, 2.4)
		var yaw_rate := -yaw_in * clampf(0.25 + q * 0.0007, 0.25, 0.8)
		if failed_engine >= 0:
			var live := rpm_r if failed_engine == 0 else rpm_l
			var side := 1.0 if failed_engine == 1 else -1.0
			yaw_rate += side * 0.10 * live
			pitch_rate -= 0.10 * live
		if stall:
			pitch_rate -= 0.55
		var target_rates := Vector3(pitch_rate, yaw_rate, roll_rate)
		ang_vel = ang_vel.lerp(target_rates, 1.0 - exp(-4.5 * dt))
		var dq := Quaternion(Vector3.RIGHT, ang_vel.x * dt) \
			* Quaternion(Vector3.UP, ang_vel.y * dt) \
			* Quaternion(Vector3.BACK, ang_vel.z * dt)
		global_transform.basis = (global_transform.basis * Basis(dq)).orthonormalized()

	if _was_ground and not on_ground:
		_air_time = 0.0
		emit_signal("took_off")
	if not _was_ground and on_ground:
		var fpm := prev_vy * 196.85
		emit_signal("touched_down", fpm, bank_deg)
		_air_time = 0.0
	_was_ground = on_ground
	if not on_ground:
		_air_time += dt

	# telemetry
	b = global_transform.basis.orthonormalized()
	fwd = -b.z
	up = b.y
	right = b.x
	agl = maxf(global_position.y - _ground_y, 0.0)
	airspeed_kt = velocity.length() * 1.94384
	vertical_fpm = velocity.y * 196.85
	altitude_ft = (global_position.y + 8.0) * 3.28084
	heading_deg = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	pitch_deg = rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0)))
	bank_deg = rad_to_deg(atan2(-right.y, up.y))
