extends Node3D
## Told of the Sky flight chapter.

const GAME_TITLE := "Told of the Sky"

const AircraftScript := preload("res://src/aircraft.gd")
const HudScript := preload("res://src/hud.gd")
const MissionScript := preload("res://src/mission.gd")

var aircraft
var hud: Control
var mission
var camera: Camera3D
var cam_mode := 0
var paused := false
var mouse_look := Vector2.ZERO
var _shake_time := 0.0

func _ready() -> void:
	_register_inputs()
	_setup_world()
	_setup_airport()
	_build_runway()
	_setup_aircraft()
	_setup_camera()
	_setup_ui()

func _register_inputs() -> void:
	var bindings := {
		"pitch_up": [KEY_S, KEY_DOWN],
		"pitch_down": [KEY_W, KEY_UP],
		"roll_left": [KEY_A, KEY_LEFT],
		"roll_right": [KEY_D, KEY_RIGHT],
		"yaw_left": [KEY_Q],
		"yaw_right": [KEY_E],
		"throttle_up": [KEY_SHIFT],
		"throttle_down": [KEY_CTRL],
		"brakes": [KEY_SPACE],
		"flaps_down": [KEY_F],
		"flaps_up": [KEY_V],
		"gear_toggle": [KEY_G],
		"camera_toggle": [KEY_C],
		"engine_fail": [KEY_X],
		"pause": [KEY_P],
		"reset": [KEY_R],
	}
	for action in bindings:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)

func _setup_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.13, 0.19, 0.34)
	sky_mat.sky_horizon_color = Color(0.93, 0.48, 0.27)
	sky_mat.ground_horizon_color = Color(0.43, 0.30, 0.27)
	sky_mat.ground_bottom_color = Color(0.11, 0.14, 0.16)
	sky_mat.sun_angle_max = 14.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.74, 0.80)
	env.fog_density = 0.00025
	env.fog_aerial_perspective = 0.25
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-8, 135, 0)
	sun.light_color = Color(1.0, 0.62, 0.39)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 900.0
	add_child(sun)
	_build_cloud_layers()

func _build_cloud_layers() -> void:
	var clouds := Node3D.new()
	clouds.name = "CumulusLayers"
	add_child(clouds)
	for layer in 2:
		for i in 16:
			var puff := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius = 32.0 + float((i * 17) % 21)
			mesh.height = mesh.radius * 0.55
			puff.mesh = mesh
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.86, 0.75, 0.69, 0.25)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			puff.material_override = mat
			puff.position = Vector3(float((i * 311) % 1800) - 900.0, 720.0 + layer * 220.0, float((i * 479) % 2200) - 1100.0)
			clouds.add_child(puff)

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(30000, 30000)
	ground.mesh = plane
	ground.position.y = -0.6
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.235, 0.34, 0.16)
	gmat.roughness = 1.0
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ground.material_override = gmat
	add_child(ground)

func _setup_airport() -> void:
	if not ResourceLoader.exists(AirportInfo.ENV_PATH):
		push_warning("Airport model missing: " + AirportInfo.ENV_PATH)
		return
	var ps: PackedScene = load(AirportInfo.ENV_PATH)
	if ps == null:
		push_warning("Airport model failed to load")
		return
	var root := ps.instantiate()
	root.name = AirportInfo.ICAO
	var sc: float = AirportInfo.SCENERY_SCALE
	root.scale = Vector3(sc, 1.0, sc)
	add_child(root)
	var mat_cache := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var flat: float = mi.get_aabb().size.y * sc
		var has_mat := false
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				has_mat = true
				var bm: BaseMaterial3D = mat
				if bm.cull_mode != BaseMaterial3D.CULL_DISABLED:
					bm.cull_mode = BaseMaterial3D.CULL_DISABLED
				var sname: String = mi.mesh.surface_get_name(i).to_lower()
				if sname.contains("grass"):
					bm.albedo_color = Color(0.22, 0.34, 0.15)
				elif sname.contains("farm"):
					bm.albedo_color = Color(0.30, 0.28, 0.16)
				elif sname.contains("residential"):
					bm.albedo_color = Color(0.30, 0.34, 0.24)
				elif sname.contains("commercial"):
					bm.albedo_color = Color(0.27, 0.29, 0.27)
				elif sname.contains("industrial"):
					bm.albedo_color = Color(0.24, 0.25, 0.23)
				elif sname.contains("asphalt"):
					bm.albedo_color = Color(0.09, 0.095, 0.10)
				elif sname.contains("water"):
					bm.albedo_color = Color(0.06, 0.13, 0.18)
		if not has_mat:
			var low := String(mi.name).to_lower()
			var key := _env_key(low, flat)
			if not mat_cache.has(key):
				mat_cache[key] = _env_mat(key)
			mi.material_override = mat_cache[key]

