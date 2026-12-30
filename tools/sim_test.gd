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
	print("START pos=", ac.global_position, " hdg=", ac.heading_deg)
	ac.toggle_flaps(0.33)
	Input.action_press("throttle_up")
	var rotated := false
	var max_alt := 0.0
	var target_pitch := 10.0
	for f in 60 * 80:
		await physics_frame
		if not rotated and ac.airspeed_kt > 66.0:
			rotated = true
			print("ROTATE t=", f / 60.0, " ias=", ac.airspeed_kt)
		if rotated:
			target_pitch = 9.0 if ac.agl < 60.0 else 6.0
			if ac.pitch_deg < target_pitch - 1.0:
				Input.action_press("pitch_up")
				Input.action_release("pitch_down")
			elif ac.pitch_deg > target_pitch + 1.0:
				Input.action_press("pitch_down")
				Input.action_release("pitch_up")
			else:
				Input.action_release("pitch_up")
				Input.action_release("pitch_down")
		max_alt = maxf(max_alt, ac.agl)
		if f % 60 == 0:
			print("t=%5.1f ias=%5.1f agl=%6.1f vs=%6.0f pitch=%5.1f bank=%5.1f rpmL=%.2f rpmR=%.2f ground=%s fail=%d" % [
				f / 60.0, ac.airspeed_kt, ac.agl, ac.vertical_fpm, ac.pitch_deg,
				ac.bank_deg, ac.rpm_l, ac.rpm_r, ac.on_ground, ac.failed_engine])
		if ac.agl > 900.0:
			break
	print("END max_agl=", max_alt, " pos=", ac.global_position, " hdg=", ac.heading_deg,
		" stall=", ac.stall, " failed=", ac.failed_engine)
	Input.action_release("throttle_up")
	Input.action_release("pitch_up")
	Input.action_release("pitch_down")
	quit()
