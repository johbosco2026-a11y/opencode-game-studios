extends Node

signal engine_out_requested(side: int)
signal debrief(text: String)

enum Phase { TAXI, TAKEOFF, EN_ROUTE, APPROACH, TOUCHDOWN, COMPLETE, CLIMB, ENGINE_OUT, LANDED, CRASHED }

const PATTERN_ALT := 300.0

var phase := Phase.TAKEOFF
var phase_name := "TAKEOFF"
var objective := "Runway %s - full power (SHIFT), rotate at 70 kt" % AirportInfo.RUNWAY_TEXT
var debrief_text := ""
var aircraft

var _t := 0.0
var _injected := false
var _inject_timer := -1.0
var _failure_at := -1.0
var _steady_time := 0.0
var _was_airborne := false
var delivery_mode := true
var destination := Vector3.ZERO
var landing_fpm := 0.0
var landing_lateral_m := 0.0

func landing_score(vertical_fpm: float, lateral_m: float) -> float:
	return clampf(100.0 - absf(vertical_fpm) * 0.055 - absf(lateral_m) * 1.5, 0.0, 100.0)

func setup(a: Node) -> void:
	aircraft = a
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	destination = AirportInfo.RWY_B + dir * 8000.0
	phase = Phase.TAXI
	phase_name = "TAXI"
	objective = "REMOTE CARGO / MEDEVAC — Depart KVRB, deliver to valley strip 8 km east"
	aircraft.took_off.connect(_on_took_off)
	aircraft.touched_down.connect(_on_touchdown)
	aircraft.engine_failed.connect(_on_engine_failed)

func _process(dt: float) -> void:
	if aircraft == null:
		return
	if phase == Phase.LANDED or phase == Phase.CRASHED:
		return
	_t += dt
	match phase:
		Phase.TAXI:
			if aircraft.ground_speed_kt > 8.0: _set_phase(Phase.TAKEOFF)
		Phase.TAKEOFF:
			pass
		Phase.EN_ROUTE:
			if aircraft.global_position.distance_to(destination) < 1800.0: _set_phase(Phase.APPROACH)
		Phase.APPROACH:
			if aircraft.on_ground and aircraft.global_position.distance_to(destination) < 450.0: _set_phase(Phase.TOUCHDOWN)
		Phase.TOUCHDOWN:
			if aircraft.ground_speed_kt < 8.0: _set_phase(Phase.COMPLETE)
		Phase.CLIMB, Phase.ENGINE_OUT:
			pass
		Phase.APPROACH:
			pass

func _set_phase(p: Phase) -> void:
	phase = p
	match p:
		Phase.TAXI:
			phase_name = "TAXI"
			objective = "REMOTE CARGO & MEDEVAC — Depart KVRB runway %s" % AirportInfo.RUNWAY_TEXT
		Phase.TAKEOFF:
			phase_name = "TAKEOFF"
			objective = "Rotate near 74 kt; climb toward valley strip 8 km away"
		Phase.EN_ROUTE:
			phase_name = "EN ROUTE"
			objective = "Valley strip ahead — descend, configure flaps and gear"
		Phase.ENGINE_OUT:
			phase_name = "ENGINE OUT"
			var side := "RIGHT" if aircraft.failed_engine == 1 else "LEFT"
			objective = "%s ENGINE OUT — hold altitude, reduce power, plan runway %s" % [side, AirportInfo.RECIP_TEXT]
		Phase.APPROACH:
			phase_name = "APPROACH"
			objective = "Land on runway %s (reciprocal) - gear down (G), flaps 2 (F)" % AirportInfo.RECIP_TEXT
		Phase.TOUCHDOWN:
			phase_name = "TOUCHDOWN"
			objective = "Brake to taxi speed to complete delivery"
		Phase.COMPLETE, Phase.LANDED:
			phase_name = "COMPLETE"
		Phase.CRASHED:
			phase_name = "CRASHED"

func _on_took_off() -> void:
	if phase == Phase.TAKEOFF or phase == Phase.TAXI:
		_set_phase(Phase.EN_ROUTE)