func _env_key(name_low: String, height: float) -> String:
	if height > 1.0:
		return "building"
	if name_low.contains("apron") or name_low.contains("taxiway") or name_low.contains("runway") or name_low.contains("helipad") or name_low.contains("aeroway"):
		return "asphalt"
	if name_low.contains("water") or name_low.contains("basin") or name_low.contains("river") or name_low.contains("sea") or name_low.contains("pond"):
		return "water"
	if name_low.contains("wood") or name_low.contains("forest"):
		return "forest"
	if name_low.contains("farm") or name_low.contains("meadow") or name_low.contains("orchard") or name_low.contains("field"):
		return "field"
	if name_low.contains("sand") or name_low.contains("beach"):
		return "sand"
	if name_low.contains("rail"):
		return "rail"
	if name_low.contains("residential") or name_low.contains("commercial") or name_low.contains("industrial") or name_low.contains("retail"):
		return "urban"
	return "grass"

func _env_mat(key: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 0.96
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match key:
		"building":
			m.albedo_color = Color(0.62, 0.60, 0.55)
		"asphalt":
			m.albedo_color = Color(0.10, 0.105, 0.11)
		"water":
			m.albedo_color = Color(0.05, 0.11, 0.16)
		"forest":
			m.albedo_color = Color(0.10, 0.18, 0.08)
		"field":
			m.albedo_color = Color(0.28, 0.30, 0.15)
		"sand":
			m.albedo_color = Color(0.45, 0.40, 0.28)
		"rail":
			m.albedo_color = Color(0.14, 0.13, 0.12)
		"urban":
			m.albedo_color = Color(0.24, 0.27, 0.20)
		_:
			m.albedo_color = Color(0.20, 0.31, 0.14)
	return m

func _setup_aircraft() -> void:
	aircraft = AircraftScript.new()
	aircraft.name = "Aircraft"
	add_child(aircraft)
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	var start := AirportInfo.RWY_A + dir * 30.0
	var basis := Basis.looking_at(dir, Vector3.UP)
	aircraft.reset_state(Vector3(start.x, 0.06, start.z), basis)

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 68.0
	camera.near = 0.1
	camera.far = 8000.0
	add_child(camera)
	var b: Basis = aircraft.global_transform.basis
	camera.global_position = aircraft.global_position + b * Vector3(0.0, 4.5, 22.0)
	camera.look_at(aircraft.global_position + b * Vector3(0.0, 1.2, -12.0), Vector3.UP)
	camera.make_current()

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUDLayer"
	add_child(layer)
	hud = HudScript.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.setup(aircraft, null)

	mission = MissionScript.new()
	mission.name = "Mission"
	add_child(mission)
	mission.setup(aircraft)
	mission.engine_out_requested.connect(_on_engine_out_requested)
	mission.debrief.connect(_on_debrief)
	hud.setup(aircraft, mission)

func _on_engine_out_requested(side: int) -> void:
	if aircraft.failed_engine < 0:
		aircraft.fail_engine(side)

func _on_debrief(_text: String) -> void:
	pass

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and cam_mode == 0:
		mouse_look.x = clampf(mouse_look.x - event.relative.x * 0.025, -12.0, 12.0)
		mouse_look.y = clampf(mouse_look.y + event.relative.y * 0.018, -6.0, 8.0)

func _process(dt: float) -> void:
	_handle_keys()
	_update_camera(dt)

func _handle_keys() -> void:
	if Input.is_action_just_pressed("reset"):
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if Input.is_action_just_pressed("camera_toggle"):
		cam_mode = 1 - cam_mode
	if engine_controls_locked():
		return
	if Input.is_action_just_pressed("flaps_down"):
		aircraft.toggle_flaps(1.0 / 3.0)
	if Input.is_action_just_pressed("flaps_up"):
		aircraft.toggle_flaps(-1.0 / 3.0)
	if Input.is_action_just_pressed("gear_toggle"):
		aircraft.toggle_gear()
	if Input.is_action_just_pressed("engine_fail"):
		aircraft.fail_engine(1)

func engine_controls_locked() -> bool:
	return paused

func _toggle_pause() -> void:
	paused = not paused
	if aircraft:
		aircraft.set_physics_process(not paused)
	if mission:
		mission.set_process(not paused)
	if hud:
		hud.paused = paused

func _update_camera(dt: float) -> void:
	if aircraft == null or camera == null:
		return
	var b: Basis = aircraft.global_transform.basis
	var target_pos: Vector3
	var look_pos: Vector3
	var up: Vector3
	if cam_mode == 0:
		target_pos = aircraft.global_position + b * (Vector3(0.0, 3.4, 15.0) + Vector3(mouse_look.x, mouse_look.y, 0.0))
		look_pos = aircraft.global_position + b * Vector3(0.0, 1.5, -8.0)
		up = b.y.lerp(Vector3.UP, 0.65).normalized()
		var k := 1.0 - exp(-5.0 * dt)
		camera.global_position = camera.global_position.lerp(target_pos, k)
	else:
		target_pos = aircraft.global_position + b * Vector3(0.0, 1.18, 0.35)
		look_pos = aircraft.global_position + b * Vector3(0.0, 1.10, -20.0)
		up = b.y
		camera.global_position = target_pos
	if camera.global_position.distance_to(look_pos) > 0.25:
		camera.look_at(look_pos, up)
	_shake_time += dt * 28.0
	var shake := (0.025 if aircraft.on_ground and aircraft.ground_speed_kt > 8.0 else 0.008 if aircraft.stall else 0.0)
	if shake > 0.0:
		camera.position += Vector3(sin(_shake_time), cos(_shake_time * 0.83), 0.0) * shake

func _build_runway() -> void:
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var a := AirportInfo.RWY_A - dir * 80.0
	var b := AirportInfo.RWY_B + dir * 80.0

	var asphalt := SurfaceTool.new()
	asphalt.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_quad(asphalt,
		a - right * AirportInfo.RWY_HALF_WIDTH, b - right * AirportInfo.RWY_HALF_WIDTH,
		b + right * AirportInfo.RWY_HALF_WIDTH, a + right * AirportInfo.RWY_HALF_WIDTH, 0.03)
	var runway := MeshInstance3D.new()
	runway.name = "Runway"
	runway.mesh = asphalt.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.045, 0.048, 0.052)
	rmat.roughness = 0.92
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	runway.material_override = rmat
	add_child(runway)

	var marks := SurfaceTool.new()
	marks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var off: float = s * (AirportInfo.RWY_HALF_WIDTH - 1.3)
		_add_quad(marks,
			AirportInfo.RWY_A - dir * 4.0 + right * off - right * 0.6,
			AirportInfo.RWY_B + dir * 4.0 + right * off - right * 0.6,
			AirportInfo.RWY_B + dir * 4.0 + right * off + right * 0.6,
			AirportInfo.RWY_A - dir * 4.0 + right * off + right * 0.6, 0.05)
	var length := AirportInfo.RWY_A.distance_to(AirportInfo.RWY_B)
	var t := 45.0
	while t < length - 45.0:
		var p0 := AirportInfo.RWY_A + dir * t
		var p1 := AirportInfo.RWY_A + dir * (t + 30.0)
		_add_quad(marks,
			p0 - right * 0.45, p1 - right * 0.45,
			p1 + right * 0.45, p0 + right * 0.45, 0.055)
		t += 60.0
	for end in [[AirportInfo.RWY_A, -1.0], [AirportInfo.RWY_B, 1.0]]:
		for k in range(-3, 4):
			var base: Vector3 = end[0] - dir * (end[1] * 8.0)
			var c := base + right * (k * 3.4)
			_add_quad(marks,
				c - right * 0.9 - dir * 12.0, c - right * 0.9 + dir * 12.0,
				c + right * 0.9 + dir * 12.0, c + right * 0.9 - dir * 12.0, 0.055)
	var mk := MeshInstance3D.new()
	mk.name = "RunwayMarkings"
	mk.mesh = marks.commit()
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.82, 0.82, 0.79)
	mmat.roughness = 0.8
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mk.material_override = mmat
	add_child(mk)

	_add_runway_number(AirportInfo.RUNWAY_TEXT, AirportInfo.RWY_A + dir * 55.0, dir)
	_add_runway_number(AirportInfo.RECIP_TEXT, AirportInfo.RWY_B - dir * 55.0, dir)
	_build_valley_strip()

