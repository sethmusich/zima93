# Lists the parts of a downloaded model with their sizes.
# godot --headless --path godot -s res://tools/list.gd -- <model.glb>
extends SceneTree
func _initialize():
	await process_frame
	var a = OS.get_cmdline_user_args()
	var doc = GLTFDocument.new(); var st = GLTFState.new()
	doc.append_from_file(a[0], st)
	var n = doc.generate_scene(st); root.add_child(n)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var b = m.global_transform * m.get_aabb()
		var mats = []
		for i in m.mesh.get_surface_count():
			var mt = m.mesh.surface_get_material(i)
			mats.append(mt.resource_name if mt else "-")
		print("%s | parent %s | c %.2f %.2f %.2f | s %.2f %.2f %.2f | %s" % [m.name, m.get_parent().name, b.get_center().x, b.get_center().y, b.get_center().z, b.size.x, b.size.y, b.size.z, ",".join(mats)])
	quit()
