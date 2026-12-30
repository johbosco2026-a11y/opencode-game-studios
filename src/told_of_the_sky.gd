extends Node3D
## Original aerial courier game built around the Seneca aircraft simulation.

const AIRCRAFT_SCRIPT := preload("res://src/aircraft.gd")
const MISSION_SCRIPT := preload("res://src/told_of_the_sky_mission.gd")
const HUD_SCRIPT := preload("res://src/told_of_the_sky_hud.gd")

var aircraft: Node3D
var mission: Node
var camera: Camera3D
var hud: Control
var _orbit := Vector2.ZERO
var _shake := 0.0

func _ready() -> void:
	InputMap.load_from_project_settings()
	_add_input("pitch_up", [KEY_S, KEY_DOWN]); _add_input("pitch_down", [KEY_W, KEY_UP])
	_add_input("roll_left", [KEY_A, KEY_LEFT]); _add_input("roll_right", [KEY_D, KEY_RIGHT])
	_add_input("yaw_left", [KEY_Q]); _add_input("yaw_right", [KEY_E])
	_add_input("throttle_up", [KEY_SHIFT]); _add_input("throttle_down", [KEY_CTRL])
	_add_input("brakes", [KEY_SPACE]); _add_input("flaps_down", [KEY_F]); _add_input("flaps_up", [KEY_V])
	_add_input("gear_toggle", [KEY_G]); _add_input("camera_toggle", [KEY_C]); _add_input("reset", [KEY_R])
	_build_world()
	_build_airfields()
	_build_aircraft()
	_build_camera_and_ui()

func _add_input(action: String, keys: Array) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new(); event.physical_keycode = key
		if not InputMap.action_has_event(action, event): InputMap.action_add_event(action, event)

func _build_world() -> void:
	var env_node := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new(); var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.11, 0.18, 0.32); sky_mat.sky_horizon_color = Color(0.94, 0.49, 0.26)
	sky_mat.ground_horizon_color = Color(0.42, 0.29, 0.27); sky_mat.ground_bottom_color = Color(0.12, 0.15, 0.18)
	sky.sky_material = sky_mat; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.55, 0.47); env.fog_density = 0.00023; env.fog_aerial_perspective = 0.35
	env_node.environment = env; add_child(env_node)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-10, 135, 0)
	sun.light_color = Color(1.0, 0.61, 0.4); sun.light_energy = 1.2; sun.shadow_enabled = true; add_child(sun)
	var terrain := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(30000, 30000)
	terrain.mesh = plane; terrain.position.y = -0.65
	var ground_mat := StandardMaterial3D.new(); ground_mat.albedo_color = Color(0.17, 0.27, 0.18); terrain.material_override = ground_mat; add_child(terrain)
	for i in 14:
		var ridge := MeshInstance3D.new(); var mountain := PrismMesh.new(); mountain.size = Vector3(500.0 + i * 17.0, 380.0 + (i % 4) * 60.0, 400.0)
		ridge.mesh = mountain; ridge.position = Vector3(-3600.0 + i * 550.0, -70.0, -2800.0 - (i % 3) * 260.0)
		var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.36, 0.39, 0.38)
		if i % 3 == 0: rm.albedo_color = Color(0.78, 0.82, 0.83)
		ridge.material_override = rm; add_child(ridge)
	for i in 14:
		var puff := MeshInstance3D.new(); var cloud := SphereMesh.new(); cloud.radius = 55.0 + float(i % 5) * 9.0; cloud.height = cloud.radius * 0.55
		puff.mesh = cloud; puff.position = Vector3(-1100.0 + i * 175.0, 760.0 + (i % 3) * 120.0, -900.0 - (i % 4) * 250.0)
		var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.85, 0.78, 0.73, 0.45); cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; puff.material_override = cm; add_child(puff)

