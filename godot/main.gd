# Nor'easter 93, Godot version. Monmouth, Maine, December 1993, at night.
# The map (ground, roads, where the houses stand) comes from data/map.json, exported from the browser game.
# Walk with WASD, look with the mouse, Shift to run, Esc to free the mouse.
extends Node3D

var M: Dictionary
var G := 8.0
var nx := 0
var nz := 0
var x0 := 0.0
var z0 := 0.0
var player: CharacterBody3D
var cam: Camera3D
var flakes: GPUParticles3D
var yaw := 0.0
var pitch := 0.0
var shooting := false

# house models: file, height in metres, turn so the front faces the road, parts to hide
const HOUSE := {
	"farm": ["farm", 7.3, 0.0, ""],
	"subu": ["subu", 8.0, -PI / 2, ""],
	"ranch": ["ranch", 4.0, 0.0, "Driveway|Yard|edge_color"],
	"mobile": ["mobile", 3.2, 0.0, "edge_color"],
	"obarn": ["obarn", 8.0, 0.0, ""],
	"blue": ["blue", 8.6, 0.0, ""],
	"amer": ["amer", 7.6, -PI / 2, ""],
}
var packed := {}

func _ready() -> void:
	M = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	nx = int(M.nx); nz = int(M.nz); G = float(M.G); x0 = float(M.bounds[0]); z0 = float(M.bounds[2])
	_sky()
	_ground()
	_roads()
	_houses()
	_diner()
	_fire_station()
	_street_lights()
	_trees()
	_snowfall()
	_player()
	var a := OS.get_cmdline_user_args()
	if a.size() > 1 and a[0] == "shot":
		_shoot(a[1])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------- ground ----------
func hgt(x: float, z: float) -> float:
	var u: float = clamp((x - x0) / G, 0.0, nx - 1.001)
	var v: float = clamp((z - z0) / G, 0.0, nz - 1.001)
	var i := int(u); var j := int(v); var a := u - i; var b := v - j
	var H: Array = M.h
	var k := j * nx + i
	return lerp(lerp(float(H[k]), float(H[k + 1]), a), lerp(float(H[k + nx]), float(H[k + nx + 1]), a), b)

func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H: Array = M.h
	var W: Array = M.w
	for j in nz:
		for i in nx:
			var y := float(H[j * nx + i])
			if float(W[j * nx + i]) < -1.0:
				y -= 1.2  # lake bed, under the ice
			st.set_uv(Vector2(i, j))
			st.add_vertex(Vector3(x0 + i * G, y, z0 + j * G))
	for j in nz - 1:
		for i in nx - 1:
			var k := j * nx + i
			st.add_index(k); st.add_index(k + 1); st.add_index(k + nx)
			st.add_index(k + 1); st.add_index(k + nx + 1); st.add_index(k + nx)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color(.87, .9, .96)
	snow.roughness = .92
	var nt := NoiseTexture2D.new()
	nt.noise = FastNoiseLite.new()
	nt.noise.frequency = .02
	nt.as_normal_map = true
	nt.bump_strength = 3.0
	nt.seamless = true
	snow.normal_enabled = true
	snow.normal_texture = nt
	snow.uv1_triplanar = true
	snow.uv1_scale = Vector3(.08, .08, .08)
	mi.material_override = snow
	add_child(mi)
	mi.create_trimesh_collision()
	# the ice on the lakes
	var ice := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(nx * G, nz * G)
	ice.mesh = pm
	ice.position = Vector3(x0 + nx * G / 2, float(M.icey) - .05, z0 + nz * G / 2)
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(.5, .6, .72)
	im.roughness = .3
	ice.material_override = im
	add_child(ice)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(nx * G, .2, nz * G)
	cs.shape = bs
	sb.position = ice.position - Vector3(0, .1, 0)
	sb.add_child(cs)
	add_child(sb)