func _on_engine_failed(_side: int) -> void:
	if _failure_at < 0.0:
		_failure_at = _t
	if phase == Phase.CLIMB:
		_set_phase(Phase.ENGINE_OUT)

func _on_touchdown(fpm: float, bank: float) -> void:
	if phase == Phase.COMPLETE or phase == Phase.CRASHED:
		return
	if delivery_mode:
		var lateral := absf((aircraft.global_position - destination).x)
		landing_fpm = fpm
		landing_lateral_m = lateral
		_set_phase(Phase.TOUCHDOWN)
		var score := landing_score(fpm, lateral)
		debrief_text = "MEDEVAC DELIVERY %s\nTouchdown %+.0f fpm · centerline %.0f m\nScore %d/100 · bank %+.0f°\n\nBrake to a stop at the valley strip · R to reset" % ["COMPLETE" if score >= 55.0 else "UNSTABLE", fpm, lateral, int(round(score)), bank]
		debrief.emit(debrief_text)
		return
	_evaluate_landing(fpm, bank)

func _runway_metrics() -> Array:
	var pos: Vector3 = aircraft.global_position
	var dir := (AirportInfo.RWY_B - AirportInfo.RWY_A).normalized()
	var rel := pos - AirportInfo.RWY_A
	var along := rel.dot(dir)
	var lateral := absf(rel.dot(dir.cross(Vector3.UP).normalized()))
	var hdg_err := absf(wrapf(aircraft.heading_deg - AirportInfo.HDG_B, -180.0, 180.0))
	hdg_err = minf(hdg_err, absf(wrapf(aircraft.heading_deg - AirportInfo.HDG_A, -180.0, 180.0)))
	return [along, lateral, hdg_err]

func _evaluate_landing(fpm: float, bank: float) -> void:
	var m := _runway_metrics()
	var along: float = m[0]
	var lateral: float = m[1]
	var hdg_err: float = m[2]
	var length := AirportInfo.RWY_A.distance_to(AirportInfo.RWY_B)
	var speed: float = aircraft.airspeed_kt
	var crashed := false
	var reasons := []
	if fpm < -700.0:
		crashed = true
		reasons.append("hard impact %.0f fpm" % fpm)
	if absf(bank) > 30.0:
		crashed = true
		reasons.append("bank %.0f°" % bank)
	if lateral > 95.0:
		crashed = true
		reasons.append("off centreline by %.0f m" % lateral)
	if along < -150.0 or along > length + 150.0:
		crashed = true
		reasons.append("beyond runway ends")
	if speed > 140.0:
		crashed = true
		reasons.append("too fast (%.0f kt)" % speed)

	if crashed:
		_set_phase(Phase.CRASHED)
		debrief_text = "CRASHED\n%s\n\nPress R to reset" % ", ".join(reasons)
		debrief.emit(debrief_text)
		return

	_set_phase(Phase.LANDED)
	var grade := "B"
	var score := 100.0
	score -= clampf(absf(fpm) / 20.0, 0.0, 30.0)
	score -= clampf(lateral * 0.8, 0.0, 25.0)
	score -= clampf(absf(bank) * 1.2, 0.0, 20.0)
	score -= clampf(hdg_err * 0.9, 0.0, 20.0)
	if speed > 100.0:
		score -= (speed - 100.0) * 0.8
	if score >= 88.0:
		grade = "A"
	elif score >= 72.0:
		grade = "B"
	elif score >= 55.0:
		grade = "C"
	else:
		grade = "D"

	var diag := "n/a"
	if _failure_at >= 0.0 and aircraft.failed_engine >= 0:
		diag = "%.1f s" % maxf(_failure_at, 0.0)

	debrief_text = "CIRCUIT COMPLETE — LANDED\n" \
		+ "Touchdown %+.0f fpm · bank %+.0f° · centreline %.0f m · heading err %.0f°\n" % [fpm, bank, lateral, hdg_err] \
		+ "Approach speed %.0f kt · engine-out handled %s\n" % [speed, diag] \
		+ "Grade %s\n\nPress R to fly again" % grade
	debrief.emit(debrief_text)
