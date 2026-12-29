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
var ps1_rect: ColorRect
var testing := false     # any automated run: the keyboard is ignored

# house models: file, height in metres, turn so the front faces the road, parts to hide
const HOUSE := {
	"farm": ["farm", 7.3, 0.0, ""],
	"subu": ["subu", 8.0, -PI / 2, ""],
	"ranch": ["ranch", 4.0, 0.0, "Driveway|Yard|edge_color"],
	"mobile": ["mobile", 3.2, 0.0, "edge_color"],
	"obarn": ["obarn", 8.0, 0.0, ""],
	"blue": ["blue", 8.6, 0.0, ""],
	"amer": ["amer", 7.6, -PI / 2, ""],
	"brick": ["brick", 9.5, -PI / 2, ""],
	"cabin": ["cabin", 8.2, -PI / 2, ""],
	"cottage": ["cottage", 5.6, 0.0, ""],
	"oldwood": ["oldwood", 6.2, 0.0, ""],
}
var packed := {}

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	testing = a.size() > 0 and a[0] in ["top", "fight", "shot", "walk", "bench", "life", "porch"]
	M = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	nx = int(M.nx); nz = int(M.nz); G = float(M.G); x0 = float(M.bounds[0]); z0 = float(M.bounds[2])
	_finer()
	_sky()
	_level_lots()
	_road_prep()
	_ground()
	_roads()
	_houses()
	_diner()
	_fire_station()
	_downtown()
	_academy()
	_cumston()
	_welcome(1, false)      # Main Street, coming up from the south
	_welcome(0, false)      # Route 202 from the west
	_welcome(0, true)       # Route 202 from the east
	_insides()
	_yards()
	_lots_done()
	_cars()
	_load_anims()
	_people()
	_hud()
	_street_lights()
	_trees()
	_snowfall()
	_player()
	_townies()
	await _clear_start()
	_kaia()
	_chunky(self)
	get_viewport().mesh_lod_threshold = 3.0    # models keep most of their detail; the big pixels do the old-console look
	get_window().size_changed.connect(_fit_screen)
	_fit_screen()
	_life_start()
	if testing:
		clock = 16.3 * 60     # test pictures are taken at dusk, as before
	if a.size() > 1 and a[0] == "top":
		_top(a[1])
	elif a.size() > 1 and a[0] == "fight":
		_fighttest(a[1])
	elif a.size() > 1 and a[0] == "shot":
		_shoot(a[1])
	elif a.size() > 0 and a[0] == "walk":
		_walktest()
	elif a.size() > 1 and a[0] == "life":
		_lifetest(a[1])
	elif a.size() > 0 and a[0] == "porch":
		_porchtest()
	elif a.size() > 0 and a[0] == "bench":
		_bench()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_load()

# old-console textures: no smoothing, so every texture shows its pixels
func _chunky(n: Node) -> void:
	var meshes: Array = []
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh:
			meshes.append(mi.mesh)
			for k in mi.mesh.get_surface_count():
				_chunk_mat(mi.get_surface_override_material(k))
		_chunk_mat(mi.material_override)
	elif n is MultiMeshInstance3D:
		var mm: MultiMeshInstance3D = n
		if mm.multimesh and mm.multimesh.mesh:
			meshes.append(mm.multimesh.mesh)
		_chunk_mat(mm.material_override)
	for m: Mesh in meshes:
		for k in m.get_surface_count():
			_chunk_mat(m.surface_get_material(k))
	for c in n.get_children():
		_chunky(c)

func _chunk_mat(m: Material) -> void:
	if m is BaseMaterial3D:
		(m as BaseMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

# never draw the 3D picture at more than about 1.4 million pixels; a full Retina screen is stretched up from that
func _fit_screen() -> void:
	var px := float(get_window().size.x * get_window().size.y)
	get_viewport().scaling_3d_scale = 1.0   # the whole picture is already drawn small and blown up, old-console style

# ---------- ground ----------
func hgt(x: float, z: float) -> float:
	var u: float = clamp((x - x0) / G, 0.0, nx - 1.001)
	var v: float = clamp((z - z0) / G, 0.0, nz - 1.001)
	var i := int(u); var j := int(v); var a := u - i; var b := v - j
	var H: Array = M.h
	var k := j * nx + i
	if a + b <= 1.0:
		return float(H[k]) + (float(H[k + 1]) - float(H[k])) * a + (float(H[k + nx]) - float(H[k])) * b
	var c := float(H[k + nx + 1])
	return c + (float(H[k + nx]) - c) * (1.0 - a) + (float(H[k + 1]) - c) * (1.0 - b)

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
	snow.roughness = .92
	var at := NoiseTexture2D.new()
	at.noise = FastNoiseLite.new()
	at.noise.frequency = .012
	at.noise.fractal_octaves = 5
	at.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(.66, .67, .7))
	ramp.set_color(1, Color(.93, .93, .95))
	at.color_ramp = ramp
	snow.albedo_texture = at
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
# The exported ground is a point every 8 m, too coarse beside an 8 m road. Double it to every 4 m.
func _finer() -> void:
	var H: Array = M.h
	var W: Array = M.w
	var mx := nx * 2 - 1; var mz := nz * 2 - 1
	var H2 := []; var W2 := []
	H2.resize(mx * mz); W2.resize(mx * mz)
	for j in mz:
		var j0: int = j / 2; var j1: int = min(nz - 1, j0 + (j % 2))
		for i in mx:
			var i0: int = i / 2; var i1: int = min(nx - 1, i0 + (i % 2))
			H2[j * mx + i] = (float(H[j0 * nx + i0]) + float(H[j0 * nx + i1]) + float(H[j1 * nx + i0]) + float(H[j1 * nx + i1])) / 4
			W2[j * mx + i] = min(float(W[j0 * nx + i0]), float(W[j1 * nx + i1]))
	# one soft pass so the doubled ground has no creases
	var H3 := H2.duplicate()
	for j in range(1, mz - 1):
		for i in range(1, mx - 1):
			var k := j * mx + i
			H3[k] = (float(H2[k]) * 4 + float(H2[k - 1]) + float(H2[k + 1]) + float(H2[k - mx]) + float(H2[k + mx])) / 8
	M.h = H3; M.w = W2
	nx = mx; nz = mz; G = G / 2

# Before anything is built: round off the sharp corners in every road, give each road an even
# slope along its length, and level the ground under it so snow never pokes up through the tar.
# A building on a slope ends up half buried. Flatten the ground under each one first.
func _level_lots() -> void:
	var H: Array = M.h
	var spots := []
	for h in M.houses:
		spots.append([float(h[1]), float(h[2]), max(float(h[4]), float(h[5])) / 2 + 3.0])
	for k in ["police", "store", "bakery", "townoff", "cumston", "fire", "leones"]:
		spots.append([float(M.marks[k][0]), float(M.marks[k][1]), 24.0 if k == "cumston" else 14.0])
	spots.append([float(M.marks.kwik.x), float(M.marks.kwik.z), 13.0])
	spots.append([float(M.marks.home.x), float(M.marks.home.z), 9.0])
	spots.append([-672.0, 261.6, 27.0])
	spots.append([float(M.sites.north.x), float(M.sites.north.z), 22.0])
	for sp in spots:
		var y0 := hgt(sp[0], sp[1])
		var r: float = sp[2]
		var n := int(ceil((r + 8) / G))
		var gx := int(round((float(sp[0]) - x0) / G)); var gz := int(round((float(sp[1]) - z0) / G))
		for dz in range(-n, n + 1):
			for dx in range(-n, n + 1):
				var cx := gx + dx; var cz := gz + dz
				if cx < 0 or cz < 0 or cx >= nx or cz >= nz:
					continue
				var d := Vector2(x0 + cx * G - float(sp[0]), z0 + cz * G - float(sp[1])).length()
				var k: float = smoothstep(r + 8.0, r, d)
				H[cz * nx + cx] = lerp(float(H[cz * nx + cx]), y0, k)

func _near_seg(e: Vector2, a: Vector2, b: Vector2) -> Array:
	# closest point to e on the stretch a-b: [distance, how far along 0..1]
	var ab := b - a
	var t: float = clamp((e - a).dot(ab) / max(ab.length_squared(), .0001), 0.0, 1.0)
	return [e.distance_to(a + ab * t), t]

func _road_prep() -> void:
	var H: Array = M.h
	var R: Array = M.roads
	# 1. a side road that stops short of the road it meets is carried on to that road's middle
	var joins := []   # [road, at its start?, other road, stretch, how far along]
	for r in R:
		for at_start in [true, false]:
			var P: Array = r.P
			var e := Vector2(P[0][0], P[0][1]) if at_start else Vector2(P[P.size() - 1][0], P[P.size() - 1][1])
			var bd := 16.0; var bo: Dictionary = {}; var bi := -1; var bt := 0.0
			for o in R:
				if o == r:
					continue
				var Q: Array = o.P
				for i in Q.size() - 1:
					var a := Vector2(Q[i][0], Q[i][1])
					if absf(a.x - e.x) > 20 or absf(a.y - e.y) > 20:
						continue
					var nd: Array = _near_seg(e, a, Vector2(Q[i + 1][0], Q[i + 1][1]))
					if nd[0] < bd:
						bd = nd[0]; bo = o; bi = i; bt = nd[1]
			if bi < 0:
				continue
			var to := Vector2(bo.P[bi][0], bo.P[bi][1]).lerp(Vector2(bo.P[bi + 1][0], bo.P[bi + 1][1]), bt)
			var steps := int(ceil(bd / 2.3))
			for k in range(1, steps + 1):
				var q := e.lerp(to, float(k) / steps)
				if at_start:
					P.push_front([q.x, q.y])
				else:
					P.append([q.x, q.y])
			joins.append([r, at_start, bo, bi, bt])
	# 2. round off the corners and give each road an even slope
	for r in R:
		var P: Array = r.P
		var n := P.size()
		var pin := {}
		for o in R:
			if o == r:
				continue
			for e in [o.P[0], o.P[o.P.size() - 1]]:
				var bi := -1; var bd := 5.0
				for i in n:
					var dd := Vector2(float(P[i][0]) - float(e[0]), float(P[i][1]) - float(e[1])).length()
					if dd < bd:
						bd = dd; bi = i
				if bi >= 0:
					pin[bi] = true
		for pass_no in 6:
			var Q := P.duplicate(true)
			for i in range(1, n - 1):
				if pin.has(i):
					continue
				P[i] = [(float(Q[i - 1][0]) + 2 * float(Q[i][0]) + float(Q[i + 1][0])) / 4, (float(Q[i - 1][1]) + 2 * float(Q[i][1]) + float(Q[i + 1][1])) / 4]
		var Y := []
		for q in P:
			Y.append(hgt(q[0], q[1]))
		for pass_no in 10:
			var Z := Y.duplicate()
			for i in range(1, n - 1):
				Y[i] = (Z[i - 1] + 2 * Z[i] + Z[i + 1]) / 4
		r["Y"] = Y
	# 3. where a road meets another it comes in at that road's height
	for j in joins:
		var Y: Array = j[0].Y
		var oy: Array = j[2].Y
		var i: int = min(int(j[3]), oy.size() - 2)
		var yt: float = lerp(float(oy[i]), float(oy[i + 1]), float(j[4])) - .015
		var n := Y.size()
		for k in min(12, n):
			var idx: int = k if j[1] else n - 1 - k
			Y[idx] = lerp(yt, float(Y[idx]), smoothstep(0.0, 1.0, k / 12.0))
	# 4. the ground is brought up flush with the road, so there is no ledge to catch on
	var best := {}   # grid corner -> [distance, road height]
	for r in R:
		var P: Array = r.P
		var Y: Array = r.Y
		for i in P.size() - 1:
			var a := Vector2(P[i][0], P[i][1]); var b := Vector2(P[i + 1][0], P[i + 1][1])
			var gx0 := int(floor((min(a.x, b.x) - 20 - x0) / G)); var gx1 := int(ceil((max(a.x, b.x) + 20 - x0) / G))
			var gz0 := int(floor((min(a.y, b.y) - 20 - z0) / G)); var gz1 := int(ceil((max(a.y, b.y) + 20 - z0) / G))
			for cz in range(max(gz0, 0), min(gz1, nz - 1) + 1):
				for cx in range(max(gx0, 0), min(gx1, nx - 1) + 1):
					var nd: Array = _near_seg(Vector2(x0 + cx * G, z0 + cz * G), a, b)
					var key := cz * nx + cx
					if not best.has(key) or nd[0] < best[key][0]:
						best[key] = [nd[0], lerp(float(Y[i]), float(Y[i + 1]), float(nd[1]))]
	for key in best:
		var d: float = best[key][0]
		var k: float = smoothstep(20.0, 7.0, d)
		H[key] = lerp(float(H[key]), float(best[key][1]) - .04, k)

func _road_tex() -> ImageTexture:
	# a plowed winter road, kept simple: even dark tar, a crisp band of packed snow down each edge, a worn double yellow line
	var W := 128; var L := 512
	var img := Image.create(W, L, true, Image.FORMAT_RGB8)
	var nz1 := FastNoiseLite.new(); nz1.frequency = .9; nz1.seed = 3
	var nz2 := FastNoiseLite.new(); nz2.frequency = .5; nz2.seed = 8
	for y in L:
		var th := TAU * y / L
		var cy := cos(th) * 6.0; var sy := sin(th) * 6.0   # round a circle, so the strip repeats without a seam
		var wob: float = nz2.get_noise_2d(cy * 2.0, sy * 2.0) * .012
		for x in W:
			var u := x / float(W - 1)
			var grain: float = nz1.get_noise_3d(x * .6, cy * 9, sy * 9)
			var col := Color(.105, .108, .118) * (1.0 + grain * .1)
			# where the tyres run the tar is a shade darker and wetter
			col = col * (1.0 - .1 * (exp(-pow((u - .27) / .07, 2)) + exp(-pow((u - .73) / .07, 2))))
			if (x == 61 or x == 62 or x == 65 or x == 66) and nz2.get_noise_3d(x * 3.0, cy * 5.0, sy * 5.0) > -.32:
				col = Color(.6, .49, .17)
			var edge: float = min(u, 1.0 - u)
			if edge < .075 + wob:
				col = Color(.66, .69, .75) * (1.0 + grain * .03)
			elif edge < .1 + wob:
				col = col.lerp(Color(.42, .45, .5), .6)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _roads() -> void:
	var tar := StandardMaterial3D.new()
	tar.albedo_texture = _road_tex()
	tar.roughness = .82
	var bank := StandardMaterial3D.new()
	bank.vertex_color_use_as_albedo = true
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
		var run := 0.0
		for i in P.size():
			var p := Vector2(P[i][0], P[i][1])
			var q := Vector2(P[min(i + 1, P.size() - 1)][0], P[min(i + 1, P.size() - 1)][1])
			var o := Vector2(P[max(i - 1, 0)][0], P[max(i - 1, 0)][1])
			var d := (q - o).normalized()
			var s := Vector2(-d.y, d.x)
			var y: float = float(r.Y[i]) + .04 - .002 * int(r.i)
			run += p.distance_to(o)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(0, run / 24.0)); st.add_vertex(Vector3(p.x + s.x * w, y, p.y + s.y * w))
			st.set_normal(Vector3.UP); st.set_uv(Vector2(1, run / 24.0)); st.add_vertex(Vector3(p.x - s.x * w, y, p.y - s.y * w))
			if i > 0:
				st.add_index(n - 2); st.add_index(n - 1); st.add_index(n)
				st.add_index(n - 1); st.add_index(n + 1); st.add_index(n)
			n += 2
			# a skirt from the edge of the tar out into the snow, in two bands, its colour running out to nothing
			for e in [-1.0, 1.0]:
				var k0 := 0
				for band: Array in [[-.05, -.005, Color(.66, .69, .75)], [1.0, 0.0, Color(.76, .79, .85)], [2.6, 0.0, Color(.84, .87, .93)]]:
					var ex: float = p.x + s.x * (w + float(band[0])) * e; var ez: float = p.y + s.y * (w + float(band[0])) * e
					sb.set_normal(Vector3.UP); sb.set_color(band[2])
					sb.add_vertex(Vector3(ex, (y + float(band[1])) if k0 == 0 else hgt(ex, ez) + (.05 if k0 == 1 else .02), ez))
					k0 += 1
			if i > 0:
				for e in 2:
					for qd in 2:
						var k := m + e * 3 + qd
						if e == 0:
							sb.add_index(k - 6); sb.add_index(k - 5); sb.add_index(k); sb.add_index(k - 5); sb.add_index(k + 1); sb.add_index(k)
						else:
							sb.add_index(k - 6); sb.add_index(k); sb.add_index(k - 5); sb.add_index(k - 5); sb.add_index(k); sb.add_index(k + 1)
			m += 6
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = tar
		add_child(mi)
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

var smoke_pm: ParticleProcessMaterial
var smoke_quad: QuadMesh
func _smoke_pm() -> ParticleProcessMaterial:
	if smoke_pm:
		return smoke_pm
	smoke_pm = ParticleProcessMaterial.new()
	smoke_pm.direction = Vector3(.3, 1, 0)
	smoke_pm.spread = 12.0
	smoke_pm.initial_velocity_min = .5
	smoke_pm.initial_velocity_max = .9
	smoke_pm.gravity = Vector3(.25, .12, .05)
	smoke_pm.scale_min = .7
	smoke_pm.scale_max = 1.3
	var sc := Curve.new()
	sc.add_point(Vector2(0, .35)); sc.add_point(Vector2(1, 1.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	smoke_pm.scale_curve = sct
	var gr := Gradient.new()
	gr.set_color(0, Color(.5, .5, .5, .55))
	gr.set_color(1, Color(.6, .6, .6, 0))
	var grt := GradientTexture1D.new()
	grt.gradient = gr
	smoke_pm.color_ramp = grt
	smoke_quad = QuadMesh.new()
	smoke_quad.size = Vector2(1.6, 1.6)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.vertex_color_use_as_albedo = true
	var puff := GradientTexture2D.new()
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, .5)); pg.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = pg
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(.5, .5); puff.fill_to = Vector2(.5, 0)
	puff.width = 32; puff.height = 32
	qm.albedo_texture = puff
	smoke_quad.material = qm
	return smoke_pm

const KNOCK := ["You knock. The television inside goes quiet. Nobody comes.", "A porch light, a wreath, a locked door. Somebody inside says \"not tonight\" to somebody else.", "Locked. A dog barks once behind the door and is hushed.", "You knock. A curtain moves upstairs. That is all.", "The door is locked. Supper is on the table inside, four places set, three chairs."]
const EMPTY := ["Locked. No tracks on the steps but yours.", "Dark. The mailbox is full.", "Locked. Frost on the inside of the glass.", "Nobody home. The snow shovel has frozen to the porch."]

func _houses() -> void:
	var pickA := ["farm", "subu", "blue", "amer"]
	var pickB := ["amer", "blue", "ranch", "farm", "cabin", "cottage", "cabin"]
	var i := 0
	for h in M.houses:
		var k := String(h[0])
		var x := float(h[1]); var z := float(h[2]); var ry := float(h[3])
		var kind := k
		match k:
			"trailer": kind = "mobile"
			"ranchp": kind = "ranch" if i % 2 == 0 else "cottage"
			"two": kind = pickA[i % 4]
			"cape": kind = pickB[(i * 5 + 3) % 7]
			"wreck": kind = "obarn" if i % 2 == 0 else "oldwood"
		i += 1
		var n := _fit(kind)
		n.position = Vector3(x, hgt(x, z) - .02, z)
		n.rotation.y = ry + float(n.get_meta("turn"))
		var sz: Vector3 = n.get_meta("size")
		_exact(n)       # collide with the model itself, so porches and steps can be walked on
		var dp: float = (sz.z if absf(float(n.get_meta("turn"))) < .1 else sz.x) / 2 + .5
		doors.append([n.position + Vector3(sin(ry), 0, cos(ry)) * dp, KNOCK[i % KNOCK.size()] if int(h[7]) == 1 else EMPTY[i % EMPTY.size()]])
		if int(h[7]) == 1:
			# somebody is home: a porch light
			var l := OmniLight3D.new()
			l.light_color = Color(1, .8, .55)
			l.light_energy = .9
			l.omni_range = 9.0
			l.distance_fade_enabled = true
			l.distance_fade_begin = 90
			l.distance_fade_length = 30
			l.position = Vector3(sin(ry), 0, cos(ry)) * (sz.z * .5 + 1.2) + Vector3(x, hgt(x, z) + 2.4, z)
			add_child(l)
			# smoke from the chimney
			var smoke := GPUParticles3D.new()
			smoke.amount = 9
			smoke.lifetime = 6.0
			smoke.preprocess = 6.0
			smoke.process_material = _smoke_pm()
			smoke.draw_pass_1 = smoke_quad
			smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(12, 10, 8))
			smoke.visibility_range_end = 150
			smoke.position = Vector3(x, hgt(x, z) + sz.y + .1, z)
			add_child(smoke)
			if i % 3 == 0:
				# Christmas lights along the front
				var wide: float = sz.x if absf(float(n.get_meta("turn"))) < .1 else sz.z
				var F := Vector3(sin(ry), 0, cos(ry)); var Rt := Vector3(cos(ry), 0, -sin(ry))
				var bulbs := [Color(1, .15, .1), Color(.15, .9, .25), Color(.2, .4, 1), Color(1, .8, .2)]
				var nb := int(wide / .55)
				for b in nb:
					_glowput(bulbs[b % 4], Vector3(.09, .09, .09), n.position + F * (dp - .42) + Rt * (-wide / 2 + .3 + b * (wide - .6) / max(1, nb - 1)) + Vector3(0, 2.55 + .06 * sin(b * 1.3), 0))

# ---------- Leone's ----------
var swing: Array = []   # doors that open as you come up to them

func _doors(dt: float) -> void:
	for sw in swing:
		var near: bool = Vector2(player.position.x - sw.mid.x, player.position.z - sw.mid.z).length() < 2.4 and absf(player.position.y - sw.mid.y) < 3
		sw.ang = lerp(float(sw.ang), 1.45 if near else 0.0, min(1.0, dt * 5))
		sw.node.rotation.y = sw.ang * sw.way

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
	var outer := AABB(); var inner := AABB(); var entry: MeshInstance3D = null
	for m: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		if n.begins_with("Bush") or n.begins_with("Background_Trees") or n.begins_with("Trees") or n.begins_with("Grass") or n.begins_with("Fences") or n.begins_with("Moss") or n.begins_with("Plants") or n.begins_with("guard_rails") or n.begins_with("Sewer") or n.begins_with("Asphalt_Asphalt") or n.begins_with("Asphalt_02") or n.begins_with("Lines"):
			m.visible = false
			continue
		if n.contains("Roof_tiles"):
			m.material_override = snow
		var box: AABB = m.global_transform * m.get_aabb()
		var c := box.get_center()
		if n.begins_with("Sing_DINER"):
			# the model's neon says DINER; ours says LEONE'S
			m.visible = false
			if n.ends_with("Emissor_01_0"):
				var t := Label3D.new()
				t.text = "LEONE'S"
				t.font_size = 150
				t.pixel_size = .0085
				t.modulate = Color(1, .2, .14)
				t.outline_size = 10
				t.outline_modulate = Color(.45, .03, .02)
				t.position = c + Vector3(.15, 0, 0)
				t.rotation.y = PI / 2
				add_child(t)
				_lamp(c + Vector3(.8, 0, 0), Color(1, .2, .12), 1.6, 10.0, false)
			continue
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
		if n.begins_with("Door_03") or n.begins_with("Glass_05"):
			m.visible = false
			if n.begins_with("Glass_05"):
				outer = box
			elif n.contains("Metal"):
				inner = box
			continue
		if n.begins_with("Entry_"):
			entry = m
		if not n.begins_with("Door_03") and not n.begins_with("Door_frame_03") and not n.begins_with("Glass_05") and not n.begins_with("Entry_") and box.size.length() > .5:
			m.create_trimesh_collision()

	if entry and outer.size.length() > .1:
		var oc := outer.get_center()
		_cut(entry, AABB(Vector3(oc.x - .4, outer.position.y - .3, oc.z - .64), Vector3(1.1, 2.25, 1.28)))
		var fl := outer.position.y
		_leaf(Vector3(oc.x, fl, oc.z - .76), .74, 1.0, 1.72)
		_leaf(Vector3(oc.x, fl, oc.z + .76), -.74, -1.0, 1.72)
	if inner.size.length() > .1:
		var ic := inner.get_center()
		_leaf(Vector3(ic.x, inner.position.y, ic.z - inner.size.z / 2), inner.size.z, 1.0, inner.size.y)

