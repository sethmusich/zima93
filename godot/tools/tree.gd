# Prints the node tree of an imported scene: godot --headless --path godot -s res://tools/tree.gd -- res://path
extends SceneTree
func _initialize():
	await process_frame
	for path in OS.get_cmdline_user_args():
		var n: Node = load(path).instantiate()
		root.add_child(n)
		print("== ", path)
		_walk(n, 0)
		n.queue_free()
	quit()
func _walk(n: Node, d: int):
	var s := "  ".repeat(d) + n.name + " [" + n.get_class() + "]"
	if n is Node3D:
		s += " scale %s rot %s" % [n.scale, n.rotation_degrees]
	if n is Skeleton3D:
		s += " bones %d: %s" % [n.get_bone_count(), ", ".join(range(min(6, n.get_bone_count())).map(func(i): return n.get_bone_name(i)))]
	if n is MeshInstance3D:
		var b: AABB = n.global_transform * n.get_aabb()
		s += " size %s surfaces %d" % [b.size, n.mesh.get_surface_count()]
		for i in n.mesh.get_surface_count():
			var mt = n.mesh.surface_get_material(i)
			s += " | " + (mt.resource_name if mt else "-")
	if n is AnimationPlayer:
		for a in n.get_animation_list():
			var an: Animation = n.get_animation(a)
			s += "\n" + "  ".repeat(d + 1) + "anim '%s' %.2fs tracks %d loop %d e.g. %s ; %s" % [a, an.length, an.get_track_count(), an.loop_mode, an.track_get_path(0), an.track_get_path(min(5, an.get_track_count() - 1))]
	print(s)
	if d < 4:
		for c in n.get_children():
			_walk(c, d + 1)
