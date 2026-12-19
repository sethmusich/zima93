# Looks at one downloaded model from a few sides and saves pictures.
# godot --path godot -s res://tools/view.gd -- <model.glb> <out prefix>
extends SceneTree
func _initialize():
	root.always_on_top = true
	await process_frame
	var a = OS.get_cmdline_user_args()
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	var e = doc.append_from_file(a[0], st)
	if e != OK:
		print("load failed ", e); quit(); return
	var n = doc.generate_scene(st)
	root.add_child(n)
	var bb = AABB(); var first = true; var cnt = 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var b = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b); first = false; cnt += 1
	print("AABB ", bb.position, " size ", bb.size, " meshes ", cnt)
	var env = WorldEnvironment.new(); var en = Environment.new()
	en.background_mode = Environment.BG_COLOR; en.background_color = Color(.25, .27, .3)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(1, 1, 1); en.ambient_light_energy = .7
	en.ssao_enabled = true
	env.environment = en; root.add_child(env)
	var sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.shadow_enabled = true; root.add_child(sun)
	var cam = Camera3D.new(); root.add_child(cam); cam.far = 4000
	var c = bb.get_center(); var r = bb.size.length() * .5
	var dirs = [Vector3(1, .7, 1), Vector3(-1, .7, 1), Vector3(0, 2.5, .3), Vector3(.3, .25, 1)]
	for i in dirs.size():
		cam.position = c + dirs[i].normalized() * r * (1.5 if i != 3 else .55); cam.look_at(c)
		for k in 8: await process_frame
		root.get_texture().get_image().save_jpg("%s_%d.jpg" % [a[1], i], .85)
	quit()