# drop the triangles of a mesh that fall inside a box (world space)
func _cut(m: MeshInstance3D, region: AABB) -> void:
	var out := ArrayMesh.new()
	for si in m.mesh.get_surface_count():
		var arr: Array = m.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			for i in v.size():
				idx.append(i)
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var mid: Vector3 = m.global_transform * ((v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0)
			if not region.has_point(mid):
				keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(si, m.mesh.surface_get_material(si))
	m.mesh = out

# one glass door leaf, hinged at a point, reaching `reach` metres along z, opening toward the street
func _leaf(hinge: Vector3, reach: float, way: float, tall: float) -> void:
	var pv := Node3D.new()
	pv.position = hinge
	add_child(pv)
	var steel := Color(.55, .57, .6)
	var mid := reach / 2
	var glass := _box(pv, Vector3(.03, tall - .1, absf(reach) - .08), Vector3(0, tall / 2, mid), Color.WHITE)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(.6, .75, .8, .28)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = .1
	glass.material_override = gm
	_box(pv, Vector3(.06, .07, absf(reach)), Vector3(0, tall - .03, mid), steel)
	_box(pv, Vector3(.06, .1, absf(reach)), Vector3(0, .05, mid), steel)
	_box(pv, Vector3(.06, tall, .06), Vector3(0, tall / 2, reach - signf(reach) * .03), steel)
	_box(pv, Vector3(.06, tall, .06), Vector3(0, tall / 2, signf(reach) * .03), steel)
	_box(pv, Vector3(.1, .04, .3), Vector3(.05, tall * .52, reach * .75), Color(.2, .2, .22))    # push bar
	swing.append({"node": pv, "mid": hinge + Vector3(0, 1, mid), "ang": 0.0, "way": way})

func _lamp(p: Vector3, col: Color, e: float, r: float, shadow: bool) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70
	l.distance_fade_length = 20
	l.distance_fade_shadow = 30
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
	holder.position = Vector3(float(at[0]), hgt(at[0], at[1]) - .02, float(at[1]))
	holder.rotation.y = PI / 2
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.create_trimesh_collision()
	_lamp(holder.position + Vector3(9, 3.4, -4), Color(1, .8, .55), 1.2, 12, true)
	_lamp(holder.position + Vector3(9, 3.4, 6), Color(1, .8, .55), 1.2, 12, false)

# ---------- Main Street ----------
# painted boards: board colour, letter colour, typefaces to try, slanted
const STYLE := [
	[Color(.05, .05, .06), Color(.86, .69, .32), ["Copperplate", "Baskerville", "Georgia"], false],
	[Color(.36, .08, .06), Color(.93, .88, .74), ["Baskerville", "Georgia"], false],
	[Color(.86, .85, .8), Color(.1, .16, .36), ["Snell Roundhand", "Apple Chancery", "Georgia"], true],
	[Color(.06, .19, .12), Color(.86, .69, .32), ["Bodoni 72", "Didot", "Georgia"], false],
	[Color(.33, .32, .3), Color(.9, .9, .87), ["American Typewriter", "Courier New"], false],
	[Color(.07, .11, .24), Color(.92, .92, .9), ["Rockwell", "Georgia"], false],
]
var doors: Array = []   # [where, what happens when you try it]

func _mat(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = .85
	if glow > 0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, glow)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _text(parent: Node3D, txt: String, pos: Vector3, px: int, col: Color, faces: Array = [], slant := false) -> Label3D:
	var t := Label3D.new()
	t.text = txt
	t.font_size = px
	t.pixel_size = .005
	t.modulate = col
	t.outline_size = 0
	var f := SystemFont.new()
	f.font_names = PackedStringArray(faces if not faces.is_empty() else ["Georgia"])
	f.font_italic = slant
	f.font_weight = 700
	t.font = f
	t.position = pos
	parent.add_child(t)
	return t

# a painted wooden signboard with a framed edge, a name and a smaller line under it
func _board(pos: Vector3, ry: float, title: String, sub: String, st: int) -> void:
	var S: Array = STYLE[st]
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = ry
	add_child(root)
	var big := 120 if title.length() < 16 else 96
	var t := _text(root, title, Vector3(0, .16 if sub != "" else 0.0, .06), big, S[1], S[2], S[3])
	var wide: float = max(t.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * .005, title.length() * .2)
	var tall := 1.25 if sub != "" else .9
	if sub != "":
		var u := _text(root, sub, Vector3(0, -.36, .06), 44, S[1], ["Georgia"], true)
		wide = max(wide, u.font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x * .005)
	var edge: Color = S[1] * .7
	edge.a = 1
	_box(root, Vector3(wide + .8, tall, .08), Vector3.ZERO, S[0])
	_box(root, Vector3(wide + .95, tall + .15, .05), Vector3(0, 0, -.03), edge)

# solid exactly where the model is; every copy of a model shares one collision shape
var shapes := {}
func _exact(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null:
			continue
		if not shapes.has(m.mesh):
			shapes[m.mesh] = m.mesh.create_trimesh_shape()
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = shapes[m.mesh]
		body.add_child(cs)
		m.add_child(body)

func _building(kind: String, x: float, z: float, ry: float, height: float, sign: Array, exact := false) -> void:
	var n := _fit(kind)
	var sz: Vector3 = n.get_meta("size")
	var k := height / sz.y
	n.scale = Vector3.ONE * k
	sz *= k
	var front := Vector3(sin(ry), 0, cos(ry))
	var depth: float = sz.z if absf(float(n.get_meta("turn"))) < .1 else sz.x
	var back: float = max(0.0, depth / 2 - 3.5)
	x -= front.x * back
	z -= front.z * back
	n.position = Vector3(x, hgt(x, z) - .02, z)
	n.rotation.y = ry + float(n.get_meta("turn"))
	if exact:
		# collide with the model itself, so its porch and steps can be walked on
		_exact(n)
	else:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz / k * Vector3(.92, 1, .92)
		cs.shape = bs
		cs.position.y = sz.y / k / 2
		body.add_child(cs)
		n.add_child(body)
	if not sign.is_empty():
		_board(n.position + front * (depth / 2 + .3) + Vector3(0, 3.4, 0), ry, sign[0], sign[1], sign[2])
		doors.append([n.position + front * (depth / 2 + .5), sign[3]])
		_lot(Vector2(n.position.x, n.position.z) + Vector2(front.x, front.z) * (depth / 2 + .4), ry, max(depth, 12.0) + 8, true)
		if kind == "brick" or kind == "blue":
			var aw := Node3D.new()
			aw.position = n.position + front * (depth / 2 + 1.0) + Vector3(0, 2.6, 0)
			aw.rotation.y = ry
			add_child(aw)
			var ac: Color = STYLE[sign[2]][0].lerp(Color(.5, .5, .5), .25)
			_box(aw, Vector3(5.6, .07, 2.1), Vector3.ZERO, ac).rotation.x = .38
			_box(aw, Vector3(5.6, .3, .05), Vector3(0, -.52, .97), ac)
	_lamp(n.position + front * (depth / 2 + 1.5) + Vector3(0, 3.0, 0), Color(1, .8, .55), 1.3, 9.0, false)

var paved := {}     # 2 m squares under a lot: no kerb, sidewalk or bench there
func _paved(x: float, z: float) -> bool:
	return paved.has(Vector2i(int(floor(x / 2.0)), int(floor(z / 2.0))))
var lot_st: SurfaceTool
var lot_noise: FastNoiseLite
# a ploughed, paved lot that runs from the front of a building out under the edge of the road, lying on the ground
func _lot(at: Vector2, ry: float, wide: float, stalls: bool, far := 34.0) -> void:
	if lot_st == null:
		lot_st = SurfaceTool.new()
		lot_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		lot_noise = FastNoiseLite.new(); lot_noise.frequency = .16; lot_noise.seed = 5
	var f := Vector2(sin(ry), cos(ry)); var r := Vector2(f.y, -f.x)
	var S := 1.0
	var nu := int(wide / S)
	# each strip runs out until it is under a road, so the lot follows a road that comes in at an angle
	var reach: Array[float] = []
	var hits: Array[bool] = []
	var deep := 6.0
	for i in nu + 1:
		var c := at + r * ((i - nu / 2.0) * S)
		var dd := 3.0
		var got := false
		while dd < far:
			if _road_gap(c.x + f.x * dd, c.y + f.y * dd) < -1.4:
				got = true
				# find the exact spot, so the lot ends in a clean line along the road
				var lo := dd - 1.0
				for it in 7:
					var mid := (lo + dd) / 2
					if _road_gap(c.x + f.x * mid, c.y + f.y * mid) < -1.4:
						dd = mid
					else:
						lo = mid
				break
			dd += 1.0
		reach.append(dd if got else 16.0)
		hits.append(got)
		deep = max(deep, reach[i])
	var nv := int(ceil(deep / S))
	var tar := Color(.1, .102, .11); var slush := Color(.5, .54, .6); var snow := Color(.84, .87, .93)
	for j in nv + 1:
		for i in nu + 1:
			var u := (i - nu / 2.0) * S; var v: float = min(j * S, reach[i])
			var p := at + r * u + f * v
			var gap := _road_gap(p.x, p.y)
			var edge: float = min(wide / 2 - absf(u), v + 1.0)
			if not hits[i]:
				edge = min(edge, reach[i] - v)
			var wob: float = lot_noise.get_noise_2d(p.x * 3.0, p.y * 3.0)
			var sn: float = clamp(lot_noise.get_noise_2d(p.x, p.y) * .7 + .08 + wob * .12, 0.0, .5)
			var col := tar.lerp(slush, sn).lerp(snow, smoothstep(2.4 + wob, .3, edge))
			lot_st.set_normal(Vector3.UP); lot_st.set_color(col)
			var lift: float = lerp(.105, .05, smoothstep(.4, 2.6, gap))
			var nearroad: float = smoothstep(5.0, .8, gap)
			col = col.lerp(Color(.085, .087, .095).lerp(slush, sn * .25), nearroad)
			lot_st.set_color(col)
			lot_st.add_vertex(Vector3(p.x, hgt(p.x, p.y) + lift, p.y))
			paved[Vector2i(int(floor(p.x / 2.0)), int(floor(p.y / 2.0)))] = true
			if i % 3 == 0 and j % 3 == 0:
				_keep_clear(p.x, p.y, 3.0)
	var b0: int = lot_st.get_meta("n", 0)
	for j in nv:
		for i in nu:
			var k := b0 + j * (nu + 1) + i
			lot_st.add_index(k); lot_st.add_index(k + 1); lot_st.add_index(k + nu + 1)
			lot_st.add_index(k + 1); lot_st.add_index(k + nu + 2); lot_st.add_index(k + nu + 1)
	lot_st.set_meta("n", b0 + (nu + 1) * (nv + 1))
	if stalls:
		# painted stalls against the building, never out by the road
		var ap := Node3D.new()
		ap.position = Vector3(at.x, hgt(at.x, at.y) + .06, at.y)
		ap.rotation.y = ry
		add_child(ap)
		for li in range(-int(wide / 5.6) + 1, int(wide / 5.6)):
			var e := at + r * (li * 2.8) + f * 6.0
			if _road_gap(e.x, e.y) > 1.5:
				_box(ap, Vector3(.1, .02, 4.2), Vector3(-li * 2.8, 0, 3.6), Color(.62, .62, .6))

# a path or driveway as one smooth ribbon that lies on the ground, its edges fading out into the snow
func _ribbon(a: Vector2, b: Vector2, half: float, col: Color, feather := .7, up := 0.0) -> void:
	if lot_st == null:
		lot_st = SurfaceTool.new()
		lot_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		lot_noise = FastNoiseLite.new(); lot_noise.frequency = .16; lot_noise.seed = 5
	var ln := a.distance_to(b)
	if ln < .5:
		return
	var n: int = max(2, int(ceil(ln / 1.0)))
	var d := (b - a) / ln
	var sd := Vector2(-d.y, d.x)
	var snow := Color(.84, .87, .93)
	var b0: int = lot_st.get_meta("n", 0)
	for i in n + 1:
		var c := a.lerp(b, float(i) / n)
		var endfade: float = smoothstep(0.0, 1.2, (n - i) * ln / n)      # the far end melts away too
		for k in 5:
			var off: float = [-half - feather, -half, 0.0, half, half + feather][k]
			var p := c + sd * off
			var gap := _road_gap(p.x, p.y)
			var inner := k >= 1 and k <= 3
			var cc := col.lerp(Color(.085, .087, .095), smoothstep(3.0, .5, gap) * .8) if inner else snow
			cc = cc.lerp(snow, 1.0 - endfade)
			var lift: float = (lerp(.11, .06, smoothstep(.4, 2.6, gap)) if inner else .025) + up
			lot_st.set_normal(Vector3.UP); lot_st.set_color(cc)
			lot_st.add_vertex(Vector3(p.x, hgt(p.x, p.y) + lift, p.y))
	for i in n:
		for k in 4:
			var q := b0 + i * 5 + k
			lot_st.add_index(q); lot_st.add_index(q + 5); lot_st.add_index(q + 1)
			lot_st.add_index(q + 1); lot_st.add_index(q + 5); lot_st.add_index(q + 6)
	lot_st.set_meta("n", b0 + (n + 1) * 5)

func _lots_done() -> void:
	if lot_st == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = lot_st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = .6
	mi.material_override = m
	add_child(mi)

func _downtown() -> void:
	var mk: Dictionary = M.marks
	var E := -PI / 2   # faces west, toward the road, for buildings on the east side
	var W := PI / 2
	_police()
	_building("brick", mk.store[0], mk.store[1], E, 8.5, ["Monmouth General Store", "Dry goods · Bait · Shells · Since 1848", 1, "Monmouth General Store."])
	_building("blue", mk.bakery[0], mk.bakery[1], E, 7.0, ["Apple Valley Bakery", "Bread at six. Gone by seven.", 2, "Locked. The ovens are on. You can smell bread that nobody is baking."])
	_building("brick", mk.townoff[0], mk.townoff[1], E, 7.5, ["TOWN OF MONMOUTH", "Incorporated 1792 · Town Office", 3, "Locked. A notice on the glass: TOWN MEETING POSTPONED UNTIL WE ARE ALL HERE."])
	_building("farm", mk.home.x, mk.home.z, E, 7.6, [], true)
	doors.append([Vector3(float(mk.home.door[0]), hgt(mk.home.door[0], mk.home.door[1]), float(mk.home.door[1])), "264 Academy Road. Home."])
	M.parked.append([float(mk.home.door[0]) - 7.0, float(mk.home.door[1]) + 7.5, 0.0, "#6e2420", 0])   # your car
	# stand-ins until each of these gets its own model
	_building("brick", M.sites.north.x, M.sites.north.z, 0.0, 15.0, ["TEX TECH", "Third shift only. No visitors.", 4, "A time clock ticks behind the door. Your card is not in the rack. There is a gap where one was."])
	_kwik()
	# paved lots that run out to the road
	_lot(Vector2(float(mk.leones[0]) - 1.5, float(mk.leones[1]) + 1.0), PI / 2, 32.0, true)
	var lcol := ["#6b1f24", "#2c3a4c", "#3d4a3a", "#8a8474", "#1c1c1f"]
	var ln := 0
	for dz: float in [5.2, 8.0, 13.6, -6.0, -11.6]:
		M.parked.append([float(mk.leones[0]) + 1.2, float(mk.leones[1]) + dz, PI if ln % 2 == 0 else 0.0, lcol[ln]])
		ln += 1
	# the far end of Leone's lot: the dumpster and a stack of pallets
	var lx := float(mk.leones[0]) + 1.2
	var lz := float(mk.leones[1]) - 16.5
	_prop("detail-dumpster-closed", lx, lz, PI / 2, 2.1)
	_prop("pallet", lx + 2.4, lz + .2, .3, 1.2)
	_prop("pallet", lx + 2.5, lz + .1, 1.1, 1.2, false)
	_lot(Vector2(float(mk.fire[0]) + 7.5, float(mk.fire[1])), PI / 2, 20.0, false)
	_lot(Vector2(float(mk.kwik.x), float(mk.kwik.z) + 4.3), 0.0, 30.0, false, 40.0)
	_lot(Vector2(float(mk.kwik.x) + 7.6, float(mk.kwik.z)), PI / 2, 14.0, false, 40.0)
	_lot(Vector2(-672.0 - 9.5, 261.6), -PI / 2, 7.0, false, 60.0)
	_lot(Vector2(float(mk.cumston[0]) - 9.0, float(mk.cumston[1])), -PI / 2, 6.0, false, 40.0)

# a ready-made prop set on the ground, `wide` metres across its longest side, with a simple box to bump into
func _prop(file: String, x: float, z: float, ry: float, wide: float, solid := true) -> void:
	var n: Node3D = load("res://assets/psx/props/%s.glb" % file).instantiate()
	var hold := Node3D.new()
	hold.add_child(n)
	add_child(hold)
	var bb := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
		m.visibility_range_end = 120
	var s: float = wide / max(bb.size.x, bb.size.z)
	n.scale *= s
	n.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * s
	hold.position = Vector3(x, hgt(x, z), z)
	hold.rotation.y = ry
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = bb.size * s
		cs.shape = bs
		cs.position.y = bb.size.y * s / 2
		body.add_child(cs)
		hold.add_child(body)

# the Kwik Shop, from Seth's photo: a low tan store under a dark shingle roof, ice chest, gas sign on a pole
func _kwik() -> void:
	var k: Dictionary = M.marks.kwik
	var root := Node3D.new()
	root.position = Vector3(float(k.x), hgt(k.x, k.z) - .05, float(k.z))
	add_child(root)
	_keep_clear(k.x, k.z, 14.0)
	var tan := Color(.43, .37, .3)
	_box(root, Vector3(15, 3, 8), Vector3(0, 1.5, 0), tan)
	_box(root, Vector3(15.7, 1.25, 8.7), Vector3(0, 3.45, 0), Color(.17, .16, .17))      # shingle band
	_box(root, Vector3(15.5, .18, 8.5), Vector3(0, 4.15, 0), Color(.86, .89, .95))        # snow on the roof
	_box(root, Vector3(6, 2.2, 5), Vector3(5.5, 4.6, -1), Color(.4, .35, .3))             # the house part behind
	_box(root, Vector3(6.4, .2, 5.4), Vector3(5.5, 5.8, -1), Color(.86, .89, .95))
	for wx in [-3.2, 4.2]:
		_box(root, Vector3(1.9, 1.25, .08), Vector3(wx, 1.65, 4.0), Color(1, .86, .6), 1.4)   # lit windows
		_box(root, Vector3(2.1, .12, .2), Vector3(wx, .98, 4.05), Color(.8, .8, .78))
	_box(root, Vector3(1.15, 2.15, .08), Vector3(.6, 1.08, 4.0), Color(.16, .13, .12))    # door
	_box(root, Vector3(.7, .9, .1), Vector3(.6, 1.5, 4.01), Color(.9, .8, .55), .9)
		# signs along the roof edge
	_box(root, Vector3(2.3, .85, .08), Vector3(-5.2, 3.5, 4.38), Color(.62, .08, .08))
	_text(root, "COLD SODA", Vector3(-5.2, 3.5, 4.44), 72, Color(.95, .93, .9), ["Brush Script MT", "Georgia"], true)
	_box(root, Vector3(4.6, .85, .08), Vector3(-1.2, 3.5, 4.38), Color(.84, .82, .74))
	_text(root, "KWIK SHOP", Vector3(-1.2, 3.5, 4.44), 120, Color(.1, .1, .1), ["Rockwell", "Georgia"])
	_board(root.position + Vector3(-1.2, 2.55, 4.1), 0.0, "Beer · Bait · Night crawlers", "", 4)
	_box(root, Vector3(2.3, .85, .08), Vector3(5.0, 3.5, 4.38), Color(.62, .08, .08))
	_text(root, "COLD SODA", Vector3(5.0, 3.5, 4.44), 72, Color(.95, .93, .9), ["Brush Script MT", "Georgia"], true)
	# ice chest
	_box(root, Vector3(1.5, 1.55, .9), Vector3(-5.6, .78, 4.6), Color(.86, .87, .88))
	_text(root, "ICE", Vector3(-5.6, 1.1, 5.07), 90, Color(.15, .25, .6), ["Rockwell", "Georgia"])
	# the gas sign and one pump, out by the road
	_box(root, Vector3(.2, 6.4, .2), Vector3(6.6, 3.2, 7.4), Color(.8, .8, .78))
	_box(root, Vector3(2.9, 1.7, .18), Vector3(6.6, 6.3, 7.4), Color(.88, .87, .82))
	_box(root, Vector3(1.6, 1.7, .16), Vector3(6.6, 3.7, 7.4), Color(.55, .07, .07))
	for side in [1.0, -1.0]:
		var gs := _text(root, "KENNEBEC\nGAS", Vector3(6.6, 6.3, 7.4 + .1 * side), 80, Color(.62, .08, .08), ["Rockwell", "Georgia"])
		var pr := _text(root, "REG\n1.09\nSUPER\n1.21", Vector3(6.6, 3.7, 7.4 + .09 * side), 64, Color(.95, .93, .88), ["Helvetica", "Arial"])
		gs.line_spacing = -14
		if side < 0:
			gs.rotation.y = PI; pr.rotation.y = PI
	_box(root, Vector3(.75, 1.6, .5), Vector3(4.0, .8, 7.4), Color(.85, .85, .83))
	_box(root, Vector3(.8, .35, .55), Vector3(4.0, 1.75, 7.4), Color(.6, .08, .08))
	_box(root, Vector3(2.2, .16, 1.2), Vector3(3.2, .08, 7.4), Color(.5, .5, .5))
	var body := StaticBody3D.new()
	for c in [[Vector3(15, 4.2, 8), Vector3(0, 2.1, 0)], [Vector3(1.5, 1.55, .9), Vector3(-5.6, .78, 4.6)], [Vector3(.75, 1.7, .5), Vector3(4.0, .85, 7.4)], [Vector3(.25, 6, .25), Vector3(6.6, 3, 7.4)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = c[0]
		cs.shape = bs
		cs.position = c[1]
		body.add_child(cs)
	root.add_child(body)
	_lamp(root.position + Vector3(.6, 3.0, 6.0), Color(1, .84, .6), 1.8, 13.0, true)
	_lamp(root.position + Vector3(6.6, 5.2, 8.5), Color(1, .9, .8), 1.0, 9.0, false)
	doors.append([root.position + Vector3(.6, 0, 4.6), "The bell over the door rings. Nobody at the register. The coffee pot is full and still hot."])

# ---------- the police station, from Seth's photo: a white clapboard building, gable ends, two garage doors ----------
func _police() -> void:
	var at: Array = M.marks.police
	var cx := float(at[0]) - 1.0; var cz := float(at[1])
	var root := Node3D.new()
	root.position = Vector3(cx, hgt(cx, cz) - .03, cz)
	root.rotation.y = PI / 2      # the long side with the doors faces Main Street, to the east
	add_child(root)
	_keep_clear(cx, cz, 10.0)
	var white := Color(.84, .85, .84); var trim := Color(.93, .94, .94); var blue := Color(.1, .2, .5)
	_box(root, Vector3(14, 3.3, 8), Vector3(0, 1.65, 0), white)
	_box(root, Vector3(14.1, .35, 8.1), Vector3(0, .17, 0), Color(.5, .5, .5))             # concrete footing
	for i in 7:
		_box(root, Vector3(14.03, .025, 8.03), Vector3(0, .6 + i * .42, 0), Color(.7, .71, .71))   # clapboard lines
	var turn := Node3D.new()
	turn.rotation.y = PI / 2
	root.add_child(turn)
	_gable(turn, 8.04, 14.94, 2.2, Vector3(0, 3.3, 0), white)
	_gable(turn, 8.9, 14.9, 2.45, Vector3(0, 3.24, 0), Color(.34, .35, .38))               # grey shingles
	_box(root, Vector3(14.9, .1, 1.2), Vector3(0, 5.62, 0), Color(.86, .89, .95))          # snow along the ridge
	# the man door, a light over it, a step
	_box(root, Vector3(1.25, 2.3, .1), Vector3(-4.6, 1.3, 4.0), trim)
	_box(root, Vector3(1.0, 2.1, .1), Vector3(-4.6, 1.22, 4.03), Color(.2, .24, .3))
	_box(root, Vector3(.5, .6, .1), Vector3(-4.6, 1.75, 4.05), Color(.95, .85, .6), 1.0)
	_box(root, Vector3(.3, .16, .25), Vector3(-4.6, 2.7, 4.1), Color(1, .92, .7), 3.0)
	_box(root, Vector3(1.8, .16, 1.0), Vector3(-4.6, .1, 4.5), Color(.55, .55, .55))
	_box(root, Vector3(1.5, .5, .06), Vector3(-2.9, 2.0, 4.03), blue)
	_text(root, "POLICE", Vector3(-2.9, 2.0, 4.08), 64, Color(.95, .95, .95), ["Helvetica", "Arial"])
	_box(root, Vector3(1.1, 1.1, .08), Vector3(-6.2, 1.8, 4.0), Color(.95, .85, .6), .9)   # office window, lit
	_box(root, Vector3(1.3, .1, .16), Vector3(-6.2, 1.2, 4.03), trim)
	# two garage doors
	for gx: float in [.3, 4.2]:
		_box(root, Vector3(3.5, 2.85, .08), Vector3(gx, 1.42, 4.0), trim)
		_box(root, Vector3(3.2, 2.7, .08), Vector3(gx, 1.35, 4.03), Color(.88, .89, .89))
		for pl in 4:
			_box(root, Vector3(3.2, .03, .09), Vector3(gx, .55 + pl * .62, 4.04), Color(.62, .63, .64))
		for wn in 4:
			_box(root, Vector3(.55, .32, .09), Vector3(gx - 1.14 + wn * .76, 2.1, 4.045), Color(.2, .24, .3))
	# blue lettering on both gable ends
	for e: float in [-1.0, 1.0]:
		var t := _text(root, "MONMOUTH\nPOLICE", Vector3(7.52 * e, 3.75, 0), 88, blue, ["Helvetica", "Arial"])
		t.rotation.y = PI / 2 * e
		t.line_spacing = -8
		_box(root, Vector3(.08, 1.1, 1.0), Vector3(7.0 * e, 1.8, -1.5), Color(.2, .24, .3))
	# a bush by the door and the cruiser out front
	extra_trees.append([cx + 4.9, cz + 6.6, 1, 1.4])
	M.parked.append([cx + 9.2, cz - 2.2, -1.571, "#101012", 5])
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(14, 5, 8)
	cs.shape = bs
	cs.position = Vector3(0, 2.5, 0)
	body.add_child(cs)
	root.add_child(body)
	_lamp(root.position + Vector3(5.2, 2.7, 4.6), Color(1, .86, .62), 1.5, 11.0, true)
	doors.append([root.position + Vector3(4.7, .05, 4.6), "Locked. Inside, a radio reads out plate numbers to an empty room."])
	_lot(Vector2(cx + 4.3, cz), PI / 2, 20.0, false)

# ---------- Cumston Hall, from Seth's photo ----------
func _gable(root: Node3D, w: float, d: float, rise: float, pos: Vector3, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-w / 2, 0, d / 2); var b := Vector3(w / 2, 0, d / 2); var t := Vector3(0, rise, d / 2)
	var a2 := Vector3(-w / 2, 0, -d / 2); var b2 := Vector3(w / 2, 0, -d / 2); var t2 := Vector3(0, rise, -d / 2)
	for tri in [[a, t, b], [b2, t2, a2], [a, a2, t2], [a, t2, t], [b, t, t2], [b, t2, b2]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _mat(col)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)

func _cyl(root: Node3D, r0: float, r1: float, h: float, pos: Vector3, col: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r0; cm.bottom_radius = r1; cm.height = h; cm.radial_segments = 10; cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(col, glow)
	mi.position = pos
	root.add_child(mi)
	return mi

func _cumston() -> void:
	var at: Array = M.marks.cumston
	var cx := float(at[0]); var cz := float(at[1])
	var root := Node3D.new()
	root.position = Vector3(cx, hgt(cx, cz) - .03, cz)
	root.rotation.y = -PI / 2     # the front faces Main Street, to the west
	add_child(root)
	for k in range(-3, 4):
		_keep_clear(cx, cz + k * 5.0, 12.0)
		_keep_clear(cx - 12, cz + k * 5.0, 8.0)
	var wall := Color(.74, .66, .5)
	var trim := Color(.88, .87, .82)
	var base := Color(.42, .3, .26)
	var slate := Color(.62, .65, .7)       # dark roofs under a coat of snow
	var dark := Color(.16, .2, .18)
	# main block, with a stone base and white bands
	_box(root, Vector3(18, 8, 12), Vector3(-2, 4, 0), wall)
	_box(root, Vector3(18.2, 1.0, 12.2), Vector3(-2, .5, 0), base)
	_box(root, Vector3(18.3, .3, 12.3), Vector3(-2, 4.3, 0), trim)
	_box(root, Vector3(18.5, .4, 12.5), Vector3(-2, 8.1, 0), trim)
	_hip(root, 19.2, 13.2, 3.4, Vector3(-2, 8.3, 0), slate)
	# the gabled centre, three tall arched windows for the theater
	_box(root, Vector3(7.4, 9.6, 1.6), Vector3(-2, 4.8, 6.6), wall)
	_box(root, Vector3(7.6, 1.0, 1.7), Vector3(-2, .5, 6.65), base)
	_box(root, Vector3(7.8, .35, 1.9), Vector3(-2, 9.7, 6.65), trim)
	_gable(root, 8.2, 2.2, 2.9, Vector3(-2, 9.85, 6.6), slate)
	_gable(root, 6.6, 1.7, 2.3, Vector3(-2, 9.9, 6.68), wall)
	_disc(root, .7, Vector3(-2, 10.9, 7.54), trim)
	var fz := 7.42
	for wx: float in [-4.2, -2.0, .2]:
		_window(root, wx, 6.3, fz, 1.5, 2.6, wx == -2.0, true)
	_window(root, -4.3, 2.6, fz, 1.3, 1.9, true, true)
	_window(root, .3, 2.6, fz, 1.3, 1.9, false, true)
	# the doors, under a small arched porch
	_box(root, Vector3(2.2, 2.7, .12), Vector3(-2, 1.85, fz), Color(.2, .12, .08))
	_disc(root, 1.1, Vector3(-2, 3.2, fz), Color(1, .85, .6), 1.0)
	for px: float in [-3.6, -.4]:
		_box(root, Vector3(.3, 3.3, .3), Vector3(px, 1.65, 9.0), trim)
	_box(root, Vector3(3.9, .3, 2.0), Vector3(-2, 3.45, 8.3), trim)
	_gable(root, 4.1, 2.1, 1.0, Vector3(-2, 3.6, 8.3), slate)
	_box(root, Vector3(3.6, .5, 1.8), Vector3(-2, .25, 8.4), base)
	# windows along the rest of the front and the south side
	for wx: float in [-9.3, -7.0]:
		_window(root, wx, 2.6, 6.03, 1.2, 1.9, wx < -8, true)
		_window(root, wx, 6.2, 6.03, 1.2, 2.0, false, true)
	for wz: float in [-3.5, 0.0, 3.5]:
		for wy: float in [2.6, 6.2]:
			var sw := Node3D.new()
			sw.position = Vector3(-11.03, 0, wz)
			sw.rotation.y = -PI / 2
			root.add_child(sw)
			_window(sw, 0, wy, 0, 1.2, 1.9, false, true)
	# the tower: square, banded, an open belfry, corner turrets and a steep pointed roof
	var tx := 8.6; var tz := 4.6
	_box(root, Vector3(5.2, 17.5, 5.2), Vector3(tx, 8.75, tz), wall)
	_box(root, Vector3(5.4, 1.0, 5.4), Vector3(tx, .5, tz), base)
	for by: float in [4.3, 8.2, 12.4, 15.2]:
		_box(root, Vector3(5.5, .32, 5.5), Vector3(tx, by, tz), trim)
	_box(root, Vector3(5.9, .45, 5.9), Vector3(tx, 17.6, tz), trim)
	_hip(root, 6.2, 6.2, 5.2, Vector3(tx, 17.8, tz), slate)
	_box(root, Vector3(.08, 1.6, .08), Vector3(tx, 23.6, tz), Color(.1, .1, .1))
	_box(root, Vector3(.7, .07, .07), Vector3(tx, 24.1, tz), Color(.1, .1, .1))
	for q in 4:
		var ang := q * PI / 2
		var face := Node3D.new()
		face.position = Vector3(tx + sin(ang) * 2.62, 0, tz + cos(ang) * 2.62)
		face.rotation.y = ang
		root.add_child(face)
		for ax: float in [-1.4, 0.0, 1.4]:
			_box(face, Vector3(.8, 1.6, .1), Vector3(ax, 13.7, 0), dark)       # belfry openings
			_disc(face, .4, Vector3(ax, 14.5, 0), dark)
		_window(face, -.9, 10.0, 0, 1.0, 1.7, q == 0, true)
		_window(face, .9, 10.0, 0, 1.0, 1.7, false, true)
		_window(face, 0, 6.2, 0, 1.2, 1.9, false, true)
		_window(face, 0, 2.6, 0, 1.2, 1.9, q == 0, true)
		var cxx := tx + (2.7 if q % 2 == 0 else -2.7) * (1.0 if q < 2 else -1.0)
		var czz := tz + (2.7 if q < 2 else -2.7) * (1.0 if q % 2 == 0 else 1.0)
		_cyl(root, .55, .55, 3.4, Vector3(tx + (2.7 if q == 0 or q == 1 else -2.7), 15.6, tz + (2.7 if q == 0 or q == 3 else -2.7)), wall)
		_cyl(root, 0.0, .7, 1.7, Vector3(tx + (2.7 if q == 0 or q == 1 else -2.7), 18.15, tz + (2.7 if q == 0 or q == 3 else -2.7)), slate)
	# the low wing to the north with its carriage porch
	_box(root, Vector3(9, 4.2, 9), Vector3(-15.5, 2.1, -.5), wall)
	_box(root, Vector3(9.2, 1.0, 9.2), Vector3(-15.5, .5, -.5), base)
	_box(root, Vector3(9.4, .3, 9.4), Vector3(-15.5, 4.3, -.5), trim)
	_hip(root, 9.9, 9.9, 2.6, Vector3(-15.5, 4.45, -.5), slate)
	for wx: float in [-17.6, -13.4]:
		_window(root, wx, 2.5, 4.03, 1.2, 1.8, wx > -15, true)
	for px: float in [-13.2, -9.6]:
		for pz: float in [5.2, 8.6]:
			_box(root, Vector3(.35, 3.2, .35), Vector3(px, 1.6, pz), trim)
	_box(root, Vector3(4.4, .3, 4.2), Vector3(-11.4, 3.35, 6.9), trim)
	_hip(root, 4.8, 4.6, 1.3, Vector3(-11.4, 3.5, 6.9), slate)
	_box(root, Vector3(1.0, 3.0, 1.0), Vector3(-6, 12.3, -2), Color(.4, .2, .16))      # chimney
	# hedges, the sign, and the town's tree, lit early this year
	for hx: float in [-7.5, 3.5]:
		_box(root, Vector3(3.4, .9, 1.1), Vector3(hx, .45, 8.6), Color(.09, .17, .11))
	_board(root.to_global(Vector3(4.5, 1.5, 15.5)), -PI / 2, "CUMSTON HALL", "Library · Theater · 1900", 3)
	for lx: float in [3.2, 5.8]:
		_box(root, Vector3(.16, 1.2, .16), Vector3(lx, .5, 15.45), trim)
	_cyl(root, 0.0, 2.3, 7.0, Vector3(-2, 4.2, 16.5), Color(.07, .2, .12))
	_cyl(root, .25, .25, .9, Vector3(-2, .45, 16.5), Color(.2, .14, .1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900
	var bulbs := [Color(1, .15, .1), Color(.2, .9, .3), Color(.25, .45, 1), Color(1, .8, .2), Color(1, 1, .9)]
	for i in 46:
		var hh := rng.randf_range(.9, 7.2)
		var rr := 2.3 * (1.0 - (hh - .7) / 7.0) + .06
		var an := rng.randf() * TAU
		_glowput(bulbs[i % 5], Vector3(.13, .13, .13), root.to_global(Vector3(-2 + cos(an) * rr, hh, 16.5 + sin(an) * rr)))
	_box(root, Vector3(.4, .4, .4), Vector3(-2, 7.9, 16.5), Color(1, .9, .5), 3.0)
	_lamp(root.to_global(Vector3(-2, 4.0, 13.5)), Color(1, .85, .6), 1.6, 12.0, false)
	_lamp(root.to_global(Vector3(-2, 3.0, 9.6)), Color(1, .8, .55), 1.4, 10.0, true)
	var body := StaticBody3D.new()
	for c in [[Vector3(18, 9, 12), Vector3(-2, 4.5, 0)], [Vector3(7.4, 9, 1.6), Vector3(-2, 4.5, 6.6)], [Vector3(5.2, 18, 5.2), Vector3(tx, 9, tz)], [Vector3(9, 5, 9), Vector3(-15.5, 2.5, -.5)], [Vector3(1.6, 6, 1.6), Vector3(-2, 3, 16.5)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = c[0]
		cs.shape = bs
		cs.position = c[1]
		body.add_child(cs)
	root.add_child(body)
	doors.append([root.to_global(Vector3(-2, 0, 9.4)), "The big doors are chained. Somebody is practising scales inside, one note at a time."])

# ---------- Monmouth Academy, from Seth's photo ----------
func _brick() -> StandardMaterial3D:
	var img := Image.create(128, 128, true, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1803
	for row in 8:
		for col in 5:
			var shade := rng.randf_range(.8, 1.15)
			var c := Color(.37 * shade, .16 * shade, .125 * shade)
			for y in range(row * 16, row * 16 + 16):
				for x in range(col * 32 - (16 if row % 2 == 1 else 0), col * 32 + 32 - (16 if row % 2 == 1 else 0)):
					if x < 0 or x > 127:
						continue
					var mortar: bool = y % 16 < 2 or (x + (16 if row % 2 == 1 else 0)) % 32 < 2
					img.set_pixel(x, y, Color(.5, .46, .42) if mortar else c * rng.randf_range(.93, 1.05))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.4, 1.4, 1.4)
	m.roughness = .9
	return m

# a low hipped roof: four slopes up to a short ridge
func _hip(root: Node3D, w: float, d: float, rise: float, pos: Vector3, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-w / 2, 0, -d / 2); var b := Vector3(w / 2, 0, -d / 2); var c := Vector3(w / 2, 0, d / 2); var e := Vector3(-w / 2, 0, d / 2)
	var r1 := Vector3(-(w - d) / 2, rise, 0); var r2 := Vector3((w - d) / 2, rise, 0)
	for t in [[e, c, r2], [e, r2, r1], [b, a, r1], [b, r1, r2], [a, e, r1], [c, b, r2]]:
		for v: Vector3 in [t[0], t[2], t[1]]:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _mat(col)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)

func _disc(root: Node3D, r: float, pos: Vector3, col: Color, glow := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = .12; cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = _mat(col, glow)
	mi.position = pos
	mi.rotation.x = PI / 2
	root.add_child(mi)

func _window(root: Node3D, x: float, y: float, z: float, w: float, h: float, lit: bool, arched := false) -> void:
	var white := Color(.86, .86, .83)
	_box(root, Vector3(w, h, .1), Vector3(x, y, z), white)
	_box(root, Vector3(w - .3, h - .3, .14), Vector3(x, y, z), Color(1, .86, .6) if lit else Color(.2, .27, .33), 1.1 if lit else 0.0)
	_box(root, Vector3(w, .06, .16), Vector3(x, y, z), white)
	if arched:
		_disc(root, w / 2, Vector3(x, y + h / 2, z), white)
		_disc(root, w / 2 - .15, Vector3(x, y + h / 2, z + .02), Color(1, .86, .6) if lit else Color(.2, .27, .33), 1.1 if lit else 0.0)

func _academy() -> void:
	var cx := -672.0; var cz := 261.6
	var root := Node3D.new()
	root.position = Vector3(cx, hgt(cx, cz) - .05, cz)
	root.rotation.y = -PI / 2    # the front faces Academy Road, to the west
	add_child(root)
	for k in range(-5, 6):
		_keep_clear(cx, cz + k * 5.0, 14.0)
		_keep_clear(cx - 14, cz + k * 5.0, 8.0)
	var brick := _brick()
	var white := Color(.86, .86, .83)
	var snow := Color(.86, .89, .95)
	_box(root, Vector3(44, 7.2, 14), Vector3(0, 3.6, 0), Color.WHITE).material_override = brick
	_box(root, Vector3(11, 7.2, 1.4), Vector3(0, 3.6, 7.5), Color.WHITE).material_override = brick
	_box(root, Vector3(44.7, .45, 14.7), Vector3(0, 7.42, 0), white)
	_box(root, Vector3(11.7, .45, 2.0), Vector3(0, 7.42, 7.6), white)
	_hip(root, 45.4, 15.4, 2.3, Vector3(0, 7.64, 0), snow)
	_hip(root, 12.2, 6.0, 1.3, Vector3(0, 7.64, 6.0), snow)
	# the cupola: white louvred box, dark dome, weathervane
	_box(root, Vector3(3.3, .6, 3.3), Vector3(0, 9.7, 0), white)
	_box(root, Vector3(2.5, 2.3, 2.5), Vector3(0, 11.1, 0), white)
	for q in 4:
		var ang := q * PI / 2
		var lv := _box(root, Vector3(1.4, 1.5, .06), Vector3(sin(ang) * 1.26, 11.15, cos(ang) * 1.26), Color(.62, .63, .62))
		lv.rotation.y = ang
	_box(root, Vector3(3.0, .22, 3.0), Vector3(0, 12.35, 0), white)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.3; sm.height = 1.3; sm.is_hemisphere = true; sm.radial_segments = 14; sm.rings = 6
	dome.mesh = sm
	dome.material_override = _mat(Color(.09, .15, .12))
	dome.position = Vector3(0, 12.45, 0)
	root.add_child(dome)
	_box(root, Vector3(.07, 1.3, .07), Vector3(0, 14.3, 0), Color(.1, .1, .1))
	_box(root, Vector3(.7, .06, .06), Vector3(0, 14.6, 0), Color(.1, .1, .1))
	_box(root, Vector3(.25, .3, .04), Vector3(.1, 14.95, 0), Color(.1, .1, .1))
	# the entrance bay
	var fz := 8.22
	_box(root, Vector3(2.8, 2.6, .1), Vector3(0, 1.3, fz), Color(.09, .09, .1))
	_box(root, Vector3(1.0, 1.9, .12), Vector3(-.62, 1.25, fz), Color(.75, .7, .5), .5)
	_box(root, Vector3(1.0, 1.9, .12), Vector3(.62, 1.25, fz), Color(.75, .7, .5), .5)
	_box(root, Vector3(3.0, 2.2, .1), Vector3(0, 3.7, fz), white)
	_window(root, 0, 5.3, fz + .01, 2.7, 1.3, true, true)
	_window(root, -3.7, 1.9, fz, 1.1, 1.7, false, true)
	_window(root, 3.7, 1.9, fz, 1.1, 1.7, true, true)
	for sx: float in [-2.5, 2.5]:
		_box(root, Vector3(.25, .5, .25), Vector3(sx, 5.0, fz + .15), Color(1, .8, .5), 2.0)
	_lamp(root.to_global(Vector3(0, 4.6, fz + 2.5)), Color(1, .8, .55), 1.6, 12.0, true)
	# rows of windows down both wings; a few are lit
	var n := 0
	for sx: float in [-1.0, 1.0]:
		for xi: float in [8.6, 12.4, 16.2, 20.0]:
			for fy: float in [2.0, 5.3]:
				n += 1
				_window(root, sx * xi, fy, 7.03, 1.4, 1.75, n % 5 == 0)
		for zi: float in [-3.5, 3.5]:
			for fy: float in [2.0, 5.3]:
				var sw := Node3D.new()
				sw.position = Vector3(sx * 22.03, 0, zi)
				sw.rotation.y = sx * PI / 2
				root.add_child(sw)
				_window(sw, 0, fy, 0, 1.4, 1.75, false)
	# hedges, flagpole and the sign out front
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(9, .95, 1.3), Vector3(sx * 13.5, .47, 8.5), Color(.09, .17, .11))
		_box(root, Vector3(9.1, .14, 1.4), Vector3(sx * 13.5, 1.0, 8.5), snow)
	_box(root, Vector3(.13, 11.5, .13), Vector3(6.0, 5.75, 17), Color(.8, .8, .8))
	_box(root, Vector3(.25, .25, .25), Vector3(6.0, 11.6, 17), Color(.8, .7, .3))
	_box(root, Vector3(3.2, 1.7, .22), Vector3(9.5, 1.35, 18), white)
	_box(root, Vector3(.2, .6, .2), Vector3(8.4, .3, 18), white)
	_box(root, Vector3(.2, .6, .2), Vector3(10.6, .3, 18), white)
	_text(root, "MONMOUTH ACADEMY", Vector3(9.5, 1.7, 18.13), 50, Color(.1, .14, .3), ["Baskerville", "Georgia"])
	_text(root, "Established 1803", Vector3(9.5, 1.15, 18.13), 38, Color(.1, .14, .3), ["Baskerville", "Georgia"], true)
	_text(root, "Closed for the storm. Go home.", Vector3(9.5, .78, 18.13), 26, Color(.45, .08, .08), ["Georgia"], true)
	var body := StaticBody3D.new()
	for c in [[Vector3(44, 8, 14), Vector3(0, 4, 0)], [Vector3(11, 8, 1.4), Vector3(0, 4, 7.5)], [Vector3(3.2, 1.7, .3), Vector3(9.5, 1.3, 18)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = c[0]
		cs.shape = bs
		cs.position = c[1]
		body.add_child(cs)
	root.add_child(body)
	doors.append([root.to_global(Vector3(0, 0, 8.9)), "Locked. The gym lights are on. A ball bounces, once, and stops."])

# ---------- insides: rooms kept under the town; a door takes you down and back ----------
const DEEP := -80.0

func _room(x: float, z: float, w: float, d: float, h: float, wall: Color, floor: Color) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(x, DEEP, z)
	add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	root.set_meta("body", body)
	_solid(root, Vector3(w, .3, d), Vector3(0, -.15, 0), floor)
	_solid(root, Vector3(w, .3, d), Vector3(0, h + .15, 0), Color(.78, .78, .74))
	_solid(root, Vector3(w + .4, h, .2), Vector3(0, h / 2, -d / 2 - .1), wall)
	_solid(root, Vector3(w + .4, h, .2), Vector3(0, h / 2, d / 2 + .1), wall)
	_solid(root, Vector3(.2, h, d), Vector3(-w / 2 - .1, h / 2, 0), wall)
	_solid(root, Vector3(.2, h, d), Vector3(w / 2 + .1, h / 2, 0), wall)
	# a dark strip along the foot of the walls
	_box(root, Vector3(w, .12, .03), Vector3(0, .06, -d / 2 + .02), wall * .5)
	_box(root, Vector3(w, .12, .03), Vector3(0, .06, d / 2 - .02), wall * .5)
	return root

func _solid(root: Node3D, size: Vector3, pos: Vector3, col: Color, glow := 0.0) -> MeshInstance3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	root.get_meta("body").add_child(cs)
	return _box(root, size, pos, col, glow)

func _tube(root: Node3D, pos: Vector3) -> void:
	_box(root, Vector3(1.4, .06, .28), pos, Color(.92, .97, .93), 2.5)
	var l := OmniLight3D.new()
	l.light_color = Color(.88, .95, .9)
	l.light_energy = 1.5
	l.omni_range = 8.0
	l.omni_attenuation = 1.2
	l.position = pos - Vector3(0, .35, 0)
	root.add_child(l)

# join an outside door to a spot inside, both ways
func _link(out: Vector3, inn: Vector3, yaw_in: float, yaw_out: float, name: String) -> void:
	for i in range(doors.size() - 1, -1, -1):
		if doors[i].size() == 2 and doors[i][0].distance_to(out) < 3.0:
			doors.remove_at(i)
	doors.append([out, "", inn, yaw_in, "Go into " + name])
	doors.append([inn, "", out + Vector3(0, .4, 0), yaw_out, "Go back outside"])

func _goods(root: Node3D, at: Vector3, len: float, rows: int, along_x: bool, seed_no: int) -> void:
	# rows of small packets on a shelf, a handful of colours
	var cols := [Color(.7, .12, .1), Color(.85, .7, .2), Color(.15, .3, .6), Color(.85, .85, .8), Color(.2, .45, .25), Color(.8, .45, .15), Color(.35, .2, .45)]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	for r in rows:
		var t := -len / 2 + .15
		while t < len / 2 - .15:
			var wdt := rng.randf_range(.14, .3)
			var hh := rng.randf_range(.18, .3)
			var p := at + (Vector3(t + wdt / 2, r * .42 + hh / 2, 0) if along_x else Vector3(0, r * .42 + hh / 2, t + wdt / 2))
			_put(cols[rng.randi() % cols.size()], Vector3(wdt, hh, .16) if along_x else Vector3(.16, hh, wdt), root.position + p)
			t += wdt + .03

func _insides() -> void:
	var cream := Color(.7, .67, .58)
	var wood := Color(.33, .23, .15)
	var steel := Color(.5, .52, .54)
	# ----- Kwik Shop: 12 by 7 m, door in the south wall -----
	var k: Dictionary = M.marks.kwik
	var r := _room(k.x, k.z, 12, 7, 2.8, cream, Color(.5, .49, .45))
	_tube(r, Vector3(-3, 2.76, 0)); _tube(r, Vector3(3, 2.76, 0)); _tube(r, Vector3(0, 2.76, -2.4))
	_box(r, Vector3(1.15, 2.15, .06), Vector3(.6, 1.08, 3.47), Color(.15, .13, .12))
	_box(r, Vector3(.7, 1.0, .08), Vector3(.6, 1.45, 3.46), Color(.12, .15, .22))
	# the counter by the door, register, cigarettes and tickets behind
	_solid(r, Vector3(.75, 1.0, 3.0), Vector3(3.6, .5, 1.5), wood)
	_box(r, Vector3(.85, .06, 3.1), Vector3(3.6, 1.03, 1.5), Color(.6, .58, .52))
	_box(r, Vector3(.45, .34, .42), Vector3(3.6, 1.23, 2.2), Color(.3, .31, .33))
	_box(r, Vector3(.3, .12, .2), Vector3(3.5, 1.46, 2.2), Color(.3, .9, .4), 1.5)
	_box(r, Vector3(.3, .4, .3), Vector3(3.6, 1.26, .7), Color(.75, .2, .15))          # jar of red hot dogs
	_solid(r, Vector3(.3, 1.7, 2.6), Vector3(5.8, 1.45, 1.5), Color(.25, .2, .17))
	_goods(r, Vector3(5.6, .75, 1.5), 2.5, 4, false, 5)
	_text(r, "RETURNABLES 5¢", Vector3(5.88, 2.5, -1.2), 60, Color(.5, .08, .08), ["Rockwell", "Georgia"]).rotation.y = -PI / 2
	_text(r, "NO CHECKS.  NO CREDIT.\nDON'T ASK ABOUT THE POND.", Vector3(5.88, 1.9, -1.2), 34, Color(.1, .1, .1), ["American Typewriter", "Courier New"]).rotation.y = -PI / 2
	# two runs of shelves down the middle
	for sz: float in [.6, -1.2]:
		_solid(r, Vector3(5.2, 1.45, .6), Vector3(-2.2, .72, sz), Color(.62, .6, .55))
		_goods(r, Vector3(-2.2, .25, sz + .36), 5.0, 3, true, int(sz * 10) + 20)
		_goods(r, Vector3(-2.2, .25, sz - .36), 5.0, 3, true, int(sz * 10) + 40)
	# the coolers along the back wall
	_solid(r, Vector3(9.4, 2.2, .7), Vector3(-1.0, 1.1, -3.1), Color(.14, .15, .17))
	for i in 6:
		_box(r, Vector3(1.35, 1.8, .05), Vector3(-4.85 + i * 1.54, 1.15, -2.73), Color(.75, .88, .95), .9)
		_goods(r, Vector3(-4.85 + i * 1.54, .35, -2.68), 1.2, 4, true, 60 + i)
		_box(r, Vector3(.05, 1.0, .06), Vector3(-4.3 + i * 1.54, 1.2, -2.68), steel)
	_text(r, "COLD BEER     MILK     BAIT", Vector3(-1.0, 2.45, -2.7), 54, Color(.9, .9, .85), ["Rockwell", "Georgia"])
	# coffee and the hot dog roller along the west wall
	_solid(r, Vector3(.7, .95, 2.6), Vector3(-5.6, .47, 1.6), Color(.55, .52, .48))
	_box(r, Vector3(.3, .35, .3), Vector3(-5.6, 1.13, 2.4), Color(.1, .1, .1))
	_box(r, Vector3(.3, .35, .3), Vector3(-5.6, 1.13, 1.9), Color(.1, .1, .1))
	_box(r, Vector3(.1, .1, .1), Vector3(-5.45, 1.0, 2.4), Color(1, .4, .1), 3.0)
	_box(r, Vector3(.5, .3, .7), Vector3(-5.6, 1.1, .9), Color(.8, .25, .1), .8)
	_text(r, "COFFEE 50¢", Vector3(-5.88, 2.0, 1.9), 56, Color(.3, .15, .08), ["Rockwell", "Georgia"]).rotation.y = PI / 2
	# newspapers and the ice cream chest
	_solid(r, Vector3(.9, .9, .5), Vector3(-1.4, .45, 3.1), steel)
	_box(r, Vector3(.7, .5, .04), Vector3(-1.4, .6, 2.84), Color(.85, .84, .78))
	_text(r, "STORM", Vector3(-1.4, .68, 2.81), 44, Color(.05, .05, .05), ["Baskerville", "Georgia"]).rotation.y = PI
	_solid(r, Vector3(1.7, .9, .8), Vector3(2.0, .45, -1.0), Color(.84, .85, .86))
	_link(Vector3(float(k.x) + .6, hgt(k.x, k.z), float(k.z) + 4.6), r.position + Vector3(.6, .1, 2.7), 0.0, PI, "the Kwik Shop")
	# ----- police station: 10 by 8 m -----
	var pc: Array = M.marks.police
	var p := _room(pc[0], pc[1], 10, 8, 2.8, Color(.5, .56, .52), Color(.36, .34, .31))
	_tube(p, Vector3(-2.5, 2.76, .5)); _tube(p, Vector3(2.5, 2.76, -1.5))
	_box(p, Vector3(1.15, 2.15, .06), Vector3(2.5, 1.08, 3.97), Color(.15, .13, .12))
	_solid(p, Vector3(4.2, 1.05, .6), Vector3(-2.4, .52, 1.4), wood)                    # front counter
	_box(p, Vector3(4.3, .06, .7), Vector3(-2.4, 1.08, 1.4), Color(.2, .15, .1))
	_box(p, Vector3(.3, .22, .3), Vector3(-1.0, 1.2, 1.4), Color(.08, .08, .08))         # telephone
	_box(p, Vector3(.5, .03, .35), Vector3(-3.2, 1.12, 1.4), Color(.9, .9, .85))         # the blotter
	_solid(p, Vector3(2.2, .45, .5), Vector3(-2.5, .22, 3.6), wood)                     # bench for waiting
	for dx: float in [-2.6, .6]:
		_solid(p, Vector3(1.6, .76, .85), Vector3(dx, .38, -1.3), Color(.38, .4, .38))  # steel desks
		_box(p, Vector3(.45, .16, .35), Vector3(dx - .3, .84, -1.3), Color(.2, .22, .2))  # typewriter
		_box(p, Vector3(.4, .02, .3), Vector3(dx + .4, .78, -1.2), Color(.9, .9, .85))
		_box(p, Vector3(.12, .35, .12), Vector3(dx + .6, .95, -1.55), Color(.15, .3, .2))
		_box(p, Vector3(.3, .08, .2), Vector3(dx + .6, 1.14, -1.5), Color(1, .9, .6), 2.0)
		_solid(p, Vector3(.5, .5, .5), Vector3(dx, .25, -2.1), Color(.2, .17, .15))      # chair
	for i in 3:
		_solid(p, Vector3(.5, 1.4, .65), Vector3(-4.7, .7, -3.2 + i * .7), Color(.36, .4, .36))   # filing cabinets
	# the holding cell in the corner
	for i in 17:
		_put(Color(.12, .12, .13), Vector3(.05, 2.8, .05), p.position + Vector3(2.5 + i * .155, 1.4, -1.6))
	for i in 16:
		_put(Color(.12, .12, .13), Vector3(.05, 2.8, .05), p.position + Vector3(2.5, 1.4, -4.0 + i * .155))
	_solid(p, Vector3(2.5, 2.8, .08), Vector3(3.75, 1.4, -1.6), Color(.12, .12, .13)).visible = false
	_solid(p, Vector3(.08, 2.8, 2.4), Vector3(2.5, 1.4, -2.8), Color(.12, .12, .13)).visible = false
	_box(p, Vector3(1.9, .4, .8), Vector3(3.9, .2, -3.5), Color(.3, .3, .32))
	_box(p, Vector3(1.9, .1, .8), Vector3(3.9, .45, -3.5), Color(.4, .42, .38))
	# the wall: missing notices, the town map, the radio
	_box(p, Vector3(2.4, 1.3, .05), Vector3(-2.4, 1.65, -3.96), Color(.55, .43, .28))
	for i in 5:
		_box(p, Vector3(.38, .5, .02), Vector3(-3.3 + i * .45, 1.65 + (.15 if i % 2 == 0 else -.12), -3.92), Color(.88, .87, .8))
		_text(p, "MISSING", Vector3(-3.3 + i * .45, 1.82 + (.15 if i % 2 == 0 else -.12), -3.9), 14, Color(.55, .05, .05), ["Rockwell", "Georgia"])
	_box(p, Vector3(1.7, 1.25, .04), Vector3(.4, 1.65, -3.96), Color(.72, .76, .66))
	_text(p, "TOWN OF MONMOUTH", Vector3(.4, 2.15, -3.92), 22, Color(.1, .1, .1), ["Baskerville", "Georgia"])
	_solid(p, Vector3(.9, .9, .45), Vector3(-4.7, .45, 2.6), Color(.3, .3, .3))
	_box(p, Vector3(.7, .35, .4), Vector3(-4.7, 1.08, 2.6), Color(.12, .12, .13))
	_box(p, Vector3(.05, .05, .05), Vector3(-4.48, 1.15, 2.45), Color(.2, 1, .3), 4.0)
	_box(p, Vector3(.05, .05, .05), Vector3(-4.48, 1.15, 2.6), Color(1, .2, .1), 4.0)
	_box(p, Vector3(.06, 2.2, .06), Vector3(4.6, 1.1, 3.6), Color(.6, .5, .25))            # flag
	_box(p, Vector3(.04, .8, .9), Vector3(4.6, 1.75, 3.1), Color(.1, .18, .42))
	var dp := Vector3(pc[0], 0, pc[1])
	for dd in doors:
		if dd.size() == 2 and Vector2(dd[0].x - float(pc[0]), dd[0].z - float(pc[1])).length() < 14 and String(dd[1]).begins_with("Locked. Inside, a radio"):
			dp = dd[0]
	_link(dp, p.position + Vector3(2.5, .1, 3.2), 0.0, -PI / 2, "the police station")

# the Chief, restyled: brown shearling coat, wool hat
func _hat(body: Node3D) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0]
	var bi := -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Head"):
			bi = i
	if bi < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = sk.get_bone_name(bi)
	sk.add_child(ba)
	await get_tree().process_frame
	var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin
	var fwd := body.global_basis.z.normalized()
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .112; sm.height = .12; sm.is_hemisphere = true; sm.radial_segments = 12; sm.rings = 5
	cap.mesh = sm
	cap.material_override = _mat(Color(.17, .19, .22))
	ba.add_child(cap)
	cap.global_transform = Transform3D(Basis.IDENTITY, hp + Vector3(0, .125, 0) + fwd * .02)
	var band := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .117; cm.bottom_radius = .117; cm.height = .055; cm.radial_segments = 12
	band.mesh = cm
	band.material_override = _mat(Color(.12, .13, .16))
	ba.add_child(band)
	band.global_transform = Transform3D(Basis.IDENTITY, hp + Vector3(0, .115, 0) + fwd * .02)
	var collar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(.3, .08, .24)
	collar.mesh = bm
	collar.material_override = _mat(Color(.72, .67, .55))
	ba.add_child(collar)
	collar.global_transform = Transform3D(Basis.IDENTITY, hp + Vector3(0, -.035, 0) - fwd * .02)

# ---------- Kaia, your dog: a black tri Australian shepherd who stays at your heel ----------
var dog: Node3D
var dog_legs: Array = []
var dog_tail: Node3D
var dog_head: Node3D
var dog_ph := 0.0
var dog_growl := 0.0
var dog_pet := 0
const PET := ["Kaia leans her whole weight against your leg.", "Her ears go up. She is looking down the road at something you can't see.", "She licks your hand once and looks toward home.", "Snow on her nose. She sneezes and looks at you as if you did it."]

var dog_sk: Skeleton3D
var dog_b := {}
var dog_amp := 0.0

func _kaia() -> void:
	dog = Node3D.new()
	add_child(dog)
	var n: Node3D = load("res://assets/dog/dog.fbx").instantiate()
	n.scale = Vector3.ONE * .84      # an Aussie is a size down from a shepherd
	dog.add_child(n)
	dog_sk = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in dog_sk.get_bone_count():
		dog_b[dog_sk.get_bone_name(i).replace("dog ", "")] = i
	var coat := StandardMaterial3D.new()
	coat.albedo_texture = load("res://assets/dog/kaia.png")
	coat.roughness = .9
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = coat
	# a red collar
	var ba := BoneAttachment3D.new()
	ba.bone_name = "dog Neck1"
	dog_sk.add_child(ba)
	dog.position = player.position + Vector3(.9, 0, .5)

# turn one bone about the dog's side-to-side axis (or another), on top of the pose its parent already has
func _bend(nm: String, ang: float, axis := Vector3.RIGHT) -> void:
	if not dog_b.has(nm) or absf(ang) < .001:
		return
	var i: int = dog_b[nm]
	var g := dog_sk.get_bone_global_pose(i)
	g.basis = Basis(axis, ang) * g.basis
	dog_sk.set_bone_global_pose(i, g)

func _dogpose(sp: float, near: bool, dt: float) -> void:
	var run: float = clamp(sp / 6.0, 0.0, 1.0)
	dog_amp = lerp(dog_amp, lerp(.38, .75, run) if sp > .2 else 0.0, 1.0 - exp(-9 * dt))
	var p := dog_ph; var a := dog_amp
	var g: float = .5 if run > .5 else PI
	var tm := Time.get_ticks_msec() / 1000.0
	dog_sk.reset_bone_poses()
	_bend("Spine1", sin(p) * a * .1)
	_bend("Neck", -.25 + sin(tm * 1.3) * .06 - run * .2)
	_bend("Head", sin(tm * .7) * .1 + .2)
	_bend("Ear L", .5, Vector3.BACK); _bend("Ear R", -.5, Vector3.BACK)      # her ears tip over
	_bend("L UpperArm", sin(p) * a); _bend("L Forearm", -max(0.0, cos(p)) * a * 1.1)
	_bend("R UpperArm", sin(p + g) * a); _bend("R Forearm", -max(0.0, cos(p + g)) * a * 1.1)
	_bend("L Thigh", sin(p + PI) * a); _bend("L Calf", max(0.0, cos(p + PI)) * a * .9)
	_bend("R Thigh", sin(p + PI + g) * a); _bend("R Calf", max(0.0, cos(p + PI + g)) * a * .9)
	_bend("Tail", -.9 - run * .3)
	_bend("Tail1", sin(tm * (13.0 if near else 4.0)) * .35, Vector3.UP)

func _dog(dt: float) -> void:
	if dog == null:
		return
	dog.visible = drv.is_empty()
	var pp := player.position
	if not drv.is_empty():
		dog.position = pp
		return
	var to := Vector3(pp.x - dog.position.x, 0, pp.z - dog.position.z)
	var dist := to.length()
	if dist > 28 or absf(dog.position.y - pp.y) > 6:
		dog.position = pp + Vector3(.9, 0, .5)    # through a door, or left too far behind
		dist = 1.0
	var sp := 0.0
	if dist > 1.7 and fight.is_empty():
		sp = clamp((dist - 1.7) * 2.6, 1.0, 7.5)
		var d := to / dist
		dog.position += d * sp * dt
		dog.rotation.y = lerp_angle(dog.rotation.y, atan2(d.x, d.z), min(1.0, dt * 9))
	var floor_y: float = pp.y if (pp.y < -40 or absf(pp.y - hgt(dog.position.x, dog.position.z)) < 1.2 and dist < 4) else hgt(dog.position.x, dog.position.z)
	dog.position.y = lerp(dog.position.y, floor_y, min(1.0, dt * 12))
	dog_ph += dt * (3.0 + sp * 2.6)
	_dogpose(sp, dist < 2.5 and sp < .5, dt)
	# she hears them before you see them
	dog_growl = max(0.0, dog_growl - dt)
	if dog_growl <= 0 and fight.is_empty():
		for f in foes:
			if f.hp > 0 and f.body.position.distance_to(pp) < 26:
				var away: Vector3 = f.body.position - dog.position
				dog.rotation.y = atan2(away.x, away.z)
				speech.text = "Kaia stops. A low growl, pointed up the road."
				dog_growl = 25.0
				break

# ---------- yards, poles, walls: the things between the houses ----------
var extra_trees: Array = []   # [x, z, kind, height]: evergreens the yards ask for
var bat := {}      # colour + map square -> box transforms, drawn in one go per colour
var rgrid := {}    # 4 m squares on or beside a road
var hgrid := {}    # 4 m squares under a house
var lots := {}     # 4 m squares inside somebody's yard

func _put(col: Color, size: Vector3, pos: Vector3, ry := 0.0) -> void:
	_putb(col, Basis(Vector3.UP, ry) * Basis.from_scale(size), pos)

func _putb(col: Color, b: Basis, pos: Vector3) -> void:
	var key := "%s|%d|%d" % [col.to_html(false), int(floor(pos.x / 120.0)), int(floor(pos.z / 120.0))]
	if not bat.has(key):
		bat[key] = []
	bat[key].append(Transform3D(b, pos))

# a bar from a to b
func _bar(col: Color, a: Vector3, b: Vector3, thick: float, wide := -1.0) -> void:
	var d := b - a
	if d.length() < .01:
		return
	var up := Vector3.UP if absf(d.normalized().y) < .95 else Vector3.RIGHT
	_putb(col, Basis.looking_at(d.normalized(), up) * Basis.from_scale(Vector3(wide if wide > 0 else thick, thick, d.length())), (a + b) / 2)

func _mark(grid: Dictionary, x: float, z: float, r: float) -> void:
	var n := int(ceil(r / 4.0))
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			if Vector2(a, b).length() * 4.0 <= r + 2.0:
				grid[Vector2i(int(floor(x / 4.0)) + a, int(floor(z / 4.0)) + b)] = true

func _in(grid: Dictionary, x: float, z: float) -> bool:
	return grid.has(Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0))))

func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, hgt(x, z) + up, z)

# a leafless maple: a trunk, five boughs, a few twigs each
# walkways and driveways, in 1 m squares: nothing gets planted or fenced across them
var walk := {}
func _walk_mark(x: float, z: float, r: float) -> void:
	for i in range(int(floor(x - r)), int(floor(x + r)) + 1):
		for j in range(int(floor(z - r)), int(floor(z + r)) + 1):
			if Vector2(i + .5 - x, j + .5 - z).length() <= r + .5:
				walk[Vector2i(i, j)] = true

func _on_walk(x: float, z: float) -> bool:
	return walk.has(Vector2i(int(floor(x)), int(floor(z))))

# bare trees are only planted once every walkway is laid, so none ends up standing in one
var bare_q: Array = []
func _bare(p: Vector3, h: float, rng: RandomNumberGenerator, twigs := true) -> void:
	bare_q.append([p, h, rng.randi(), twigs])

func _bare_flush() -> void:
	var r := RandomNumberGenerator.new()
	var skipped := 0
	for b in bare_q:
		if _on_walk(b[0].x, b[0].z):
			skipped += 1
			continue
		r.seed = b[2]
		_bare_now(b[0], b[1], r, b[3])
	print("bare trees ", bare_q.size() - skipped, ", kept off walkways ", skipped)
	bare_q.clear()

func _bare_now(p: Vector3, h: float, rng: RandomNumberGenerator, twigs := true) -> void:
	if not twigs:
		return     # the little shrubs are gone for now
		# a low shrub: a few thin canes from one root
		var cane := Color(.3, .13, .1)
		for i in 5:
			var a := rng.randf() * TAU
			var el := rng.randf_range(.9, 1.3)
			_bar(cane, p, p + Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el)) * h * rng.randf_range(.35, .5), .045)
		return
	# a hardwood in winter: a trunk that tapers, limbs set evenly round it that sweep up and fork, a thin leader on top
	var bark := Color(.19, .165, .15).lerp(Color(.26, .235, .22), rng.randi_range(0, 2) / 2.0)   # three shades only, so trees still draw in batches
	var lean := Vector3(rng.randf_range(-.05, .05), 0, rng.randf_range(-.05, .05))
	var w0 := h * .042
	var at := p
	var k := 0
	for part: Array in [[.24, 1.0], [.2, .8], [.2, .6], [.3, .28]]:
		var up := at + (Vector3.UP + lean * k) * h * float(part[0])
		_bar(bark, at, up, w0 * float(part[1]))
		at = up
		k += 1
	var turn := rng.randf() * TAU
	for i in 5:
		var t := i / 4.0
		var from: Vector3 = p + (Vector3.UP + lean) * h * lerp(.3, .62, t)
		var ang := turn + i * 2.4
		var el: float = lerp(.5, 1.0, t)
		var ln: float = h * lerp(.4, .25, t)
		var mid: Vector3 = from + Vector3(cos(ang) * cos(el), sin(el), sin(ang) * cos(el)) * ln * .55
		_bar(bark, from, mid, w0 * .42)
		if i < 3:
			_bar(Color(.84, .86, .9), from.lerp(mid, .15) + Vector3(0, w0 * .26, 0), mid + Vector3(0, w0 * .26, 0), .06, w0 * .36)   # snow lying along the limb
		for j in 2:
			var a2 := ang + (-.5 if j == 0 else .5) + rng.randf_range(-.12, .12)
			var e2 := el + .28
			var d2 := Vector3(cos(a2) * cos(e2), sin(e2), sin(a2) * cos(e2))
			var tip: Vector3 = mid + d2 * ln * .55
			_bar(bark, mid, tip, w0 * .24)
			if j == 0:
				_bar(bark, tip, tip + (d2 + Vector3(0, .6, 0)).normalized() * ln * .3, w0 * .13)

func _fence(col: Color, a: Vector2, b: Vector2) -> void:
	var n: int = max(1, int(a.distance_to(b) / 2.4))
	var last := Vector3.ZERO
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		var g := _g(q.x, q.y)
		if _road_gap(q.x, q.y) < 1.5 or _on_walk(q.x, q.y):
			last = Vector3.ZERO
			continue
		_put(col, Vector3(.11, 1.05, .11), g + Vector3(0, .5, 0))
		if i > 0 and last != Vector3.ZERO:
			_bar(col, last + Vector3(0, .42, 0), g + Vector3(0, .42, 0), .09, .04)
			_bar(col, last + Vector3(0, .85, 0), g + Vector3(0, .85, 0), .09, .04)
		last = g

var rcell := {}   # road points in 8 m squares, for "how far is this from tar"
func _road_gap(x: float, z: float, skip := -1) -> float:
	# metres from the edge of the nearest road (negative: on it)
	if rcell.is_empty():
		for r in M.roads:
			for pi in r.P.size():
				var p: Array = r.P[pi]
				var key := Vector2i(int(floor(float(p[0]) / 8.0)), int(floor(float(p[1]) / 8.0)))
				if not rcell.has(key):
					rcell[key] = []
				rcell[key].append([float(p[0]), float(p[1]), float(r.w) / 2, int(r.i), r.P, pi])
	var best := 99.0
	var cx := int(floor(x / 8.0)); var cz := int(floor(z / 8.0))
	for a in range(-2, 3):
		for b in range(-2, 3):
			for q in rcell.get(Vector2i(cx + a, cz + b), []):
				if q[3] == skip:
					continue
				var d0: float = Vector2(x - q[0], z - q[1]).length()
				if d0 - q[2] < best + 5.0 and int(q[5]) + 1 < q[4].size():
					var nx2: Array = q[4][int(q[5]) + 1]
					d0 = min(d0, float(_near_seg(Vector2(x, z), Vector2(q[0], q[1]), Vector2(nx2[0], nx2[1]))[0]))
				best = min(best, d0 - q[2])
	return best

func _glowput(col: Color, size: Vector3, pos: Vector3, ry := 0.0) -> void:
	var key := "%s|%d|%d|g" % [col.to_html(false), int(floor(pos.x / 120.0)), int(floor(pos.z / 120.0))]
	if not bat.has(key):
		bat[key] = []
	bat[key].append(Transform3D(Basis(Vector3.UP, ry) * Basis.from_scale(size), pos))

func _block(body: StaticBody3D, size: Vector3, pos: Vector3, ry := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	cs.rotation.y = ry
	body.add_child(cs)

# a pitched roof: two slabs meeting at a ridge that runs front to back, with the gable ends filled in
func _roof(col: Color, wall: Color, at: Vector3, w: float, d: float, rise: float, ry: float) -> void:
	var ang := atan2(rise, w / 2)
	var len := sqrt(w * w / 4 + rise * rise) + .35
	var R := Basis(Vector3.UP, ry)
	for e: float in [-1.0, 1.0]:
		_putb(col, R * Basis(Vector3.BACK, -e * ang) * Basis.from_scale(Vector3(len, .2, d + .6)), at + R * Vector3(e * (w / 4 + .1), rise / 2 + .1, 0))
	_putb(wall, R * Basis.from_scale(Vector3(w * .66, rise * .34, d - .05)), at + Vector3(0, rise * .17, 0))
	_putb(wall, R * Basis.from_scale(Vector3(w * .33, rise * .34, d - .05)), at + Vector3(0, rise * .5, 0))

# a garage, or a barn when big
func _garage(body: StaticBody3D, at: Vector2, ry: float, col: Color, big: bool) -> void:
	var w := 8.0 if big else 4.4
	var h := 4.6 if big else 2.5
	var d := 11.0 if big else 6.4
	var g := _g(at.x, at.y, -.05)
	var R := Basis(Vector3.UP, ry)
	_put(col, Vector3(w, h, d), g + Vector3(0, h / 2, 0), ry)
	_roof(Color(.86, .89, .95), col, g + Vector3(0, h, 0), w, d, w * (.45 if big else .3), ry)
	_put(Color(.8, .8, .77), Vector3(w * (.42 if big else .7), h * (.72 if big else .8), .08), g + R * Vector3(0, h * (.36 if big else .4), d / 2 + .02), ry)
	if big:
		_put(Color(.8, .8, .77), Vector3(1.0, 1.0, .08), g + R * Vector3(0, h + 1.3, d / 2 + .02), ry)   # hayloft door
	_block(body, Vector3(w, h + 1, d), g + Vector3(0, (h + 1) / 2, 0), ry)
	_mark(hgrid, at.x, at.y, max(w, d) / 2)
	_keep_clear(at.x, at.y, max(w, d) / 2 + 2)

var blink_mat: StandardMaterial3D
var blink_light: OmniLight3D

func _yards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 264
	var snow := Color(.86, .89, .95)
	var slush := Color(.3, .32, .37)
	var R: Array = M.roads
	var W: Array = M.w
	for r in R:
		for p in r.P:
			_mark(rgrid, p[0], p[1], float(r.w) / 2 + 2.5)
	for h in M.houses:
		_mark(hgrid, h[1], h[2], max(float(h[4]), float(h[5])) / 2)
		_mark(lots, h[1], h[2], 17.0)
	for k in ["police", "store", "bakery", "townoff", "cumston", "fire", "leones"]:
		_mark(hgrid, M.marks[k][0], M.marks[k][1], 20.0 if k == "cumston" else 12.0)
		_mark(lots, M.marks[k][0], M.marks[k][1], 20.0)
	_mark(hgrid, M.marks.kwik.x, M.marks.kwik.z, 12.0)
	_mark(lots, M.marks.kwik.x, M.marks.kwik.z, 22.0)
	for az in range(-5, 6):
		_mark(hgrid, -672.0, 261.6 + az * 4.4, 11.0)
		_mark(lots, -672.0, 261.6 + az * 4.4, 22.0)
	_mark(hgrid, M.sites.north.x, M.sites.north.z, 20.0)
	var paint := [Color(.4, .1, .08), Color(.33, .34, .33), Color(.16, .26, .18), Color(.3, .36, .42), Color(.28, .2, .14)]
	var carcol := ["#5a1f22", "#27364a", "#b9b4a6", "#2f3d31", "#77797c", "#c8c4ba", "#3a2a22", "#1f1f22"]
	var sheds := StaticBody3D.new()
	add_child(sheds)
	var hi := 0
	var drivecars := 0
	for h in M.houses:
		hi += 1
		var kind := String(h[0])
		var x := float(h[1]); var z := float(h[2]); var ry := float(h[3])
		var w := float(h[4]); var d := float(h[5])
		var f := Vector2(sin(ry), cos(ry)); var rt := Vector2(cos(ry), -sin(ry))
		var c := Vector2(x, z)
		var side := 1.0 if hi % 2 == 0 else -1.0
		# two bare trees in every yard that has room
		for t in 5:
			var tp: Vector2 = c + f * (d / 2 + rng.randf_range(3, 9)) * (1.0 if t % 2 == 0 else -1.0) - rt * side * (w / 2 + rng.randf_range(1.5, 6)) * (1.0 if t < 3 else -1.0) + (rt * rng.randf_range(-8, 8) if t == 4 else Vector2.ZERO)
			if _road_gap(tp.x, tp.y) > 4.0 and not _in(hgrid, tp.x, tp.y) and hgt(tp.x, tp.y) > float(M.icey) + .4:
				_bare(_g(tp.x, tp.y, -.1), rng.randf_range(7, 11), rng)
				_keep_clear(tp.x, tp.y, 3.0)
		if kind == "wreck" or kind == "obarn":
			continue
		# the nearest road, and the point on its edge
		var bd := 1e9; var bq := Vector2.ZERO; var bw := 4.0
		for r in R:
			for p in r.P:
				var dd := Vector2(float(p[0]) - x, float(p[1]) - z).length_squared()
				if dd < bd:
					bd = dd; bq = Vector2(p[0], p[1]); bw = float(r.w) / 2
		var toh := (c - bq).normalized()
		var along := Vector2(-toh.y, toh.x)
		var far := sqrt(bd)
		if far < 60:
			# driveway from the road to beside the house
			var a := bq + toh * (bw - .3) + along * side * (w / 2 + 2.2)
			var b := c + rt * side * (w / 2 + 2.2) * signf(rt.dot(along) * 1.0 if absf(rt.dot(along)) > .3 else 1.0)
			if b.distance_to(a) > far:
				b = a + toh * max(6.0, far - bw - d / 2)
			var n: int = max(1, int(a.distance_to(b) / 3.0))
			for i in n:
				var p0 := a.lerp(b, float(i) / n); var p1 := a.lerp(b, float(i + 1) / n)
				_keep_clear((p0.x + p1.x) / 2, (p0.y + p1.y) / 2, 3.0)
				_walk_mark(p0.x, p0.y, 2.4)
				_walk_mark((p0.x + p1.x) / 2, (p0.y + p1.y) / 2, 2.4)
			var dv := (b - a).normalized(); var dl := Vector2(-dv.y, dv.x)
			_ribbon(a, b, 1.45, slush, .8)
			# tyre tracks down it
			for e: float in [-.7, .7]:
				_ribbon(a + dl * e, b + dl * e - dv * 1.0, .13, Color(.2, .21, .24), .12, .02)
			# a trodden path from the front door to the driveway
			var door := c + f * (d / 2 + .6)
			var meet := a.lerp(b, float(_near_seg(door, a, b)[1]))
			_ribbon(meet, door, .34, Color(.66, .68, .72), .35, .012)
			# a shovelled walk straight from the front door down to the road, with the snow thrown up either side
			var wk_d := 1e9; var wk_q := bq; var wk_w := bw
			for r in R:
				for p in r.P:
					var dd := Vector2(float(p[0]) - door.x, float(p[1]) - door.y).length_squared()
					if dd < wk_d:
						wk_d = dd; wk_q = Vector2(p[0], p[1]); wk_w = float(r.w) / 2
			var wk_dir := (door - wk_q).normalized()
			var wk_a := wk_q + wk_dir * (wk_w - .2)
			var wk_len := door.distance_to(wk_a)
			if wk_len > 2.0 and wk_len < 45.0:
				_ribbon(wk_a, door, .55, Color(.45, .46, .5), .4, .02)
				var wk_n: int = max(1, int(wk_len / 1.5))
				for i in wk_n:
					var q0 := wk_a.lerp(door, float(i) / wk_n); var q1 := wk_a.lerp(door, float(i + 1) / wk_n)
					_keep_clear((q0.x + q1.x) / 2, (q0.y + q1.y) / 2, 1.6)
					_walk_mark(q0.x, q0.y, 1.7)
					_walk_mark(q1.x, q1.y, 1.7)
			# a garage at the top of the driveway
			if hi % 3 != 1 and kind != "mobile" and kind != "trailer":
				var gp0 := b + dv * 4.8
				if _road_gap(gp0.x, gp0.y) > 6.0 and not _in(hgrid, gp0.x, gp0.y):
					_garage(sheds, gp0, atan2(-dv.x, -dv.y), paint[(hi + 2) % paint.size()], false)
			# a car in some of them
			var len := a.distance_to(b)
			if len > 11 and int(h[7]) == 1 and hi % 3 != 0 and drivecars < 30:
				var cp := a.lerp(b, clamp(1.0 - 4.0 / len, .5, .9))
				var dir := (b - a).normalized()
				M.parked.append([cp.x, cp.y, atan2(-dir.y, dir.x) + (PI if hi % 4 == 0 else 0.0), carcol[hi % carcol.size()]])
				drivecars += 1
			# mailbox at the end of the driveway
			var mp := bq + toh * (bw + .9) + along * side * (w / 2 + 4.2)
			var mg := _g(mp.x, mp.y)
			_put(Color(.3, .22, .16), Vector3(.1, 1.1, .1), mg + Vector3(0, .55, 0))
			_put([Color(.1, .1, .11), Color(.75, .76, .78), Color(.14, .25, .17), Color(.45, .1, .08)][hi % 4], Vector3(.2, .22, .46), mg + Vector3(0, 1.18, 0), atan2(toh.x, toh.y))
			_put(snow, Vector3(.22, .05, .48), mg + Vector3(0, 1.31, 0), atan2(toh.x, toh.y))
		# a shed, a woodpile, a gas tank, a fence: each house gets a different handful
		if true:
			var sp := c - f * (d / 2 + 4.5) - rt * side * (w / 2 - 1.0)
			if _road_gap(sp.x, sp.y) > 4.0 and not _in(hgrid, sp.x, sp.y):
				var sg := _g(sp.x, sp.y, -.05)
				var col: Color = paint[hi % paint.size()]
				_put(col, Vector3(2.7, 2.2, 3.3), sg + Vector3(0, 1.1, 0), ry)
				_roof(snow, col, sg + Vector3(0, 2.2, 0), 2.7, 3.3, .8, ry)
				_put(col * .5, Vector3(1.0, 1.7, .06), sg + Vector3(f.x * 1.66, .85, f.y * 1.66), ry)
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(2.7, 2.4, 3.3)
				cs.shape = bs
				cs.position = sg + Vector3(0, 1.2, 0)
				cs.rotation.y = ry
				sheds.add_child(cs)
				_keep_clear(sp.x, sp.y, 4.0)
		if hi % 2 == 0:
			var wp := c - rt * side * (w / 2 + .8) - f * 1.0
			var wg := _g(wp.x, wp.y)
			if _road_gap(wp.x, wp.y) > 2.0:
				_put(Color(.3, .21, .14), Vector3(.6, 1.0, 2.8), wg + Vector3(0, .45, 0), ry)
				_put(snow, Vector3(.55, .06, 2.6), wg + Vector3(0, .97, 0), ry)
		if hi % 4 == 1:
			var gp := c - rt * side * (w / 2 + 1.1) + f * 1.5
			if _road_gap(gp.x, gp.y) > 2.0:
				_put(Color(.6, .62, .63), Vector3(.6, .6, 1.4), _g(gp.x, gp.y, .55), ry)
				_put(Color(.3, .3, .3), Vector3(.1, .3, 1.0), _g(gp.x, gp.y, .15), ry)
		if hi % 2 == 0 and far < 60:
			# a fence along the road side of the yard, away from the driveway
			var fa := c + f * (d / 2 + 3.5) - rt * side * 1.0
			var fb := c + f * (d / 2 + 3.5) - rt * side * (w / 2 + 7.0)
			var fc := fb - f * (d + 5.0)
			if true:
				var fcol := Color(.82, .82, .78) if hi % 5 == 0 else Color(.36, .31, .27)
				_fence(fcol, fa, fb)
				_fence(fcol, fb, fc)
		var green := Color(.08, .16, .1)
		if hi % 2 == 1:
			# an evergreen hedge down the side of the lot
			var h0 := c + f * (d / 2 + 4.0) - rt * side * (w / 2 + 6.5)
			for i in int((d + 9) / 1.1):
				var hp := h0 - f * (i * 1.1)
				if _road_gap(hp.x, hp.y) < 1.8 or _in(hgrid, hp.x, hp.y):
					continue
				extra_trees.append([hp.x, hp.y, 1, rng.randf_range(2.0, 3.0)])
		for e: float in [-1.0, 1.0]:
			# shrubs against the front of the house
			if (hi + int(e)) % 3 == 0:
				continue
			var sb := c + f * (d / 2 + .9) + rt * e * (w / 2 - 1.2)
			if _road_gap(sb.x, sb.y) < 1.5:
				continue
			extra_trees.append([sb.x, sb.y, 1, rng.randf_range(1.2, 1.9)])
		if kind == "farm" and hi % 2 == 0:
			var bp := c - f * (d / 2 + 13.0) + rt * side * 6.0
			var clear := true
			for ox in [-5.0, 0.0, 5.0]:
				for oz in [-6.0, 0.0, 6.0]:
					if _in(rgrid, bp.x + ox, bp.y + oz) or _in(hgrid, bp.x + ox, bp.y + oz):
						clear = false
			if clear and hgt(bp.x, bp.y) > float(M.icey) + .5:
				_garage(sheds, bp, ry, Color(.42, .1, .08), true)
		if hi % 7 == 3:
			# a boat under a tarp for the winter
			var tp2 := c - rt * side * (w / 2 + 3.4) - f * 1.0
			if _road_gap(tp2.x, tp2.y) > 3.0 and not _in(hgrid, tp2.x + rt.x * side * -1.5, tp2.y + rt.y * side * -1.5):
				var tarp := Color(.2, .28, .4) if hi % 2 == 0 else Color(.3, .33, .3)
				_put(tarp, Vector3(1.7, .8, 4.2), _g(tp2.x, tp2.y, .8), ry)
				_put(tarp, Vector3(1.2, .75, 1.2), _g(tp2.x + f.x * 2.1, tp2.y + f.y * 2.1, .8), ry + PI / 4)
				_put(snow, Vector3(1.3, .07, 3.6), _g(tp2.x, tp2.y, 1.22), ry)
				_put(Color(.06, .06, .06), Vector3(2.0, .5, .3), _g(tp2.x - f.x * .7, tp2.y - f.y * .7, .25), ry)
		if hi % 6 == 4:
			# a swing set out back
			var sw := c - f * (d / 2 + 6.5) + rt * side * 2.0
			if _road_gap(sw.x, sw.y) > 3.0 and not _in(hgrid, sw.x, sw.y):
				var metal := Color(.42, .2, .17)
				var L := _g(sw.x - rt.x * 1.4, sw.y - rt.y * 1.4, 2.1); var Rr := _g(sw.x + rt.x * 1.4, sw.y + rt.y * 1.4, 2.1)
				_bar(metal, L, Rr, .07)
				for top: Vector3 in [L, Rr]:
					for e: float in [-1.0, 1.0]:
						_bar(metal, top, Vector3(top.x + f.x * e * .8, top.y - 2.1, top.z + f.y * e * .8), .06)
				for e: float in [-.5, .5]:
					var st := _g(sw.x + rt.x * e, sw.y + rt.y * e, .5)
					_put(Color(.1, .1, .1), Vector3(.45, .04, .2), st, ry)
					_bar(Color(.3, .3, .3), st + Vector3(rt.x * .2, 0, rt.y * .2), st + Vector3(rt.x * .2, 1.6, rt.y * .2), .02)
					_bar(Color(.3, .3, .3), st - Vector3(rt.x * .2, 0, rt.y * .2), st - Vector3(rt.x * .2, -1.6, rt.y * .2), .02)
		if hi % 5 == 3:
			# a clothesline, a frozen shirt or two still on it
			var cl := c - f * (d / 2 + 4.0) - rt * side * 1.0
			if _road_gap(cl.x, cl.y) > 4.0 and not _in(hgrid, cl.x, cl.y):
				var e0 := _g(cl.x - rt.x * 3, cl.y - rt.y * 3, 0); var e1 := _g(cl.x + rt.x * 3, cl.y + rt.y * 3, 0)
				for en: Vector3 in [e0, e1]:
					_put(Color(.3, .24, .18), Vector3(.1, 1.9, .1), en + Vector3(0, .95, 0))
					_put(Color(.3, .24, .18), Vector3(.08, .08, .9), en + Vector3(0, 1.85, 0), ry + PI / 2)
				_bar(Color(.8, .8, .8), e0 + Vector3(0, 1.85, 0), e1 + Vector3(0, 1.85, 0), .015)
				_put(Color(.5, .12, .1), Vector3(.5, .6, .03), e0.lerp(e1, .4) + Vector3(0, 1.55, 0), ry)
				_put(Color(.2, .25, .4), Vector3(.45, .7, .03), e0.lerp(e1, .62) + Vector3(0, 1.5, 0), ry)
	# saplings and scrub over the open ground, so no field is a bare sheet
	var sz := z0 + 10
	while sz < z0 + (nz - 1) * G - 10:
		var sx := x0 + 10
		while sx < x0 + (nx - 1) * G - 10:
			var px := sx + rng.randf_range(-5, 5); var pz := sz + rng.randf_range(-5, 5)
			sx += 7.0
			if rng.randf() < .3 or _road_gap(px, pz) < 2.0 or _in(hgrid, px, pz) or _on_walk(px, pz) or taken.has(Vector2i(int(floor(px / 4.0)), int(floor(pz / 4.0)))) or hgt(px, pz) < float(M.icey) + .4:
				continue
			_bare(_g(px, pz, -.1), rng.randf_range(2.2, 5.5), rng, false)
		sz += 7.0
	sz = z0 + 12
	while sz < z0 + (nz - 1) * G - 12:
		var sx := x0 + 12
		while sx < x0 + (nx - 1) * G - 12:
			var px := sx + rng.randf_range(-6, 6); var pz := sz + rng.randf_range(-6, 6)
			sx += 15.0
			if rng.randf() < .35 or _road_gap(px, pz) < 3.0 or _in(hgrid, px, pz) or _on_walk(px, pz) or taken.has(Vector2i(int(floor(px / 4.0)), int(floor(pz / 4.0)))) or hgt(px, pz) < float(M.icey) + .4:
				continue
			_bare(_g(px, pz, -.1), rng.randf_range(7, 12), rng)
			_keep_clear(px, pz, 2.5)
		sz += 15.0
	# brush, dead grass and stones, so the ground between things is never a bare sheet
	var brush := Color(.13, .15, .11); var straw := Color(.5, .45, .3); var stone := Color(.33, .33, .35)
	sz = z0 + 6
	while sz < z0 + (nz - 1) * G - 6:
		var sx := x0 + 6
		while sx < x0 + (nx - 1) * G - 6:
			var px := sx + rng.randf_range(-2.4, 2.4); var pz := sz + rng.randf_range(-2.4, 2.4)
			sx += 5.0
			var roll := rng.randf()
			if roll < .3 or _road_gap(px, pz) < 1.2 or _in(hgrid, px, pz) or _on_walk(px, pz) or taken.has(Vector2i(int(floor(px / 4.0)), int(floor(pz / 4.0)))) or hgt(px, pz) < float(M.icey) + .3:
				continue
			var g := _g(px, pz)
			var a := rng.randf() * TAU
			if roll < .93:
				continue     # grass tufts and twig shrubs are gone for now; only the stones stay
			if roll < .62:
				# a tuft of dead grass standing out of the snow
				for t in 4:
					var lean := Vector3(cos(a + t * 1.7) * .35, 1, sin(a + t * 1.7) * .35).normalized()
					_bar(straw, g, g + lean * rng.randf_range(.45, .95), .035)
			elif roll < .93:
				# a leafless shrub: a fan of twigs
				var bh := rng.randf_range(.8, 1.7)
				var twig := Color(.2, .14, .11) if roll < .8 else Color(.38, .12, .1)
				for t in 9:
					var tw := Vector3(cos(a + t * 2.4) * rng.randf_range(.25, .7), 1, sin(a + t * 2.4) * rng.randf_range(.25, .7)).normalized()
					_bar(twig, g, g + tw * bh * rng.randf_range(.6, 1.0), .03)
			else:
				var rs := rng.randf_range(.6, 1.6)
				_putb(stone, Basis(Vector3(.3, 1, .2).normalized(), a) * Basis.from_scale(Vector3(rs, rs * .6, rs * .8)), g + Vector3(0, rs * .12, 0))
		sz += 5.0
	# the woods: hardwoods among the evergreens, and deadfall, stumps, boulders and snags under them
	var Wd: Array = M.w
	var logc := Color(.16, .13, .11); var snowc := Color(.84, .86, .9)
	sz = z0 + 8
	while sz < z0 + (nz - 1) * G - 8:
		var sx := x0 + 8
		while sx < x0 + (nx - 1) * G - 8:
			var px := sx + rng.randf_range(-4, 4); var pz := sz + rng.randf_range(-4, 4)
			sx += 9.0
			var roll := rng.randf()
			var wi := int(clamp((pz - z0) / G, 0, nz - 1)) * nx + int(clamp((px - x0) / G, 0, nx - 1))
			if float(Wd[wi]) < 6.0 or _road_gap(px, pz) < 6.0 or _in(hgrid, px, pz) or _on_walk(px, pz) or hgt(px, pz) < float(M.icey) + .4:
				continue
			var g := _g(px, pz)
			var a := rng.randf() * TAU
			if roll < .4:
				_bare(_g(px, pz, -.1), rng.randf_range(9, 15), rng)
				_keep_clear(px, pz, 1.5)
			elif roll < .58:
				# a fallen trunk, with snow lying along the top and a few broken stubs
				var ln := rng.randf_range(3.5, 8.0); var th := rng.randf_range(.28, .5)
				var e0 := _g(px - cos(a) * ln / 2, pz - sin(a) * ln / 2, th * .45); var e1 := _g(px + cos(a) * ln / 2, pz + sin(a) * ln / 2, th * .45)
				_bar(logc, e0, e1, th)
				_bar(snowc, e0 + Vector3(0, th * .5, 0), e1 + Vector3(0, th * .5, 0), .07, th * .8)
				for t in 3:
					var at := e0.lerp(e1, .25 + t * .25)
					_bar(logc, at, at + Vector3(cos(a + 1.6) * .3, .7, sin(a + 1.6) * .3).normalized() * rng.randf_range(.5, 1.1), .07)
			elif roll < .72:
				# a stump under a cap of snow
				var th := rng.randf_range(.35, .6); var sh := rng.randf_range(.35, .8)
				_put(logc, Vector3(th, sh, th), g + Vector3(0, sh / 2, 0), a)
				_put(snowc, Vector3(th * 1.12, .1, th * 1.12), g + Vector3(0, sh + .04, 0), a)
			elif roll < .86:
				# a boulder, snow on its back
				var rs := rng.randf_range(.9, 2.4)
				_putb(stone, Basis(Vector3.UP, a) * Basis.from_scale(Vector3(rs, rs * .7, rs * .8)), g + Vector3(0, rs * .22, 0))
				_putb(snowc, Basis(Vector3.UP, a) * Basis.from_scale(Vector3(rs * .88, .12, rs * .7)), g + Vector3(0, rs * .58, 0))
			else:
				# a dead snag still standing, broken off at the top
				var sh := rng.randf_range(4, 8)
				var top := g + Vector3(rng.randf_range(-.1, .1), 1, rng.randf_range(-.1, .1)).normalized() * sh
				_bar(logc, g, top, .3)
				for t in 2:
					var at := g.lerp(top, .5 + t * .25)
					_bar(logc, at, at + Vector3(cos(a + t * 2.5), .5, sin(a + t * 2.5)).normalized() * rng.randf_range(.6, 1.3), .08)
		sz += 9.0
	# bare trees lining the roads through town
	for r in R:
		var P: Array = r.P
		var w := float(r.w) / 2
		var run := 0.0
		for i in range(4, P.size() - 4):
			var p := Vector2(P[i][0], P[i][1])
			run += p.distance_to(Vector2(P[i - 1][0], P[i - 1][1]))
			if run < 10:
				continue
			run = rng.randf_range(-3, 3)
			var dir := (Vector2(P[i + 1][0], P[i + 1][1]) - Vector2(P[i - 1][0], P[i - 1][1])).normalized()
			var at := p + Vector2(-dir.y, dir.x) * (w + rng.randf_range(5.5, 8.0)) * (1.0 if i % 2 == 0 else -1.0)
			if _road_gap(at.x, at.y) < 4.0 or _in(hgrid, at.x, at.y) or hgt(at.x, at.y) < float(M.icey) + .4:
				continue
			_bare(_g(at.x, at.y, -.1), rng.randf_range(8, 12), rng)
			_keep_clear(at.x, at.y, 3.0)
	# utility poles down one side of every road, three wires between them
	var wood := Color(.2, .16, .13)
	var wire := Color(.05, .05, .06)
	for r in R:
		var P: Array = r.P
		var w := float(r.w) / 2
		var run := 20.0
		var prev: Array = []
		for i in range(2, P.size() - 2):
			var p := Vector2(P[i][0], P[i][1])
			run += p.distance_to(Vector2(P[i - 1][0], P[i - 1][1]))
			if run < 42:
				continue
			var dir := (Vector2(P[i + 1][0], P[i + 1][1]) - Vector2(P[i - 1][0], P[i - 1][1])).normalized()
			var s := Vector2(-dir.y, dir.x)
			var at := p - s * (w + 3.6)
			var bad := _in(hgrid, at.x, at.y)
			for o in R:
				if o == r or bad:
					continue
				for q in o.P:
					if absf(float(q[0]) - at.x) < 8 and absf(float(q[1]) - at.y) < 8:
						bad = true
						break
			if bad:
				continue
			run = 0.0
			var g := _g(at.x, at.y, -.2)
			_put(wood, Vector3(.26, 9.4, .26), g + Vector3(0, 4.7, 0))
			_put(wood, Vector3(.12, .12, 2.3), g + Vector3(0, 8.6, 0), atan2(dir.x, dir.y))
			_put(Color(.5, .52, .55), Vector3(.5, .7, .5), g + Vector3(s.x * .35, 7.2, s.y * .35))
			var ends := [g + Vector3(s.x, 8.72, s.y), g + Vector3(0, 8.72, 0), g + Vector3(-s.x, 8.72, -s.y)]
			if not prev.is_empty() and ends[1].distance_to(prev[1]) < 75:
				for k in 3:
					var mid: Vector3 = (ends[k] + prev[k]) / 2 - Vector3(0, .55, 0)   # the wires sag
					_bar(wire, prev[k], mid, .035)
					_bar(wire, mid, ends[k], .035)
			prev = ends
			_keep_clear(at.x, at.y, 3.0)
	# fieldstone walls along the country roads
	var wn := FastNoiseLite.new()
	wn.seed = 17
	wn.frequency = .011
	for r in R:
		if int(r.i) == 1:
			continue
		var P: Array = r.P
		var w := float(r.w) / 2
		for e: float in [-1.0, 1.0]:
			for i in range(10, P.size() - 10):
				var p := Vector2(P[i][0], P[i][1]); var q := Vector2(P[i + 1][0], P[i + 1][1])
				if wn.get_noise_2d(p.x + e * 300, p.y) < .12:
					continue
				var dir := (q - p).normalized()
				var s := Vector2(-dir.y, dir.x) * e * (w + 4.6)
				var a := p + s; var b := q + s
				var m := (a + b) / 2
				if _in(lots, m.x, m.y) or _in(hgrid, m.x, m.y) or hgt(m.x, m.y) < float(M.icey) + .4:
					continue
				var close := false
				for o in R:
					if o == r or close:
						continue
					for oq in o.P:
						if absf(float(oq[0]) - m.x) < 9 and absf(float(oq[1]) - m.y) < 9:
							close = true
							break
				if close:
					continue
				var ht := rng.randf_range(.5, .78)
				var grey := Color(.3, .3, .32) if i % 2 == 0 else Color(.24, .245, .26)
				_bar(grey, _g(a.x, a.y, ht / 2 - .1), _g(b.x, b.y, ht / 2 - .1), ht, rng.randf_range(.65, .85))
				_bar(snow, _g(a.x, a.y, ht - .05), _g(b.x, b.y, ht - .05), .1, .75)
				_keep_clear(m.x, m.y, 2.0)
	# sidewalks either side of Main Street through the middle of town
	var walk := SurfaceTool.new()
	walk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var MP: Array = R[1].P
	var mw := float(R[1].w) / 2
	var vn := 0
	for e: float in [-1.0, 1.0]:
		var first := true
		for i in range(1, MP.size() - 1):
			var p := Vector2(MP[i][0], MP[i][1])
			if p.y < 335 or p.y > 540:
				continue
			var dir := (Vector2(MP[i + 1][0], MP[i + 1][1]) - Vector2(MP[i - 1][0], MP[i - 1][1])).normalized()
			var s := Vector2(-dir.y, dir.x) * e
			var a := p + s * (mw + 2.7); var b := p + s * (mw + 4.5)
			if _road_gap(b.x, b.y, 1) < 2.0 or _road_gap(a.x, a.y, 1) < 2.0 or _paved(a.x, a.y) or _paved(b.x, b.y):
				first = true
				continue
			walk.set_normal(Vector3.UP); walk.add_vertex(_g(a.x, a.y, .05))
			walk.set_normal(Vector3.UP); walk.add_vertex(_g(b.x, b.y, .05))
			if not first:
				if e < 0:
					walk.add_index(vn - 2); walk.add_index(vn - 1); walk.add_index(vn); walk.add_index(vn - 1); walk.add_index(vn + 1); walk.add_index(vn)
				else:
					walk.add_index(vn - 2); walk.add_index(vn); walk.add_index(vn - 1); walk.add_index(vn - 1); walk.add_index(vn); walk.add_index(vn + 1)
			first = false
			vn += 2
	var wm := MeshInstance3D.new()
	wm.mesh = walk.commit()
	wm.material_override = _mat(Color(.7, .71, .73))
	add_child(wm)
	var kerb := Color(.5, .51, .53)
	var item := 0
	for e: float in [-1.0, 1.0]:
		var prevk := Vector2.ZERO
		var have := false
		var run2 := 6.0
		for i in range(1, MP.size() - 1):
			var p := Vector2(MP[i][0], MP[i][1])
			if p.y < 335 or p.y > 540:
				have = false
				continue
			var dir := (Vector2(MP[i + 1][0], MP[i + 1][1]) - Vector2(MP[i - 1][0], MP[i - 1][1])).normalized()
			var s := Vector2(-dir.y, dir.x) * e
			var k := p + s * (mw + 2.62)
			if _road_gap(k.x, k.y, 1) < 2.5 or _road_gap(k.x + s.x * 2, k.y + s.y * 2, 1) < 2.5 or _paved(k.x, k.y) or _paved(k.x + s.x * 1.5, k.y + s.y * 1.5):
				have = false
				continue
			if have:
				_bar(kerb, _g(prevk.x, prevk.y, .07), _g(k.x, k.y, .07), .16, .24)
				run2 += k.distance_to(prevk)
			prevk = k
			have = true
			if run2 < 14:
				continue
			run2 = 0.0
			item += 1
			var at := p + s * (mw + 3.9)
			var g := _g(at.x, at.y, .05)
			var ay := atan2(-dir.y, dir.x)
			match item % 5:
				0:
					_put(Color(.3, .2, .12), Vector3(1.7, .07, .45), g + Vector3(0, .45, 0), ay)
					_put(Color(.3, .2, .12), Vector3(1.7, .4, .06), g + Vector3(s.x * .22, .75, s.y * .22), ay)
					_put(Color(.1, .1, .1), Vector3(1.5, .45, .08), g + Vector3(0, .22, 0), ay)
					_block(sheds, Vector3(1.7, .9, .5), g + Vector3(0, .45, 0), ay)
				1:
					_put(Color(.1, .2, .14), Vector3(.5, .85, .5), g + Vector3(0, .42, 0), ay)
					_put(Color(.06, .1, .08), Vector3(.56, .08, .56), g + Vector3(0, .88, 0), ay)
					_block(sheds, Vector3(.5, .9, .5), g + Vector3(0, .45, 0), ay)
				2:
					_put(Color(.6, .1, .08), Vector3(.22, .55, .22), g + Vector3(0, .27, 0), ay)
					_put(Color(.6, .1, .08), Vector3(.4, .12, .12), g + Vector3(0, .38, 0), ay)
					_put(Color(.7, .7, .7), Vector3(.26, .08, .26), g + Vector3(0, .58, 0), ay)
				3:
					_put(Color(.12, .2, .45) if item % 2 == 0 else Color(.5, .1, .08), Vector3(.45, 1.0, .4), g + Vector3(0, .5, 0), ay)
					_put(Color(.8, .8, .75), Vector3(.35, .3, .02), g + Vector3(-s.x * .21, .7, -s.y * .21), ay + PI / 2)
					_block(sheds, Vector3(.45, 1.0, .4), g + Vector3(0, .5, 0), ay)
				4:
					_put(Color(.1, .17, .4), Vector3(.55, .85, .5), g + Vector3(0, .75, 0), ay)
					_put(Color(.08, .13, .3), Vector3(.5, .3, .45), g + Vector3(0, .15, 0), ay)
					_block(sheds, Vector3(.55, 1.2, .5), g + Vector3(0, .6, 0), ay)
	# the blinking yellow light over Main and Academy
	var J := Vector2(R[10].P[0][0], R[10].P[0][1])
	var ja := _g(J.x - 7.5, J.y - 7.0, 0); var jb := _g(J.x + 7.5, J.y + 7.0, 0)
	for jp: Vector3 in [ja, jb]:
		_put(wood, Vector3(.26, 7.6, .26), jp + Vector3(0, 3.8, 0))
	_bar(wire, ja + Vector3(0, 7.3, 0), jb + Vector3(0, 7.3, 0), .04)
	var sig := Node3D.new()
	sig.position = (ja + jb) / 2 + Vector3(0, 6.55, 0)
	add_child(sig)
	_box(sig, Vector3(.42, 1.1, .42), Vector3.ZERO, Color(.55, .45, .1))
	_box(sig, Vector3(.04, .5, .04), Vector3(0, .75, 0), Color(.1, .1, .1))
	blink_mat = _mat(Color(1, .7, .1), 4.0)
	for q in 4:
		var lens := _box(sig, Vector3(.26, .26, .05), Vector3(sin(q * PI / 2) * .22, .1, cos(q * PI / 2) * .22), Color.WHITE)
		lens.rotation.y = q * PI / 2
		lens.material_override = blink_mat
	blink_light = OmniLight3D.new()
	blink_light.light_color = Color(1, .7, .2)
	blink_light.omni_range = 16.0
	blink_light.position = Vector3(0, -.6, 0)
	sig.add_child(blink_light)
	_bare_flush()
	# draw every box of one colour in a map square as a single batch
	var cube := BoxMesh.new()
	var total := 0
	for key: String in bat:
		var L: Array = bat[key]
		var part := key.split("|")
		var centre := Vector3((int(part[1]) + .5) * 120.0, 0, (int(part[2]) + .5) * 120.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = L.size()
		for i in L.size():
			var t: Transform3D = L[i]
			t.origin -= centre
			mm.set_instance_transform(i, t)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat(Color(part[0]), 2.5 if part.size() > 3 else 0.0)
		mi.position = centre
		mi.visibility_range_end = 190
		add_child(mi)
		total += L.size()
	print("yard pieces ", total, " in ", bat.size(), " batches, driveway cars ", drivecars)

# ---------- parked cars ----------
# PS1-style cars: model, length in metres, turn, paint jobs (one is picked per car)
const CAR := [["car", 4.4, PI / 2, ["car_snow_red", "car_snow", "car_snow_blue", "car_snow_gray", "car_snowcovered_gray"]],
	["car2", 4.7, PI / 2, ["car2", "car2_black", "car2_red"]],
	["car4", 4.6, PI / 2, ["car4", "car4_grey", "car4_lightgrey"]],
	["car3", 4.0, PI / 2, ["car3", "car3_red"]],
	["car5", 5.1, PI / 2, ["car5", "car5_green", "car5_grey"]],
	["car5_police", 5.1, PI / 2, ["car5_police"]],
	["car8", 4.9, PI / 2, ["car8_grey", "car8"]]]
var car_mats := {}

func _psx_car(k: Array, pick: int) -> Node3D:
	var skins: Array = k[3]
	var skin: String = skins[pick % skins.size()]
	if not car_mats.has(skin):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/psx/cars/%s.png" % skin)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = .7
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		car_mats[skin] = m
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/psx/cars/%s.obj" % k[0])
	mi.material_override = car_mats[skin]
	var n := Node3D.new()
	n.add_child(mi)
	return n
var paints := {}

func _cars() -> void:
	var i := 0
	for c in M.parked:
		var k: Array = CAR[(i * 3 + 1) % 5]
		var pick := i * 7 + 3
		if c.size() > 4:
			k = CAR[int(c[4])]     # a particular car, such as the cruiser
			pick = 0
		elif i % 6 == 0:
			k = CAR[6]             # the odd van
		i += 1
		var n: Node3D = _psx_car(k, pick)
		var holder := CharacterBody3D.new()
		holder.add_child(n)
		add_child(holder)
		var bb := AABB(); var first := true
		var ms := n.find_children("*", "MeshInstance3D", true, false)
		for m: MeshInstance3D in ms:
			var b: AABB = m.global_transform * m.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		var s: float = k[1] / max(bb.size.x, bb.size.z)
		n.scale *= s
		n.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * s
		var turn := Node3D.new()
		holder.remove_child(n)
		turn.add_child(n)
		turn.rotation.y = k[2]
		var vis := Node3D.new()      # everything you see; it leans with the ground, the body that collides stays level
		holder.add_child(vis)
		vis.add_child(turn)
		var x := float(c[0]); var z := float(c[1])
		holder.position = Vector3(x, hgt(x, z) + .05, z)
		holder.rotation.y = float(c[2])
		var col := Color(String(c[3]))
		for m: MeshInstance3D in ms:
			m.visibility_range_end = 170
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(k[1] - .3, 1.2, 1.8)
		cs.shape = bs
		cs.position.y = .62      # the bottom of the box is the bottom of the tyres
		holder.add_child(cs)
		# headlights, off until someone drives it
		var lamps := Node3D.new()
		for side in [-.6, .6]:
			var hl := SpotLight3D.new()
			hl.position = Vector3(k[1] / 2 - .1, .7, side)
			hl.rotation = Vector3(-.08, -PI / 2, 0)
			hl.spot_range = 38
			hl.spot_angle = 24
			hl.light_energy = 5
			hl.light_color = Color(1, .93, .75)
			lamps.add_child(hl)
		lamps.visible = false
		vis.add_child(lamps)
		# the driver's door: its panels hang on a hinge at the front edge
		var inv := holder.global_transform.affine_inverse()
		var db := AABB(); var dfirst := true
		var dparts: Array = []
		for m: MeshInstance3D in ms:
			var nm := String(m.name).to_lower()
			if nm.contains("door") and nm.contains("_fl") and not nm.contains("trunk"):
				var b2: AABB = inv * m.global_transform * m.get_aabb()
				db = b2 if dfirst else db.merge(b2)
				dfirst = false
				dparts.append(m)
		var side := -1.0
		var hinge: Node3D = null
		var dc := Vector3(.2, .7, -.8)
		if not dparts.is_empty():
			dc = db.get_center()
			side = 1.0 if dc.z > 0 else -1.0
			hinge = Node3D.new()
			vis.add_child(hinge)
			hinge.position = Vector3(db.end.x, db.position.y, dc.z)
			for m: MeshInstance3D in dparts:
				var gt := m.global_transform
				m.get_parent().remove_child(m)
				hinge.add_child(m)
				m.global_transform = gt
		var car := {"body": holder, "speed": 0.0, "lamps": lamps, "len": k[1], "vis": vis, "hinge": hinge, "side": side, "open": 0.0, "steer": 0.0,
			"dpt": Vector3(dc.x - .25, 0, dc.z + side * 1.0), "seat": Vector3(dc.x - .3, -.1, dc.z - side * .42)}
		_lean(car, 1.0)
		cars.append(car)

var cars: Array = []
var drv: Dictionary = {}   # the car you are driving, or empty

func _near_car() -> Dictionary:
	for c in cars:
		if c.body.position.distance_to(player.position) < c.len / 2 + 1.3:
			return c
	return {}

# where the driver's door of a car is, out in the world
func _door_at(c: Dictionary) -> Vector3:
	return c.body.global_transform * (c.dpt as Vector3)

# set the car on the slope it stands on
func _lean(c: Dictionary, k: float, roll := 0.0) -> void:
	var b: Node3D = c.body
	var f := b.global_transform.basis.x; var r := b.global_transform.basis.z
	var p := b.global_position
	var L: float = float(c.len) * .35
	var pitch_a := atan2(hgt(p.x + f.x * L, p.z + f.z * L) - hgt(p.x - f.x * L, p.z - f.z * L), L * 2)
	var roll_a := -atan2(hgt(p.x + r.x * .8, p.z + r.z * .8) - hgt(p.x - r.x * .8, p.z - r.z * .8), 1.6)
	var v: Node3D = c.vis
	v.rotation.z = lerp_angle(v.rotation.z, clamp(pitch_a, -.35, .35), k)
	v.rotation.x = lerp_angle(v.rotation.x, clamp(roll_a, -.3, .3) + roll, k)
	# the tar and the lots lie a little above the ground the car collides with
	v.position.y = lerp(v.position.y, .09 if _road_gap(p.x, p.z) < .4 or _paved(p.x, p.z) else 0.0, k)

# getting in and out is one movement: the door swings, you fold down into the seat, the door shuts, the camera eases back
var board: Dictionary = {}
func _seat_xf(c: Dictionary) -> Transform3D:
	var v: Node3D = c.vis
	return Transform3D(v.global_transform.basis.orthonormalized() * Basis(Vector3.UP, PI / 2), v.global_transform * (c.seat as Vector3))

func _board_start(c: Dictionary, out: bool) -> void:
	board = {"c": c, "t": 0.0, "out": out, "a": me.global_transform, "sat": false, "done": false}
	prompt.text = ""
	speech.text = ""
	player.velocity = Vector3.ZERO
	player.get_child(0).disabled = true
	if out:
		c.speed = 0.0

func _boarding(dt: float) -> void:
	var c: Dictionary = board.c
	board.t += dt
	var t: float = board.t
	var out: bool = board.out
	# the door: open by .45 s, held, shut again from 1.15 s
	c.open = move_toward(c.open, 1.0 if t < 1.15 else 0.0, dt * 2.4)
	if c.hinge:
		(c.hinge as Node3D).rotation.y = float(c.side) * 1.15 * smoothstep(0.0, 1.0, c.open)
	var door := _door_at(c)
	var k: float = smoothstep(.3, 1.1, t)
	var a: Transform3D = board.a
	if not out:
		var b := _seat_xf(c)
		var x := a.interpolate_with(b, k)
		x.origin.y += sin(k * PI) * .12          # a small step up and in
		me.global_transform = x
		if t > .45 and not board.sat:
			board.sat = true
			me.get_meta("ap").play("m/sit", .5)
		if t >= 1.1 and not board.done:
			board.done = true
			_get_in(c)
	else:
		var away: Vector3 = door - c.body.global_position
		away.y = 0
		var stand := Transform3D(Basis(Vector3.UP, atan2(away.x, away.z)), Vector3(door.x, hgt(door.x, door.z) + .03, door.z))
		if not board.done:
			var x := a.interpolate_with(stand, k)
			x.origin.y += sin(k * PI) * .1
			me.global_transform = x
		if t > .5 and not board.sat:
			board.sat = true
			me.get_meta("ap").play("m/idle", .45)
		if t >= 1.1 and not board.done:
			board.done = true
			player.position = stand.origin + Vector3(0, .05, 0)
			player.velocity = Vector3.ZERO
			me.transform = Transform3D.IDENTITY
			facing = atan2(away.x, away.z)
			me.rotation.y = facing
			player.get_child(0).disabled = false
			c.lamps.visible = false
			drv = {}
	arm.spring_length = lerp(arm.spring_length, 3.3 if out else 6.5, dt * 2.5)
	pivot.position = pivot.position.lerp((me.global_position if out else c.body.position) + Vector3(0, 1.7 if not out else 1.5, 0), dt * 5)
	pivot.rotation = Vector3(pitch, yaw, 0)
	if t > 1.7:
		c.open = 0.0
		if c.hinge:
			(c.hinge as Node3D).rotation.y = 0.0
		arm.spring_length = 3.3 if out else 6.5
		board = {}

func _get_in(c: Dictionary) -> void:
	drv = c
	if not c.has("fuel"):
		c["fuel"] = 55.0
	last_car = c
	c.lamps.visible = true
	player.get_child(0).disabled = true
	me.get_meta("ap").play("m/sit", .3)
	me.global_transform = _seat_xf(c)
	arm.add_excluded_object(c.body.get_rid())
	if board.is_empty():
		arm.spring_length = 6.5
	speech.text = "W S  gas, brake     A D  steer     Space  handbrake     E  get out"

func _get_out() -> void:
	if absf(drv.speed) > 2.0:
		speech.text = "Stop the car first."
		return
	_board_start(drv, true)

func _drive(dt: float) -> void:
	var b: CharacterBody3D = drv.body
	var gas := (1.0 if Input.is_physical_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_S) else 0.0)
	var steer := (1.0 if Input.is_physical_key_pressed(KEY_A) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_D) else 0.0)
	var sp: float = drv.speed
	if float(drv.fuel) <= 0.0:
		gas = 0.0
		if speech.text == "" or speech.text.begins_with("W S"):
			speech.text = "Out of gas."
	if gas != 0 and signf(gas) != signf(sp) and absf(sp) > .5:
		sp = move_toward(sp, 0, 14 * dt)       # braking
	else:
		sp += gas * (5.5 if gas > 0 else 3.5) * dt
	sp = move_toward(sp, 0, (9.0 if Input.is_physical_key_pressed(KEY_SPACE) else .6 + absf(sp) * .05) * dt)
	sp = clamp(sp, -6.0, 21.0)
	# the wheel turns over a moment, and bites less the faster you go
	drv.steer = move_toward(float(drv.steer), steer, dt * (3.0 if steer != 0 else 5.0))
	b.rotation.y += float(drv.steer) * clamp(sp / 5.0, -1.0, 1.0) * (1.45 / (1.0 + absf(sp) * .04)) * dt
	# deep snow off the road drags at the car
	if _road_gap(b.position.x, b.position.z) > 1.0 and not _paved(b.position.x, b.position.z) and absf(sp) > 9.0:
		sp = move_toward(sp, 9.0 * signf(sp), 9.0 * dt)
	_lean(drv, dt * 6.0, -float(drv.steer) * clamp(sp / 20.0, -1.0, 1.0) * .05)   # with a little body roll in the turns

	var fwd := b.global_transform.basis.x
	b.velocity = fwd * sp + Vector3(0, b.velocity.y - 14 * dt, 0)
	b.move_and_slide()
	var real := Vector3(b.get_real_velocity().x, 0, b.get_real_velocity().z).dot(fwd)
	if absf(real) < absf(sp) - 1.5:
		sp = real                              # ran into something
	drv.speed = sp
	drv.fuel = max(0.0, float(drv.fuel) - absf(sp) * dt * .017)
	for f in foes:
		if f.hp > 0 and absf(sp) > 4 and f.body.position.distance_to(b.position) < drv.len / 2 + .5:
			_hurt(f, 99)
			sp *= .6
			speech.text = "It goes under without a sound."
	player.position = b.position
	if board.is_empty() or not board.out:
		me.global_transform = _seat_xf(drv)     # you, sat behind the wheel
	if board.is_empty():
		pivot.position = b.position + Vector3(0, 1.7, 0)
	if absf(sp) > 2:
		yaw = lerp_angle(yaw, atan2(fwd.x, fwd.z) + PI, dt * 2.2)
	pivot.rotation = Vector3(pitch, yaw, 0)
	flakes.global_position = b.global_position + Vector3(0, 11, 0)
	vitals.text = "Health %d      %d mph      Gas %d%%" % [int(hp), int(absf(sp) * 2.24), int(drv.fuel)]
	prompt.text = ""

# the board at the edge of town: dark paint, worn gold lettering, two gooseneck lamps leaning over it
func _welcome(road: int, from_end: bool, right := true) -> void:
	var P: Array = []
	for r in M.roads:
		if int(r.i) == road:
			P = r.P
	if P.size() < 40:
		return
	var k: int = P.size() - 15 if from_end else 14
	var k2: int = k - 3 if from_end else k + 3
	var at := Vector2(P[k][0], P[k][1])
	var d := (Vector2(P[k2][0], P[k2][1]) - at).normalized()     # the way you are driving as you come in
	var side := Vector2(-d.y, d.x) * (1.0 if right else -1.0)
	var pos := at + side * 8.5
	var root := Node3D.new()
	root.position = Vector3(pos.x, hgt(pos.x, pos.y) - .1, pos.y)
	var face := (-d - side * .3).normalized()                # turned a little toward the road
	root.rotation.y = atan2(face.x, face.y)
	add_child(root)
	_keep_clear(pos.x, pos.y, 5.0)
	for px: float in [-1.9, 1.9]:
		_box(root, Vector3(.24, 2.4, .24), Vector3(px, 1.1, -.05), Color(.1, .09, .08))
	_box(root, Vector3(5.6, 2.9, .14), Vector3(0, 3.05, 0), Color(.17, .18, .17))      # the frame
	_box(root, Vector3(5.3, 2.6, .2), Vector3(0, 3.05, .02), Color(.07, .09, .095))    # the board
	_box(root, Vector3(5.7, .12, .34), Vector3(0, 4.55, 0), Color(.86, .88, .92))      # snow along the top
	var gold := Color(.74, .64, .4)
	_text(root, "Welcome to", Vector3(0, 3.72, .14), 118, gold, ["Georgia", "Times New Roman"])
	_text(root, "Monmouth", Vector3(0, 2.86, .14), 212, gold, ["Georgia", "Times New Roman"])
	_text(root, "MAINE  ·  INCORPORATED 1792", Vector3(0, 2.02, .14), 44, gold.darkened(.25), ["Georgia", "Times New Roman"])
	for px: float in [-1.45, 1.45]:
		_box(root, Vector3(.05, .5, .05), Vector3(px, 4.7, 0), Color(.05, .05, .05))
		_box(root, Vector3(.05, .05, .75), Vector3(px, 4.95, .36), Color(.05, .05, .05))
		_box(root, Vector3(.34, .12, .34), Vector3(px, 4.9, .78), Color(.06, .07, .07))
		_box(root, Vector3(.2, .04, .2), Vector3(px, 4.83, .78), Color(1, .9, .65), 3.0)
		_lamp(root.to_global(Vector3(px, 4.6, .8)), Color(1, .86, .6), 1.6, 5.5, false)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.2, 4.4, .4)
	cs.shape = bs
	cs.position.y = 2.2
	body.add_child(cs)
	root.add_child(body)

# ---------- trees and street lights ----------
var taken := {}  # 4 m cells where nothing may be planted

func _keep_clear(x: float, z: float, r: float) -> void:
	# a round patch, not a square: only the 4 m squares whose middle is inside it
	var n := int(ceil(r / 4.0))
	var cx := int(floor(x / 4.0)); var cz := int(floor(z / 4.0))
	taken[Vector2i(cx, cz)] = true
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			if Vector2((cx + a) * 4.0 + 2.0 - x, (cz + b) * 4.0 + 2.0 - z).length() <= r + .8:
				taken[Vector2i(cx + a, cz + b)] = true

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
		_keep_clear(h[1], h[2], max(float(h[4]), float(h[5])) / 2 + 3.5)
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
			var px := x + rng.randf_range(-2.5, 2.5)
			var pz := z + rng.randf_range(-3, 3)
			var roll := rng.randf()
			var kroll := rng.randf()
			var ht := .62 + .9 * pow(rng.randf(), 1.6)      # mostly middling, a few giants
			var tilt := rng.randf_range(-.05, .05)
			var turn := rng.randf() * TAU
			x += 5.5
			var wi := int(clamp((pz - z0) / G, 0, nz - 1)) * nx + int(clamp((px - x0) / G, 0, nx - 1))
			if float(W[wi]) < 6.0 or _on_walk(px, pz) or taken.has(Vector2i(int(floor(px / 4.0)), int(floor(pz / 4.0)))):
				continue
			var d := noise.get_noise_2d(px, pz)
			if roll > clamp(.5 + d * 1.6, .4, .92):
				continue
			var k := 0 if kroll < .58 else (1 if kroll < .9 else 2)
			var h: float = [12.0, 8.0, 10.0][k] * ht
			var key := Vector3i(int(floor(px / CH)), int(floor(pz / CH)), k)
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt)).scaled(Vector3.ONE * h), Vector3(px, hgt(px, pz) - .15, pz)))
			count += 1
		z += 5.5
	for et in extra_trees:
		var ek := Vector3i(int(floor(float(et[0]) / CH)), int(floor(float(et[1]) / CH)), int(et[2]))
		if not cells.has(ek):
			cells[ek] = []
		cells[ek].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * float(et[3])), Vector3(et[0], hgt(et[0], et[1]) - .1, et[1])))
		count += 1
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
			mi.visibility_range_end = 235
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
			l.distance_fade_enabled = true
			l.distance_fade_begin = 160
			l.distance_fade_length = 40
			l.distance_fade_shadow = 45
			l.position = Vector3(at.x - s.x * 2.2, y + 8.1, at.y - s.y * 2.2)
			l.rotation_degrees = Vector3(-90, 0, 0)
			add_child(l)
			lit += 1
	print("street lights ", lit)

