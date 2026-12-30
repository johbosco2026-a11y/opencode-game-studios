extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var main := ps.instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	print("=== MAIN CHILDREN ===")
	for c in main.get_children():
		print(c.name, " [", c.get_class(), "]")
	var airport := main.get_node_or_null("KVRB")
	if airport:
		var meshes := airport.find_children("*", "MeshInstance3D", true, false)
		print("=== AIRPORT: ", meshes.size(), " mesh instances ===")
		var infos := []
		for mi in meshes:
			var mi3: MeshInstance3D = mi
			if mi3.mesh == null:
				continue
			var aabb: AABB = mi3.global_transform * mi3.mesh.get_aabb()
			infos.append([aabb.size.length(), mi3.name, aabb.position, aabb.size, mi3.get_surface_override_material_count(), mi3.mesh.get_surface_count()])
		infos.sort_custom(func(a, b): return a[0] > b[0])
		for i in min(12, infos.size()):
			print(infos[i])
	print("=== AIRCRAFT ===")
	var ac := main.get_node_or_null("Aircraft")
	if ac:
		print("pos ", ac.global_position, " rot ", ac.rotation_degrees)
		var v := ac.get_node_or_null("Visual")
		if v:
			var am := v.find_children("*", "MeshInstance3D", true, false)
			print("aircraft meshes ", am.size())
			var shown := 0
			for mi in am:
				var mi3: MeshInstance3D = mi
				if mi3.mesh == null:
					continue
				var mat = mi3.get_active_material(0)
				var tex = ""
				if mat is BaseMaterial3D:
					var bm: BaseMaterial3D = mat
					if bm.albedo_texture:
						tex = bm.albedo_texture.resource_path
					print(mi3.name, " | mat=", mat.resource_name, " tex=", tex, " color=", bm.albedo_color)
				else:
					print(mi3.name, " | mat=", mat)
				shown += 1
				if shown > 8:
					break
	print("=== RUNWAY ===")
	for n in ["Runway", "RunwayMarkings", "Ground"]:
		var r := main.get_node_or_null(n)
		if r:
			print(n, " pos=", r.global_position, " aabb=", (r.global_transform * r.mesh.get_aabb()))
	quit()
