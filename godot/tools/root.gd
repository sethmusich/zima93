extends SceneTree
# prints how far the hips travel in an animation file: godot --headless --path godot -s res://tools/root.gd -- <fbx>
func _init() -> void:
	await process_frame
	for f in OS.get_cmdline_user_args():
		var sc: Node = load(f).instantiate()
		var an: Animation = sc.get_node("AnimationPlayer").get_animation("Take 001")
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_POSITION_3D:
				var n := an.track_get_key_count(i)
				var a: Vector3 = an.track_get_key_value(i, 0)
				var b: Vector3 = an.track_get_key_value(i, n - 1)
				if a.distance_to(b) > .05:
					print(f.get_file(), " ", an.track_get_path(i), " ", a, " -> ", b)
	quit()