# ---------- sky, weather ----------
const DUSK := Color(.2, .235, .32)   # late afternoon in December, the light going blue
var env: Environment
var sun: DirectionalLight3D
var grain_mat: ShaderMaterial
var indoor := 0.0
# under a roof the picture changes: no fog, little grey daylight, colour comes back, the lamps do the work
func _process(dt: float) -> void:
	if prompt_bg:
		_boxes()
	if env == null or cam == null:
		return
	var from: Vector3 = cam.global_position if shooting or player == null else player.global_position + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 6, 0))
	var roofed := from.y < -40.0 or not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	indoor = move_toward(indoor, 1.0 if roofed else 0.0, dt * (30.0 if shooting else 1.6))
	var k := indoor
	var d := _daylight()      # 0 night, .25 dusk, 1 overcast day
	var sky: Color = Color(.035, .045, .08).lerp(DUSK, min(1.0, d * 4)) if d < .25 else DUSK.lerp(Color(.6, .64, .7), (d - .25) / .75)
	env.background_color = sky
	env.background_energy_multiplier = lerp(.02, .16, d * 4) if d < .25 else lerp(.16, .8, (d - .25) / .75)
	env.fog_light_color = sky
	env.fog_density = lerp(lerp(.03, .02, d), .006, k)
	env.ambient_light_energy = lerp(lerp(.3, .85, d) if d > .25 else lerp(.3, .5, d * 4), .32, k)
	env.ambient_light_color = Color(.4, .48, .72).lerp(Color(.8, .84, .9), d).lerp(Color(.62, .5, .42), k)
	sun.light_color = Color(.55, .65, .9).lerp(Color(.95, .95, 1.0), d)
	env.adjustment_saturation = lerp(.78, 1.0, k)
	env.adjustment_contrast = lerp(1.08, 1.16, k)
	env.glow_intensity = lerp(.25, .5, k)
	sun.light_energy = lerp(lerp(.06, .55, d) if d > .25 else lerp(.06, .16, d * 4), .05, k)
	if grain_mat:
		grain_mat.set_shader_parameter("amt", lerp(1.0, .45, k))
	if flakes:
		flakes.emitting = k < .5