func _build_airfields() -> void:
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized(); var right := dir.cross(Vector3.UP).normalized()
	var runway := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(42.0, 0.3, AirportInfo.RWY_A.distance_to(AirportInfo.RWY_B)); runway.mesh = box
	runway.position = (AirportInfo.RWY_A + AirportInfo.RWY_B) * 0.5 + Vector3.UP * -0.36; runway.rotation.y = atan2(dir.x, -dir.z)
	var asphalt := StandardMaterial3D.new(); asphalt.albedo_color = Color(0.09, 0.095, 0.10); runway.material_override = asphalt; add_child(runway)
	var strip_center := AirportInfo.RWY_B + dir * 8000.0
	var strip := MeshInstance3D.new(); var dirt := BoxMesh.new(); dirt.size = Vector3(34.0, 0.25, 520.0); strip.mesh = dirt
	strip.position = strip_center + Vector3.UP * -0.38; strip.rotation.y = atan2(dir.x, -dir.z)
	var dirt_mat := StandardMaterial3D.new(); dirt_mat.albedo_color = Color(0.33, 0.26, 0.17); strip.material_override = dirt_mat; add_child(strip)
	for side in [-1.0, 1.0]:
		var windsock := MeshInstance3D.new(); var pole := CylinderMesh.new(); pole.height = 9.0; windsock.mesh = pole
		windsock.position = strip_center + right * side * 25.0 + Vector3.UP * 4.5; add_child(windsock)
	for along in [-260.0, 260.0]:
		for side in [-1.0, 1.0]:
			var lamp := MeshInstance3D.new(); lamp.mesh = SphereMesh.new(); lamp.position = strip_center + dir * along + right * side * 19.0
			var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.3, 0.85, 1.0); lm.emission_enabled = true; lm.emission = Color(0.2, 0.7, 1.0); lm.emission_energy_multiplier = 2.0
			lamp.material_override = lm; add_child(lamp)

func _build_aircraft() -> void:
	aircraft = AIRCRAFT_SCRIPT.new(); aircraft.name = "SenecaAircraft"; add_child(aircraft)
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	aircraft.reset_state(AirportInfo.RWY_A + dir * 35.0 + Vector3.UP * 0.06, Basis.looking_at(dir, Vector3.UP))
	mission = MISSION_SCRIPT.new(); mission.name = "CourierMission"; add_child(mission); mission.setup(aircraft)

func _build_camera_and_ui() -> void:
	camera = Camera3D.new(); camera.name = "ChaseCamera"; camera.fov = 68.0; camera.far = 8000.0; add_child(camera); camera.make_current()
	var layer := CanvasLayer.new(); add_child(layer); hud = HUD_SCRIPT.new(); layer.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.setup(aircraft, mission)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_orbit.x = clampf(_orbit.x - event.relative.x * 0.025, -12.0, 12.0); _orbit.y = clampf(_orbit.y + event.relative.y * 0.02, -6.0, 8.0)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_C: camera.set_meta("cockpit", not bool(camera.get_meta("cockpit", false)))
		if event.physical_keycode == KEY_F: aircraft.toggle_flaps(1.0 / 3.0)
		if event.physical_keycode == KEY_V: aircraft.toggle_flaps(-1.0 / 3.0)
		if event.physical_keycode == KEY_G: aircraft.toggle_gear()
		if event.physical_keycode == KEY_R: get_tree().reload_current_scene()

func _process(dt: float) -> void:
	if aircraft == null: return
	var aircraft_basis: Basis = aircraft.global_transform.basis
	var cockpit := bool(camera.get_meta("cockpit", false))
	var target := aircraft.global_position + aircraft_basis * (Vector3(0.0, 1.2, 0.2) if cockpit else Vector3(0.0, 3.5 + _orbit.y, 15.0) + Vector3(_orbit.x, 0, 0))
	var look := aircraft.global_position + aircraft_basis * (Vector3(0.0, 1.1, -20.0) if cockpit else Vector3(0.0, 1.5, -8.0))
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-5.0 * dt)); camera.look_at(look, Vector3.UP)
	_shake += dt * 26.0
	if aircraft.on_ground and aircraft.ground_speed_kt > 8.0 or aircraft.stall:
		camera.position += Vector3(sin(_shake), cos(_shake * 0.8), 0.0) * 0.02