# ---------- roads ----------
func _roads() -> void:
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color(.09, .09, .1)
	tar.roughness = .7
	var bank := StandardMaterial3D.new()
	bank.albedo_color = Color(.8, .83, .9)
	bank.roughness = .95
	for r in M.roads:
		var P: Array = r.P
		var w := float(r.w) * .5
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sb := SurfaceTool.new()
		sb.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 0
		var m := 0
		for i in P.size():
			var p := Vector2(P[i][0], P[i][1])
			var q := Vector2(P[min(i + 1, P.size() - 1)][0], P[min(i + 1, P.size() - 1)][1])
			var o := Vector2(P[max(i - 1, 0)][0], P[max(i - 1, 0)][1])
			var d := (q - o).normalized()
			var s := Vector2(-d.y, d.x)
			var y := hgt(p.x, p.y) + .09
			st.set_normal(Vector3.UP); st.add_vertex(Vector3(p.x + s.x * w, y, p.y + s.y * w))
			st.set_normal(Vector3.UP); st.add_vertex(Vector3(p.x - s.x * w, y, p.y - s.y * w))
			if i > 0:
				st.add_index(n - 2); st.add_index(n - 1); st.add_index(n)
				st.add_index(n - 1); st.add_index(n + 1); st.add_index(n)
			n += 2
			# ploughed snowbanks either side
			for e in [-1.0, 1.0]:
				var a := Vector3(p.x + s.x * (w - .1) * e, y - .05, p.y + s.y * (w - .1) * e)
				var b := Vector3(p.x + s.x * (w + .9) * e, y + .55, p.y + s.y * (w + .9) * e)
				var c := Vector3(p.x + s.x * (w + 2.4) * e, hgt(p.x + s.x * (w + 2.4) * e, p.y + s.y * (w + 2.4) * e) - .05, p.y + s.y * (w + 2.4) * e)
				sb.add_vertex(a); sb.add_vertex(b); sb.add_vertex(c)
			if i > 0:
				for e in 2:
					var k := m + e * 3
					var f := e == 0
					for t in [[k - 6, k - 5, k], [k - 5, k + 1, k], [k - 5, k - 4, k + 1], [k - 4, k + 2, k + 1]]:
						if f:
							sb.add_index(t[0]); sb.add_index(t[1]); sb.add_index(t[2])
						else:
							sb.add_index(t[0]); sb.add_index(t[2]); sb.add_index(t[1])
			m += 6
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = tar
		add_child(mi)
		sb.generate_normals()
		var bi := MeshInstance3D.new()
		bi.mesh = sb.commit()
		bi.material_override = bank
		add_child(bi)

# ---------- houses ----------
func _fit(kind: String) -> Node3D:
	# one copy of a house model, set on the ground at the right size, front toward +z
	var h: Array = HOUSE[kind]
	if not packed.has(kind):
		packed[kind] = load("res://assets/houses/%s.glb" % h[0])
	var n: Node3D = packed[kind].instantiate()
	var holder := Node3D.new()
	holder.add_child(n)
	add_child(holder)
	var hide := RegEx.new()
	if h[3] != "":
		hide.compile(h[3])
	var bb := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if h[3] != "":
			var mt := m.mesh.surface_get_material(0)
			if (mt and hide.search(mt.resource_name)) or hide.search(String(m.name)):
				m.visible = false
				continue
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	var s: float = h[1] / bb.size.y
	n.scale *= s
	n.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * s
	n.rotation.y = 0
	holder.set_meta("turn", h[2])
	holder.set_meta("size", bb.size * s)
	return holder

func _houses() -> void:
	var pickA := ["farm", "subu", "blue", "amer"]
	var pickB := ["amer", "blue", "ranch", "farm"]
	var i := 0
	for h in M.houses:
		var k := String(h[0])
		var x := float(h[1]); var z := float(h[2]); var ry := float(h[3])
		var kind := k
		match k:
			"trailer": kind = "mobile"
			"ranchp": kind = "ranch"
			"two": kind = pickA[i % 4]
			"cape": kind = pickB[(i * 7 + 3) % 4]
			"wreck": kind = "obarn"
		i += 1
		var n := _fit(kind)
		n.position = Vector3(x, hgt(x, z) - .12, z)
		n.rotation.y = ry + float(n.get_meta("turn"))
		var sz: Vector3 = n.get_meta("size")
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(sz.x * .9, sz.y, sz.z * .9)
		cs.shape = bs
		cs.position.y = sz.y / 2
		body.add_child(cs)
		n.add_child(body)
		if int(h[7]) == 1:
			# somebody is home: a porch light
			var l := OmniLight3D.new()
			l.light_color = Color(1, .8, .55)
			l.light_energy = .9
			l.omni_range = 9.0
			l.position = Vector3(sin(ry), 0, cos(ry)) * (sz.z * .5 + 1.2) + Vector3(x, hgt(x, z) + 2.4, z)
			add_child(l)