func _sky() -> void:
	var en := Environment.new()
	# a photographed overcast sky (Poly Haven, CC0); the fog only partly covers it
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://assets/sky/overcast.hdr")
	var sk := Sky.new()
	sk.sky_material = pan
	en.sky = sk
	en.background_mode = Environment.BG_SKY
	en.fog_sky_affect = .55
	en.background_color = DUSK
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(.46, .54, .74)
	en.ambient_light_energy = .5
	en.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	en.tonemap_exposure = .9
	en.glow_enabled = true
	en.glow_intensity = .25
	en.glow_bloom = .08
	en.fog_enabled = true
	# thick snow fog: you see about a block, the rest of town is out there somewhere
	en.fog_light_color = DUSK
	en.fog_density = .03
	en.adjustment_enabled = true
	en.adjustment_saturation = .78
	en.adjustment_contrast = 1.08
	env = en
	var we := WorldEnvironment.new()
	we.environment = en
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 140, 0)
	moon.light_color = Color(.55, .65, .9)   # the last blue light behind the overcast
	moon.light_energy = .16
	moon.shadow_opacity = .45
	moon.shadow_blur = 2.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 90
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(moon)
	sun = moon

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
	q.size = Vector2(.045, .045)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_color = Color(.96, .96, .97, .9)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm
	flakes.draw_pass_1 = q
	add_child(flakes)

