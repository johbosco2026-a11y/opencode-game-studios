extends Control
## Compact courier dispatch and flight instrument display.

const INSTRUMENTS := preload("res://src/hud.gd")
var aircraft: Node
var mission: Node
var base_hud: Control

func setup(a: Node, m: Node) -> void:
	aircraft = a
	mission = m

func _ready() -> void:
	base_hud = INSTRUMENTS.new()
	add_child(base_hud)
	base_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base_hud.setup(aircraft, mission)

func _process(_dt: float) -> void:
	if base_hud and mission: base_hud.queue_redraw()
