extends Node
## Original courier progression, route pressure and landing grade.

signal debrief_ready(text: String)
enum Phase { TAXI, TAKEOFF, EN_ROUTE, APPROACH, TOUCHDOWN, COMPLETE }
const ROUTES := ["Pine Pass Med Kit", "Silver Lake Mail", "Ridgewatch Supply"]
var phase := Phase.TAXI
var phase_name := "TAXI"
var objective := "TOLD OF THE SKY  /  PINE PASS MEDEVAC — taxi to runway 12"
var debrief_text := ""
var route_index := 0
var credits := 250
var reputation := 0
var aircraft: Node
var destination := Vector3.ZERO
var elapsed := 0.0

func setup(a: Node) -> void:
	aircraft = a
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	destination = AirportInfo.RWY_B + dir * 8000.0
	a.took_off.connect(_on_takeoff)
	a.touched_down.connect(_on_touchdown)

func score_landing(vertical_fpm: float, lateral_m: float) -> int:
	return int(round(clampf(100.0 - absf(vertical_fpm) * 0.055 - absf(lateral_m) * 1.5, 0.0, 100.0)))

func _process(dt: float) -> void:
	if aircraft == null or phase == Phase.COMPLETE: return
	elapsed += dt
	if phase == Phase.TAXI and aircraft.ground_speed_kt > 8.0: _set_phase(Phase.TAKEOFF)
	if phase == Phase.EN_ROUTE and aircraft.global_position.distance_to(destination) < 1800.0: _set_phase(Phase.APPROACH)
	if phase == Phase.APPROACH and aircraft.on_ground and aircraft.global_position.distance_to(destination) < 500.0:
		_on_touchdown(aircraft.vertical_fpm, aircraft.bank_deg)
	if phase == Phase.TOUCHDOWN and aircraft.ground_speed_kt < 8.0:
		_set_phase(Phase.COMPLETE)
		credits += 180 + reputation * 5
		objective = "DELIVERY COMPLETE — %s · $%d earned · %d credits" % [ROUTES[route_index], 180 + reputation * 5, credits]
		debrief_text += "\nDelivery cleared · reputation +1 · credits $%d" % credits
		reputation += 1
		debrief_ready.emit(debrief_text)

func _set_phase(value: Phase) -> void:
	phase = value
	phase_name = ["TAXI", "TAKEOFF", "EN ROUTE", "APPROACH", "TOUCHDOWN", "COMPLETE"][value]
	match value:
		Phase.TAXI: objective = "TOLD OF THE SKY  /  %s — taxi to runway 12" % ROUTES[route_index]
		Phase.TAKEOFF: objective = "Depart KVRB — reach Pine Pass, 8 km east; climb over the ridge"
		Phase.EN_ROUTE: objective = "EN ROUTE — keep the cargo safe; valley strip ahead"
		Phase.APPROACH: objective = "APPROACH — dirt strip in valley; align, slow and configure"
		Phase.TOUCHDOWN: objective = "TOUCHDOWN — brake to a stop beside the rescue crew"
		Phase.COMPLETE: objective = "DELIVERY COMPLETE — preparing the next dispatch"

func _on_takeoff() -> void:
	if phase == Phase.TAKEOFF: _set_phase(Phase.EN_ROUTE)

func _on_touchdown(vertical_fpm: float, _bank_deg: float) -> void:
	if phase != Phase.APPROACH: return
	var lateral := absf((aircraft.global_position - destination).dot(Vector3.RIGHT))
	var score := score_landing(vertical_fpm, lateral)
	_set_phase(Phase.TOUCHDOWN)
	var reward := 80 + score * 2
	credits += reward
	debrief_text = "PINE PASS MEDEVAC  /  FLIGHT DEBRIEF\nTouchdown: %+.0f fpm · centerline: %.0f m\nLanding grade: %d/100 · dispatch pay: $%d\nFlight time: %.1f min\nBrake to a stop to close the delivery" % [vertical_fpm, lateral, score, reward, elapsed / 60.0]
	debrief_ready.emit(debrief_text)