# ---------- people ----------
const PEOPLE := "res://assets/people/"
var anims := {}
var skins := {}
var pace := {}

func _load_anims() -> void:
	var files := {"walk": "m_walk_neutral", "run": "m_run_neutral", "idle": "m_idle_neutral_01", "sit": "m_sit_table_idle_neutral_01", "talk": "m_gestic_talk_neutral_01"}
	for key in files:
		var k := [key, files[key]]
		var sc: Node = load(PEOPLE + "anim/%s.fbx" % k[1]).instantiate()
		var an: Animation = sc.get_node("AnimationPlayer").get_animation("Take 001").duplicate()
		an.loop_mode = Animation.LOOP_LINEAR
		for i in range(an.get_track_count() - 1, -1, -1):
			if not String(an.track_get_path(i)).begins_with("Skeleton3D:"):
				an.remove_track(i)
		# the clips walk forward; hold the hips in place and remember the natural speed
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)) == "Skeleton3D:Bip01":
				var n := an.track_get_key_count(i)
				var far: Vector3 = an.track_get_key_value(i, n - 1)
				pace[k[0]] = max(far.z / an.length, .01)
				for j in n:
					var v: Vector3 = an.track_get_key_value(i, j)
					an.track_set_key_value(i, j, Vector3(v.x, v.y, 0))
		anims[k[0]] = an
		sc.free()