func _build_valley_strip() -> void:
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var center := AirportInfo.RWY_B + dir * 8000.0
	var a := center - dir * 270.0
	var b := center + dir * 270.0
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_quad(surf, a - right * 16.0, b - right * 16.0, b + right * 16.0, a + right * 16.0, 0.025)
	var strip := MeshInstance3D.new()
	strip.name = "ValleyBushStrip"
	strip.mesh = surf.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.31, 0.25, 0.15)
	strip.material_override = mat
	add_child(strip)
	for side in [-1.0, 1.0]:
		var sock := MeshInstance3D.new()
		var mast := CylinderMesh.new()
		mast.top_radius = 0.05
		mast.bottom_radius = 0.08
		mast.height = 8.0
		sock.mesh = mast
		sock.position = center + right * side * 24.0 + Vector3.UP * 4.0
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(1.0, 0.45, 0.12)
		sock.material_override = sm
		add_child(sock)
	for end in [a, b]:
		for side in [-1.0, 1.0]:
			var lamp := MeshInstance3D.new()
			lamp.mesh = SphereMesh.new()
			lamp.position = end + right * side * 18.0 + Vector3.UP * 0.6
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(0.3, 0.8, 1.0)
			lm.emission_enabled = true
			lm.emission = Color(0.2, 0.7, 1.0)
			lm.emission_energy_multiplier = 2.0
			lamp.material_override = lm
			add_child(lamp)

func _add_runway_number(text: String, pos: Vector3, dir: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 128
	lbl.pixel_size = 0.02
	lbl.modulate = Color(0.8, 0.8, 0.77)
	lbl.shaded = false
	lbl.position = Vector3(pos.x, 0.07, pos.z)
	var right := dir.cross(Vector3.UP).normalized()
	lbl.basis = Basis(right, dir, Vector3.UP).scaled(Vector3.ONE)
	add_child(lbl)

func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, y: float) -> void:
	var a := Vector3(p0.x, y, p0.z)
	var b := Vector3(p1.x, y, p1.z)
	var c := Vector3(p2.x, y, p2.z)
	var d := Vector3(p3.x, y, p3.z)
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.add_vertex(d)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)
