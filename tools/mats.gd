extends SceneTree
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var main := ps.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var mi: MeshInstance3D = main.get_node("KVRB").find_children("*", "MeshInstance3D", true, false)[0]
	print("surfaces=", mi.mesh.get_surface_count())
	for i in mi.mesh.get_surface_count():
		var mat: Material = mi.mesh.surface_get_material(i)
		var n: String = mi.mesh.surface_get_name(i)
		if mat is StandardMaterial3D:
			var st := mat as StandardMaterial3D
			print(i, " '", n, "' albedo=", st.albedo_color, " vtx=", st.vertex_color_use_as_albedo, " tex=", st.albedo_texture != null)
	quit()