func _skin(part: String, tint: Color, who := "m07") -> StandardMaterial3D:
	var key := who + part + tint.to_html()
	if skins.has(key):
		return skins[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(PEOPLE + ("m07/m013_%s_color.png" % part if who == "m07" else "%s/%s.png" % [who, part]))
	m.albedo_color = tint
	m.roughness = .85
	if part == "opacity":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = .4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		if who == "m07":
			m.normal_enabled = true
			m.normal_texture = load(PEOPLE + "m07/m013_%s_normal.png" % part)
	skins[key] = m
	return m

func _person(coat: Color, who := "m07") -> Node3D:
	var n: Node3D = load(PEOPLE + "%s/%s.fbx" % [who, who]).instantiate()
	var mesh: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.set_surface_override_material(0, _skin("body", coat, who))
	mesh.set_surface_override_material(1, _skin("head", Color.WHITE, who))
	mesh.set_surface_override_material(2, _skin("opacity", Color.WHITE, who))
	var ap: AnimationPlayer = n.get_node("AnimationPlayer")
	var lib := AnimationLibrary.new()
	for k in anims:
		lib.add_animation(k, anims[k])
	ap.add_animation_library("m", lib)
	ap.play("m/idle")
	n.set_meta("ap", ap)
	return n

var folk: Array = []   # [node, name, lines, next line]
var talking := -1
var prompt: Label
var speech: Label

const SAY := ["The mill's been quiet since Thursday. Quiet like it's listening.", "I knew your face once. I'm almost sure.", "I walk so that I know which way I'm facing.", "Don't stop under the lamps that flicker. Those aren't flickering, they're blinking.", "You have a kind face. Keep it.", "I had a dream it was the fair, and nobody could find their way off the midway.", "I'd offer you a cigarette, but I'm down to the one I don't smoke.", "They lit the tree at Cumston Hall early this year. So there'd be something to walk towards.", "From the top of the hill on 202 you can see over the fog. There's nothing over it.", "Ice went out on Cochnewagon in April. It's back. It came back too fast.", "You can't get there from here. Not anymore.", "Ayuh. Cold."]
var walkers: Array = []

func _npc(nm: String, x: float, z: float, ry: float, coat: Color, lines: Array, who := "m07") -> Array:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = .3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = .85
	body.add_child(cs)
	body.add_child(_person(coat, who))
	body.position = Vector3(x, hgt(x, z), z)
	body.rotation.y = ry
	add_child(body)
	var f := [body, nm, lines, 0]
	folk.append(f)
	return f

# a spot beside Main Street at this far south, so many metres east of its middle
func _side(z: float, off: float) -> Vector2:
	var P: Array = M.roads[1].P
	var bi := 1
	for i in range(1, P.size() - 1):
		if absf(float(P[i][1]) - z) < absf(float(P[bi][1]) - z):
			bi = i
	var d := (Vector2(P[bi + 1][0], P[bi + 1][1]) - Vector2(P[bi - 1][0], P[bi - 1][1])).normalized()
	var n := Vector2(-d.y, d.x)
	if n.x < 0:
		n = -n
	return Vector2(P[bi][0], P[bi][1]) + n * off

# somebody sitting down: on a stool or a booth bench
func _seat(f: Array, pos: Vector3, ry: float) -> void:
	f[0].position = pos
	f[0].rotation.y = ry
	f[0].set_meta("seated", true)
	f[0].get_child(1).get_meta("ap").play("m/sit")

# Leone's is open and it has its regulars
func _leones_people() -> void:
	var at: Array = M.marks.leones
	var lx := float(at[0]); var lz := float(at[1])
	var fl := hgt(lx, lz) + .1
	var dot := _npc("Dot, behind the counter", 0, 0, PI / 2, Color(.9, .88, .85), ["More coffee? You've had four. You said thank you each time like it was the first.", "You came in out of the snow about an hour ago. Didn't give a name. Dog walked in right behind you like she owned the place.", "Leone's been dead since '81. I just never changed the sign. Folks would get lost.", "You paid already. Twenty dollar bill, crisp. Don't see many crisp ones this time of year."], "f09")
	dot[0].position = Vector3(lx - 12.5, fl, lz + .3)
	dot[0].set_meta("conv", "dot")
	var old := _npc("Old man at the counter", 0, 0, 0, Color(.8, .78, .74), ["Ayuh.", "Snow like this in '52. Lost two men off the ice at Cochnewagon. Found one.", "You've got your father's walk. Whoever he was.", "Don't go up Academy Road after the light quits blinking. That's all I'll say."], "m03")
	_seat(old, Vector3(lx - 10.62, fl + .34, lz - 2.42), -PI / 2)
	var plow := _npc("Plow driver in the booth", 0, 0, 0, Color(.85, .82, .78), ["Been out since four. Road's shut at 202 both ways. Nobody's leaving town tonight, bub.", "I plowed Main twice. Second time there were footprints down the middle. Bare feet.", "Tex Tech's running third shift. I didn't think they had a third shift."], "m05")
	_seat(plow, Vector3(lx - 3.28, fl - .02, lz - 4.56), 0.0)
	var wife := _npc("Woman by the window", 0, 0, 0, Color(.85, .82, .8), ["I'm waiting on my husband. He went out to warm up the car.", "What time is it? No, don't tell me.", "That's a good dog. She keeps looking at the door."], "f04")
	_seat(wife, Vector3(lx - 9.62, fl - .02, lz - 6.12), PI)
	# your place at the counter: a hot dog going cold, coffee, the check
	var c := Node3D.new()
	c.position = Vector3(lx - 11.35, fl + .98, lz + .85)
	add_child(c)
	_box(c, Vector3(.26, .02, .26), Vector3(0, 0, 0), Color(.9, .9, .86))
	_box(c, Vector3(.07, .05, .2), Vector3(0, .035, 0), Color(.82, .66, .4))
	_box(c, Vector3(.035, .04, .22), Vector3(0, .06, 0), Color(.6, .22, .16))
	_box(c, Vector3(.012, .01, .2), Vector3(0, .083, 0), Color(.85, .7, .1))
	_box(c, Vector3(.09, .1, .09), Vector3(.03, .05, .3), Color(.88, .88, .84))
	_box(c, Vector3(.07, .01, .07), Vector3(.03, .1, .3), Color(.16, .09, .05))
	_box(c, Vector3(.1, .004, .16), Vector3(.02, .002, -.28), Color(.8, .86, .78))
	_lamp(c.position + Vector3(0, .9, 0), Color(1, .8, .55), .5, 2.5, false)

func _people() -> void:
	var mk: Dictionary = M.marks
	var chief := _npc("Chief Annese", 0, 0, 0.0, Color(.62, .5, .38), ["Nineteen years in this job and December still surprises me.", "Stay off the ice after dark.", "If you see anybody about at night you don't know, you tell me first."])
	chief[0].position = Vector3(float(mk.police[0]) - 2.4, DEEP, float(mk.police[1]) + .5)
	_hat(chief[0])
	chief[0].set_meta("conv", "chief")
	var clerk := _npc("Kwik Shop clerk", 0, 0, -PI / 2, Color(.75, .4, .35), ["Coffee's fresh. Made it an hour ago.", "Italians are by the door.", "Plow's been by twice and you'd never know it."])
	clerk[0].position = Vector3(float(mk.kwik.x) + 4.6, DEEP, float(mk.kwik.z) + 1.5)
	clerk[0].set_meta("conv", "kwik")
	_leones_people()
	_npc("Town clerk", _side(mk.townoff[1], 7.8).x, float(mk.townoff[1]), -PI / 2, Color(.7, .6, .6), ["Office is closed till Monday. I only came by for the heat bill.", "Every deed in this town is in that building. Births, too. You could look yourself up, if you had a name to give me.", "Somebody paid the taxes on the old Academy Road place in cash. Left it in the night box. No note."])
	_npc("Girl from the bakery", _side(float(mk.bakery[1]) + 1, 7.8).x, float(mk.bakery[1]) + 1, -PI / 2, Color(.88, .86, .84), ["We're out of everything but molasses doughnuts. They're the best ones anyway.", "The Theater's dark till summer. You can hear the piano some nights, though.", "You were in Leone's all afternoon. People noticed."], "f07")
	# people out walking along the edge of Main Street and Academy Road
	var coats := [Color(.8, .5, .4), Color(.5, .7, .5), Color(.8, .8, .6), Color(.6, .5, .8), Color(.9, .6, .7), Color(.5, .6, .6), Color(.75, .65, .5), Color(.6, .6, .7), Color(.7, .5, .5), Color(.5, .55, .45), Color(.65, .6, .55), Color(.55, .5, .6)]
	var k := 0
	for spec in [[1, 7.6, .50], [1, -7.6, .58], [1, 7.6, .66], [1, -7.6, .44], [1, 7.6, .4], [1, -7.6, .52], [10, 6.0, .2], [10, -6.0, .5], [3, 6.0, .08], [9, 6.0, .1], [13, 6.0, .3], [11, -6.0, .3]]:
		var P: Array = []
		for r in M.roads:
			if int(r.i) == spec[0]:
				P = r.P
		var pts := PackedVector2Array()
		var c := int(P.size() * spec[2])
		for i in range(max(1, c - 22), min(P.size() - 1, c + 22)):
			var d := (Vector2(P[i + 1][0], P[i + 1][1]) - Vector2(P[i - 1][0], P[i - 1][1])).normalized()
			pts.append(Vector2(P[i][0], P[i][1]) + Vector2(-d.y, d.x) * spec[1])
		var lines := [SAY[(k * 5) % SAY.size()], SAY[(k * 5 + 3) % SAY.size()], SAY[(k * 5 + 7) % SAY.size()]]
		var f := _npc(["Man from the mill", "Neighbor", "Plow driver", "Stranger", "Man walking", "Churchgoer", "Night-shift man", "Mill hand", "Teacher", "Ice fisherman", "Selectman", "Paper boy's father"][k], pts[0].x, pts[0].y, 0, coats[k] if k % 6 == 0 else Color(.86, .84, .82), lines, ["m07", "m05", "f04", "m03", "f07", "f09"][k % 6])
		walkers.append({"f": f, "pts": pts, "at": float(k % 3) * 6.0, "dir": 1.0 if k % 2 == 0 else -1.0, "wait": 0.0, "sp": 1.05 + .12 * (k % 4), "next": 14.0 + k * 3.0})
		k += 1

func _walkers(dt: float) -> void:
	for wk in walkers:
		var body: Node3D = wk.f[0]
		var ap: AnimationPlayer = body.get_child(1).get_meta("ap")
		if body.position.distance_to(player.position) > 90:
			continue
		if body.position.distance_to(player.position) < 2.4 and drv.is_empty():
			if ap.current_animation == "m/walk":
				ap.speed_scale = 1.0
				ap.play("m/idle", .3)
			continue
		var pts: PackedVector2Array = wk.pts
		# the round: walk the block, stop now and then to look about, wait at each end, turn back
		wk.next -= dt
		if wk.next <= 0:
			wk.wait = 3.0 + fmod(wk.at * 7.0, 4.0)
			wk.next = 18.0 + fmod(wk.at * 13.0, 20.0)
		if wk.wait > 0:
			wk.wait -= dt
			if ap.current_animation == "m/walk":
				ap.speed_scale = 1.0
				ap.play("m/idle", .3)
			continue
		wk.at += wk.dir * wk.sp * dt / 2.3    # points are about 2.3 m apart
		if wk.at >= pts.size() - 1.01 or wk.at <= 0:
			wk.dir = -wk.dir
			wk.at = clamp(wk.at, 0.0, pts.size() - 1.01)
			wk.wait = 5.0 + fmod(wk.sp * 37.0, 5.0)
		var i := int(wk.at)
		var p := pts[i].lerp(pts[i + 1], wk.at - i)
		var d: Vector2 = (pts[i + 1] - pts[i]) * wk.dir
		body.position = Vector3(p.x, hgt(p.x, p.y), p.y)
		body.rotation.y = atan2(d.x, d.y)
		if ap.current_animation != "m/walk":
			ap.play("m/walk", .3)
			ap.speed_scale = wk.sp / pace.walk

const U := .67   # the screen is 854 wide now, not 1280

func _frame(pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(.035, .04, .055, .9)
	sb.border_color = Color(.74, .64, .4, .9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0, 0, 0, .5)
	sb.shadow_size = 6
	return sb

# a label inside a framed box that shows only while it has something to say, and is only as big as the words
func _boxed(layer: Node, px: int, col: Color, serif: bool, pad: int) -> Array:
	var bg := PanelContainer.new()
	bg.add_theme_stylebox_override("panel", _frame(pad))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.visible = false
	layer.add_child(bg)
	var n := Label.new()
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_font_size_override("font_size", px)
	n.add_theme_color_override("font_color", col)
	n.add_theme_constant_override("line_spacing", 3)
	if serif:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Times New Roman"])
		n.add_theme_font_override("font", f)
	bg.add_child(n)
	return [bg, n]

func _fit_box(b: PanelContainer, n: Label, on: bool, margin: float, widest: float) -> void:
	b.visible = on
	if not on:
		return
	var px: int = n.get_theme_font_size("font_size")
	var w: float = n.get_theme_font("font").get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	n.custom_minimum_size.x = clamp(w + 6.0, 60.0, widest)
	b.reset_size()
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(margin))

func _boxes() -> void:
	_fit_box(menu_bg, menu, menu.text != "", 20, 700)
	_fit_box(say_bg, speech, speech.text != "" and conv.is_empty() and not book_bg.visible, (30.0 + menu_bg.size.y) if menu_bg.visible else 34.0, 560)
	_fit_box(prompt_bg, prompt, prompt.text != "" and conv.is_empty() and not book_bg.visible, (44.0 + say_bg.size.y + (menu_bg.size.y + 6.0 if menu_bg.visible else 0.0)) if say_bg.visible else 150.0, 520)

func _label(layer: Node, preset: int, l: float, t: float, r: float, b: float, px: int) -> Label:
	var n := Label.new()
	n.set_anchors_preset(preset)
	n.offset_left = l * U; n.offset_top = t * U; n.offset_right = r * U; n.offset_bottom = b * U
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_font_size_override("font_size", int(px * U))
	n.add_theme_color_override("font_outline_color", Color.BLACK)
	n.add_theme_constant_override("outline_size", 5)
	layer.add_child(n)
	return n

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# old-console picture: big square pixels and few colours, under everything else
	var lo := ColorRect.new()
	lo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lsh := Shader.new()
	lsh.code = "shader_type canvas_item;\nuniform sampler2D scr : hint_screen_texture, filter_nearest;\nuniform vec2 res = vec2(320.0, 180.0);\nconst float m[16] = float[16](0.0,8.0,2.0,10.0,12.0,4.0,14.0,6.0,3.0,11.0,1.0,9.0,15.0,7.0,13.0,5.0);\nvoid fragment(){ vec2 p = floor(SCREEN_UV * res); vec3 c = texture(scr, (p + .5) / res).rgb; int i = int(mod(p.x, 4.0)) + int(mod(p.y, 4.0)) * 4; float d = (m[i] + .5) / 16.0; c = floor(c * 31.0 + d) / 31.0; COLOR = vec4(c, 1.0); }"
	var lsm := ShaderMaterial.new()
	lsm.shader = lsh
	lo.material = lsm
	layer.add_child(lo)
	ps1_rect = lo
	# film grain and dark corners over the whole picture, under the text
	var gr := ColorRect.new()
	gr.set_anchors_preset(Control.PRESET_FULL_RECT)
	gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float amt = 1.0;\nvoid fragment(){ vec2 px = floor(UV * vec2(854.0, 480.0)); float n = fract(sin(dot(px + floor(TIME * 20.0) * 17.13, vec2(12.9898, 78.233))) * 43758.5453); float v = smoothstep(.45, .95, length(UV - .5) * 1.25); COLOR = vec4(mix(vec3(n), vec3(0.0), v), mix(.06 * amt, .45, v)); }"
	var sm := ShaderMaterial.new()
	sm.shader = sh
	gr.material = sm
	grain_mat = sm
	layer.add_child(gr)
	# the conversation box: a dark framed panel with who is speaking, what they say, and your choices
	conv_bg = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(.035, .04, .055, .92)
	sb.border_color = Color(.74, .64, .4, .9)
	sb.set_border_width_all(1)
	sb.border_width_top = 2
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(14)
	sb.content_margin_top = 11
	sb.shadow_color = Color(0, 0, 0, .55)
	sb.shadow_size = 8
	conv_bg.add_theme_stylebox_override("panel", sb)
	conv_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conv_bg.visible = false
	layer.add_child(conv_bg)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	conv_bg.add_child(vb)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	conv_name = Label.new()
	conv_name.add_theme_font_override("font", serif)
	conv_name.add_theme_font_size_override("font_size", 12)
	conv_name.add_theme_color_override("font_color", Color(.82, .7, .42))
	vb.add_child(conv_name)
	conv_body = Label.new()
	conv_body.custom_minimum_size = Vector2(540, 0)
	conv_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conv_body.add_theme_font_override("font", serif)
	conv_body.add_theme_font_size_override("font_size", 15)
	conv_body.add_theme_constant_override("line_spacing", 3)
	conv_body.add_theme_color_override("font_color", Color(.93, .91, .85))
	vb.add_child(conv_body)
	var rule := ColorRect.new()
	rule.color = Color(.74, .64, .4, .35)
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)
	conv_opts = RichTextLabel.new()
	conv_opts.bbcode_enabled = true
	conv_opts.fit_content = true
	conv_opts.scroll_active = false
	conv_opts.custom_minimum_size = Vector2(540, 0)
	conv_opts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conv_opts.add_theme_font_size_override("normal_font_size", 14)
	conv_opts.add_theme_color_override("default_color", Color(.9, .86, .74))
	conv_opts.add_theme_constant_override("line_separation", 4)
	vb.add_child(conv_opts)
	# every piece of text on screen sits in the same dark framed box as the conversations
	var pb := _boxed(layer, 13, Color(1, .9, .7), false, 7)
	prompt_bg = pb[0]; prompt = pb[1]
	var sbx := _boxed(layer, 15, Color(.93, .91, .85), true, 12)
	say_bg = sbx[0]; speech = sbx[1]
	var mb := _boxed(layer, 13, Color(1, .85, .5), false, 9)
	menu_bg = mb[0]; menu = mb[1]
	vitals = _label(layer, Control.PRESET_BOTTOM_LEFT, 24, -28, 900, -4, 17)
	vitals.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bar = HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -270; bar.offset_right = 270; bar.offset_top = 12; bar.offset_bottom = 50
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 10)
	layer.add_child(bar)
	_chart(layer)
	goal_line = _label(layer, Control.PRESET_TOP_LEFT, 22, 16, 1100, 44, 16)
	goal_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	goal_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	goal_line.add_theme_color_override("font_color", Color(.95, .88, .7))
	book_bg = Panel.new()
	book_bg.add_theme_stylebox_override("panel", _frame(0))
	book_bg.set_anchors_preset(Control.PRESET_CENTER)
	book_bg.offset_left = -380 * U; book_bg.offset_right = 380 * U; book_bg.offset_top = -280 * U; book_bg.offset_bottom = 250 * U
	book_bg.visible = false
	layer.add_child(book_bg)
	book = Label.new()
	book.set_anchors_preset(Control.PRESET_FULL_RECT)
	book.offset_left = 28 * U; book.offset_top = 22 * U; book.offset_right = -28 * U; book.offset_bottom = -22 * U
	book.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book.add_theme_font_size_override("font_size", int(15 * U))
	book.add_theme_color_override("font_color", Color(.9, .87, .78))
	book_bg.add_child(book)
	life_line = _label(layer, Control.PRESET_TOP_RIGHT, -900, 16, -22, 44, 16)
	life_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	life_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)

# ---------- map screen (M) ----------
const RNAME := ["ROUTE 202", "MAIN ST", "BLAISDELL RD", "BERRY RD", "MAPLE ST", "SANBORN RD", "ANNABESSACOOK RD", "N MAIN ST", "WILSON POND RD", "BEACH RD", "ACADEMY RD", "PLEASANT ST", "WAUGAN RD", "BLUE RD", "THOMPSON DR", "WELCH AVE", "GRAY MILL RD", "BACK ST", "NORRIS HILL RD"]
var chart: Control

func _chart(layer: Node) -> void:
	chart = Control.new()
	chart.set_anchors_preset(Control.PRESET_FULL_RECT)
	chart.visible = false
	chart.draw.connect(_draw_chart)
	layer.add_child(chart)

var zoomed := true
var used: Array = []   # label boxes already on the map, so names never sit on top of each other

func _name(f: Font, p: Vector2, txt: String, px: int, col: Color, must: bool) -> void:
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var h := px + 2.0
	var area: Rect2 = chart.get_meta("area")
	for off in [Vector2(5, -h / 2), Vector2(-w - 5, -h / 2), Vector2(-w / 2, -h - 4), Vector2(-w / 2, 5), Vector2(5, -h - 2), Vector2(-w - 5, 4)]:
		var box := Rect2(p + off, Vector2(w, h))
		if not area.encloses(box):
			continue
		var clash := false
		for u in used:
			if u.intersects(box.grow(1)):
				clash = true
				break
		if clash:
			continue
		used.append(box)
		chart.draw_string(f, box.position + Vector2(0, px - 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
		return
	if must:
		chart.draw_string(f, p + Vector2(5, 3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _draw_chart() -> void:
	var sz := chart.size
	var bx0 := float(M.bounds[0]); var bx1 := float(M.bounds[1]); var bz0 := float(M.bounds[2]); var bz1 := float(M.bounds[3])
	var k: float = min((sz.x - 20) / (bx1 - bx0), (sz.y - 34) / (bz1 - bz0))
	var mid := Vector2((bx0 + bx1) / 2, (bz0 + bz1) / 2)
	if zoomed:
		k *= 3.2
		var half := Vector2(sz.x - 20, sz.y - 34) / 2 / k
		mid = Vector2(clamp(player.position.x, bx0 + half.x, max(bx0 + half.x, bx1 - half.x)), clamp(player.position.z, bz0 + half.y, bz1 - half.y))
	var o := Vector2(sz.x / 2, (sz.y - 14) / 2) - mid * k
	var at := func(x: float, z: float) -> Vector2: return o + Vector2(x, z) * k
	var p0: Vector2 = at.call(bx0, bz0)
	var p1: Vector2 = at.call(bx1, bz1)
	var area := Rect2(p0, p1 - p0).intersection(Rect2(10, 10, sz.x - 20, sz.y - 34))
	chart.set_meta("area", area)
	used = []
	chart.draw_rect(Rect2(Vector2.ZERO, sz), Color(.03, .04, .06, .95))
	chart.draw_rect(area, Color(.8, .82, .84))
	var W: Array = M.w
	for j in nz:
		for i in nx:
			if float(W[j * nx + i]) < -1:
				var cell := Rect2(at.call(x0 + (i - .5) * G, z0 + (j - .5) * G), Vector2(G, G) * k + Vector2.ONE).intersection(area)
				if cell.size.x > 0 and cell.size.y > 0:
					chart.draw_rect(cell, Color(.58, .7, .82))
	# everything below is cut off at the edge of the map
	RenderingServer.canvas_item_set_clip(chart.get_canvas_item(), true)
	RenderingServer.canvas_item_set_custom_rect(chart.get_canvas_item(), true, area)
	var pts := PackedVector2Array()
	for q in M.rail:
		pts.append(at.call(q[0], q[1]))
	chart.draw_polyline(pts, Color(.4, .3, .25), 1.0)
	for r in M.roads:
		pts = PackedVector2Array()
		for q in r.P:
			pts.append(at.call(q[0], q[1]))
		var wd: float = max(2.0, float(r.w) * k)
		chart.draw_polyline(pts, Color(.22, .22, .25), wd)
		chart.draw_circle(pts[0], wd / 2, Color(.22, .22, .25))
		chart.draw_circle(pts[pts.size() - 1], wd / 2, Color(.22, .22, .25))
	for h in M.houses:
		var hs: float = max(2.0, 7.0 * k)
		chart.draw_rect(Rect2(at.call(h[1], h[2]) - Vector2(hs, hs) / 2, Vector2(hs, hs)), Color(.5, .36, .3))
	var f := ThemeDB.fallback_font
	var me2: Vector2 = at.call(player.position.x, player.position.z)
	used.append(Rect2(me2 - Vector2(7, 7), Vector2(14, 14)))
	var mk: Dictionary = M.marks
	var names := {"leones": "Leone's", "cumston": "Cumston Hall", "police": "Police", "fire": "Fire Station", "store": "General Store", "bakery": "Bakery", "townoff": "Town Office", "kwik": "Kwik Shop", "home": "264 Academy Rd", "dump": "Town Dump"}
	for key in names:
		var v = mk[key]
		var p: Vector2 = at.call(v[0], v[1]) if v is Array else at.call(v.x, v.z)
		chart.draw_circle(p, 2.5, Color(.75, .15, .1))
		used.append(Rect2(p - Vector2(3, 3), Vector2(6, 6)))
	for key in names:
		var v = mk[key]
		var p: Vector2 = at.call(v[0], v[1]) if v is Array else at.call(v.x, v.z)
		_name(f, p, names[key], 10, Color(.08, .08, .1), zoomed)
	for key in M.sites:
		if key in ["center", "dump"]:
			continue
		var st: Dictionary = M.sites[key]
		var nm2: String = {"north": "Tex Tech mill", "fair": "Fairgrounds", "launch": "Boat launch", "cemetery": "Cemetery", "east": "East Monmouth"}.get(key, st.n)
		var sp: Vector2 = at.call(st.x, st.z)
		chart.draw_circle(sp, 2.0, Color(.2, .35, .3))
		_name(f, sp, nm2, 9, Color(.1, .25, .18), false)
	_name(f, at.call(-880, 560), "Cochnewagon Lake", 9, Color(.2, .3, .45), false)
	for r in M.roads:
		# street name on a straight stretch near the middle, right way up, only if there is room
		var P: Array = r.P
		var nm: String = RNAME[int(r.i)]
		var tw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		for tryat in [.5, .3, .7, .15, .85]:
			var c := int(P.size() * tryat)
			var lo: int = max(0, c - 4); var hi: int = min(P.size() - 1, c + 4)
			var a: Vector2 = at.call(P[lo][0], P[lo][1])
			var b: Vector2 = at.call(P[hi][0], P[hi][1])
			var ang := (b - a).angle()
			if absf(ang) > PI / 2:
				ang += PI
			var cp := (a + b) / 2
			var box := Rect2(cp - Vector2(tw, tw) / 2, Vector2(tw, tw)).grow(-tw * .18)
			if not area.encloses(box):
				continue
			var clash := false
			for u in used:
				if u.intersects(box):
					clash = true
					break
			if clash:
				continue
			used.append(box)
			chart.draw_set_transform(cp, ang)
			chart.draw_string(f, Vector2(-tw / 2, -max(3.0, float(r.w) * k / 2 + 2)), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(.2, .22, .3))
			chart.draw_set_transform(Vector2.ZERO, 0)
			break
	for t in foes:
		if t.hp > 0 and t.body.position.distance_to(player.position) < 60:
			chart.draw_circle(at.call(t.body.position.x, t.body.position.z), 2.0, Color(.1, .3, .6))
	var d := Vector2(sin(facing), cos(facing))
	chart.draw_colored_polygon(PackedVector2Array([me2 + d * 7, me2 + d.rotated(2.5) * 5, me2 + d.rotated(-2.5) * 5]), Color(1, .75, .1))
	RenderingServer.canvas_item_set_clip(chart.get_canvas_item(), false)
	chart.draw_string(f, Vector2(12, sz.y - 6), "M  close        Z  zoom %s        north is up" % ("out" if zoomed else "in"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(.8, .8, .8))

# ---------- Townies and fights ----------
var foes: Array = []      # {body, ap, hp, name}
var hp := 100.0
var bag := {"rounds": 8, "shells": 0, "bottles": 2, "food": 2}
var en := 30.0            # energy for heavy hits, up to 60
var quick := true         # one quick action (shove, bottle) a turn
var guns: Array = ["pistol"]
var gun := 0
var pickups: Array = []
var torch: SpotLight3D
const GUNS := {
	"pistol": {"n": ".38 revolver", "dmg": 22.0, "acc": .9, "range": 18.0, "near": 4.0, "fall": .035, "hf": .3, "spread": 0.0, "ammo": "rounds"},
	"rifle": {"n": ".30-30 lever-action", "dmg": 34.0, "acc": .88, "range": 30.0, "near": 8.0, "fall": .02, "hf": .25, "spread": 0.0, "ammo": "rounds"},
	"saw": {"n": "sawed-off duck gun", "dmg": 40.0, "acc": .95, "range": 9.0, "near": 3.0, "fall": .07, "hf": 5.0, "spread": 1.7, "ammo": "shells"},
}
var fight: Array = []     # the Townies in this fight
var order: Array = []     # -1 is you, otherwise a place in fight
var turn := 0
var busy := false
var guard := false
var aim := 0
var calm := 0.0
var bar: HBoxContainer
var menu: Label
var vitals: Label
var mark: Label3D
var arm: SpringArm3D
var start: Vector3

# find open floor inside the diner near the counter, so you never start inside a table or booth
func _clear_start() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = .5
	cap.height = 1.6
	var best := start
	var found := false
	for ring in 16:
		var steps: int = max(1, ring * 6)
		for k in steps:
			var a: float = TAU * k / steps
			var x: float = start.x + cos(a) * ring * .4
			var z: float = start.z + sin(a) * ring * .4
			var top := Vector3(x, start.y + 1.2, z)
			var down := sp.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3(0, -3, 0)))
			var up := sp.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3(0, 4, 0)))
			if down.is_empty() or up.is_empty() or absf(down.position.y - (start.y - .6)) > .5:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.transform = Transform3D(Basis(), down.position + Vector3(0, .95, 0))
			q.exclude = [player.get_rid()]
			if sp.intersect_shape(q, 1).is_empty():
				best = down.position + Vector3(0, .05, 0)
				found = true
				break
		if found:
			break
	print("START clear spot ", found, " ", best - start)
	start = best
	player.position = start

func _near_pickup() -> Dictionary:
	for pk in pickups:
		if pk.node.position.distance_to(player.position) < 2.0:
			return pk
	return {}

# things you can pick up are little models of the thing itself, set on an upturned crate so the snow doesn't bury them
func _pickup(x: float, z: float, nm: String, say: String, take: Callable) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, hgt(x, z), z)
	root.rotation.y = fmod(x * 1.7 + z, TAU)
	add_child(root)
	var wood := Color(.36, .27, .17)
	_box(root, Vector3(.62, .34, .42), Vector3(0, .17, 0), wood)
	for sx: float in [-.2, 0.0, .2]:
		_box(root, Vector3(.02, .345, .425), Vector3(sx + .1, .17, 0), wood.darkened(.35))
	_box(root, Vector3(.66, .03, .46), Vector3(0, .345, 0), Color(.86, .88, .92))     # a skin of snow on top
	var top := .36
	var steel := Color(.13, .13, .15)
	var stock := Color(.33, .19, .09)
	var g := .1     # the faintest warmth, so it can be found after dark
	if nm.contains(".30-30"):
		var gun := Node3D.new()
		gun.position = Vector3(0, top + .05, 0)
		gun.rotation.y = .25
		root.add_child(gun)
		_box(gun, Vector3(.34, .1, .045), Vector3(-.36, -.012, 0), stock, g).rotation.z = -.1
		_box(gun, Vector3(.2, .075, .042), Vector3(-.1, .01, 0), steel, g)
		_box(gun, Vector3(.56, .028, .028), Vector3(.28, .03, 0), steel, g)
		_box(gun, Vector3(.44, .022, .022), Vector3(.23, .003, 0), steel, g)
		_box(gun, Vector3(.2, .05, .04), Vector3(.1, 0.0, 0), stock, g)
		_box(gun, Vector3(.1, .012, .03), Vector3(-.12, -.05, 0), steel, g)
		_box(root, Vector3(.1, .13, .1), Vector3(.2, top + .065, -.13), Color(.55, .1, .08), g)   # the coffee can of cartridges
		_box(root, Vector3(.09, .012, .09), Vector3(.2, top + .135, -.13), Color(.6, .6, .62), g)
	elif nm.contains("duck gun"):
		var gun := Node3D.new()
		gun.position = Vector3(0, top + .05, 0)
		gun.rotation.y = -.3
		root.add_child(gun)
		_box(gun, Vector3(.3, .1, .05), Vector3(-.27, -.015, 0), stock, g).rotation.z = -.14
		_box(gun, Vector3(.18, .085, .06), Vector3(-.05, .01, 0), steel, g)
		for bz: float in [-.02, .02]:
			_box(gun, Vector3(.32, .036, .036), Vector3(.2, .025, bz), steel, g)
		_box(gun, Vector3(.16, .04, .07), Vector3(.12, -.008, 0), stock, g)
		for k in 3:
			_box(root, Vector3(.025, .065, .025), Vector3(.2 + k * .04, top + .033, .14), Color(.6, .1, .08), g)   # loose shells
	elif nm.contains("bottle"):
		var glass := [Color(.32, .19, .07), Color(.12, .3, .16), Color(.32, .19, .07)]
		for k in 3:
			var bp := Vector3(-.16 + k * .15, top, .03 * (k % 2))
			_box(root, Vector3(.065, .17, .065), bp + Vector3(0, .085, 0), glass[k], g)
			_box(root, Vector3(.03, .08, .03), bp + Vector3(0, .21, 0), glass[k], g)
	elif nm.contains("sandwich"):
		for k in 3:
			var roll := _box(root, Vector3(.26, .07, .095), Vector3(-.03 + k * .02, top + .035 + (.07 if k == 2 else 0.0), -.06 + (k % 2) * .12 - (.06 if k == 2 else 0.0)), Color(.9, .88, .8), g)
			roll.rotation.y = .2 - k * .25
			_box(roll, Vector3(.04, .072, .097), Vector3(.04, 0, 0), Color(.7, .16, .12), g)        # the red band on the wax paper
	else:
		_box(root, Vector3(.15, .07, .095), Vector3(0, top + .035, 0), Color(.62, .55, .2), g).rotation.y = .3   # a box of cartridges
		_box(root, Vector3(.152, .02, .097), Vector3(0, top + .05, 0), Color(.55, .1, .08), g).rotation.y = .3
	pickups.append({"node": root, "name": nm, "say": say, "take": take})