# ---------- Leone's ----------
func _diner() -> void:
	var S := 1.15
	var at: Array = M.marks.leones
	var d: Node3D = load("res://assets/diner.glb").instantiate()
	var holder := Node3D.new()
	holder.add_child(d)
	d.scale = Vector3.ONE * S
	d.position = Vector3(0, .12, -3.0)
	add_child(holder)
	holder.position = Vector3(float(at[0]) - 5.0, hgt(at[0], at[1]), float(at[1]))
	holder.rotation.y = PI / 2  # the front door faces Main Street, to the east
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color(.86, .89, .95)
	snow.roughness = .95
	for m: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n.begins_with("Bush") or n.begins_with("Background_Trees") or n.begins_with("Trees") or n.begins_with("Grass") or n.begins_with("Fences") or n.begins_with("Moss") or n.begins_with("Plants") or n.begins_with("guard_rails") or n.begins_with("Sewer") or n == "Asphalt_Asphalt_0" or n.begins_with("Lines"):
			m.visible = false
			continue
		if n.contains("Roof_tiles"):
			m.material_override = snow
		var box: AABB = m.global_transform * m.get_aabb()
		var c := box.get_center()
		if n.begins_with("Lights") and n.contains("Emissor"):
			_glow(m, Color(1, .78, .5), 2.2)
			_lamp(c + Vector3(0, -.25, 0), Color(1, .74, .46), .85, 6.0, true)
		elif n.begins_with("Lights_") and n.contains("Lights"):
			_glow(m, Color(.8, .95, .9), 1.6)
			if int(abs(c.x) * 7 + abs(c.z) * 3) % 3 == 0:
				_lamp(c + Vector3(0, -.3, 0), Color(.75, .9, .85), .35, 5.5, false)
		elif n.contains("Emissor"):
			_glow(m, Color(1, .15, .1), 5.0)
			_lamp(c + Vector3(.6, 0, 0), Color(1, .2, .12), 1.2, 9.0, false)
		if not n.begins_with("Door_") and box.size.length() > .5:
			m.create_trimesh_collision()

func _lamp(p: Vector3, col: Color, e: float, r: float, shadow: bool) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	add_child(l)
	l.global_position = p

func _glow(m: MeshInstance3D, col: Color, e: float) -> void:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.emission_enabled = true
	mt.emission = col
	mt.emission_energy_multiplier = e
	m.material_override = mt

func _fire_station() -> void:
	var at: Array = M.marks.fire
	var n: Node3D = load("res://assets/houses/fire.glb").instantiate()
	add_child(n)
	var bb := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	var s := 7.0 / bb.size.y
	var holder := Node3D.new()
	remove_child(n)
	holder.add_child(n)
	n.scale *= s
	n.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * s
	add_child(holder)
	holder.position = Vector3(float(at[0]), hgt(at[0], at[1]) - .1, float(at[1]))
	holder.rotation.y = PI / 2
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.create_trimesh_collision()
	_lamp(holder.position + Vector3(9, 3.4, -4), Color(1, .8, .55), 1.2, 12, true)
	_lamp(holder.position + Vector3(9, 3.4, 6), Color(1, .8, .55), 1.2, 12, false)

# ---------- trees and street lights ----------
var taken := {}  # 4 m cells where nothing may be planted

func _keep_clear(x: float, z: float, r: float) -> void:
	var n := int(ceil(r / 4.0))
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			taken[Vector2i(int(floor(x / 4.0)) + a, int(floor(z / 4.0)) + b)] = true

func _parts(path: String, height: float) -> Array:
	# the meshes of one model with the transform that stands it on the ground at the given height
	var n: Node3D = load(path).instantiate()
	add_child(n)
	var out := []
	var bb := AABB(); var first := true
	var ms := n.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in ms:
		if String(m.name).begins_with("Plane"):
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	var s := height / bb.size.y
	var fix := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * s)
	for m: MeshInstance3D in ms:
		if String(m.name).begins_with("Plane"):
			continue
		for i in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(i)
			if mt is BaseMaterial3D and mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mt.alpha_scissor_threshold = .35
				mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		out.append([m.mesh, fix * m.global_transform])
	n.queue_free()
	return out

