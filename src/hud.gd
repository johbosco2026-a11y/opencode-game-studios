extends Control

const CYAN := Color(0.55, 0.85, 0.95)
const AMBER := Color(1.0, 0.74, 0.28)
const RED := Color(1.0, 0.33, 0.29)
const WHITE := Color(0.92, 0.95, 0.97)
const DIM := Color(0.62, 0.68, 0.72)
const PANEL := Color(0.035, 0.045, 0.05, 0.55)
const PANEL_SOLID := Color(0.02, 0.025, 0.03, 0.82)
const YELLOW := Color(0.95, 0.82, 0.30)

var aircraft
var mission
var paused := false

var _objective: Label
var _debrief: Label

func setup(a: Node, m: Node) -> void:
	aircraft = a
	mission = m

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective = _make_label(15, Color(0.86, 0.90, 0.92))
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_debrief = _make_label(20, WHITE)
	_debrief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_debrief.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_debrief.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_debrief.visible = false

func _make_label(fsize: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	add_child(lbl)
	return lbl

func _process(_dt: float) -> void:
	if aircraft == null:
		return
	var w := size.x
	var h := size.y
	_objective.position = Vector2(24.0, 54.0)
	_objective.size = Vector2(440.0, 64.0)
	if mission:
		_objective.text = mission.objective
		_debrief.text = mission.debrief_text
		_debrief.visible = mission.debrief_text != ""
	else:
		_objective.text = ""
	_debrief.position = Vector2(w * 0.5 - 430.0, h * 0.26)
	_debrief.size = Vector2(860.0, 300.0)
	queue_redraw()

func _draw() -> void:
	if aircraft == null:
		return
	var font := get_theme_default_font()
	var w := size.x
	var h := size.y

	_draw_flight_data(font, w, h)
	_draw_engines(font, w, h)
	_draw_attitude(Vector2(w * 0.5, h - 168.0), 98.0)
	_draw_throttle(font, Vector2(w * 0.5, h - 168.0), 98.0)
	_draw_top(font, w, h)
	_draw_help(font, w, h)

	if paused:
		draw_rect(Rect2(0, 0, w, h), Color(0.0, 0.0, 0.0, 0.38))
		draw_string(font, Vector2(0, h * 0.5), "PAUSED — P to resume",
			HORIZONTAL_ALIGNMENT_CENTER, w, 34, CYAN)

	if mission and mission.debrief_text != "":
		draw_rect(Rect2(w * 0.5 - 450.0, h * 0.24, 900.0, 320.0), PANEL_SOLID)
		draw_rect(Rect2(w * 0.5 - 450.0, h * 0.24, 900.0, 320.0), Color(0.4, 0.55, 0.6, 0.5), false, 2.0)

func _draw_top(font: Font, w: float, h: float) -> void:
	var phase_name := "FLIGHT"
	if mission:
		phase_name = mission.phase_name
	draw_string(font, Vector2(24, 42), phase_name,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, CYAN)

	var warn := ""
	var warn_color := RED
	var blink := int(Time.get_ticks_msec() / 400) % 2 == 0
	if aircraft.stall:
		warn = "STALL"
	elif aircraft.failed_engine >= 0:
		warn = "ENGINE FAILURE — %s" % ("RIGHT" if aircraft.failed_engine == 1 else "LEFT")
		warn_color = RED if blink else Color(0.45, 0.16, 0.14)
	if warn != "":
		draw_rect(Rect2(w * 0.5 - 190.0, 70.0, 380.0, 34.0), Color(0.12, 0.03, 0.03, 0.6))
		draw_string(font, Vector2(0, 96), warn, HORIZONTAL_ALIGNMENT_CENTER, w, 22, warn_color)

func _draw_flight_data(font: Font, w: float, h: float) -> void:
	var x := 20.0
	var y := h - 268.0
	draw_rect(Rect2(x, y, 250.0, 186.0), PANEL)
	draw_line(Vector2(x, y), Vector2(x + 250.0, y), CYAN, 1.5)
	var vs := int(round(aircraft.vertical_fpm))
	var rows := [
		["IAS", "%d KT" % int(round(aircraft.airspeed_kt)), WHITE],
		["ALT", "%d FT" % int(round(aircraft.altitude_ft)), WHITE],
		["V/S", "%+d FPM" % vs, AMBER if absf(vs) > 1200 else WHITE],
		["AGL", "%d FT" % int(round(aircraft.agl * 3.28084)), WHITE],
		["HDG", "%03d°" % (int(round(aircraft.heading_deg)) % 360), WHITE],
	]
	var ly := y + 34.0
	for row in rows:
		draw_string(font, Vector2(x + 16.0, ly), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
		draw_string(font, Vector2(x + 74.0, ly), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, row[2])
		ly += 30.0
	var flap_steps := int(round(aircraft.flaps * 3.0))
	draw_string(font, Vector2(x + 16.0, y + 180.0),
		"FLAP %d/3    GEAR %s" % [flap_steps, "DN" if aircraft.gear_down else "UP"],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM if aircraft.gear_down else AMBER)

func _draw_engines(font: Font, w: float, h: float) -> void:
	var x := w - 260.0
	var y := 24.0
	draw_rect(Rect2(x, y, 236.0, 132.0), PANEL)
	draw_line(Vector2(x, y), Vector2(x + 236.0, y), CYAN, 1.5)
	draw_string(font, Vector2(x + 14.0, y + 24.0), "ENGINES", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	var rpms := [aircraft.rpm_l, aircraft.rpm_r]
	for i in 2:
		var by := y + 42.0 + i * 26.0
		var failed: bool = aircraft.failed_engine == i
		draw_string(font, Vector2(x + 14.0, by + 11.0), "L" if i == 0 else "R",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, RED if failed else WHITE)
		draw_rect(Rect2(x + 38.0, by, 150.0, 12.0), Color(0.1, 0.11, 0.12, 0.85))
		var fill := clampf(rpms[i], 0.0, 1.0)
		draw_rect(Rect2(x + 38.0, by, 150.0 * fill, 12.0), RED if failed else CYAN)
		draw_string(font, Vector2(x + 196.0, by + 11.0),
			"FAIL" if failed else "%d%%" % int(fill * 100.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, RED if failed else DIM)

func _draw_attitude(c: Vector2, r: float) -> void:
	draw_circle(c, r + 6.0, Color(0.02, 0.025, 0.03, 0.9))
	draw_circle(c, r, Color(0.33, 0.50, 0.70, 1.0))

	var rot := deg_to_rad(-aircraft.bank_deg)
	var pitch := deg_to_rad(aircraft.pitch_deg)
	var ppd := r / 40.0
	var off := pitch * ppd
	var d := Vector2(cos(rot), sin(rot))
	var n := Vector2(-sin(rot), cos(rot))

	if off < r - 2.0:
		var half := sqrt(maxf(r * r - off * off, 0.0))
		var p1 := c + n * off + d * half
		var p2 := c + n * off - d * half
		var target := rot + PI * 0.5
		var ang1 := atan2(p1.y - c.y, p1.x - c.x)
		var ang2 := atan2(p2.y - c.y, p2.x - c.x)
		var dtot := wrapf(ang2 - ang1, 0.0, TAU)
		var da := wrapf(target - ang1, 0.0, TAU)
		var sweep := dtot
		if da > dtot:
			sweep = dtot - TAU
		var pts := PackedVector2Array()
		var steps := 40
		for i in steps + 1:
			var a := ang1 + sweep * float(i) / float(steps)
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color(0.30, 0.29, 0.24, 1.0))
		draw_line(p1, p2, WHITE, 2.0)

	var marks := [-30, -25, -20, -15, -10, -5, 5, 10, 15, 20, 25, 30]
	for m in marks:
		var mo: float = (aircraft.pitch_deg - float(m)) * ppd
		if absf(mo) >= r - 4.0:
			continue
		var half2 := sqrt(maxf(r * r - mo * mo, 0.0))
		var len_f := minf(half2, r * (0.28 if abs(m) % 10 == 5 else 0.46))
		var base := c + n * mo
		draw_line(base - d * len_f, base + d * len_f, Color(1, 1, 1, 0.65), 1.5)

	draw_arc(c, r, 0.0, TAU, 72, Color(0.6, 0.7, 0.75, 0.95), 2.0, true)

	for k in range(-6, 7):
		var a := -PI * 0.5 + rot + deg_to_rad(k * 10.0)
		var l := 10.0 if abs(k) % 3 == 0 else 6.0
		draw_line(c + Vector2(cos(a), sin(a)) * (r + 3.0),
			c + Vector2(cos(a), sin(a)) * (r + 3.0 + l),
			Color(0.75, 0.82, 0.86, 0.8), 2.0)
	var tri := PackedVector2Array([
		c + Vector2(-8, -r - 15), c + Vector2(8, -r - 15), c + Vector2(0, -r - 4)])
	draw_colored_polygon(tri, YELLOW)

	draw_line(c + Vector2(-46, 0), c + Vector2(-15, 0), YELLOW, 3.0)
	draw_line(c + Vector2(15, 0), c + Vector2(46, 0), YELLOW, 3.0)
	draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), YELLOW, 3.0)
	draw_circle(c, 3.5, YELLOW)

func _draw_throttle(font: Font, c: Vector2, r: float) -> void:
	var x := c.x + r + 34.0
	var top := c.y - 70.0
	var bar_h := 104.0
	for i in 2:
		var bx := x + i * 30.0
		var value: float = aircraft.rpm_l if i == 0 else aircraft.rpm_r
		draw_rect(Rect2(bx, top, 18.0, bar_h), Color(0.08, 0.09, 0.10, 0.9))
		var fill: float = clampf(value, 0.0, 1.0) * bar_h
		var failed: bool = aircraft.failed_engine == i
		draw_rect(Rect2(bx, top + bar_h - fill, 18.0, fill),
			RED if failed else CYAN)
		draw_string(font, Vector2(bx - 2.0, top + bar_h + 16.0),
			"L" if i == 0 else "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)

func _draw_help(font: Font, w: float, h: float) -> void:
	draw_string(font, Vector2(22.0, h - 18.0),
		"W/S pitch  A/D roll  Q/E yaw  SHIFT/CTRL power  SPACE brake  F/V flaps  G gear  C camera  X fail  P pause  R reset",
		HORIZONTAL_ALIGNMENT_LEFT, w - 40.0, 12, DIM)