func _townies() -> void:
	var mk: Dictionary = M.marks
	var lx := float(mk.leones[0]) + 15; var lz := float(mk.leones[1])
	var spots := [[lx, lz + 80, 2], [lx + 1, lz - 130, 1], [float(mk.dump.x), float(mk.dump.z), 3], [float(mk.home.x) + 16, float(mk.home.z), 2], [float(mk.kwik.x) + 8, float(mk.kwik.z) + 10, 2], [float(M.sites.beach.x) + 20, float(M.sites.beach.z), 2], [float(M.sites.cemetery.x), float(M.sites.cemetery.z), 3], [float(M.sites.fair.x) + 10, float(M.sites.fair.z), 2], [float(M.sites.north.x), float(M.sites.north.z) + 30, 3]]
	var cnt := 0
	for sp in spots:
		for i in int(sp[2]):
			var big := cnt % 3 == 2
			cnt += 1
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = .3
			cap.height = 1.7
			cs.shape = cap
			cs.position.y = .85
			body.add_child(cs)
			var n := _person(Color(.3, .38, .5) if big else Color(.42, .55, .68))
			if big:
				n.scale *= 1.13
			body.add_child(n)
			var x: float = sp[0] + i * 1.8; var z: float = sp[1] + (i % 2) * 1.5
			body.position = Vector3(x, hgt(x, z), z)
			body.rotation.y = randf() * TAU
			add_child(body)
			foes.append({"body": body, "ap": n.get_meta("ap"), "hp": 58 if big else 40, "mx": 58 if big else 40, "dmg": 9 if big else 7, "big": big, "wind": false, "off": false, "name": "Big Townie" if big else "Townie"})
	mark = Label3D.new()
	mark.text = "▼"
	mark.font_size = 96
	mark.pixel_size = .005
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.modulate = Color(1, .8, .3)
	mark.no_depth_test = true
	mark.visible = false
	add_child(mark)
	# things to find
	_pickup(float(mk.home.door[0]) - 3.6, float(mk.home.door[1]) + 2.4, ".30-30 lever-action", "A lever-action .30-30. Every camp on the pond has one. Ten cartridges in a coffee can beside it.", func():
		guns.append("rifle")
		bag.rounds += 10)
	_pickup(float(mk.dump.x) + 6, float(mk.dump.z) - 5, "sawed-off duck gun", "Somebody's grandfather's duck gun, shortened in a vice. Six shells.", func():
		guns.append("saw")
		bag.shells += 6)
	_pickup(float(mk.kwik.x) - 3.5, float(mk.kwik.z) + 5.6, "empty bottles", "Three empties from the returnables bin. Good for throwing.", func(): bag.bottles += 3)
	_pickup(float(mk.kwik.x) + 6.5, float(mk.kwik.z) + 5.6, "Italian sandwiches", "Three Italians in wax paper, still good in this cold.", func(): bag.food += 3)
	_pickup(float(mk.police[0]) + 8, float(mk.police[1]) - 3, "box of cartridges", "Twelve rounds, left on the station step.", func(): bag.rounds += 12)
	torch = SpotLight3D.new()
	torch.position = Vector3(0, 1.35, .3)
	torch.rotation = Vector3(-.12, PI, 0)
	torch.spot_range = 24
	torch.spot_angle = 26
	torch.light_energy = 3.5
	torch.light_color = Color(1, .95, .8)
	torch.visible = false
	me.add_child(torch)

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _status() -> String:
	var g: Dictionary = GUNS[guns[gun]]
	return "Health %d      %s  %d      Bottles %d      Food %d (Q)" % [int(max(hp, 0)), g.n, bag[g.ammo], bag.bottles, bag.food]

# true while a fight is on; walking is frozen and the camera goes to the side
func _fights(dt: float) -> bool:
	calm = max(0.0, calm - dt)
	if fight.is_empty():
		if fed > 25.0:
			hp = min(100.0, hp + dt * 1.5)
		vitals.text = _status()
		if calm > 0 or not drv.is_empty():
			return false
		for f in foes:
			if foes_out and f.hp > 0 and f.body.position.distance_to(player.position) < 7.0:
				_begin(f.body.position)
				return true
		return false
	vitals.text = _status() + "      Energy %d" % int(en)
	var d: Vector3 = fight[aim].body.position - player.position
	me.rotation.y = atan2(d.x, d.z)
	# the camera stands off to one side, far enough back to hold you and every one of them in the picture
	var mid := player.position
	var cnt := 1
	for f in fight:
		if f.hp > 0:
			mid += f.body.position
			cnt += 1
	mid /= cnt
	var far := player.position.distance_to(mid)
	for f in fight:
		if f.hp > 0:
			far = max(far, f.body.position.distance_to(mid))
	var axis := mid - player.position
	if axis.length() < .5:
		axis = d
	pivot.position = pivot.position.lerp(mid + Vector3(0, 1.2, 0), min(1.0, dt * 4))
	pivot.rotation = Vector3(-.4, lerp_angle(pivot.rotation.y, atan2(axis.x, axis.z) + PI / 2 - .3, min(1.0, dt * 3)), 0)
	arm.spring_length = lerp(arm.spring_length, clamp(far * 1.35 + 4.5, 7.0, 26.0), min(1.0, dt * 3))
	mark.position = fight[aim].body.position + Vector3(0, 2.3, 0)
	return true

func _begin(at: Vector3) -> void:
	fight = foes.filter(func(f): return f.hp > 0 and f.body.position.distance_to(at) < 16.0)
	order = [-1]
	for i in fight.size():
		order.append(i)
		var to: Vector3 = player.position - fight[i].body.position
		fight[i].body.rotation.y = atan2(to.x, to.z)
		fight[i].wind = false
		fight[i].off = false
	turn = 0; aim = 0; guard = false; busy = false; quick = true
	player.velocity = Vector3.ZERO
	me.get_meta("ap").play("m/idle", .2)
	me.get_meta("ap").speed_scale = 1.0
	arm.spring_length = 7.5
	mark.visible = true
	prompt.text = ""
	chart.visible = false
	speech.text = "They turn toward you all at once." if fight.size() > 1 else "It turns toward you."
	_show()

func _odds(kind: String) -> int:
	var t: Dictionary = fight[aim]
	var p := .85
	if kind == "heavy":
		p = .7
	elif kind == "shoot":
		var g: Dictionary = GUNS[guns[gun]]
		var dist: float = t.body.position.distance_to(player.position)
		p = g.acc - max(0.0, dist - g.near) * g.fall
		if dist > g.range:
			p = 0.0
	return int(clamp(p, 0.0, .97) * 100)

func _show() -> void:
	for c in bar.get_children():
		c.queue_free()
	for k in order.size():
		var who: int = order[k]
		if who >= 0 and fight[who].hp <= 0:
			continue
		var box := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(.75, .55, .15, .95) if k == turn else Color(.08, .09, .13, .8)
		sb.set_content_margin_all(5)
		sb.set_corner_radius_all(3)
		box.add_theme_stylebox_override("panel", sb)
		var t := Label.new()
		t.text = "You  %d" % int(max(hp, 0)) if who < 0 else "%s %d  %d%s" % [fight[who].name, who + 1, fight[who].hp, "  winding up" if fight[who].wind else ("  down" if fight[who].off else "")]
		t.add_theme_font_size_override("font_size", 13)
		box.add_child(t)
		bar.add_child(box)
	if order[turn] == -1 and not busy:
		var g: Dictionary = GUNS[guns[gun]]
		menu.text = "1 Hit %d%%   2 Heavy %d%% (20 energy)   3 Shove%s   4 Bottle (%d)%s\n5 Shoot %s %d%% (%d)   6 Brace   7 Run   Q next gun   ← → target" % [_odds("hit"), _odds("heavy"), "" if quick else " ✗", bag.bottles, "" if quick else " ✗", g.n, _odds("shoot"), bag[g.ammo]]
	else:
		menu.text = ""

func _lunge(b: Node3D, to: Vector3) -> void:
	var home := b.position
	var d := to - home
	var tw := create_tween()
	tw.tween_property(b, "position", home + d.normalized() * max(0.0, d.length() - 1.0), .2)
	tw.tween_property(b, "position", home, .3)
	await tw.finished

func _pop(at: Vector3, txt: String, col: Color) -> void:
	var t := Label3D.new()
	t.text = txt
	t.font_size = 110
	t.pixel_size = .005
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.no_depth_test = true
	t.modulate = col
	t.position = at + Vector3(0, 1.9, 0)
	add_child(t)
	var tw := create_tween()
	tw.tween_property(t, "position:y", t.position.y + 1.0, .8)
	tw.tween_callback(t.queue_free)

func _hurt(t: Dictionary, n: int) -> void:
	t.hp -= n
	_pop(t.body.position, str(n), Color(1, .9, .6))
	if t.hp <= 0:
		t.hp = 0
		t.ap.pause()
		t.body.get_child(0).set_deferred("disabled", true)
		create_tween().tween_property(t.body, "rotation:x", -PI / 2, .5)

# one swing of yours: returns the damage done, 0 for a miss
func _swing(t: Dictionary, mult: float, chance: float) -> int:
	if randf() >= chance:
		_pop(t.body.position, "miss", Color(.8, .8, .8))
		return 0
	var crit := randf() < .1
	var n := int(round(13.6 * mult * randf_range(.9, 1.1) * (1.6 if crit else 1.0)))
	_hurt(t, n)
	if crit:
		speech.text = "It lands clean."
	return n

func _act(kind: String) -> void:
	var t: Dictionary = fight[aim]
	var g: Dictionary = GUNS[guns[gun]]
	var dist: float = t.body.position.distance_to(player.position)
	# quick actions: one a turn, and the turn goes on
	if kind == "shove" or kind == "bottle":
		if not quick:
			speech.text = "You've used your quick action."
			return
		if kind == "bottle" and bag.bottles < 1:
			speech.text = "No bottles."
			return
		busy = true
		quick = false
		_show()
		if kind == "shove":
			await _lunge(player, t.body.position)
			if randf() < .85:
				var away: Vector3 = (t.body.position - player.position).normalized()
				create_tween().tween_property(t.body, "position", t.body.position + away * 3.0, .25)
				t.off = true
				t.wind = false
				_hurt(t, randi_range(6, 10))
				speech.text = "It goes over backwards."
			else:
				speech.text = "It doesn't give."
		else:
			bag.bottles -= 1
			if randf() < .85:
				t.wind = false
				_hurt(t, randi_range(10, 14))
				speech.text = "The bottle breaks across its face."
			else:
				speech.text = "The bottle goes wide and breaks in the road."
		await _wait(.5)
		busy = false
		if fight.all(func(f): return f.hp <= 0):
			_won()
			return
		while fight[aim].hp <= 0:
			aim = (aim + 1) % fight.size()
		_show()
		return
	if kind == "heavy" and en < 20:
		speech.text = "Not enough energy."
		return
	if kind == "shoot" and bag[g.ammo] < 1:
		speech.text = "Click. No %s." % g.ammo
		return
	if kind == "shoot" and dist > g.range:
		speech.text = "Too far for the %s." % g.n
		return
	busy = true
	guard = false
	_show()
	if kind == "hit":
		speech.text = "You swing."
		await _lunge(player, t.body.position)
		_swing(t, 1.0, .85)
		en = min(60.0, en + 10)
	elif kind == "heavy":
		en -= 20
		speech.text = "You put your whole weight into it."
		await _lunge(player, t.body.position)
		_swing(t, 1.8, .7)
	elif kind == "shoot":
		bag[g.ammo] -= 1
		speech.text = "The shot rolls out over the snow."
		if randf() * 100 < _odds("shoot"):
			var n := int(round(max(4.0, g.dmg - max(0.0, dist - g.near) * g.hf) * randf_range(.9, 1.1)))
			_hurt(t, n)
			t.wind = false
			if g.spread > 0:
				for f in fight:
					if f != t and f.hp > 0 and f.body.position.distance_to(t.body.position) < g.spread:
						_hurt(f, n / 2)
		else:
			_pop(t.body.position, "miss", Color(.8, .8, .8))
	elif kind == "brace":
		guard = true
		speech.text = "You brace."
	elif kind == "run":
		if randf() < .6:
			speech.text = "You get clear."
			calm = 12.0
			_end()
			return
		speech.text = "They cut you off."
	await _wait(.7)
	_next()

func _won() -> void:
	speech.text = "It lies still. No blood on the snow."
	_end()

func _next() -> void:
	if fight.all(func(f): return f.hp <= 0):
		_won()
		return
	turn = (turn + 1) % order.size()
	var who: int = order[turn]
	if who >= 0 and fight[who].hp <= 0:
		_next()
		return
	if who < 0:
		busy = false
		quick = true
		en = min(60.0, en + 5)
		while fight[aim].hp <= 0:
			aim = (aim + 1) % fight.size()
		_show()
		return
	_show()
	await _wait(.5)
	var f: Dictionary = fight[who]
	var alone: bool = fight.filter(func(q): return q.hp > 0).size() == 1
	if f.off:
		f.off = false
		speech.text = "It picks itself up out of the snow."
	elif alone and not f.big and f.hp < f.mx / 3:
		speech.text = "It turns and runs, and the fog takes it."
		f.hp = 0
		f.body.visible = false
		f.body.get_child(0).set_deferred("disabled", true)
		await _wait(.8)
		_end()
		return
	elif f.big and not f.wind:
		f.wind = true
		speech.text = "The big one draws its arm back."
	else:
		var mult := 1.9 if f.wind else 1.0
		f.wind = false
		await _lunge(f.body, player.position)
		if randf() < .74:
			var n := int(round(f.dmg * mult * randf_range(.9, 1.1) * (.5 if guard else 1.0)))
			hp -= n
			_pop(player.position, str(n), Color(1, .35, .3))
			speech.text = "Cold hands. It takes the breath out of you."
		else:
			_pop(player.position, "miss", Color(.8, .8, .8))
			speech.text = "It grabs at you and gets your sleeve."
		if hp <= 0:
			await _wait(.8)
			speech.text = "You come to in Leone's with your face on the counter."
			hp = 50
			calm = 6.0
			player.position = start
			_end()
			return
	await _wait(.5)
	_next()

func _end() -> void:
	fight = []
	order = []
	busy = false
	mark.visible = false
	menu.text = ""
	arm.spring_length = 3.3
	for c in bar.get_children():
		c.queue_free()

