extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var main := ps.instantiate()
	root.add_child(main)
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = 9000.0
	cam.near = 0.5
	main.add_child(cam)
	cam.make_current()

	await _snap(cam, Vector3(-22.0, 900.0, 1200.0), Vector3(-22.0, 0.0, 160.0), "C:/Users/Admin/AppData/Local/Temp/opencode/shot_overview.png")
	await _snap(cam, Vector3(-1420.0, 70.0, -470.0), Vector3(-700.0, 0.0, -160.0), "C:/Users/Admin/AppData/Local/Temp/opencode/shot_approach.png")
	await _snap(cam, Vector3(-1100.0, 30.0, -200.0), Vector3(-900.0, 0.0, -260.0), "C:/Users/Admin/AppData/Local/Temp/opencode/shot_runway.png")
	quit()

func _snap(cam: Camera3D, pos: Vector3, look: Vector3, path: String) -> void:
	cam.global_position = pos
	cam.look_at(look, Vector3.UP)
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png(path)
		print("saved ", path, " ", img.get_size())
