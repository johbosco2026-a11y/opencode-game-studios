extends SceneTree
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else ""
	if path == "":
		print("no path"); quit(); return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	print("load err=", err)
	if err != OK:
		quit(); return
	var scene := doc.generate_scene(state)
	root.add_child(scene)
	await process_frame
	var all := scene.find_children("*", "MeshInstance3D", true, false)
	print("meshes=", all.size())
	var count := 0
	for m in all:
		var nm: String = String(m.name)
		var low := nm.to_lower()
		if low.contains("runway") or low.contains("taxiway") or low.contains("apron"):
			count += 1
			if count <= 12:
				var aabb: AABB = m.get_aabb()
				var g: Transform3D = m.global_transform
				var c := g * aabb.get_center()
				var s := aabb.size
				print(nm, " center=", c, " size=", s)
	print("runway_like=", count)
	quit()