func _fighttest(dir: String) -> void:
	get_window().always_on_top = true
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/start.jpg", .88)
	chart.visible = true
	chart.queue_redraw()
	await _wait(.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/map.jpg", .9)
	zoomed = true
	chart.queue_redraw()
	await _wait(.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/map_zoom.jpg", .9)
	zoomed = false
	chart.visible = false
	var p: Vector3 = foes[0].body.position + Vector3(-1, .3, 5)
	player.position = p
	await _wait(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/fight1.jpg", .88)
	_act("shoot")
	await _wait(3.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/fight2.jpg", .88)
	calm = 99.0
	_end()
	torch.visible = true
	var c: Dictionary = cars[0]
	player.position = c.body.position + Vector3(0, .5, 2.2)
	await _wait(.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/torch.jpg", .88)
	var p0: Vector3 = c.body.position
	var dp := _door_at(c)
	player.position = Vector3(dp.x, hgt(dp.x, dp.z) + .4, dp.z)
	var side_dir: Vector3 = (dp - c.body.position).normalized()
	yaw = atan2(side_dir.x, side_dir.z) + .9
	pitch = -.25
	await _wait(.4)
	_board_start(c, false)
	await _wait(.75)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/door_open.jpg", .88)
	await _wait(1.3)
	print("BOARD in: driving ", not drv.is_empty(), " boarding done ", board.is_empty(), " hinge ", c.hinge != null)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/seated.jpg", .88)
	Input.action_press("ui_up")
	c.speed = 9.0
	await _wait(1.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/drive.jpg", .88)
	var moved: Vector3 = c.body.position - p0
	c.speed = 0.0
	_get_out()
	await _wait(.7)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/getting_out.jpg", .88)
	await _wait(1.4)
	print("BOARD out: on foot ", drv.is_empty(), " visible ", player.visible, " from car ", player.position.distance_to(c.body.position))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/got_out.jpg", .88)
	c.body.position = p0 + moved
	print("DRIVE moved ", c.body.position - p0, " speed ", c.speed, " walkers ", walkers.size(), " w0 ", walkers[0].f[0].position)
	print("FIGHT hp ", hp, " foe ", foes[0].hp, " ", foes[1].hp, " turn ", turn, " busy ", busy)
	get_tree().quit()

func _talk() -> void:
	var near := -1
	for i in folk.size():
		if folk[i][0].position.distance_to(player.position) < 3.1:
			near = i
	if near < 0:
		var c := _near_car()
		var pk := _near_pickup()
		var dr := -1
		for i in doors.size():
			if Vector2(doors[i][0].x - player.position.x, doors[i][0].z - player.position.z).length() < 2.6 and absf(doors[i][0].y - player.position.y) < 3:
				dr = i
		var pet: bool = dog != null and dog.visible and dog.position.distance_to(player.position) < 1.5 and pk.is_empty() and c.is_empty() and dr < 0
		prompt.text = "E   Pet Kaia" if pet else "E   Take the " + pk.name if not pk.is_empty() else (("E   Open the door" if _door_at(c).distance_to(player.position) < 1.5 else "The driver's door is on the other side") if not c.is_empty() else (("E   " + String(doors[dr][4]) if doors[dr].size() > 2 else ("E   Go in" if DOORCONV.has(doors[dr][1]) else "E   Try the door")) if dr >= 0 else ""))
		if _e_down():
			if not pk.is_empty():
				pk.take.call()
				speech.text = pk.say
				pk.node.queue_free()
				pickups.erase(pk)
			elif not c.is_empty():
				if _door_at(c).distance_to(player.position) < 1.5:
					_board_start(c, false)
			elif dr >= 0 and doors[dr].size() > 2:
				player.position = doors[dr][2]
				player.velocity = Vector3.ZERO
				yaw = doors[dr][3]
				pitch = -.1
				speech.text = ""
			elif dr >= 0 and DOORCONV.has(doors[dr][1]):
				_conv_start(String(DOORCONV[doors[dr][1]]))
			elif dr >= 0:
				speech.text = doors[dr][1]
			elif pet:
				speech.text = PET[dog_pet % PET.size()]
				dog_pet += 1
		if talking >= 0:
			if not folk[talking][0].has_meta("seated"):
				folk[talking][0].get_child(1).get_meta("ap").play("m/idle", .3)
			talking = -1
			speech.text = ""
		return
	prompt.text = "" if talking == near else "E   Talk to " + folk[near][1]
	if Input.is_action_just_pressed("ui_accept") or _e_down():
		var f: Array = folk[near]
		if f[0].has_meta("conv") and _conv_start(String(f[0].get_meta("conv"))):
			return
		talking = near
		speech.text = f[1] + ":  " + f[2][f[3]]
		f[3] = (f[3] + 1) % f[2].size()
		if not f[0].has_meta("seated"):
			f[0].get_child(1).get_meta("ap").play("m/talk", .3)
			var to: Vector3 = player.position - f[0].position
			f[0].rotation.y = atan2(to.x, to.z)

var e_was := false
func _e_down() -> bool:
	var d := Input.is_physical_key_pressed(KEY_E)
	var hit := d and not e_was
	e_was = d
	return hit

# ---------- the story: the opening ----------
var story := {}          # things that have happened
var notes: Array = []    # what you are looking for: [id, text, done]
var known: Array = []    # what you have found out
var conv: Dictionary = {}
var goal_line: Label
var book: Label
var book_bg: Panel
var prompt_bg: PanelContainer
var say_bg: PanelContainer
var menu_bg: PanelContainer
var conv_bg: PanelContainer
var conv_name: Label
var conv_body: Label
var conv_opts: RichTextLabel

func _book() -> void:
	var open := ""
	var t := "NOTEBOOK\n\n" + _date() + "\n\nTO DO\n"
	for n in notes:
		t += ("   ✓  " if n[2] else "   ▸  ") + String(n[1]) + "\n"
		if not n[2] and open == "":
			open = String(n[1])
	var use := _oil_use()
	t += "\nAT HOME\n"
	t += "   ·  Money: $%.2f\n" % money
	t += "   ·  Kerosene: %d gallons, the heater burns %d a night\n" % [int(oil), use]
	t += "   ·  Food in your coat: %d meals\n" % int(bag.food)
	if ups.has("windows"):
		t += "   ·  Storm windows are up\n"
	if ups.has("stove"):
		t += "   ·  Wood stove in the kitchen\n"
	t += "\nN  close"
	if book:
		book.text = t
		goal_line.text = ("▸  " + open + "      (N  notebook)") if open != "" else ""

func _effect(e: Array) -> void:
	match String(e[0]):
		"know":
			if not known.has(e[1]):
				known.append(e[1])
		"goal":
			var have := false
			for n in notes:
				if n[0] == e[1]:
					n[1] = e[2]
					have = true
			if not have:
				notes.append([e[1], e[2], false])
		"done":
			for n in notes:
				if n[0] == e[1]:
					n[2] = true
		"set":
			story[e[1]] = true
		"work":
			clock += float(e[2]) * 60
			money += float(e[3])
			fed = max(0.0, fed - float(e[2]) * 5)
			rest = max(0.0, rest - float(e[2]) * 7)
			worked[e[1]] = day
			_flash(1.4)
			_effect(["done", "work"])
		"pay":
			money -= float(e[1])
		"eat":
			fed = min(100.0, fed + float(e[1]))
			hp = min(100.0, hp + 20)
		"food":
			bag.food += int(e[1])
		"cupboard":
			bag.food -= 1
			fed = min(100.0, fed + 40)
		"rounds":
			bag.rounds += int(e[1])
		"oil":
			oil += float(e[1])
		"gas":
			last_car.fuel = 100.0
		"up":
			ups[e[1]] = true
			_effect(["done", e[1]])
		"sleep":
			_sleep(false)
	_book()

func _conv_start(id: String) -> bool:
	var n := _conv_nodes(id)
	if n.is_empty() or not fight.is_empty():
		return false
	conv = {"n": n, "at": "start", "id": id}
	player.velocity = Vector3.ZERO
	me.get_meta("ap").play("m/idle", .3)
	# turn to whoever is talking, and bring the camera round over your shoulder to look at them
	for f in folk:
		if f[0].has_meta("conv") and String(f[0].get_meta("conv")) == id:
			var d: Vector3 = f[0].global_position - player.global_position
			facing = atan2(d.x, d.z)
			me.rotation.y = facing
			yaw = facing + PI - .45
			pitch = -.1
			pivot.rotation = Vector3(pitch, yaw, 0)
	conv_bg.visible = true
	speech.offset_top = -400 * U; speech.offset_bottom = -112 * U
	speech.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_conv_show()
	return true

func _conv_show() -> void:
	var node: Dictionary = conv.n[conv.at]
	var say := String(node.say)
	# "Dot:  Morning, hon." puts DOT on the name line; plain description has no name
	var who := ""
	var cut := say.find(":  ")
	if cut > 0 and cut < 26 and not say.left(cut).contains("\n") and not say.left(cut).contains("."):
		who = say.left(cut)
		say = say.substr(cut + 3)
	conv_name.text = who.to_upper()
	conv_name.visible = who != ""
	conv_body.text = say
	var m := ""
	var i := 1
	for o in node.opts:
		m += "[color=#d1b36a]%d[/color]    %s\n" % [i, String(o[0]).replace("  (", "  [color=#8f8a7c]("). replace(")", ")[/color]") if String(o[0]).contains("  (") else String(o[0])]
		i += 1
	conv_opts.text = m.strip_edges()
	speech.text = ""
	menu.text = ""
	prompt.text = ""
	_conv_place()
	await get_tree().process_frame
	_conv_place()
	await get_tree().process_frame
	_conv_place()

func _conv_place() -> void:
	conv_bg.reset_size()
	conv_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 20)

func _conv_pick(i: int) -> void:
	var node: Dictionary = conv.n[conv.at]
	if i >= node.opts.size():
		return
	var o: Array = node.opts[i]
	if String(o[1]) == "end":
		conv = {}
		speech.text = ""
		menu.text = ""
		conv_bg.visible = false
		speech.offset_top = -180 * U; speech.offset_bottom = -90 * U
		speech.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		for k in range(2, o.size()):
			_effect(o[k])
	else:
		for k in range(2, o.size()):
			_effect(o[k])
		conv.n = _conv_nodes(String(conv.id))
		conv.at = o[1]
		_conv_show()

# something with a price: if you can't cover it, the choice leads to "not enough"
func _opt(label: String, cost: float, to: String, effects: Array) -> Array:
	if money < cost:
		return [label, "short"]
	var o: Array = [label, to, ["pay", cost]]
	o.append_array(effects)
	return o

const GOSSIP := ["Plow crews say it's the most snow before Christmas since '69.", "They lit the tree at Cumston Hall early this year. Go and look at it.", "Ice is in on Cochnewagon already. Don't you go out on it yet.", "Annese was in. Says there's people walking about at night he doesn't know. In Monmouth. Imagine.", "The Academy's closed till the roads are clear. Kids are thrilled.", "Somebody left a pie on my step with no note. It was good, too."]

# what people offer you today; rebuilt each step, because it depends on the time, your money and what you've done
func _conv_nodes(id: String) -> Dictionary:
	var hr := clock / 60.0
	var short := {"say": "You count what you have. Not enough.", "opts": [["(Never mind.)", "start"]]}
	match id:
		"dot":
			var o: Array = []
			if int(worked.get("dot", 0)) != day and hr >= 6 and hr < 19:
				o.append(["Work the counter  (4 hours, $22)", "w", ["work", "dot", 4.0, 22.0]])
			o.append(_opt("Hot dog and a coffee  ($2.25)", 2.25, "ate", [["eat", 50.0]]))
			o.append(["Anything going on?", "talk"])
			o.append(["(Leave.)", "end"])
			var hello := "Morning, hon. Coffee's on." if hr < 11 else ("Afternoon, hon." if hr < 17 else "You're out late. Kitchen's still warm.")
			return {
				"start": {"say": "Dot:  " + hello, "opts": o},
				"w": {"say": "Four hours of eggs, coffee and plow crews stamping snow off their boots.\nDot counts eighteen dollars out of the register. Four more in tips is already in your apron.", "opts": [["(Hang up the apron.)", "start"]]},
				"ate": {"say": "A hot dog in a steamed roll, and coffee that has been on since five. It's exactly right.", "opts": [["(Finish up.)", "start"]]},
				"talk": {"say": "Dot:  " + GOSSIP[day % GOSSIP.size()], "opts": [["Huh.", "start"]]},
				"short": short,
			}
		"kwik":
			var o: Array = []
			if int(worked.get("kwik", 0)) != day and hr >= 7 and hr < 21:
				o.append(["Stock shelves and shovel the pumps  (3 hours, $13)", "w", ["work", "kwik", 3.0, 13.0]])
			o.append(_opt("Groceries, three meals  ($6)", 6.0, "got", [["food", 3]]))
			o.append(_opt("Kerosene, five gallons  ($6)", 6.0, "got", [["oil", 5.0]]))
			var hint := ""
			if not last_car.is_empty() and float(last_car.fuel) < 95.0:
				var cp: Vector3 = last_car.body.global_position
				if Vector2(cp.x - float(M.marks.kwik.x), cp.z - float(M.marks.kwik.z)).length() < 45.0:
					o.append(_opt("Fill the tank  ($%.2f)" % ((100.0 - float(last_car.fuel)) * .11), (100.0 - float(last_car.fuel)) * .11, "gas", [["gas"]]))
				elif float(last_car.fuel) < 50.0:
					hint = " Bring the car round to the pumps if you want gas."
			o.append(["(Leave.)", "end"])
			return {
				"start": {"say": "Clerk:  Coffee's fresh." + hint, "opts": o},
				"w": {"say": "Three hours. Milk rotated, the cooler stocked, the pumps shovelled out twice.\nHe pays you thirteen dollars out of the till.", "opts": [["(Done.)", "start"]]},
				"got": {"say": "Clerk:  There you go. Mind the step, it's glare ice.", "opts": [["Thanks.", "start"]]},
				"gas": {"say": "You pump it yourself with your hood up. The numbers roll over slow in the cold.", "opts": [["(Go back in and pay.)", "start"]]},
				"short": short,
			}
		"chief":
			var o: Array = []
			if int(worked.get("chief", 0)) != day and hr >= 7 and hr < 20:
				o.append(["Shovel the station walk  (1 hour, $6)", "w", ["work", "chief", 1.0, 6.0]])
			o.append(["Quiet night?", "talk"])
			o.append(["(Leave.)", "end"])
			return {
				"start": {"say": "Chief Annese:  Walk needs shovelling and I've a bad shoulder. Six dollars, any day you want it." if int(worked.get("chief", 0)) != day else "Chief Annese:  Walk looks good. Come by tomorrow, it'll all be back.", "opts": o},
				"w": {"say": "An hour with the station's shovel. The walk is clear down to the tar, and both garage doors.\nHe hands you six dollars and looks at the sky.", "opts": [["(Hand back the shovel.)", "start"]]},
				"talk": {"say": "Chief Annese:  Stay in after ten. There's people about at night lately that I don't know, and I know everybody. They don't answer when you speak to them.", "opts": [["I'll keep the door locked.", "start"]]},
			}
		"store":
			if hr < 8 or hr >= 18:
				return {"start": {"say": "Monmouth General Store. Dark inside. The card in the door says OPEN 8 TO 6.", "opts": [["(Leave.)", "end"]]}}
			var o: Array = []
			if not ups.has("windows"):
				o.append(_opt("Storm windows for the house  ($60)", 60.0, "win", [["up", "windows"]]))
			if not ups.has("stove"):
				o.append(_opt("Wood stove and a cord of wood, delivered  ($140)", 140.0, "stv", [["up", "stove"]]))
			o.append(_opt(".38 cartridges, box of twelve  ($9)", 9.0, "amm", [["rounds", 12]]))
			o.append(["(Leave.)", "end"])
			return {
				"start": {"say": "The bell on the door. Wool socks, bait, stove pipe, penny candy. Ed looks up from the paper.\nEd:  What do you need?", "opts": o},
				"win": {"say": "Ed:  I'll have the boy bring them up this afternoon. You'll burn a gallon less a night, I'd say.", "opts": [["Thanks, Ed.", "start"]]},
				"stv": {"say": "Ed:  Good stove, that. With the wood stacked by the door you'll hardly touch the kerosene.", "opts": [["Thanks, Ed.", "start"]]},
				"amm": {"say": "Ed puts the box on the counter and doesn't ask.", "opts": [["Thanks, Ed.", "start"]]},
				"short": short,
			}
		"home":
			var o: Array = []
			var can := hr >= 17 or rest < 50
			if can:
				o.append(["Go to bed", "end", ["sleep"]])
			if bag.food > 0 and fed < 90:
				o.append(["Eat supper  (uses 1 meal, you have %d)" % int(bag.food), "eat", ["cupboard"]])
			o.append(["(Go back out.)", "end"])
			var use := _oil_use()
			var tank := "Kerosene: %d gallons. The heater burns %d a night." % [int(oil), use]
			if oil < use:
				tank += " Not enough for tonight."
			return {
				"start": {"say": "264 Academy Road. Kaia goes straight to her spot by the heater.\n" + tank + ("" if can else "\nToo early to sleep."), "opts": o},
				"eat": {"say": "Supper at the kitchen table, with the radio on low for the forecast. More snow.", "opts": [["(Wash up.)", "start"]]},
			}
	return {}

# ---------- small-town life: the clock, money, food, sleep ----------
var day := 1             # day 1 is Monday, December 13, 1993
var clock := 420.0       # minutes since midnight; runs past 24 hours until you sleep
var money := 23.0
var fed := 70.0
var rest := 100.0
var oil := 10.0          # gallons of kerosene in the tank at home
var ups := {}            # what you've bought for the house
var worked := {}         # job -> the day you last did it
var last_car: Dictionary = {}
var foes_out := true     # Townies are only about at night
var warned := {}
var life_line: Label
var fade: ColorRect
const DOORCONV := {"264 Academy Road. Home.": "home", "Monmouth General Store.": "store"}
const RATE := 1.2        # game minutes per real second: a waking day is about a quarter of an hour

func _life_start() -> void:
	notes = [["work", "Earn some money: Dot at Leone's and the Kwik Shop clerk both have work", false], ["oil", "Keep kerosene in the tank at home (Kwik Shop sells it)", false], ["windows", "Storm windows for the house: $60 at the General Store", false], ["stove", "A wood stove: $140 at the General Store", false]]
	speech.text = "Monday, December 13, 1993. Snow since Friday and more coming. The cupboard is close to empty and the kerosene is low.\nWASD walk   Shift run   E talk, doors, cars   N notebook   M map   Q eat   F flashlight"
	_book()

func _oil_use() -> int:
	return 1 if ups.has("stove") else (3 if ups.has("windows") else 4)

func _date(brief := false) -> String:
	var wd: String = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][(day - 1) % 7]
	var d := 12 + day
	var mon := "December"
	if d > 31:
		d -= 31
		mon = "January"
	return "%s %s %d" % [wd.left(3), mon.left(3), d] if brief else "%s, %s %d" % [wd, mon, d]

func _time() -> String:
	var h := int(clock / 60.0) % 24
	return "%d:%02d %s" % [12 if h % 12 == 0 else h % 12, int(clock) % 60, "am" if h < 12 else "pm"]

func _daylight() -> float:
	var h := fmod(clock / 60.0, 24.0)
	var K := [[0.0, 0.0], [6.0, 0.0], [7.5, 1.0], [15.0, 1.0], [16.3, .25], [17.5, 0.0], [24.0, 0.0]]
	for i in K.size() - 1:
		if h <= float(K[i + 1][0]):
			return lerp(float(K[i][1]), float(K[i + 1][1]), (h - float(K[i][0])) / (float(K[i + 1][0]) - float(K[i][0])))
	return 0.0

func _night() -> bool:
	var h := fmod(clock / 60.0, 24.0)
	return h >= 21.5 or h < 5.5

func _flash(t: float) -> void:
	fade.color = Color(0, 0, 0, 1)
	create_tween().tween_property(fade, "color", Color(0, 0, 0, 0), t).set_delay(.35)

func _life(dt: float) -> void:
	clock += dt * RATE
	var hrs := dt * RATE / 60.0
	fed = max(0.0, fed - hrs * 5.0)
	rest = max(0.0, rest - hrs * 5.5)
	if fed <= 0.0:
		hp = max(5.0, hp - dt * .5)
	var night := _night()
	if night != foes_out:
		foes_out = night
		for f in foes:
			if f.hp > 0:
				f.body.visible = night
				f.body.get_child(0).set_deferred("disabled", not night)
	if fed < 25.0 and int(warned.get("fed", 0)) != day:
		warned["fed"] = day
		speech.text = "You're hungry. Leone's, or something out of your coat (Q)."
	if rest < 20.0 and int(warned.get("rest", 0)) != day:
		warned["rest"] = day
		speech.text = "You're dead on your feet. Time to go home."
	if (clock >= 26 * 60 or rest <= 0.0) and drv.is_empty() and board.is_empty() and fight.is_empty():
		_sleep(true)
	life_line.text = "%s   %s      $%.2f      Fed %d   Rest %d" % [_date(true), _time(), money, int(fed), int(rest)]

# the night goes by: the heater burns kerosene, and you wake on your own doorstep the next morning
func _sleep(passed_out: bool) -> void:
	_flash(2.2)
	var use := _oil_use()
	var warm := oil >= use
	oil = max(0.0, oil - use)
	day += 1
	clock = (10.0 if passed_out else 6.5) * 60
	rest = (100.0 if warm else 60.0) - (25.0 if passed_out else 0.0)
	fed = max(8.0, fed - 22.0)
	if not warm:
		hp = max(20.0, hp - 20)
	player.position = start
	player.velocity = Vector3.ZERO
	if dog:
		dog.position = start + Vector3(.9, 0, .5)
	var how := "You don't remember getting home. You slept in your coat." if passed_out else "Kaia wakes you before the alarm does."
	if not warm:
		how += " The heater ran dry in the night and the house is bitter cold."
	speech.text = "%s. %s" % [_date(), how]
	_book()
	_save()

func _save() -> void:
	if testing:
		return
	var f := FileAccess.open("user://life.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"day": day, "clock": clock, "money": money, "fed": fed, "rest": rest, "oil": oil, "hp": hp, "bag": bag, "ups": ups, "notes": notes}))

func _load() -> void:
	if not FileAccess.file_exists("user://life.json"):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://life.json"))
	if not d is Dictionary:
		return
	day = int(d.day); clock = float(d.clock); money = float(d.money); fed = float(d.fed); rest = float(d.rest); oil = float(d.oil); hp = float(d.hp)
	for k in d.bag:
		bag[k] = int(d.bag[k])
	ups = d.ups
	notes = d.notes
	speech.text = "%s. Home." % _date()
	_book()

# life test: godot --path godot -- life <folder>   (works a shift, shops, sleeps, and takes pictures by day, at dusk and at night)
func _lifetest(dir: String) -> void:
	get_window().always_on_top = true     # a covered window stops drawing, and the pictures never come
	calm = 1e9
	await _wait(1.5)
	clock = 7 * 60.0
	print("LIFE start %s %s at %s, home door %s" % [_date(), _time(), player.position, M.marks.home.door])
	for step in [["dot", [0, 0, 0, 0]], ["kwik", [0, 0, 0, 0, 1, 0]], ["chief", [0, 0]], ["store", [2, 0]]]:
		var ok := _conv_start(step[0])
		var first: String = conv_opts.get_parsed_text().replace("\n", " | ")
		for pk: int in step[1]:
			if not conv.is_empty():
				_conv_pick(pk)
		if step[0] == "dot":
			await _wait(2.4)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dir + "/conv.jpg", .88)
		var left := 0
		while not conv.is_empty() and left < 8:
			_conv_pick(conv.n[conv.at].opts.size() - 1)
			left += 1
		print("LIFE %s: started %s, menu [%s] -> %s $%.2f fed %d rest %d food %d oil %d rounds %d" % [step[0], ok, first, _time(), money, int(fed), int(rest), int(bag.food), int(oil), int(bag.rounds)])
	print("LIFE worked ", worked, " notes ", notes)
	# can you get up to your own front door?
	player.position = start
	await _wait(.5)
	auto = Vector3(1, 0, 0)
	await _wait(3.0)
	auto = Vector3.ZERO
	var hd: Array = M.marks.home.door
	print("LIFE porch: from %s to %s, %.1f m from the door (reach is 2.6), prompt [%s]" % [start, player.position, Vector2(player.position.x - float(hd[0]), player.position.z - float(hd[1])).length(), prompt.text])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/porch.jpg", .88)
	speech.text = "Neighbor:  Plow's been by twice and you'd never know it."
	await _wait(.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/boxes.jpg", .88)
	speech.text = ""
	_life(1.0)
	print("LIFE line: ", life_line.text, " | goal: ", goal_line.text)
	player.position = start
	for shot in [["day", 12.0], ["dusk", 16.3], ["night", 23.0]]:
		clock = float(shot[1]) * 60
		_life(0.0)
		await _wait(2.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/home_%s.jpg" % [dir, shot[0]], .88)
		print("LIFE %s: daylight %.2f townies out %s" % [shot[0], _daylight(), foes_out])
	clock = 18 * 60.0
	_conv_start("home")
	var hm: String = conv_opts.get_parsed_text().replace("\n", " | ")
	_conv_pick(0)
	print("LIFE home: menu [%s] -> %s %s, oil %d rest %d, conv closed %s | %s" % [hm, _date(), _time(), int(oil), int(rest), conv.is_empty(), speech.text.left(60)])
	_book()
	book_bg.visible = true
	await _wait(2.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/notebook.jpg", .88)
	get_tree().quit()

# things that happen once, when you reach a place
func _beats() -> void:
	if story.has("dot") and not story.has("light") and player.position.y > -40 and drv.is_empty() and player.position.z < float(M.marks.leones[1]) - 55.0:
		story["light"] = true
		if blink_mat:
			blink_mat.emission_energy_multiplier = .05
			blink_light.light_energy = 0.0
		speech.text = "Up at the corner the yellow light stops blinking. It does not come back on. Kaia has stopped walking."
		_effect(["know", "The blinking light at Main and Academy went out as you walked toward it."])

# ---------- you ----------
var me: Node3D
var pivot: Node3D
var facing := 0.0

func _player() -> void:
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = .28
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = .85
	player.add_child(cs)
	player.floor_snap_length = .5
	player.floor_max_angle = deg_to_rad(55)
	me = _person(Color.WHITE)
	player.add_child(me)
	# the camera rides on an arm behind the shoulder and shortens when a wall is in the way
	pivot = Node3D.new()
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 3.3
	arm.margin = .2
	arm.add_excluded_object(player.get_rid())
	arm.position = Vector3(.45, 0, 0)
	pivot.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 58
	cam.far = 170
	arm.add_child(cam)
	# on your own doorstep on Academy Road
	var at: Array = M.marks.home.door
	start = Vector3(float(at[0]) - 2.2, hgt(float(at[0]) - 2.2, at[1]) + .3, float(at[1]))
	player.position = start
	yaw = PI / 2 - .45       # looking over your own shoulder at the counter
	pitch = -.12
	facing = -PI / 2
	add_child(player)

func _unhandled_input(e: InputEvent) -> void:
	if shooting or testing:
		return    # test runs ignore the keyboard, so stray typing cannot change the picture
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and fight.is_empty():
		yaw -= e.relative.x * .0025
		pitch = clamp(pitch - e.relative.y * .0025, -1.1, .6)
	elif e is InputEventKey and e.pressed and not e.echo and not fight.is_empty():
		if busy or order[turn] != -1:
			return
		match e.physical_keycode:
			KEY_1: _act("hit")
			KEY_2: _act("heavy")
			KEY_3: _act("shove")
			KEY_4: _act("bottle")
			KEY_5: _act("shoot")
			KEY_6: _act("brace")
			KEY_7: _act("run")
			KEY_Q:
				gun = (gun + 1) % guns.size()
				_show()
			KEY_LEFT, KEY_RIGHT:
				var step := 1 if e.physical_keycode == KEY_RIGHT else fight.size() - 1
				aim = (aim + step) % fight.size()
				while fight[aim].hp <= 0:
					aim = (aim + step) % fight.size()
				_show()
	elif e is InputEventKey and e.pressed and not e.echo and not conv.is_empty():
		var pick: int = e.physical_keycode - KEY_1
		if pick >= 0 and pick < 6:
			_conv_pick(pick)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_N:
		_book()
		book_bg.visible = not book_bg.visible
		prompt.text = ""
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F:
		torch.visible = not torch.visible
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_G:
		gun = (gun + 1) % guns.size()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_Q:
		if bag.food > 0 and (hp < 100 or fed < 85):
			bag.food -= 1
			hp = min(100.0, hp + 30)
			fed = min(100.0, fed + 40)
			speech.text = "A cold Italian out of your coat pocket. It helps."
		else:
			speech.text = "Nothing left to eat." if bag.food < 1 else "You're not hungry."
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_M:
		chart.visible = not chart.visible
		chart.queue_redraw()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_Z and chart.visible:
		zoomed = not zoomed
		chart.queue_redraw()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(dt: float) -> void:
	if shooting:
		return
	if _fights(dt):
		return
	if not conv.is_empty():
		return                   # you stand still while somebody is talking to you
	_beats()
	if not testing:
		_life(dt)
	if chart.visible:
		chart.queue_redraw()
	_dog(dt)
	_doors(dt)
	if blink_mat:
		var on := fmod(Time.get_ticks_msec() / 1000.0, 1.3) < .65 and not story.has("light")
		blink_mat.emission_energy_multiplier = 4.0 if on else .15
		blink_light.light_energy = 2.2 if on else 0.0
	_walkers(dt)
	if not board.is_empty():
		_boarding(dt)
		if not drv.is_empty():
			_drive(dt)
		return
	if not drv.is_empty():
		_drive(dt)
		if _e_down():
			_get_out()
		return
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.z -= 1
	if Input.is_physical_key_pressed(KEY_S): v.z += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	var run := Input.is_physical_key_pressed(KEY_SHIFT)
	if auto != Vector3.ZERO:
		v = auto.rotated(Vector3.UP, -yaw)
	# a body has weight: it takes a moment to get going and a moment to stop, and deep snow off the tar is slower
	var deep: bool = player.position.y > -40 and _road_gap(player.position.x, player.position.z) > 1.0 and not _paved(player.position.x, player.position.z)
	var want_v := v.normalized().rotated(Vector3.UP, yaw) * (4.4 if run else 1.55) * (.86 if deep else 1.0)
	if auto != Vector3.ZERO:
		gait = want_v
	else:
		gait = gait.move_toward(want_v, (11.0 if want_v.length() < gait.length() else (7.5 if run else 5.0)) * dt)
	v = gait
	player.velocity = Vector3(v.x, player.velocity.y - 14 * dt, v.z)
	# step over kerbs, door sills and porch steps instead of stopping dead against them
	if v.length() > .2 and player.is_on_floor():
		var ahead := Vector3(v.x, 0, v.z).normalized() * .3
		if player.test_move(player.global_transform, ahead) and not player.test_move(player.global_transform.translated(Vector3(0, .45, 0)), ahead):
			player.position.y += .45
			player.velocity.y = 0
	player.move_and_slide()
	var ap: AnimationPlayer = me.get_meta("ap")
	var want := "m/idle"
	if v.length() > .2:
		facing = atan2(v.x, v.z)
		want = "m/run" if v.length() > 2.6 else "m/walk"
	if ap.current_animation != want:
		ap.play(want, .2)
	ap.speed_scale = v.length() / pace[want.substr(2)] if pace.get(want.substr(2), 0.0) > .3 else 1.0
	me.rotation.y = lerp_angle(me.rotation.y, facing, min(1.0, dt * 6.5))
	me.position.y = lerp(me.position.y, .08 if player.position.y > -40 and (_road_gap(player.position.x, player.position.z) < .3 or _paved(player.position.x, player.position.z)) else 0.0, min(1.0, dt * 8))
	pivot.position = player.position + Vector3(0, 1.5, 0)
	pivot.rotation = Vector3(pitch, yaw, 0)
	flakes.global_position = player.global_position + Vector3(0, 11, 0)
	flakes.visible = player.position.y > -40
	_talk()

# porch test: godot --path godot -- porch   (walks at the house from all round and reports how high it got)
func _porchtest() -> void:
	get_window().always_on_top = true
	calm = 1e9
	await _wait(1.0)
	var hd: Array = M.marks.home.door
	var c := Vector2(float(hd[0]) + 1.5, float(hd[1]))
	# a height map round the door, read from 1.7 m up: . ground, 1-9 tenths of a metre, # a metre or more, blank nothing
	var sp := get_world_3d().direct_space_state
	for zi in range(-20, 21):
		var row := ""
		for xi in range(-16, 13):
			var px := float(hd[0]) + xi * .5; var pz := float(hd[1]) + zi * .5
			var g := hgt(px, pz)
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(px, g + 1.7, pz), Vector3(px, g - 1, pz)))
			var up: float = (hit.position.y - g) if not hit.is_empty() else -9.0
			row += " " if up < -5 else ("." if up < .08 else ("#" if up >= .95 else str(int(up * 10))))
		print("MAP z%+5.1f  %s" % [zi * .5, row])
	for zz: float in [3.0, 3.5, 4.0]:
		player.position = Vector3(float(hd[0]) - 3.0, hgt(float(hd[0]) - 3.0, float(hd[1]) + zz) + .3, float(hd[1]) + zz)
		player.velocity = Vector3.ZERO
		gait = Vector3.ZERO
		await _wait(.4)
		auto = Vector3(1, 0, 0)
		var tt := 0.0
		var best := 0.0
		while tt < 6.0:
			await get_tree().physics_frame
			tt += 1.0 / 60
			best = max(best, player.position.y - hgt(player.position.x, player.position.z))
		auto = Vector3.ZERO
		print("STEPS at z%+.1f: ended x%+.2f, height %.2f, highest %.2f" % [zz, player.position.x - float(hd[0]), player.position.y - hgt(player.position.x, player.position.z), best])
	for k in 0:
		var a := TAU * k / 16
		var from := c + Vector2(cos(a), sin(a)) * 9.0
		player.position = Vector3(from.x, hgt(from.x, from.y) + .4, from.y)
		player.velocity = Vector3.ZERO
		gait = Vector3.ZERO
		await _wait(.4)
		auto = Vector3(-cos(a), 0, -sin(a))
		var top := 0.0
		var t := 0.0
		while t < 7.0:
			await get_tree().physics_frame
			t += 1.0 / 60
			top = max(top, player.position.y - hgt(player.position.x, player.position.z))
		auto = Vector3.ZERO
		print("PORCH from %4d deg: stopped %.1f m from centre, climbed %.2f m" % [int(rad_to_deg(a)), Vector2(player.position.x - c.x, player.position.z - c.y).length(), top])
	get_tree().quit()

# walking test: godot --path godot -- walk   (walks across roads and lots and reports where it got stuck)
var auto := Vector3.ZERO
var gait := Vector3.ZERO   # how you are actually moving, which lags behind the keys
func _walktest() -> void:
	get_window().always_on_top = true
	Engine.physics_ticks_per_second = 480   # same 1/60 s steps, eight times as many a second
	Engine.max_physics_steps_per_frame = 16
	Engine.time_scale = 8.0
	var L: Array = M.marks.leones
	var lx := float(L[0]); var lz := float(L[1])
	calm = 1e9
	for dd in doors:
		if dd.size() > 2:
			player.position = dd[2]
			player.velocity = Vector3.ZERO
			for i in 60:
				await get_tree().physics_frame
			print("DOOR %s: from %.1f %.1f %.1f, landed %.1f %.1f %.1f" % [dd[4], dd[0].x, dd[0].y, dd[0].z, player.position.x, player.position.y, player.position.z])
	var routes := [["out of Leone's front door", Vector3(lx - 7, 0, lz - .59), Vector3(lx + 4, 0, lz - .59)], ["Leone's door to Main St", Vector3(lx - 3.5, 0, lz - .59), Vector3(lx + 22, 0, lz - 4)], ["Main St into Leone's lot", Vector3(lx + 22, 0, lz + 9), Vector3(lx + 2, 0, lz + 9)], ["police step", Vector3(lx + 20, 0, float(M.marks.police[1]) + 1), Vector3(float(M.marks.police[0]) + 7.5, 0, float(M.marks.police[1]) + 1)]]
	for ri in [1, 10, 3, 13, 9, 0, 4]:
		var P: Array = M.roads[ri].P
		for f in [.25, .6]:
			var i := int(P.size() * f)
			var p := Vector2(P[i][0], P[i][1]); var d := (Vector2(P[i + 1][0], P[i + 1][1]) - p).normalized()
			var s := Vector2(-d.y, d.x) * 16
			routes.append(["across road %d" % ri, Vector3(p.x + s.x, 0, p.y + s.y), Vector3(p.x - s.x, 0, p.y - s.y)])
	for r in routes:
		var a: Vector3 = r[1]; var b: Vector3 = r[2]
		a.y = hgt(a.x, a.z) + .5
		player.position = a
		player.velocity = Vector3.ZERO
		auto = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var need := Vector2(b.x - a.x, b.z - a.z).length()
		var t := 0.0
		while t < need / 1.25 + 2 and Vector2(player.position.x - a.x, player.position.z - a.z).length() < need:
			await get_tree().physics_frame
			t += 1.0 / 60
		var went := Vector2(player.position.x - a.x, player.position.z - a.z).length()
		print("WALK %s: %.1f of %.1f m %s" % [r[0], went, need, "ok" if went > need - .5 else "STUCK at %.1f %.1f" % [player.position.x, player.position.z]])
	get_tree().quit()

# test pictures: godot --path godot -- shot <folder>
func _shoot(dir: String) -> void:
	shooting = true
	get_window().always_on_top = true
	var L: Array = M.marks.leones
	var lx := float(L[0]); var lz := float(L[1])
	var views := [
		["welcome", Vector3(float(M.roads[1].P[12][0]) + 1.5, 1.9, float(M.roads[1].P[12][1]) + 1.5), Vector3(float(M.roads[1].P[14][0]) + 8.5, 3.0, float(M.roads[1].P[14][1]))],
		["walks", Vector3(-598, 6.0, 284), Vector3(-618, .5, 262)],
		["item_gun", Vector3(float(M.marks.home.door[0]) - 5.0, hgt(M.marks.home.door[0], M.marks.home.door[1]) + 1.0, float(M.marks.home.door[1]) + 3.4), Vector3(float(M.marks.home.door[0]) - 3.6, hgt(M.marks.home.door[0], M.marks.home.door[1]) + .4, float(M.marks.home.door[1]) + 2.4)],
		["item_food", Vector3(float(M.marks.kwik.x) + 5.2, hgt(M.marks.kwik.x, M.marks.kwik.z) + 1.1, float(M.marks.kwik.z) + 6.6), Vector3(float(M.marks.kwik.x) + 6.5, hgt(M.marks.kwik.x, M.marks.kwik.z) + .35, float(M.marks.kwik.z) + 5.6)],
		["homefront", Vector3(float(M.marks.home.door[0]) - 14, 3.2, float(M.marks.home.door[1]) + 9), Vector3(float(M.marks.home.door[0]), 2.0, float(M.marks.home.door[1]))],
		["woods", Vector3(-400, hgt(-400, 300) + 1.7, 300), Vector3(-380, hgt(-380, 290) + 1.6, 290)],
		["wood2", Vector3(-400, hgt(-400, 300) + 1.7, 300), Vector3(-420, hgt(-420, 312) + 1.2, 312)],
		["main_south", Vector3(lx + 16, 2.0, lz - 45), Vector3(lx + 12, 1.5, lz + 10)],
		["leones", Vector3(lx + 24, 1.8, lz + 14), Vector3(lx - 2, 2.0, lz)],
		["inside", Vector3(lx - 1.5, 1.6, lz + 3.5), Vector3(lx - 9, 1.2, lz - 1)],
		["fire", Vector3(lx + 22, 1.8, lz - 40), Vector3(lx + 2, 2.5, lz - 57)],
		["houses", Vector3(-690, 3, 250), Vector3(-704, 2, 215)],
		["high", Vector3(lx + 60, 45, lz + 60), Vector3(lx, 0, lz - 20)],
		["road_n", Vector3(lx + 15, 2.2, lz - 60), Vector3(lx + 30, 0, lz - 130)],
		["road_s", Vector3(lx + 13, 2.2, lz + 40), Vector3(lx + 6, 0, lz + 110)],
		["road_side", Vector3(-700, 2.2, 232), Vector3(-670, 0, 300)],
		["you", Vector3(lx + 20.5, 1.5, lz + 8.5), Vector3(lx + 17, 1.1, lz + 6)],
		["police", Vector3(float(M.marks.police[0]) + 17, 2.0, float(M.marks.police[1]) + 15), Vector3(float(M.marks.police[0]), 2.4, float(M.marks.police[1]) - 1)],
		["police2", Vector3(float(M.marks.police[0]) + 19, 2.0, float(M.marks.police[1]) - 9), Vector3(float(M.marks.police[0]), 2.0, float(M.marks.police[1]))],
		["new_cabin", Vector3(-677.0, 3.0, 725.2), Vector3(-662.0, 2.5, 718.2)],
		["new_cottage", Vector3(-679.4, 3.0, 664.6), Vector3(-694.4, 2.5, 671.6)],
		["new_oldwood", Vector3(-144.2, 3.0, 406.4), Vector3(-129.2, 2.5, 399.4)],
		["lot", Vector3(lx + 15, 6.5, lz + 20), Vector3(lx + 3, .3, lz + 4)],
		["lot2", Vector3(lx + 19, 1.7, lz - 14), Vector3(lx + 2, .6, lz + 2)],
		["start", Vector3(lx - 7.6, 1.75, lz + 2.4), Vector3(lx - 11.6, 1.0, lz - .6)],
		["booth", Vector3(lx - 6.2, 1.5, lz - 1.2), Vector3(lx - 3.3, .9, lz - 4.4)],
		["in1", Vector3(lx - 8, 1.6, lz - .6), Vector3(lx - 15, 1.1, lz - 6)],
		["in2", Vector3(lx - 8, 1.6, lz - .6), Vector3(lx - 15, 1.1, lz + 6)],
		["in3", Vector3(lx - 16, 1.7, lz - 5), Vector3(lx - 9, 1.0, lz + 3)],
		["in4", Vector3(lx - 16, 1.7, lz + 5), Vector3(lx - 9, 1.0, lz - 3)],
		["chief", Vector3(lx + 17, 1.6, lz - 24), Vector3(float(M.marks.police[0]) + 10.5, 1.2, float(M.marks.police[1]) + 2)],
		["door_out", Vector3(lx + 1.5, 1.5, lz + 1.5), Vector3(lx - 5, 1.0, lz - .6)],
		["door_side", Vector3(lx - 2.5, 1.2, lz - 5.5), Vector3(lx - 3.2, .6, lz - .6)],
		["door_in", Vector3(lx - 7.5, 1.5, lz - .6), Vector3(lx, .8, lz - .6)],
		["yard1", Vector3(-690, 2.2, 240), Vector3(-704, 1.5, 215)],
		["yard2", Vector3(-640, 2.0, 560), Vector3(-655, 1.2, 600)],
		["yard3", Vector3(-628, 2.0, 300), Vector3(-610, 1.2, 262)],
		["wall", Vector3(-400, 2.0, 318), Vector3(-340, 1.0, 330)],
		["academy", Vector3(-716, 2.2, 250), Vector3(-672, 5.0, 261.6)],
		["academy2", Vector3(-694, 1.7, 272), Vector3(-679, 4.0, 261.6)],
		["in_kwik", Vector3(float(M.marks.kwik.x) + .6, DEEP + 1.6, float(M.marks.kwik.z) + 3.0), Vector3(float(M.marks.kwik.x) - 1.5, DEEP + 1.0, float(M.marks.kwik.z) - 2)],
		["in_kwik2", Vector3(float(M.marks.kwik.x) - 5, DEEP + 1.7, float(M.marks.kwik.z) - 2.2), Vector3(float(M.marks.kwik.x) + 4.6, DEEP + 1.1, float(M.marks.kwik.z) + 1.5)],
		["in_police", Vector3(float(M.marks.police[0]) + 3, DEEP + 1.6, float(M.marks.police[1]) + 3.3), Vector3(float(M.marks.police[0]) - 2.4, DEEP + 1.2, float(M.marks.police[1]) - .5)],
		["in_police2", Vector3(float(M.marks.police[0]) - 4, DEEP + 1.6, float(M.marks.police[1]) + 3), Vector3(float(M.marks.police[0]) + 3.5, DEEP + 1.1, float(M.marks.police[1]) - 2.5)],
		["yard4", Vector3(-646, 1.7, 575), Vector3(-660, 1.0, 590)],
		["yard5", Vector3(-640, 6, 610), Vector3(-665, 0, 640)],
		["yard6", Vector3(-722, 1.7, 300), Vector3(-712, 1.0, 316)],
		["dog", Vector3(lx - 4.2, 1.0, lz + 1.2), Vector3(lx - 6, .5, lz + 1.4)],
		["town1", Vector3(lx + 12, 1.7, lz + 62), Vector3(lx + 22, 1.5, lz + 20)],
		["town2", Vector3(-640, 1.7, 372), Vector3(-628, 3.5, 350)],
		["town3", Vector3(-655, 9, 610), Vector3(-675, 0, 650)],
		["town4", Vector3(-700, 1.7, 345), Vector3(-715, 1.5, 318)],
		["cumston", Vector3(float(M.marks.cumston[0]) - 34, 2.0, float(M.marks.cumston[1]) + 16), Vector3(float(M.marks.cumston[0]), 8.5, float(M.marks.cumston[1]) - 2)],
		["cumston2", Vector3(float(M.marks.cumston[0]) - 22, 1.7, float(M.marks.cumston[1]) - 9), Vector3(float(M.marks.cumston[0]) - 2, 6, float(M.marks.cumston[1]) + 2)],
		["kwik", Vector3(float(M.marks.kwik.x) + 5, 1.7, float(M.marks.kwik.z) + 21), Vector3(float(M.marks.kwik.x), 2.6, float(M.marks.kwik.z))],
		["car2", Vector3(-643.5, 1.4, 497), Vector3(-650.5, .7, 492)],
		["car3", Vector3(-646, 1.4, 425), Vector3(-650.5, .7, 431)],
		["store", Vector3(float(M.marks.store[0]) - 13, 1.7, float(M.marks.store[1]) + 5), Vector3(float(M.marks.store[0]), 3.2, float(M.marks.store[1]))],
		["bakery", Vector3(float(M.marks.bakery[0]) - 12, 1.7, float(M.marks.bakery[1]) - 5), Vector3(float(M.marks.bakery[0]), 3.2, float(M.marks.bakery[1]))],
		["shops", Vector3(lx + 14, 1.7, lz + 30), Vector3(float(M.marks.townoff[0]), 3, float(M.marks.townoff[1]))],
	]
	cam.get_parent().remove_child(cam)
	add_child(cam)
	var only := OS.get_cmdline_user_args()
	for s in views:
		if only.size() > 2 and not Array(String(only[2]).split(",")).any(func(pre): return String(s[0]).begins_with(pre)):
			continue
		var p: Vector3 = s[1]
		var t: Vector3 = s[2]
		cam.global_position = Vector3(p.x, hgt(p.x, p.z) + p.y, p.z) if p.y > -40 else p
		cam.look_at(Vector3(t.x, hgt(t.x, t.z) + t.y, t.z) if p.y > -40 else t)
		if String(s[0]).begins_with("door_"):
			player.position = Vector3(lx - 4.0, hgt(lx, lz) + .3, lz - .6)
			for q in 30:
				_doors(.1)
		if s[0] == "dog":
			dog.position = Vector3(lx + 1.5, hgt(lx + 1.5, lz + 2.5), lz + 2.5)
			dog.rotation.y = .9
			dog_ph = 1.0
			_dogpose(0.0, true, .1)
			cam.global_position = dog.position + Vector3(1.0, .6, 1.2)
			cam.look_at(dog.position + Vector3(0, .45, 0))
		flakes.global_position = cam.global_position + Vector3(0, 11, 0)
		flakes.visible = p.y > -40
		speech.text = ""
		for i in 70:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, s[0]], .88)
	get_tree().quit()

# straight-down pictures with the fog off, for checking roads: godot --path godot -- top <folder>
func _top(dir: String) -> void:
	shooting = true
	get_window().always_on_top = true
	var en: Environment = get_viewport().find_world_3d().environment if get_viewport().find_world_3d().environment else null
	for w in find_children("*", "WorldEnvironment", true, false):
		en = w.environment
	en.fog_enabled = false
	en.ambient_light_energy = 2.5
	speech.text = ""
	flakes.visible = false
	cam.get_parent().remove_child(cam)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 600
	for v in [["diner", -650, 440, 90], ["kwik", -650, 330, 90], ["downtown", -650, 440, 300], ["north", -600, 150, 520], ["east", -330, 380, 520], ["south", -640, 650, 420], ["close", -650, 440, 110]]:
		cam.size = v[3]
		cam.global_position = Vector3(v[1], 250, v[2])
		cam.rotation = Vector3(-PI / 2, 0, 0)
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/top_%s.jpg" % [dir, v[0]], .9)
	get_tree().quit()

# speed test: godot --path godot -- bench
func _bench() -> void:
	shooting = true
	get_window().always_on_top = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var L: Array = M.marks.leones
	var views := [["street", Vector3(float(L[0]) + 17, 1.6, float(L[1]) + 6), Vector3(float(L[0]), 1.5, float(L[1]) - 30)], ["inside", Vector3(float(L[0]) - 6, 1.6, float(L[1]) + 1), Vector3(float(L[0]) - 10, 1.2, float(L[1]) - 4)], ["woods", Vector3(-400, 1.6, 300), Vector3(-300, 3, 250)]]
	cam.get_parent().remove_child(cam)
	add_child(cam)
	for v in views:
		var p: Vector3 = v[1]
		var t: Vector3 = v[2]
		cam.global_position = Vector3(p.x, hgt(p.x, p.z) + p.y, p.z)
		cam.look_at(Vector3(t.x, hgt(t.x, t.z) + t.y, t.z))
		for i in 60:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		for i in 120:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 120000.0
		print("BENCH %s: %.1f ms/frame (%.0f fps), draw calls %d, triangles %d" % [v[0], ms, 1000.0 / ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