func _trees() -> void:
	for r in M.roads:
		for p in r.P:
			_keep_clear(p[0], p[1], 9.0)
	for p in M.rail:
		_keep_clear(p[0], p[1], 5.0)
	for h in M.houses:
		_keep_clear(h[1], h[2], 13.0)
	for r in M.mapr:
		_keep_clear(float(r[0]) + float(r[2]) / 2, float(r[1]) + float(r[3]) / 2, max(float(r[2]), float(r[3])) / 2 + 7)
	var kinds := [_parts("res://assets/nature/pine.glb", 1.0), _parts("res://assets/nature/spruce.glb", 1.0), _parts("res://assets/nature/deadpine.glb", 1.0)]
	var noise := FastNoiseLite.new()
	noise.seed = 93
	noise.frequency = .006
	var rng := RandomNumberGenerator.new()
	rng.seed = 1993
	var W: Array = M.w
	var CH := 170.0
	var cells := {}
	var count := 0
	var z := z0 + 4
	while z < z0 + (nz - 1) * G - 4:
		var x := x0 + 4
		while x < x0 + (nx - 1) * G - 4:
			var px := x + rng.randf_range(-3, 3)
			var pz := z + rng.randf_range(-3, 3)
			var roll := rng.randf()
			var kroll := rng.randf()
			var ht := rng.randf_range(.75, 1.25)
			var turn := rng.randf() * TAU
			x += 7.0
			var wi := int(clamp((pz - z0) / G, 0, nz - 1)) * nx + int(clamp((px - x0) / G, 0, nx - 1))
			if float(W[wi]) < 6.0 or taken.has(Vector2i(int(floor(px / 4.0)), int(floor(pz / 4.0)))):
				continue
			var d := noise.get_noise_2d(px, pz)
			if roll > clamp(.42 + d * 1.6, .05, .92):
				continue
			var k := 0 if kroll < .58 else (1 if kroll < .9 else 2)
			var h: float = [12.0, 8.0, 10.0][k] * ht
			var key := Vector3i(int(floor(px / CH)), int(floor(pz / CH)), k)
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * h), Vector3(px, hgt(px, pz) - .15, pz)))
			count += 1
		z += 7.0
	for key: Vector3i in cells:
		var centre := Vector3((key.x + .5) * CH, 0, (key.y + .5) * CH)
		var L: Array = cells[key]
		for part in kinds[key.z]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = L.size()
			for i in L.size():
				var t: Transform3D = L[i] * part[1]
				t.origin -= centre
				mm.set_instance_transform(i, t)
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = centre
			mi.visibility_range_end = 330
			mi.visibility_range_end_margin = 20
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key.z == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
	print("trees ", count)

func _street_lights() -> void:
	var parts := _parts("res://assets/nature/light.glb", 8.5)
	var lit := 0
	for ri in [1, 10, 0]:
		var P: Array = M.roads[ri].P
		var w := float(M.roads[ri].w) * .5
		var run := 30.0
		var side := 1.0
		for i in range(1, P.size() - 1):
			var p := Vector2(P[i][0], P[i][1])
			run += p.distance_to(Vector2(P[i - 1][0], P[i - 1][1]))
			var gap := 36.0 if ri == 1 else 70.0
			if run < gap:
				continue
			run = 0.0
			side = -side
			var d := (Vector2(P[i + 1][0], P[i + 1][1]) - Vector2(P[i - 1][0], P[i - 1][1])).normalized()
			var s := Vector2(-d.y, d.x) * side
			var at := p + s * (w + 2.6)
			var y := hgt(at.x, at.y)
			var holder := Node3D.new()
			holder.position = Vector3(at.x, y - .1, at.y)
			holder.rotation.y = atan2(-s.y, s.x)  # the arm reaches over the road
			add_child(holder)
			for part in parts:
				var mi := MeshInstance3D.new()
				mi.mesh = part[0]
				mi.transform = part[1]
				holder.add_child(mi)
			_keep_clear(at.x, at.y, 5.0)
			var l := SpotLight3D.new()
			l.light_color = Color(1, .68, .36)
			l.light_energy = 5.0
			l.spot_range = 17.0
			l.spot_angle = 62.0
			l.spot_attenuation = .8
			l.shadow_enabled = ri == 1 and lit % 3 == 0
			l.light_volumetric_fog_energy = 1.6
			l.position = Vector3(at.x - s.x * 2.2, y + 8.1, at.y - s.y * 2.2)
			l.rotation_degrees = Vector3(-90, 0, 0)
			add_child(l)
			lit += 1
	print("street lights ", lit)

