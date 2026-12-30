extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var main := ps.instantiate()
	root.add_child(main)
	var ac = main.get_node("Aircraft")
	await process_frame
	await process_frame
	ac.toggle_flaps(0.33)
	Input.action_press("throttle_up")
	var shots := {0: "flight_ground.png", 15: "flight_liftoff.png", 24: "flight_climb.png"}
	var rotated := false
	for f in 60 * 26:
		await physics_frame
		if not rotated and ac.airspeed_kt > 66.0:
			rotated = true
		if rotated:
			var tp := 9.0 if ac.agl < 60.0 else 6.0
			if ac.pitch_deg < tp - 1.0:
				Input.action_press("pitch_up")
				Input.action_release("pitch_down")
			elif ac.pitch_deg > tp + 1.0:
				Input.action_press("pitch_down")
				Input.action_release("pitch_up")
			else:
				Input.action_release("pitch_up")
				Input.action_release("pitch_down")
		var sec := f / 60
		if shots.has(sec):
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if img:
				img.save_png("C:/Users/Admin/AppData/Local/Temp/opencode/" + shots[sec])
				print("saved ", shots[sec], " t=", sec, " agl=", ac.agl, " pitch=", ac.pitch_deg)
	Input.action_release("throttle_up")
	Input.action_release("pitch_up")
	quit()
