# Lists a model's bones with their rest position: godot --headless --path godot -s res://tools/bones.gd -- res://path
extends SceneTree
func _initialize():
	await process_frame
	var n: Node = load(OS.get_cmdline_user_args()[0]).instantiate()
	root.add_child(n)
	await process_frame
	for sk: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		for i in sk.get_bone_count():
			var g := sk.global_transform * sk.get_bone_global_rest(i)
			print("%d %s parent %d at %.2f %.2f %.2f  x-axis %.1f %.1f %.1f" % [i, sk.get_bone_name(i), sk.get_bone_parent(i), g.origin.x, g.origin.y, g.origin.z, g.basis.x.normalized().x, g.basis.x.normalized().y, g.basis.x.normalized().z])
	quit()