# ---------- sky, weather ----------
func _sky() -> void:
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(.025, .035, .06)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(.35, .45, .7)
	en.ambient_light_energy = .09
	en.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	en.tonemap_exposure = .9
	en.ssao_enabled = true
	en.ssao_intensity = 2.5
	en.ssil_enabled = true
	en.sdfgi_enabled = true
	en.sdfgi_energy = 1.2
	en.glow_enabled = true
	en.glow_intensity = .45
	en.glow_bloom = .08
	en.volumetric_fog_enabled = true
	en.volumetric_fog_density = .01
	en.volumetric_fog_albedo = Color(.75, .8, .9)
	en.fog_enabled = true
	en.fog_light_color = Color(.035, .05, .085)
	en.fog_density = .004
	en.adjustment_enabled = true
	en.adjustment_saturation = .85
	en.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = en
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 140, 0)
	moon.light_color = Color(.55, .65, 1)
	moon.light_energy = .45
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 120
	add_child(moon)

func _snowfall() -> void:
	flakes = GPUParticles3D.new()
	flakes.amount = 3000
	flakes.lifetime = 7.0
	flakes.preprocess = 7.0
	flakes.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, .5, 26)
	pm.gravity = Vector3(-.5, -1.6, .3)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = .6
	flakes.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.035, .035)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_color = Color(.8, .84, .9, .8)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm
	flakes.draw_pass_1 = q
	add_child(flakes)

# ---------- you ----------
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
	cam.far = 420
	player.add_child(cam)
	# on Main Street, outside Leone's
	var at: Array = M.marks.leones
	player.position = Vector3(float(at[0]) + 17, hgt(at[0] + 17, at[1] + 6) + .3, float(at[1]) + 6)
	yaw = PI / 2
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
	if shooting:
		return
	player.rotation.y = yaw
	cam.rotation.x = pitch
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.z -= 1
	if Input.is_physical_key_pressed(KEY_S): v.z += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	v = v.normalized().rotated(Vector3.UP, yaw) * (6.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.4)
	player.velocity = Vector3(v.x, player.velocity.y - 14 * dt, v.z)
	player.move_and_slide()
	flakes.global_position = player.global_position + Vector3(0, 11, 0)

# test pictures: godot --path godot -- shot <folder>
func _shoot(dir: String) -> void:
	shooting = true
	get_window().always_on_top = true
	get_window().grab_focus()
	var L: Array = M.marks.leones
	var lx := float(L[0]); var lz := float(L[1])
	var views := [
		["main_south", Vector3(lx + 16, 2.0, lz - 45), Vector3(lx + 12, 1.5, lz + 10)],
		["leones", Vector3(lx + 24, 1.8, lz + 14), Vector3(lx - 2, 2.0, lz)],
		["inside", Vector3(lx - 1.5, 1.6, lz + 3.5), Vector3(lx - 9, 1.2, lz - 1)],
		["fire", Vector3(lx + 22, 1.8, lz - 40), Vector3(lx + 2, 2.5, lz - 57)],
		["houses", Vector3(-690, 3, 250), Vector3(-704, 2, 215)],
		["high", Vector3(lx + 60, 45, lz + 60), Vector3(lx, 0, lz - 20)],
	]
	player.remove_child(cam)
	add_child(cam)
	for s in views:
		var p: Vector3 = s[1]
		var t: Vector3 = s[2]
		cam.global_position = Vector3(p.x, hgt(p.x, p.z) + p.y, p.z)
		cam.look_at(Vector3(t.x, hgt(t.x, t.z) + t.y, t.z))
		flakes.global_position = cam.global_position + Vector3(0, 11, 0)
		for i in 70:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, s[0]], .88)
	get_tree().quit()
