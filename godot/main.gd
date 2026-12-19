# Leone's test scene: one complete diner set, at night, in snow.
# Walk with WASD, look with the mouse, Shift to run, Esc to free the mouse.
extends Node3D

const S := 1.15  # the set is a little under life size
var player: CharacterBody3D
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var shots: Array = []

func _ready() -> void:
	_world()
	_diner()
	_snowfall()
	_player()
	var a := OS.get_cmdline_user_args()
	if a.size() > 1 and a[0] == "shot":
		_shoot(a[1])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _world() -> void:
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(.02, .03, .05)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(.35, .45, .7)
	en.ambient_light_energy = .12
	en.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	en.tonemap_exposure = .85
	en.ssao_enabled = true
	en.ssao_intensity = 2.5
	en.ssil_enabled = true
	en.sdfgi_enabled = true
	en.sdfgi_energy = 1.2
	en.glow_enabled = true
	en.glow_intensity = .45
	en.glow_bloom = .08
	en.glow_hdr_threshold = 1.0
	en.volumetric_fog_enabled = true
	en.volumetric_fog_density = .012
	en.volumetric_fog_albedo = Color(.75, .8, .9)
	en.adjustment_enabled = true
	en.adjustment_saturation = .85
	en.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = en
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 140, 0)
	moon.light_color = Color(.55, .65, 1)
	moon.light_energy = .4
	moon.shadow_enabled = true
	add_child(moon)

func _diner() -> void:
	var d: Node3D = load("res://assets/diner.glb").instantiate()
	d.scale = Vector3.ONE * S
	add_child(d)
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color(.86, .89, .95)
	snow.roughness = .95
	var warm := 0
	for m: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n.begins_with("Bush") or n.begins_with("Background_Trees"):
			m.visible = false
			continue
		if n.begins_with("Grass") or n.begins_with("Moss") or n.contains("Roof_tiles"):
			m.material_override = snow
		var box: AABB = m.global_transform * m.get_aabb()
		var c := box.get_center()
		if n.begins_with("Lights") and n.contains("Emissor"):
			_glow(m, Color(1, .78, .5), 2.2)
			var l := OmniLight3D.new()
			l.position = c + Vector3(0, -.25, 0)
			l.light_color = Color(1, .74, .46)
			l.light_energy = .85
			l.omni_range = 6.0
			l.omni_attenuation = 1.4
			l.shadow_enabled = true
			l.light_volumetric_fog_energy = 1.5
			add_child(l)
			warm += 1
		elif n.begins_with("Lights_") and n.contains("Lights"):
			_glow(m, Color(.8, .95, .9), 1.6)
			if int(c.x * 7 + c.z * 3) % 3 == 0:
				var l := OmniLight3D.new()
				l.position = c + Vector3(0, -.3, 0)
				l.light_color = Color(.75, .9, .85)
				l.light_energy = .35
				l.omni_range = 5.5
				add_child(l)
		elif n.contains("Emissor"):
			_glow(m, Color(1, .15, .1), 5.0)
			var l := OmniLight3D.new()
			l.position = c + Vector3(0, 0, .6)
			l.light_color = Color(1, .2, .12)
			l.light_energy = 1.2
			l.omni_range = 9.0
			add_child(l)
		# things you can walk into; doors stay open to walk through
		if not n.begins_with("Door_") and not n.begins_with("Trees") and box.size.length() > .5:
			m.create_trimesh_collision()
	print("warm lamps ", warm)

func _glow(m: MeshInstance3D, col: Color, e: float) -> void:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.emission_enabled = true
	mt.emission = col
	mt.emission_energy_multiplier = e
	m.material_override = mt

func _snowfall() -> void:
	var p := GPUParticles3D.new()
	p.amount = 2500
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, .5, 28)
	pm.gravity = Vector3(-.5, -1.6, .3)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = .6
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.035, .035)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_color = Color(.8, .84, .9, .8)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm
	p.draw_pass_1 = q
	p.position = Vector3(0, 11, 0)
	add_child(p)

func _player() -> void:
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = .28
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = .85
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position.y = 1.62
	cam.fov = 62
	cam.far = 300
	player.add_child(cam)
	player.position = Vector3(-1.2, .1, .4) * S
	yaw = PI
	add_child(player)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * .0025
		pitch = clamp(pitch - e.relative.y * .0025, -1.3, 1.3)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(dt: float) -> void:
	if not shots.is_empty():
		return
	player.rotation.y = yaw
	cam.rotation.x = pitch
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.z -= 1
	if Input.is_physical_key_pressed(KEY_S): v.z += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	v = v.normalized().rotated(Vector3.UP, yaw) * (5.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.2)
	player.velocity = Vector3(v.x, player.velocity.y - 12 * dt, v.z)
	player.move_and_slide()

# test pictures: godot --path godot -- shot <folder>
func _shoot(dir: String) -> void:
	shots = [
		["booth", Vector3(-2.9, 1.15, 1.6), Vector3(0.5, 1.0, -3.2)],
		["counter", Vector3(2.6, 1.5, -1.2), Vector3(-1.5, 1.0, -4.6)],
		["room", Vector3(6.3, 1.7, 1.8), Vector3(-4, 1.0, -2.5)],
		["door", Vector3(0.6, 1.6, 1.6), Vector3(-5.5, 1.1, 0.5)],
		["outside", Vector3(6.5, 1.7, 13.5), Vector3(-1.5, 2.0, 2.5)],
		["lot", Vector3(-12, 2.2, 10), Vector3(0, 1.8, 0)],
	]
	get_window().always_on_top = true
	get_window().grab_focus()
	player.remove_child(cam)
	add_child(cam)
	for s in shots:
		cam.global_position = s[1] * S
		cam.look_at(s[2] * S)
		for i in 60:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, s[0]], .88)
	get_tree().quit()
