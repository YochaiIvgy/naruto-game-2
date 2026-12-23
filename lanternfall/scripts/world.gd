class_name World
extends Node3D
## Builds the whole map in code: terrain, water, the town of Mizuakari and the wilds around it.

const SIZE := 1200.0
const CELL := 24.0               # patches the landing spots are kept in
const N := 400
const STEP := SIZE / N
const LAKE := Vector2(0, 215)
const FALLS_Z := -432.0

var heights := PackedFloat32Array()
var mask: Image
var wisp_spots: Array[Vector3] = []
var updrafts: Array[Vector3] = []
var windmills: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var spires: Array[Vector4] = []   # x, top height, z, radius
var regions := [
	["Stillbell Lake", Vector2(0, 215), 118.0], ["Mizuakari", Vector2(0, -15), 145.0],
	["The Needles", Vector2(345, -30), 135.0], ["Cloudpine Wood", Vector2(-330, 40), 165.0],
	["Threadfall", Vector2(0, -430), 110.0], ["Stair Fields", Vector2(270, -300), 130.0],
	["Whisper Grove", Vector2(255, 270), 120.0], ["Windmill Ridge", Vector2(-260, -290), 125.0]]

var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _mat: ShaderMaterial
var _leaf: ShaderMaterial
var water_mat: ShaderMaterial
var _leaf_chunks := {}
var _props := {}
var _prop_mesh := {}
var _n3 := FastNoiseLite.new()
var _chunks := {}
var perches := {}                 # cell -> landing spots for the chain jump: [position, kind, radius, checked]
enum P { TOP, CROWN, TRUNK }      # solid top, leafy treetop, side of a trunk
var _blocked: Array[Vector3] = [] # x, z, radius that trees must avoid
var _paths := [
	[Vector2(24, -130), Vector2(34, -200), Vector2(48, -280), Vector2(40, -360), Vector2(30, -415)],
	[Vector2(125, -30), Vector2(200, -45), Vector2(262, -30), Vector2(330, -30)],
	[Vector2(-125, -30), Vector2(-190, -20), Vector2(-250, 20), Vector2(-330, 40), Vector2(-400, 60)],
	[Vector2(34, -200), Vector2(120, -240), Vector2(200, -290), Vector2(270, -300)],
	[Vector2(-190, -20), Vector2(-215, -120), Vector2(-240, -220), Vector2(-262, -290)],
	[Vector2(125, 60), Vector2(180, 130), Vector2(220, 210), Vector2(255, 270)]]


func ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func river_x(z: float) -> float:
	return sin((z + 130.0) * 0.021) * 34.0 * ss(-130.0, -230.0, z)


func _calc(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var a := _n1.get_noise_2d(x, z)
	var b := _n2.get_noise_2d(x, z)
	var h := 13.0 + a * 17.0 + b * 4.0
	var m := ss(395.0, 600.0, r + a * 50.0)
	var peak := 0.5 + 0.5 * _n3.get_noise_2d(x, z) / 0.55
	h += m * (26.0 + 150.0 * clampf(peak, 0.0, 1.15) * m)
	if m > 0.02: # rock shelves with green tops
		var sh := h / 17.0 + a * 0.6
		h = lerpf(h, (floorf(sh) + ss(0.45, 0.95, sh - floorf(sh)) - a * 0.6) * 17.0, 0.62 * ss(0.02, 0.25, m))
	# stepped fields
	var tm := 1.0 - ss(85.0, 130.0, Vector2(x - 270, z + 300).length())
	if tm > 0.0:
		var th := h + 12.0 + (x - 270.0) * 0.10 - (z + 300.0) * 0.10
		h = lerpf(h, floorf(th / 4.0) * 4.0 + ss(0.72, 1.0, fposmod(th, 4.0) / 4.0) * 4.0, tm)
	# windmill ridge
	h += 26.0 * exp(-pow(Vector2(x + 260, z + 290).length() / 75.0, 2.0))
	# plateau behind the waterfall
	h = maxf(h, 52.0 * ss(FALLS_Z + 2.0, FALLS_Z - 5.0, z) * (1.0 - ss(75.0, 130.0, absf(x - river_x(FALLS_Z)))))
	# river valley
	if z < -110.0 and z > FALLS_Z - 2.0:
		h = lerpf(-3.0, h, ss(7.0, 46.0, absf(x - river_x(z))))
	# town shelf
	var dt := Vector2(maxf(absf(x) - 126.0, 0.0), maxf(absf(z + 14.0) - 116.0, 0.0)).length()
	h = lerpf(3.0, h, ss(0.0, 75.0, dt))
	# canal
	if z > -131.0 and z < 118.0 and absf(x) < 7.5: h = -3.0
	# lake and its island
	var dl := Vector2(x, z).distance_to(LAKE)
	h = lerpf(-7.0, h, ss(92.0, 122.0, dl + b * 7.0 * ss(20.0, 60.0, absf(x))))
	h = lerpf(3.4, h, ss(25.0, 36.0, dl))
	return h


func _perch(p: Vector3, kind := P.TOP, r := 0.0, out := Vector3.ZERO) -> void:
	var k := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	if not perches.has(k): perches[k] = []
	perches[k].append([p, kind, r, 0, out])


## More places to look at and zip to. Kept apart from the perches, which the zigzag planner uses.
var extras := {}

func _extra(p: Vector3, kind := P.TOP, r := 0.0, out := Vector3.ZERO) -> void:
	var k := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	if not extras.has(k): extras[k] = []
	extras[k].append([p, kind, r, 0, out])


func perches_near(p: Vector3, reach: float) -> Array:
	var out := []
	for x in range(floori((p.x - reach) / 24.0), floori((p.x + reach) / 24.0) + 1):
		for z in range(floori((p.z - reach) / 24.0), floori((p.z + reach) / 24.0) + 1):
			out.append_array(perches.get(Vector2i(x, z), []))
	return out


func height(x: float, z: float) -> float:
	var fx := clampf((x + SIZE * 0.5) / STEP, 0.0, N - 0.001)
	var fz := clampf((z + SIZE * 0.5) / STEP, 0.0, N - 0.001)
	var i := int(fx)
	var j := int(fz)
	var w := N + 1
	var k := j * w + i
	return lerpf(lerpf(heights[k], heights[k + 1], fx - i), lerpf(heights[k + w], heights[k + w + 1], fx - i), fz - j)


func _path_dist(p: Vector2) -> float:
	var best := 1e9
	for path: Array in _paths:
		for i in path.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])))
	return best


func build() -> void:
	_rng.seed = 71023
	_n1.seed = 11; _n1.frequency = 0.0042; _n1.fractal_octaves = 4
	_n2.seed = 29; _n2.frequency = 0.021; _n2.fractal_octaves = 2
	_n3.seed = 5; _n3.frequency = 0.0046; _n3.fractal_octaves = 3; _n3.fractal_gain = 0.38
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/world.gdshader")
	_tex(_mat, ["roof", "wood", "plaster", "blocks", "cliff", "bark", "paving"])
	_leaf = ShaderMaterial.new()
	_leaf.shader = load("res://shaders/leaf.gdshader")
	_leaf.set_shader_parameter("leaves", load("res://assets/tex/leaves.png"))
	_terrain()
	_water()
	_town()
	_tower()
	_needles()
	_windmills()
	_dress_town()
	_flush_chunks()
	_forests()
	_wild_props()
	_flush_props()


func _tex(m: ShaderMaterial, names: Array) -> void:
	for n: String in names:
		m.set_shader_parameter(n + "_c", load("res://assets/tex/%s_c.jpg" % n))
		m.set_shader_parameter(n + "_n", load("res://assets/tex/%s_n.jpg" % n))


# ---------------------------------------------------------------- terrain
func _terrain() -> void:
	var w := N + 1
	heights.resize(w * w)
	mask = Image.create(w, w, false, Image.FORMAT_RGBA8)
	for j in w:
		for i in w:
			heights[j * w + i] = _calc(i * STEP - SIZE * 0.5, j * STEP - SIZE * 0.5)
	for j in w:
		for i in w:
			var x := i * STEP - SIZE * 0.5
			var z := j * STEP - SIZE * 0.5
			var h := heights[j * w + i]
			var p := Vector2(x, z)
			var town := 1.0 if absf(x) < 118.0 and z > -132.0 and z < 97.0 else 0.0
			if p.distance_to(LAKE) < 20.0: town = 1.0
			if absf(x + 80.0) < 9.0 and absf(z + 6.0) < 9.0: town = 0.0
			var path := 1.0 - ss(2.5, 6.0, _path_dist(p))
			var i0 := maxi(i - 1, 0); var i1 := mini(i + 1, N)
			var j0 := maxi(j - 1, 0); var j1 := mini(j + 1, N)
			var sl := Vector2(heights[j * w + i1] - heights[j * w + i0], heights[j1 * w + i] - heights[j0 * w + i]).length() / (2.0 * STEP)
			var grass := (1.0 - town) * (1.0 - path) * (1.0 - ss(0.55, 0.85, sl)) * ss(0.9, 1.7, h)
			var forest := 1.0 - ss(110.0, 185.0, p.distance_to(Vector2(-330, 40)))
			mask.set_pixel(i, j, Color(path, grass, town, forest))
	var mt := ImageTexture.create_from_image(mask)
	var ht := ImageTexture.create_from_image(Image.create_from_data(w, w, false, Image.FORMAT_RF, heights.to_byte_array()))
	var tm := ShaderMaterial.new()
	tm.shader = load("res://shaders/terrain.gdshader")
	tm.set_shader_parameter("mask_tex", mt)
	_tex(tm, ["grass", "forest", "path", "paving", "cliff"])
	var cells := 50
	for cj in N / cells:
		for ci in N / cells:
			var vs := PackedVector3Array()
			var ns := PackedVector3Array()
			var id := PackedInt32Array()
			for j in cells + 1:
				for i in cells + 1:
					var gi := ci * cells + i
					var gj := cj * cells + j
					var k := gj * w + gi
					vs.append(Vector3(gi * STEP - SIZE * 0.5, heights[k], gj * STEP - SIZE * 0.5))
					var hx := heights[gj * w + mini(gi + 1, N)] - heights[gj * w + maxi(gi - 1, 0)]
					var hz := heights[mini(gj + 1, N) * w + gi] - heights[maxi(gj - 1, 0) * w + gi]
					ns.append(Vector3(-hx, 2.0 * STEP, -hz).normalized())
			for j in cells:
				for i in cells:
					var a := j * (cells + 1) + i
					id.append_array([a, a + 1, a + cells + 1, a + 1, a + cells + 2, a + cells + 1])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_NORMAL] = ns; arr[Mesh.ARRAY_INDEX] = id
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, tm)
			var mi := MeshInstance3D.new()
			mi.mesh = m
			add_child(mi)
	var hs := HeightMapShape3D.new()
	hs.map_width = w; hs.map_depth = w
	var scaled := PackedFloat32Array()
	scaled.resize(heights.size())
	for i in heights.size(): scaled[i] = heights[i] / STEP
	hs.map_data = scaled
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3.ONE * STEP
	body.add_child(cs)
	add_child(body)
	_grass(ht, mt)


func _grass(ht: Texture2D, mt: Texture2D) -> void:
	var b := MeshBuilder.new()
	var vs := PackedVector3Array(); var us := PackedVector2Array(); var ns := PackedVector3Array(); var id := PackedInt32Array()
	for k in 9:
		var d := Vector3(cos(k * 1.7), 0, sin(k * 1.7))
		var o := Vector3(cos(k * 2.4 + 1.0), 0, sin(k * 2.4 + 1.0)) * (0.05 + 0.028 * k)
		var ln := 0.24 + 0.05 * ((k * 5) % 9)
		var s := vs.size()
		var bend := Vector3(-d.z, 0, d.x) * 0.16
		vs.append_array([o - d * 0.017, o + d * 0.017, o - d * 0.013 + bend * 0.35 + Vector3(0, ln * 0.55, 0), o + d * 0.013 + bend * 0.35 + Vector3(0, ln * 0.55, 0), o + bend + Vector3(0, ln, 0)])
		us.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 0.55), Vector2(1, 0.55), Vector2(0.5, 1)])
		for q in 5: ns.append(Vector3.UP)
		id.append_array([s, s + 2, s + 1, s + 1, s + 2, s + 3, s + 2, s + 4, s + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_NORMAL] = ns; arr[Mesh.ARRAY_TEX_UV] = us; arr[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/grass.gdshader")
	gm.set_shader_parameter("height_tex", ht)
	gm.set_shader_parameter("mask_tex", mt)
	gm.set_shader_parameter("area", 94.0)
	m.surface_set_material(0, gm)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = 80000
	for i in mm.instance_count:
		var bs := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.35))
		mm.set_instance_transform(i, Transform3D(bs, Vector3(_rng.randf_range(-47, 47), 0, _rng.randf_range(-47, 47))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(1400, 400, 1400))
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)


func _water() -> void:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	var pm := PlaneMesh.new()
	pm.size = Vector2(SIZE, SIZE)
	pm.material = wm
	water_mat = wm
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/falls.gdshader")
	var top := 52.0
	var x := river_x(FALLS_Z)
	for k in 3:
		var q := QuadMesh.new()
		q.size = Vector2([22.0, 13.0, 7.0][k], top + 2.0)
		q.material = fm
		var f := MeshInstance3D.new()
		f.mesh = q
		f.position = Vector3(x + [0.0, -2.0, 4.0][k], top * 0.5, FALLS_Z + 4.0 + k * 0.7)
		f.rotation.x = -0.05
		add_child(f)
	updrafts.append(Vector3(x, 0, FALLS_Z + 14.0))
	wisp_spots.append(Vector3(x, top + 3.0, FALLS_Z - 9.0))
	wisp_spots.append(Vector3(x, 1.6, FALLS_Z + 22.0))


# ---------------------------------------------------------------- helpers
func _mb(p: Vector3) -> MeshBuilder:
	var k := Vector2i(floori(p.x / 60.0), floori(p.z / 60.0))
	if not _chunks.has(k): _chunks[k] = MeshBuilder.new()
	return _chunks[k]


func _flush_chunks() -> void:
	for k in _chunks:
		var b: MeshBuilder = _chunks[k]
		if b.v.is_empty(): continue
		var mi := MeshInstance3D.new()
		mi.mesh = b.mesh(_mat)
		add_child(mi)
		if b.faces.is_empty(): continue
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = b.shape()
		body.add_child(cs)
		add_child(body)
	_chunks.clear()
	for k in _leaf_chunks:
		var mi := MeshInstance3D.new()
		mi.mesh = _leaf_chunks[k].mesh(_leaf)
		mi.visibility_range_end = 260.0
		add_child(mi)
	_leaf_chunks.clear()


func _lb(p: Vector3) -> MeshBuilder:
	var k := Vector2i(floori(p.x / 60.0), floori(p.z / 60.0))
	if not _leaf_chunks.has(k): _leaf_chunks[k] = MeshBuilder.new()
	return _leaf_chunks[k]


const BUSH := ["4f7a2c", "5f8a30", "43702f", "6d8f38"]

func _bush(p: Vector3, s := 1.0, flower := "") -> void:
	var b := _lb(p)
	var col := Color(BUSH[_rng.randi() % BUSH.size()])
	var core := p + Vector3(0, 0.1, 0)
	b.puff(p + Vector3(0, 0.42 * s, 0), Vector3(0.85, 0.62, 0.85) * s, int(20 + 12 * s), 0.72 * s, col, 0, core, -0.35, 0.35)
	b.puff(p + Vector3(_rng.randf_range(-0.7, 0.7), 0.30, _rng.randf_range(-0.7, 0.7)) * s, Vector3(0.6, 0.45, 0.6) * s, 14, 0.62 * s, col, 0, core, -0.35, 0.35)
	if flower != "": b.puff(p + Vector3(0, 0.5 * s, 0), Vector3(0.95, 0.68, 0.95) * s, 14, 0.7 * s, Color(flower), 3, core, 0.0, 0.35)


## Vines creeping over a wall. t faces outwards along +Z.
func _ivy(t: Transform3D, w: float, h: float, amount: int) -> void:
	var b := _lb(t.origin)
	var col := Color(BUSH[_rng.randi() % BUSH.size()]).darkened(0.08)
	for i in amount:
		var x := _rng.randf_range(-1, 1)
		var y := pow(_rng.randf(), 1.5) * (1.0 - absf(x) * 0.6)
		var f := t.basis * Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.1, 0.5), 1)
		var c := col * _rng.randf_range(0.85, 1.15)
		c.a = 0.75
		b.card(t * Vector3(x * w * 0.5, y * h, 0.07 + _rng.randf() * 0.14), f, _rng.randf_range(0.55, 0.95), f + Vector3(0, 0.4, 0), c, 0, 0.12)


# ---------------------------------------------------------------- scanned props (Poly Haven, CC0)
func _prop(kind: String, t: Transform3D, part := -1, reach := 95.0) -> void:
	if not _prop_mesh.has(kind):
		var root: Node = load("res://assets/props/%s/%s.gltf" % [kind, kind]).instantiate()
		var list := []
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false): list.append(mi.mesh)
		_prop_mesh[kind] = list
		root.free()
	var all: Array = _prop_mesh[kind]
	for i in all.size():
		if part >= 0 and i != part % all.size(): continue
		var key := [kind, i, Vector2i(floori(t.origin.x / 70.0), floori(t.origin.z / 70.0)), reach]
		if not _props.has(key): _props[key] = []
		_props[key].append(t)


func _flush_props() -> void:
	for key: Array in _props:
		var ts: Array = _props[key]
		var o := Vector3.ZERO
		for t: Transform3D in ts: o += t.origin / ts.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _prop_mesh[key[0]][key[1]]
		mm.instance_count = ts.size()
		for i in ts.size(): mm.set_instance_transform(i, Transform3D(ts[i].basis, ts[i].origin - o))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = o
		mi.visibility_range_end = key[3]
		mi.visibility_range_end_margin = 8.0
		add_child(mi)
	_props.clear()


func _solid_box(p: Vector3, s: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = s
	cs.shape = bs
	body.add_child(cs)
	body.transform = _at(p + Vector3(0, s.y * 0.5, 0), yaw)
	add_child(body)


## A little cluster of everyday things standing against a wall.
func _clutter(t: Transform3D) -> void:
	var y := t.basis.get_euler().y
	var put := func(kind: String, x: float, z: float, s := 1.0) -> void:
		_prop(kind, t * Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * s), Vector3(x, 0, z)))
	match _rng.randi() % 5:
		0:
			put.call("wine_barrel_01", -0.5, 0.1); put.call("wine_barrel_01", 0.3, 0.2, 0.86); put.call("wooden_bucket_02", 0.95, 0.35)
			_solid_box(t * Vector3(-0.1, 0, 0.1), Vector3(1.4, 0.88, 0.6), y)
		1:
			put.call("wooden_crate_02", 0.0, 0.1, 1.1); put.call("wooden_crate_01", 1.15, 0.2, 1.1); put.call("wicker_basket_01", -0.95, 0.3, 1.3)
			_solid_box(t * Vector3(0.4, 0, 0.1), Vector3(2.0, 0.5, 0.6), y)
		2:
			put.call("antique_ceramic_vase_01", -0.4, 0.2, 1.5); put.call("antique_ceramic_vase_01", 0.1, 0.1, 1.9); put.call("potted_plant_04", 0.65, 0.2, 2.2)
		3:
			put.call("wine_barrel_01", 0.0, 0.1); put.call("wooden_crate_01", 0.9, 0.15, 1.1)
			_solid_box(t * Vector3(0.4, 0, 0.1), Vector3(1.5, 0.6, 0.6), y)
		4:
			_bush(t * Vector3(0, 0, 0.25), 0.75, ["", "e9a7b4", "f3e6d0"][_rng.randi() % 3])


func _at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


func _lantern(b: MeshBuilder, p: Vector3, s := 1.0, col := Color("ffb45e")) -> void:
	b.lathe(_at(p), [Vector4(-0.34 * s, 0.13 * s, 0.13 * s, 0), Vector4(-0.2 * s, 0.25 * s, 0.25 * s, 0), Vector4(0.2 * s, 0.25 * s, 0.25 * s, 0), Vector4(0.34 * s, 0.13 * s, 0.13 * s, 0)], 8, col, MeshBuilder.LANTERN, false)
	b.cyl(_at(p + Vector3(0, 0.33 * s, 0)), 0.15 * s, 0.15 * s, 0.07 * s, Color("2c2226"), MeshBuilder.PLAIN, false, 6)


func _lamp(p: Vector3, r := 13.0) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color("ffac5c")
	l.omni_range = r
	l.light_energy = 0.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 120.0
	add_child(l)
	lamps.append(l)


func _post(p: Vector3) -> void:
	var b := _mb(p)
	b.box(_at(p + Vector3(0, 1.6, 0)), Vector3(0.18, 3.2, 0.18), Color("5a4032"), MeshBuilder.WOOD)
	b.box(_at(p + Vector3(0, 3.1, 0)), Vector3(1.1, 0.12, 0.12), Color("5a4032"), MeshBuilder.WOOD)
	_lantern(b, p + Vector3(0.42, 2.66, 0), 0.9)
	_lantern(b, p + Vector3(-0.42, 2.66, 0), 0.9)
	_perch(p + Vector3(0, 3.2, 0))


func _bridge(a: Vector3, c: Vector3, width: float, arch: float, rail := true) -> void:
	var len := a.distance_to(c)
	var segs := maxi(6, int(len / 2.2))
	var dir := (c - a).normalized()
	var side := dir.cross(Vector3.UP).normalized() * width * 0.5
	var wood := Color("8a6242")
	var red := Color("3f6a66")
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(c, t) + Vector3(0, sin(t * PI) * arch, 0)
		var b := _mb(p)
		b.beam(prev - Vector3(0, 0.15, 0), p - Vector3(0, 0.15, 0), width, 0.3, wood)
		if rail:
			for s: float in [-1.0, 1.0]:
				b.beam(prev + side * s + Vector3(0, 0.95, 0), p + side * s + Vector3(0, 0.95, 0), 0.16, 0.14, red, MeshBuilder.WOOD)
				if i % 2 == 0: b.box(_at(p + side * s + Vector3(0, 0.45, 0)), Vector3(0.16, 1.0, 0.16), red, MeshBuilder.WOOD)
		if arch > 0.0 and len > 30.0 and i % 4 == 0 and i < segs:
			for s: float in [-1.0, 1.0]:
				b.box(_at(Vector3(p.x, p.y * 0.5 - 4.0, p.z) + side * s * 0.9), Vector3(0.4, p.y + 7.4, 0.4), wood.darkened(0.3), MeshBuilder.WOOD)
		prev = p


func _rope(a: Vector3, c: Vector3, sag: float, lanterns: int, tint := Color("ffb45e")) -> void:
	var segs := 14
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(c, t) - Vector3(0, sin(t * PI) * sag, 0)
		_mb(p).beam(prev, p, 0.05, 0.05, Color("2c2226"), MeshBuilder.PLAIN, false) # not solid: it would snag jumps
		prev = p
	for i in lanterns:
		var t := (i + 1.0) / (lanterns + 1.0)
		var p := a.lerp(c, t) - Vector3(0, sin(t * PI) * sag + 0.45, 0)
		_lantern(_mb(p), p, 1.0, tint if i % 2 == 0 else Color("ff8a66"))


# ---------------------------------------------------------------- town
const WALLS := ["e3cfa6", "d9bd8c", "dccfb4", "cfa57a", "c9c3a4", "d8b48a"]
const ROOFS := ["4c626a", "56504e", "8a4a36", "6d5a4a", "4d6058", "9a6038"]
const CLOTHS := ["b0452f", "2c6b72", "c98a2b", "71405f", "4d7350"]


func _house(p: Vector3, yaw: float, w: float, d: float, floors: int) -> void:
	var b := _mb(p)
	var t := _at(p, yaw)
	var wall := Color(WALLS[_rng.randi() % WALLS.size()])
	var tile := Color(ROOFS[_rng.randi() % ROOFS.size()]).lightened(_rng.randf() * 0.08)
	var cloth := Color(CLOTHS[_rng.randi() % CLOTHS.size()])
	var wood := Color("6a4a36").lightened(_rng.randf() * 0.12)
	var fh := 3.3
	b.box(t * _at(Vector3(0, 0.1, 0)), Vector3(w + 0.7, 0.8, d + 0.7), Color("a0967f"), MeshBuilder.STONE)
	var y := 0.5
	var fw := w
	var fd := d
	for f in floors:
		b.box(t * _at(Vector3(0, y + fh * 0.5, 0)), Vector3(fw, fh, fd), wall, MeshBuilder.PLASTER)
		b.box(t * _at(Vector3(0, y + 0.55, 0)), Vector3(fw + 0.08, 1.1, fd + 0.08), wood.lightened(0.12), MeshBuilder.WOOD)
		b.box(t * _at(Vector3(0, y + fh - 0.12, 0)), Vector3(fw + 0.16, 0.24, fd + 0.16), wood, MeshBuilder.WOOD)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.box(t * _at(Vector3(sx * fw * 0.5, y + fh * 0.5, sz * fd * 0.5)), Vector3(0.28, fh, 0.28), wood, MeshBuilder.WOOD)
		for side in 4:
			var along := fw if side < 2 else fd
			var off := (fd if side < 2 else fw) * 0.5
			var st := _at(Vector3.ZERO, [0.0, PI, PI * 0.5, -PI * 0.5][side])
			var cnt := maxi(1, int(along / 3.4))
			for i in cnt:
				var x := (i + 0.5 - cnt * 0.5) * along / cnt
				if f == 0 and side == 0 and i == cnt / 2:
					b.box(t * st * _at(Vector3(x, y + 1.15, off + 0.03)), Vector3(1.9, 2.3, 0.14), Color("f1dfb4"), MeshBuilder.WINDOW, false)
					b.box(t * st * _at(Vector3(x, y + 2.42, off + 0.08)), Vector3(2.3, 0.18, 0.3), wood, MeshBuilder.WOOD, false)
					for q in 3:
						b.box(t * st * _at(Vector3(x + (q - 1) * 0.68, y + 2.0, off + 0.24)), Vector3(0.62, 0.72, 0.04), cloth, MeshBuilder.CLOTH, false)
					if _rng.randf() < 0.55: _awning(b, t * st * _at(Vector3(x, y + 2.75, off)), minf(along - 0.8, 4.6), cloth)
					if _rng.randf() < 0.45: _banner(b, t * st * _at(Vector3(x - 2.1, y + 2.9, off + 0.75)), Color(CLOTHS[_rng.randi() % CLOTHS.size()]))
					_lantern(b, t * st * Vector3(x + 1.5, y + 2.1, off + 0.45), 0.85)
				elif _rng.randf() < 0.82:
					b.box(t * st * _at(Vector3(x, y + 1.85, off + 0.03)), Vector3(1.6, 1.15, 0.12), Color("f1dfb4"), MeshBuilder.WINDOW, false)
					b.box(t * st * _at(Vector3(x, y + 1.22, off + 0.1)), Vector3(1.9, 0.14, 0.26), wood, MeshBuilder.WOOD, false)
					if _rng.randf() < 0.18:
						b.box(t * st * _at(Vector3(x, y + 1.05, off + 0.12)), Vector3(1.0, 0.9, 0.05), cloth, MeshBuilder.CLOTH, false)
			if f == 0 and side != 0 and _rng.randf() < 0.16: _ivy(t * st * _at(Vector3(_rng.randf_range(-0.2, 0.2) * along, 0.2, off)), along * 0.8, 3.2, 54)
			if f == 0:
				for e: float in [-0.40, 0.40]:
					if _rng.randf() < 0.66: _clutter(t * st * _at(Vector3(e * along, 0.0, off + 0.72)))
			if f == 1 and side == 0 and _rng.randf() < 0.6: _balcony(b, t * st * _at(Vector3(0, y, off)), along * 0.8, wood)
		_rafters(b, t * _at(Vector3(0, y + fh - 0.02, 0)), fw, fd, 0.95, wood)
		y += fh
		if f < floors - 1:
			b.roof(t * _at(Vector3(0, y - 0.15, 0)), Vector2(fw * 0.5 + 1.15, fd * 0.5 + 1.15), Vector2(fw * 0.5 - 0.35, fd * 0.5 - 0.35), 0.85, 0.28, tile, wood)
			fw -= 0.9
			fd -= 0.9
			y += 0.35
	var long := maxf(fw, fd) * 0.5
	var short := minf(fw, fd) * 0.5
	var rl := maxf(long - short * 0.75, 0.6)
	var rh := short * 0.85 + 0.7
	var inner := Vector2(rl, 0.12) if fw >= fd else Vector2(0.12, rl)
	b.roof(t * _at(Vector3(0, y - 0.1, 0)), Vector2(fw * 0.5 + 1.35, fd * 0.5 + 1.35), inner, rh, 0.55, tile, wood)
	var rs := Vector3(rl * 2.0 + 0.7, 0.3, 0.42) if fw >= fd else Vector3(0.42, 0.3, rl * 2.0 + 0.7)
	b.box(t * _at(Vector3(0, y + rh, 0)), rs, tile.darkened(0.25))
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * (rl + 0.3), y + rh + 0.2, 0) if fw >= fd else Vector3(0, y + rh + 0.2, s * (rl + 0.3))
		b.box(t * _at(e), Vector3(0.4, 0.55, 0.4), tile.darkened(0.35))
		_perch(t * (e + Vector3(0, 0.28, 0)))
		for q: float in [-1.0, 1.0]: _perch(t * Vector3(s * (fw * 0.5 + 0.85), y + 0.3, q * (fd * 0.5 + 0.85)))
	_blocked.append(Vector3(p.x, p.z, maxf(w, d) * 0.75))
	if _rng.randf() < 0.13: wisp_spots.append(p + Vector3(0, y + rh + 1.4, 0))


func _rafters(b: MeshBuilder, t: Transform3D, w: float, d: float, out: float, wood: Color) -> void:
	for side in 2:
		var along := w if side == 0 else d
		var off := (d if side == 0 else w) * 0.5
		var cnt := int(along / 0.85)
		for s: float in [-1.0, 1.0]:
			for i in cnt + 1:
				var x := (float(i) / cnt - 0.5) * along
				var q := Vector3(x, -0.06, s * (off + out * 0.5)) if side == 0 else Vector3(s * (off + out * 0.5), -0.06, x)
				b.box(t * _at(q), Vector3(0.11, 0.13, out) if side == 0 else Vector3(out, 0.13, 0.11), wood.darkened(0.12), MeshBuilder.WOOD, false)


func _awning(b: MeshBuilder, t: Transform3D, w: float, cloth: Color) -> void:
	var n := maxi(3, int(w / 0.55))
	for i in n:
		var c := cloth if i % 2 == 0 else Color("e2d2ad")
		var x := (i + 0.5 - n * 0.5) * w / n
		b.box(t * Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(x, -0.30, 0.78)), Vector3(w / n, 0.05, 1.7), c, MeshBuilder.CLOTH, false)
		b.box(t * _at(Vector3(x, -0.80, 1.55)), Vector3(w / n - 0.03, 0.30, 0.03), c, MeshBuilder.CLOTH, false)
	for s: float in [-1.0, 1.0]: b.beam(t * Vector3(s * w * 0.48, -1.25, 0.05), t * Vector3(s * w * 0.48, -0.66, 1.5), 0.07, 0.07, Color("5a3f2f"), MeshBuilder.WOOD, false)


func _banner(b: MeshBuilder, t: Transform3D, col: Color) -> void:
	b.box(t * _at(Vector3(0, 0.05, -0.2)), Vector3(0.08, 0.08, 1.5), Color("4a3428"), MeshBuilder.WOOD, false)
	b.box(t * _at(Vector3(0, -0.95, 0)), Vector3(0.05, 1.9, 0.62), col, MeshBuilder.CLOTH, false)
	b.box(t * _at(Vector3(0, -0.18, 0)), Vector3(0.06, 0.14, 0.63), Color("e6d6b0"), MeshBuilder.CLOTH, false)
	for i in 3: # a lantern-and-ripple mark, the town's own sign
		b.box(t * _at(Vector3(0, -0.8 - i * 0.24, 0)), Vector3(0.06, 0.07, 0.40 - i * 0.10), Color("e6d6b0"), MeshBuilder.CLOTH, false)


func _balcony(b: MeshBuilder, t: Transform3D, w: float, wood: Color) -> void:
	b.box(t * _at(Vector3(0, 0.02, 0.62)), Vector3(w, 0.14, 1.25), wood, MeshBuilder.WOOD)
	b.box(t * _at(Vector3(0, 0.95, 1.2)), Vector3(w, 0.10, 0.12), wood, MeshBuilder.WOOD)
	b.box(t * _at(Vector3(0, 0.50, 1.2)), Vector3(w, 0.06, 0.06), wood, MeshBuilder.WOOD, false)
	var n := int(w / 0.6)
	for i in n + 1: b.box(t * _at(Vector3((float(i) / n - 0.5) * w, 0.5, 1.2)), Vector3(0.09, 0.95, 0.09), wood, MeshBuilder.WOOD, false)
	for i in 3:
		if _rng.randf() < 0.7: _prop("potted_plant_04", t * _at(Vector3((i - 1) * w * 0.3, 0.1, 0.95)).scaled_local(Vector3.ONE * 1.9), -1, 60.0)
	if _rng.randf() < 0.4: b.box(t * _at(Vector3(w * 0.2, 0.62, 1.29)), Vector3(1.3, 0.85, 0.05), Color(CLOTHS[_rng.randi() % CLOTHS.size()]), MeshBuilder.CLOTH, false)


func _stall(p: Vector3, yaw: float) -> void:
	var b := _mb(p)
	var t := _at(p, yaw)
	var cl := Color(CLOTHS[_rng.randi() % CLOTHS.size()])
	b.box(t * _at(Vector3(0, 0.45, 0)), Vector3(3.0, 0.9, 1.1), Color("8a6242"), MeshBuilder.WOOD)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(t * _at(Vector3(sx * 1.5, 1.3, sz * 0.9)), Vector3(0.12, 2.6, 0.12), Color("6a4a36"), MeshBuilder.WOOD)
	for i in 6:
		b.box(t * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3((i - 2.5) * 0.58, 2.65, 0.1)), Vector3(0.58, 0.08, 2.6), cl if i % 2 == 0 else Color("e2d2ad"), MeshBuilder.CLOTH)
	for i in 7:
		b.ball(t * _at(Vector3((i - 3) * 0.4, 1.0, _rng.randf_range(-0.25, 0.25))), Vector3.ONE * 0.15, [Color("d8642f"), Color("8fae3c"), Color("e0b13a")][i % 3], MeshBuilder.PLAIN, false, 6, 4)
	_lantern(b, t * Vector3(1.5, 2.2, 1.1), 0.8)
	_prop("wicker_basket_01", t * _at(Vector3(-0.9, 0.9, 0.1)).scaled_local(Vector3.ONE * 1.3)); _prop("wicker_basket_01", t * _at(Vector3(0.7, 0.9, 0.0), 0.6).scaled_local(Vector3.ONE * 1.4))
	for i in 9: _prop("food_apple_01", t * _at(Vector3(0.7 + _rng.randf_range(-0.18, 0.18), 1.0 + 0.03 * (i % 3), _rng.randf_range(-0.14, 0.14)), i), -1, 40.0)
	_prop("wooden_crate_01", t * _at(Vector3(-2.2, 0, 0.3), 0.3)); _prop("wine_barrel_01", t * _at(Vector3(2.2, 0, 0.2)))


func _town() -> void:
	var stone := Color("a39a86")
	# quays along the canal, left open at the cross streets for the bridges
	for i in 24:
		var z := -127.0 + i * 10.0
		for s: float in [-1.0, 1.0]:
			_mb(Vector3(s * 8.6, 0, z)).box(_at(Vector3(s * 8.6, 0.05, z)), Vector3(3.2, 6.2, 10.02), stone, MeshBuilder.STONE)
			if i % 2 == 0: _post(Vector3(s * 9.6, 3.1, z))
			if i % 4 == 0: _lamp(Vector3(s * 9.6, 5.8, z), 17.0)
	for z: float in [-75.0, -30.0, 15.0, 60.0]:
		_bridge(Vector3(-9.5, 3.15, z), Vector3(9.5, 3.15, z), 5.5, 1.7)
	wisp_spots.append(Vector3(0, 1.1, -52)); wisp_spots.append(Vector3(0, 1.1, 38))
	for i in 9:
		var z := -108.0 + i * 24.0
		_rope(Vector3(-19.0, 9.5, z), Vector3(19.0, 9.5, z + _rng.randf_range(-5, 5)), 2.2, 6)
		for s: float in [-1.0, 1.0]:
			_mb(Vector3(s * 18.8, 0, z)).box(_at(Vector3(s * 19.0, 6.3, z)), Vector3(0.3, 7.0, 0.3), Color("5a4032"), MeshBuilder.WOOD)
			_perch(Vector3(s * 19.0, 9.8, z))
	# rows of houses: distance from the canal, facing, depth
	var rows := [[25.5, -1.0, 11.0], [41.0, 1.0, 10.0], [66.0, -1.0, 11.0], [83.0, 1.0, 11.0], [108.0, -1.0, 11.0]]
	var z_blocks := [[-124.0, -80.0], [-70.0, -35.0], [-25.0, 10.0], [20.0, 55.0], [65.0, 92.0]]
	for s: float in [-1.0, 1.0]:
		for ri in rows.size():
			var row: Array = rows[ri]
			for zb: Array in z_blocks:
				var z: float = zb[0]
				while true:
					var w := _rng.randf_range(8.5, 13.0)
					if z + w > zb[1] + 1.5: break
					var pos := Vector3(s * row[0], 3.0, z + w * 0.5)
					z += w + _rng.randf_range(1.6, 3.4)
					if s < 0 and pos.x < -56 and pos.x > -96 and pos.z > -27 and pos.z < 14: continue
					if ri >= 3 and _rng.randf() < 0.2: continue
					var yaw: float = PI * 0.5 * s * row[1]
					var fl := 1 + int(_rng.randf() < 0.72) + int(_rng.randf() < 0.32)
					_house(pos + Vector3(_rng.randf_range(-0.6, 0.6), 0, 0), yaw, w, row[2] - _rng.randf() * 1.6, fl)
	# market square
	for i in 9:
		var a := TAU * i / 9.0
		_stall(Vector3(-80 + cos(a) * 14.5, 3.0, -6 + sin(a) * 14.5), PI * 0.5 - a)
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		_rope(Vector3(-80, 15, -6), Vector3(-80 + cos(a) * 19, 8.5, -6 + sin(a) * 19), 1.8, 5)
		_mb(Vector3(-80 + cos(a) * 19, 0, -6 + sin(a) * 19)).box(_at(Vector3(-80 + cos(a) * 19, 5.8, -6 + sin(a) * 19)), Vector3(0.26, 5.8, 0.26), Color("5a4032"), MeshBuilder.WOOD)
		_perch(Vector3(-80 + cos(a) * 19, 8.7, -6 + sin(a) * 19))
	_lamp(Vector3(-80, 7.5, -6), 26.0)
	wisp_spots.append(Vector3(-80, 19.5, -6))
	# street lamps
	for s: float in [-1.0, 1.0]:
		for x: float in [53.0, 96.0]:
			for i in 9:
				_post(Vector3(s * x, 3.0, -115.0 + i * 25.0))
	# gates
	for g: Array in [[Vector3(24, 3, -134), 0.0], [Vector3(122, 3, -30), PI * 0.5], [Vector3(-122, 3, -30), PI * 0.5]]:
		var t := _at(g[0], g[1])
		var b := _mb(g[0])
		for s: float in [-1.0, 1.0]:
			b.box(t * _at(Vector3(s * 5.5, 5.0, 0)), Vector3(1.5, 11.0, 1.5), Color("3f6a66"), MeshBuilder.WOOD)
			b.box(t * _at(Vector3(s * 5.5, 0.4, 0)), Vector3(2.3, 1.6, 2.3), stone, MeshBuilder.STONE)
			_lantern(b, t * Vector3(s * 3.4, 7.2, 0), 2.0)
		b.box(t * _at(Vector3(0, 9.0, 0)), Vector3(14.5, 0.9, 0.9), Color("3f6a66"), MeshBuilder.WOOD)
		b.roof(t * _at(Vector3(0, 10.4, 0)), Vector2(8.6, 2.4), Vector2(6.4, 0.12), 1.8, 0.7, Color("4c626a"), Color("6a4a36"))
		_lantern(b, t * Vector3(0, 6.9, 0), 4.0, Color("ff9a55"))
		_lamp(t * Vector3(0, 6.0, 0), 20.0)
		wisp_spots.append(t * Vector3(0, 13.6, 0))
		for s: float in [-5.5, 0.0, 5.5]: _perch(t * Vector3(s, 12.2, 0))
	_bridge(Vector3(24, 3.1, 96), Vector3(14, 3.5, 193), 6.0, 3.0)
	for i in 5:
		var q := Vector3(lerpf(24, 14, i / 4.0), 0, lerpf(96, 193, i / 4.0))
		_lamp(q + Vector3(0, 7.5, 0), 16.0)
	# moored boats
	for i in 9:
		var q := Vector3(_rng.randf_range(-4, 4), 0.0, -115.0 + i * 25.0)
		var b := _mb(q)
		var t := _at(q, _rng.randf_range(-0.3, 0.3))
		b.box(t * _at(Vector3(0, 0.1, 0)), Vector3(1.6, 0.5, 5.4), Color("6b4733"), MeshBuilder.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(t * _at(Vector3(s * 0.85, 0.45, 0)), Vector3(0.14, 0.5, 5.6), Color("543627"), MeshBuilder.WOOD)
			b.box(t * _at(Vector3(0, 0.55, s * 2.9)), Vector3(1.5, 0.7, 0.5), Color("543627"), MeshBuilder.WOOD)


# ---------------------------------------------------------------- bell tower on the island
func _tower() -> void:
	var p := Vector3(LAKE.x, 3.4, LAKE.y)
	var b := _mb(p)
	var wood := Color("6a4a36")
	b.box(_at(p + Vector3(0, 0.3, 0)), Vector3(27, 1.4, 27), Color("a0967f"), MeshBuilder.STONE)
	b.box(_at(p + Vector3(0, 1.4, 0)), Vector3(22, 1.0, 22), Color("aaa08a"), MeshBuilder.STONE)
	var y := 1.9
	var w := 15.0
	for f in 7:
		var h := 6.4 - f * 0.25
		var open := f == 6
		if open:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.box(_at(p + Vector3(sx * w * 0.45, y + h * 0.5, sz * w * 0.45)), Vector3(0.6, h, 0.6), Color("b0523a"), MeshBuilder.WOOD)
			b.lathe(_at(p + Vector3(0, y + 1.4, 0)), [Vector4(0, 1.5, 1.5, 0), Vector4(0.25, 1.35, 1.35, 0), Vector4(1.6, 1.1, 1.1, 0), Vector4(2.4, 0.8, 0.8, 0), Vector4(2.7, 0.2, 0.2, 0)], 14, Color("b98a3c"))
			wisp_spots.append(p + Vector3(0, y + 1.0, 2.6))
		else:
			b.box(_at(p + Vector3(0, y + h * 0.5, 0)), Vector3(w, h, w), Color("e3cfa6"), MeshBuilder.PLASTER)
			for side in 4:
				var st := _at(p + Vector3(0, y, 0), side * PI * 0.5)
				var cnt := maxi(3, int(w / 3.4))
				for i in cnt + 1:
					b.box(st * _at(Vector3((float(i) / cnt - 0.5) * w, h * 0.5, w * 0.5 + 0.04)), Vector3(0.36, h, 0.24), Color("b0523a"), MeshBuilder.WOOD, false)
				for i in cnt:
					b.box(st * _at(Vector3((i + 0.5 - cnt * 0.5) * w / cnt, h * 0.52, w * 0.5 + 0.03)), Vector3(w / cnt - 1.1, h * 0.42, 0.12), Color("f1dfb4"), MeshBuilder.WINDOW, false)
				b.box(st * _at(Vector3(0, h * 0.2, w * 0.5 + 0.12)), Vector3(w, 0.25, 0.3), wood, MeshBuilder.WOOD, false)
				for s: float in [-1.0, 1.0]:
					_lantern(b, st * Vector3(s * (w * 0.5 + 1.7), h - 0.75, w * 0.5 + 1.7), 1.3)
		y += h
		if f < 6:
			b.roof(_at(p + Vector3(0, y - 0.2, 0)), Vector2.ONE * (w * 0.5 + 2.5), Vector2.ONE * (w * 0.5 - 1.2), 1.6, 0.8, Color("4c626a"), wood)
			for q in 4: _perch(p + Vector3((w * 0.5 + 1.9) * (1 if q % 2 else -1), y + 0.4, (w * 0.5 + 1.9) * (1 if q < 2 else -1)))
			w -= 1.5
			b.box(_at(p + Vector3(0, y + 1.1, 0)), Vector3(w + 0.8, 0.7, w + 0.8), wood, MeshBuilder.WOOD)
			y += 1.0
			wisp_spots.append(p + Vector3((w * 0.5 + 1.6) * (1 if f % 2 == 0 else -1), y + 1.2, 0))
		else:
			b.roof(_at(p + Vector3(0, y - 0.2, 0)), Vector2.ONE * (w * 0.5 + 2.6), Vector2.ONE * 0.2, 4.6, 1.0, Color("4c626a"), wood)
			b.cyl(_at(p + Vector3(0, y + 4.0, 0)), 0.28, 0.08, 6.0, Color("b98a3c"), MeshBuilder.PLAIN, true, 8)
			for i in 5:
				b.cyl(_at(p + Vector3(0, y + 5.0 + i * 0.7, 0)), 0.75 - i * 0.1, 0.75 - i * 0.1, 0.16, Color("b98a3c"), MeshBuilder.PLAIN, false, 10)
			wisp_spots.append(p + Vector3(0, y + 11.4, 0))
			_perch(p + Vector3(0, y + 10.0, 0))
	_blocked.append(Vector3(p.x, p.z, 21))
	for a in 4: _lamp(p + Vector3(cos(a * PI * 0.5) * 12, 6, sin(a * PI * 0.5) * 12), 18.0)
	updrafts.append(p + Vector3(-23, -3, 0))


# ---------------------------------------------------------------- rock spires
func _rock(b: MeshBuilder, base: Vector3, r: float, h: float, sd: float) -> void:
	var segs := 26
	var rows := maxi(8, int(h / 2.4))
	var pt := func(i: int, j: int) -> Vector3:
		var t := float(j) / rows
		var a := TAU * posmod(i, segs) / segs
		var y := h * t
		var ledge := 0.07 * smoothstep(0.55, 0.95, fposmod(y / 9.0 + sd, 1.0))
		var k := (1.20 - 0.34 * t + 0.07 * sin(t * 7.0 + sd) - ledge) * (1.0 + 0.13 * sin(a * 3.0 + sd + t * 2.0) + 0.07 * absf(sin(a * 5.5 + sd * 2.0)) + 0.025 * sin(y * 1.3 + a * 4.0))
		return base + Vector3(cos(a) * r * k, y, sin(a) * r * k)
	var nrm := func(i: int, j: int) -> Vector3:
		var du: Vector3 = pt.call(i + 1, j) - pt.call(i - 1, j)
		var dv: Vector3 = pt.call(i, mini(j + 1, rows)) - pt.call(i, maxi(j - 1, 0))
		return dv.cross(du).normalized()
	for j in rows:
		var y := h * j / rows
		var col := Color("85817a").lerp(Color("9c978c"), 0.5 + 0.35 * sin(y * 0.55 + sd) + 0.15 * sin(y * 2.1))
		if j == rows - 1: col = Color("8a7f6e")
		for i in segs:
			b.quad([pt.call(i, j), pt.call(i, j + 1), pt.call(i + 1, j + 1), pt.call(i + 1, j)], [nrm.call(i, j), nrm.call(i, j + 1), nrm.call(i + 1, j + 1), nrm.call(i + 1, j)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col, MeshBuilder.ROCK)
	var top := base + Vector3(0, h + 0.5, 0)
	for i in segs:
		b.quad([top, pt.call(i, rows), pt.call(i + 1, rows), top], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color("8a7f6e"), MeshBuilder.ROCK)
	for i in 7:
		var a := i * 0.9 + sd
		_bush(pt.call(i * 4, rows) * Vector3(1, 1, 1) + Vector3(0, -0.1, 0), 0.7 + 0.3 * sin(a) * sin(a))


func _needles() -> void:
	var c := Vector2(345, -30)
	var spots := [Vector2(0, 0), Vector2(-46, -22), Vector2(-34, 36), Vector2(24, -48), Vector2(44, 14), Vector2(14, 56), Vector2(-78, 18), Vector2(-22, -74), Vector2(76, -30), Vector2(68, 60), Vector2(-60, 74), Vector2(-90, -48)]
	var hs := [78.0, 46.0, 52.0, 58.0, 64.0, 44.0, 28.0, 36.0, 50.0, 48.0, 30.0, 22.0]
	for i in spots.size():
		var q: Vector2 = c + spots[i]
		var r := 6.0 + _rng.randf() * 3.5 + (2.5 if i == 0 else 0.0)
		var g := height(q.x, q.y)
		_rock(_mb(Vector3(q.x, 0, q.y)), Vector3(q.x, g - 5.0, q.y), r, hs[i] + 5.0, i * 1.7)
		spires.append(Vector4(q.x, g + hs[i], q.y, r))
		wisp_spots.append(Vector3(q.x, g + hs[i] + 2.2, q.y))
		_perch(Vector3(q.x, g + hs[i] + 0.5, q.y))
		_blocked.append(Vector3(q.x, q.y, r + 4.0))
	for e: Array in [[0, 1], [0, 3], [0, 4], [1, 2], [2, 5], [4, 5], [3, 7], [4, 8]]:
		var a := spires[e[0]]
		var d := spires[e[1]]
		var pa := Vector3(a.x, a.y + 0.2, a.z)
		var pd := Vector3(d.x, d.y + 0.2, d.z)
		var dir := (pd - pa) * Vector3(1, 0, 1)
		dir = dir.normalized()
		_bridge(pa + dir * a.w * 0.62, pd - dir * d.w * 0.62, 1.9, -3.0, false)
		_rope(pa + dir * a.w * 0.62 + Vector3(0, 3.2, 0), pd - dir * d.w * 0.62 + Vector3(0, 3.2, 0), 3.0, 4)
	updrafts.append(Vector3(c.x - 18, height(c.x - 18, c.y + 8), c.y + 8))
	updrafts.append(Vector3(c.x + 40, height(c.x + 40, c.y - 22), c.y - 22))


func _windmills() -> void:
	for q: Vector2 in [Vector2(-262, -292), Vector2(-222, -318), Vector2(-306, -262), Vector2(-196, -262)]:
		var g := height(q.x, q.y)
		var p := Vector3(q.x, g, q.y)
		var b := _mb(p)
		b.lathe(_at(p - Vector3(0, 2, 0)), [Vector4(0, 4.4, 4.4, 0), Vector4(3.4, 4.2, 4.2, 0), Vector4(16, 2.7, 2.7, 0)], 10, Color("d9bd8c"), MeshBuilder.PLASTER)
		b.lathe(_at(p - Vector3(0, 2, 0)), [Vector4(0, 4.9, 4.9, 0), Vector4(3.2, 4.6, 4.6, 0)], 10, Color("a0967f"), MeshBuilder.STONE)
		b.lathe(_at(p + Vector3(0, 13.9, 0)), [Vector4(0, 3.9, 3.9, 0), Vector4(1.0, 2.7, 2.7, 0), Vector4(4.2, 0.2, 0.2, 0)], 10, Color("7c3b38"), MeshBuilder.TILE)
		var hub := Node3D.new()
		hub.position = p + Vector3(0, 12.0, 4.6)
		var fb := MeshBuilder.new()
		fb.ball(Transform3D.IDENTITY, Vector3(0.6, 0.6, 0.8), Color("6a4a36"))
		fb.box(_at(Vector3(0, 0, -0.9)), Vector3(0.4, 0.4, 2.2), Color("6a4a36"))
		for k in 6:
			var t := Transform3D(Basis(Vector3.BACK, TAU * k / 6.0), Vector3.ZERO)
			fb.box(t * _at(Vector3(0, 4.4, 0)), Vector3(0.2, 8.8, 0.16), Color("6a4a36"))
			fb.box(t * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.75, 5.4, 0)), Vector3(1.5, 6.0, 0.06), Color("e2d2ad") if k % 2 == 0 else Color("c98a2b"), MeshBuilder.CLOTH)
		var mi := MeshInstance3D.new()
		mi.mesh = fb.mesh(_mat)
		hub.add_child(mi)
		add_child(hub)
		windmills.append(hub)
		wisp_spots.append(p + Vector3(0, 19.8, 0))
		_perch(p + Vector3(0, 18.0, 0))
		_blocked.append(Vector3(q.x, q.y, 9))
	updrafts.append(Vector3(-240, height(-240, -286), -286))


# ---------------------------------------------------------------- trees
## Every kind has a detailed mesh, a light one for far away, and a simple solid shape.
func _limb(b: MeshBuilder, pts: Array, r0: float, r1: float, col: Color) -> void:
	var segs := 9
	var n := pts.size() - 1
	var ring := func(i: int, k: int) -> Array:
		var d: Vector3 = (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3(0.13, 0.05, 1)).normalized()
		var z := x.cross(d)
		var a := TAU * k / segs
		var o := x * cos(a) + z * sin(a)
		return [pts[i] + o * lerpf(r0, r1, pow(float(i) / n, 0.75)) * (1.0 + 0.10 * sin(a * 3.0 + i)), o]
	var len := 0.0
	for i in n:
		var l: float = pts[i].distance_to(pts[i + 1])
		for k in segs:
			var q := [ring.call(i, k), ring.call(i + 1, k), ring.call(i + 1, k + 1), ring.call(i, k + 1)]
			var u0 := k * r0 * 0.8
			var u1 := (k + 1) * r0 * 0.8
			b.quad([q[0][0], q[1][0], q[2][0], q[3][0]], [q[0][1], q[1][1], q[2][1], q[3][1]], [Vector2(u0, len), Vector2(u0, len + l), Vector2(u1, len + l), Vector2(u1, len)], col, MeshBuilder.BARK, false)
		len += l


func _tree_kind(wood: MeshBuilder, near: MeshBuilder, far: MeshBuilder, solid: MeshBuilder) -> Dictionary:
	var m := wood.mesh(_mat)
	near.mesh(_leaf, m)
	var fm := ArrayMesh.new()
	var fw := MeshBuilder.new()
	fw.faces = solid.faces
	far.mesh(_leaf, fm)
	return {"near": m, "far": fm, "shape": solid.shape()}


func _tree_meshes() -> Dictionary:
	var out := {}
	seed(4)
	var bark := Color("8a7258")
	var white := Color(1, 1, 1)
	for v in 3: # spreading broadleaf trees
		var w := MeshBuilder.new(); var n := MeshBuilder.new(); var f := MeshBuilder.new(); var c := MeshBuilder.new()
		var lean := Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
		var fork := Vector3(0, 2.5, 0) + lean * 0.7
		_limb(w, [Vector3(0, -0.7, 0), Vector3(0, 0.35, 0), Vector3(0, 1.3, 0) + lean * 0.4, fork, Vector3(0, 4.7, 0) + lean], 0.62, 0.14, bark)
		for k in 5:
			var a := k * 1.257 + v
			_limb(w, [Vector3(cos(a) * 0.95, -0.35, sin(a) * 0.95), Vector3(cos(a) * 0.36, 0.22, sin(a) * 0.36), Vector3(0, 1.1, 0) + lean * 0.3], 0.12, 0.20, bark)
		c.cyl(_at(Vector3(0, -0.6, 0)), 0.42, 0.2, 5.0, bark, 0, true, 7)
		var core := Vector3(0, 4.3, 0) + lean
		var puffs := [[core + Vector3(0, 1.75, 0), 1.75]]
		for k in 6:
			var a := k * 1.047 + v * 0.7
			var rr := randf_range(1.7, 2.4)
			puffs.append([core + Vector3(cos(a) * rr, randf_range(-0.55, 0.75), sin(a) * rr), randf_range(1.25, 1.65)])
		for k in 3: puffs.append([core + Vector3(randf_range(-1.2, 1.2), 1.1, randf_range(-1.2, 1.2)), 1.45])
		for q: Array in puffs:
			var p: Vector3 = q[0]
			var r: float = q[1]
			_limb(w, [fork, fork.lerp(p, 0.55) + Vector3(0, 0.25, 0), p], 0.17, 0.04, bark)
			n.puff(p, Vector3(r, r * 0.74, r), 58, 0.98, white, 0, core, -0.7)
			f.puff(p, Vector3(r, r * 0.74, r) * 0.95, 7, 2.5, white, 0, core, -0.4)
		out["round%d" % v] = _tree_kind(w, n, f, c)
	for v in 2: # conifers with drooping layered boughs
		var w := MeshBuilder.new(); var n := MeshBuilder.new(); var f := MeshBuilder.new(); var c := MeshBuilder.new()
		_limb(w, [Vector3(0, -0.7, 0), Vector3(0, 0.4, 0), Vector3(0.05, 4, 0), Vector3(0, 10.2, 0)], 0.40, 0.05, bark.darkened(0.15))
		c.cyl(_at(Vector3(0, -0.6, 0)), 0.34, 0.12, 8.0, bark, 0, true, 7)
		for i in 13:
			var u := i / 12.0
			var y := lerpf(1.7, 10.3, u)
			var r := lerpf(2.7, 0.35, pow(u, 0.85)) * randf_range(0.88, 1.1)
			var cnt := int(lerpf(13, 4, u))
			for k in cnt:
				var a := TAU * k / cnt + i * 0.7 + randf_range(-0.2, 0.2)
				var o := Vector3(cos(a), 0, sin(a))
				for g: float in [0.38, 0.78]:
					var p := Vector3(0, y - g * r * 0.42, 0) + o * r * g
					var cc := white * randf_range(0.8, 1.1)
					cc.a = clampf(0.25 + g * 0.8, 0, 1)
					n.card(p, Vector3(o.x * 0.45, 1, o.z * 0.45), 1.05 + r * 0.42, o * 0.8 + Vector3(0, 0.75, 0), cc, 1, 0.5)
			if i % 2 == 0:
				for k in 4:
					var o := Vector3(cos(k * 1.57 + i), 0, sin(k * 1.57 + i))
					f.card(Vector3(0, y - r * 0.2, 0) + o * r * 0.45, Vector3(o.x * 0.8, 0.8, o.z * 0.8), 1.4 + r * 1.0, o * 0.8 + Vector3(0, 0.7, 0), Color(0.8, 0.8, 0.8, 0.8), 0, 0.5)
		out["pine%d" % v] = _tree_kind(w, n, f, c)
	# cloud pine: a tall twisting giant with broad pads that can be stood on
	var w := MeshBuilder.new(); var n := MeshBuilder.new(); var f := MeshBuilder.new(); var c := MeshBuilder.new()
	var pts := [Vector3(0, -1, 0), Vector3(0.9, 4.5, 0.4), Vector3(0.2, 9.5, -0.5), Vector3(1.0, 14.0, 0.2), Vector3(0.4, 17.5, 0)]
	_limb(w, [Vector3(0, -1.2, 0), Vector3(0.1, 0.5, 0), Vector3(0.9, 4.5, 0.4), Vector3(0.7, 7, 0), Vector3(0.2, 9.5, -0.5), Vector3(0.6, 12, -0.2), Vector3(1.0, 14.0, 0.2), Vector3(0.4, 17.5, 0)], 1.45, 0.22, bark)
	for k in 6:
		var a := k * 1.047
		_limb(w, [Vector3(cos(a) * 2.5, -0.7, sin(a) * 2.5), Vector3(cos(a) * 1.1, 0.35, sin(a) * 1.1), Vector3(0.3, 2.6, 0.1)], 0.24, 0.45, bark)
	for i in pts.size() - 1:
		var d: Vector3 = pts[i + 1] - pts[i]
		c.cyl(Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), pts[i]), 0.95 - i * 0.17, 0.80 - i * 0.17, d.length() + 0.15, bark, 0, true, 8)
	for q: Array in [[4.0, 7.0, 1.0, 3.3], [-3.4, 9.6, -1.6, 3.5], [2.6, 12.6, -2.8, 2.9], [-2.0, 14.8, 2.2, 2.8], [0.4, 18.0, 0, 3.7]]:
		var pc := Vector3(q[0], q[1], q[2])
		var rr: float = q[3]
		_limb(w, [Vector3(0.5, pc.y - 2.4, 0), Vector3(0.5, pc.y - 1.6, 0).lerp(pc, 0.5), pc - Vector3(0, 0.3, 0)], 0.42, 0.14, bark)
		c.beam(Vector3(0.5, pc.y - 1.8, 0), pc - Vector3(0, 0.5, 0), 0.32, 0.32, bark)
		c.lathe(_at(pc), [Vector4(-0.7, rr * 0.45, rr * 0.45, 0), Vector4(-0.4, rr * 0.95, rr * 0.95, 0), Vector4(0.1, rr, rr, 0), Vector4(0.6, rr * 0.8, rr * 0.8, 0), Vector4(0.9, rr * 0.4, rr * 0.4, 0)], 11, white, 0, true)
		n.puff(pc, Vector3(rr * 1.05, 1.0, rr * 1.05), 170, 1.2, white, 0, pc - Vector3(0, 2.2, 0), -0.6, 0.6)
		f.puff(pc, Vector3(rr, 0.8, rr), 16, 3.2, white, 0, pc - Vector3(0, 2.2, 0), -0.3, 0.6)
	out["cloud"] = _tree_kind(w, n, f, c)
	# bamboo clump
	w = MeshBuilder.new(); n = MeshBuilder.new(); f = MeshBuilder.new(); c = MeshBuilder.new()
	for i in 6:
		var a := i * 2.4
		var base := Vector3(cos(a), 0, sin(a)) * (0.35 + 0.2 * i)
		var lean := Vector3(cos(a) * 0.09, 1, sin(a) * 0.09).normalized()
		var hh := 9.0 + (i * 37 % 5)
		var bt := Transform3D(Basis(Quaternion(Vector3.UP, lean)), base - Vector3(0, 0.5, 0))
		if i < 5: c.cyl(bt, 0.11, 0.06, hh, bark, 0, true, 6)
		w.cyl(bt, 0.10, 0.045, hh, Color("8aa650").lightened(randf() * 0.12), MeshBuilder.PLAIN, false, 7)
		for k in 9: w.cyl(bt * _at(Vector3(0, 1.0 + k * hh / 10.0, 0)), 0.115 - k * 0.005, 0.115 - k * 0.005, 0.05, Color("c3c98a"), MeshBuilder.PLAIN, false, 7)
		for k in 4:
			n.puff(base + lean * (hh - 0.6 - k * 1.5), Vector3(0.95, 0.75, 0.95) * (0.7 + 0.16 * k), 10, 1.5, white, 2, Vector3(0, hh * 0.7, 0), -0.8)
			if k % 2 == 0: f.puff(base + lean * (hh - 0.9 - k * 1.5), Vector3(0.9, 0.8, 0.9), 3, 2.6, white, 2, Vector3(0, hh * 0.7, 0), -0.8)
	out["bamboo"] = _tree_kind(w, n, f, c)
	return out


const PADS := [Vector3(4.0, 7.9, 1.0), Vector3(-3.4, 10.5, -1.6), Vector3(2.6, 13.5, -2.8), Vector3(-2.0, 15.7, 2.2), Vector3(0.4, 18.9, 0)]

func _forests() -> void:
	var meshes := _tree_meshes()
	var cells := {} # [cell, kind] -> arrays of transforms and colours
	var grid := {}
	var put := func(kind: String, x: float, z: float, s: float, col: Color, gap: float) -> bool:
		var h := height(x, z)
		if h < 1.6 or h > 175.0: return false
		if absf(height(x + 1.5, z) - height(x - 1.5, z)) + absf(height(x, z + 1.5) - height(x, z - 1.5)) > (3.4 if h < 45.0 else 5.5): return false
		if absf(x) < 122.0 and z > -138.0 and z < 100.0 and kind != "round": return false
		for q in _blocked:
			if Vector2(q.x - x, q.y - z).length() < q.z + gap * 0.5: return false
		if _path_dist(Vector2(x, z)) < 4.5: return false
		var gk := Vector2i(floori(x / 8.0), floori(z / 8.0))
		for a in range(-1, 2):
			for b in range(-1, 2):
				for o: Vector2 in grid.get(gk + Vector2i(a, b), []):
					if o.distance_to(Vector2(x, z)) < gap: return false
		if not grid.has(gk): grid[gk] = []
		grid[gk].append(Vector2(x, z))
		var full := kind + str(_rng.randi() % 3) if kind == "round" else kind + str(_rng.randi() % 2) if kind == "pine" else kind
		var ck := [Vector2i(floori(x / 75.0), floori(z / 75.0)), full]
		if not cells.has(ck): cells[ck] = [[], []]
		var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h, z))
		cells[ck][0].append(t)
		match kind:
			"round":
				_perch(t * Vector3(0, 6.7, 0), P.CROWN)
				for a in 6: _extra(t * Vector3(cos(a * 1.047 + 0.5) * 2.5, 5.3, sin(a * 1.047 + 0.5) * 2.5), P.CROWN, 0.9)
			"pine":
				_perch(t * Vector3(0, 7.4, 0), P.TRUNK, 0.15 * s)
				_extra(t * Vector3(0, 4.4, 0), P.TRUNK, 0.24 * s)
				_extra(t * Vector3(0, 5.9, 0), P.TRUNK, 0.19 * s)
				_extra(t * Vector3(0, 9.6, 0), P.TRUNK, 0.07 * s)
			"bamboo": # the outermost cane of the clump
				var o := Vector3(cos(9.6), 0, sin(9.6))
				_perch(t * (o * 1.75 + Vector3(0, 7.0, 0)), P.TRUNK, 0.08 * s, (t.basis * o).normalized())
				for up: float in [4.6, 9.0]: _extra(t * (o * 1.75 + Vector3(0, up, 0)), P.TRUNK, 0.08 * s, (t.basis * o).normalized())
			"cloud":
				for q: Vector3 in PADS:
					_perch(t * q)
					for a in 6: _extra(t * (q + Vector3(cos(a * 1.047 + q.y) * 2.5, -0.25, sin(a * 1.047 + q.y) * 2.5)))
		cells[ck][1].append(col)
		if kind == "cloud" and _rng.randf() < 0.085: wisp_spots.append(t * Vector3(0.4, 20.4, 0))
		return true
	var greens := [Color("4f7a30"), Color("5f8a35"), Color("426e32"), Color("6c8c38")]
	var warm := [Color("a88238"), Color("7f8c36"), Color("b06a34"), Color("6a8836")]
	for i in 420: # cloudpine wood
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 165.0
		put.call("cloud", -330 + cos(a) * r, 40 + sin(a) * r, _rng.randf_range(0.8, 1.45), [Color("4a7a3e"), Color("5b8840"), Color("3f7044")][i % 3], 7.5)
	for i in 900:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 115.0
		put.call("bamboo", 255 + cos(a) * r, 270 + sin(a) * r, _rng.randf_range(0.8, 1.3), Color("9ab54a").lerp(Color("7aa244"), _rng.randf()), 3.2)
	for i in 9000:
		var x := _rng.randf_range(-560, 560)
		var z := _rng.randf_range(-560, 560)
		var dens := _n2.get_noise_2d(x * 0.35 + 500, z * 0.35)
		if dens < -0.12: continue
		if Vector2(x - 270, z + 300).length() < 115 and _rng.randf() < 0.85: continue
		if height(x, z) > 60.0 or _rng.randf() < 0.25:
			put.call("pine", x, z, _rng.randf_range(0.8, 1.7), Color("3f6b3c").lerp(Color("567f40"), _rng.randf()), 4.0)
		else:
			var pal: Array = warm if _n1.get_noise_2d(x * 2.0 - 300, z * 2.0) > 0.08 else greens
			put.call("round", x, z, _rng.randf_range(0.8, 1.6), pal[_rng.randi() % pal.size()], 5.0)
	for i in 190: # garden trees between the houses
		var gx := _rng.randf_range(-118, 118)
		if absf(gx) > 11.5 and absf(gx) < 18.6: continue # keep the running lane open
		put.call("round", gx, _rng.randf_range(-125, 90), _rng.randf_range(0.6, 0.85), Color("eab4b8") if i % 4 == 0 else greens[i % 4], 4.0)
	# the old market tree
	var ck := [Vector2i(-2, -1), "cloud"]
	if not cells.has(ck): cells[ck] = [[], []]
	cells[ck][0].append(_at(Vector3(-80, 2.6, -6)).scaled_local(Vector3.ONE * 0.85))
	cells[ck][1].append(Color("6d9238"))
	for q: Vector3 in PADS: _perch(cells[ck][0][-1] * q)
	for key: Array in cells:
		var ts: Array = cells[key][0]
		var origin := Vector3.ZERO
		for t: Transform3D in ts: origin += t.origin
		origin /= ts.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key[1]]["near"]
		mm.instance_count = ts.size()
		var body := StaticBody3D.new()
		body.position = origin
		body.collision_layer = 2 # the camera looks through trees during a chain
		for i in ts.size():
			var t: Transform3D = ts[i]
			t.origin -= origin
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, cells[key][1][i])
			var cs := CollisionShape3D.new()
			cs.shape = meshes[key[1]]["shape"]
			cs.transform = t
			body.add_child(cs)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = origin
		mi.visibility_range_end = 125.0
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED # sky light filters down through the leaves
		add_child(mi)
		var fm: MultiMesh = mm.duplicate()
		fm.mesh = meshes[key[1]]["far"]
		var fi := MultiMeshInstance3D.new()
		fi.multimesh = fm
		fi.position = origin
		fi.visibility_range_begin = 125.0
		fi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Vector2(origin.x, origin.z).length() > 420.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(fi)
		add_child(body)


func _dress_town() -> void:
	# greenery and stone lanterns along the quays, and weeds softening every edge
	for i in 60:
		var z := -124.0 + i * 3.7
		for s: float in [-1.0, 1.0]:
			if _rng.randf() < 0.42: _bush(Vector3(s * (10.7 + _rng.randf() * 0.4), 3.0, z), _rng.randf_range(0.45, 0.85), ["", "", "e9a7b4", "f3e6d0", "c9b4e0"][_rng.randi() % 5])
			if _rng.randf() < 0.22: _ivy(_at(Vector3(s * 6.98, 0.4, z), -s * PI * 0.5), 3.0, 2.9, 40)
			if i % 9 == 4: _stone_lantern(Vector3(s * 11.2, 3.0, z))
	for i in 1100:
		var p := Vector3(_rng.randf_range(-118, 118), 3.0, _rng.randf_range(-128, 95))
		if absf(p.x) < 11.0: continue
		for q in _blocked:
			var d := Vector2(q.x - p.x, q.y - p.z).length()
			if d < q.z * 1.12 and d > q.z * 0.92:
				_prop("fern_02" if i % 3 else "shrub_sorrel_01", _at(p, _rng.randf() * TAU).scaled_local(Vector3.ONE * _rng.randf_range(0.7, 1.2)), i, 60.0)
				break


func _stone_lantern(p: Vector3) -> void:
	var b := _mb(p)
	var st := Color("a0967f")
	b.lathe(_at(p), [Vector4(0, 0.42, 0.42, 0), Vector4(0.22, 0.38, 0.38, 0), Vector4(0.30, 0.17, 0.17, 0), Vector4(1.0, 0.15, 0.15, 0), Vector4(1.1, 0.36, 0.36, 0), Vector4(1.22, 0.36, 0.36, 0)], 6, st, MeshBuilder.ROCK)
	b.box(_at(p + Vector3(0, 1.42, 0)), Vector3(0.40, 0.40, 0.40), Color("ffc27a"), MeshBuilder.LANTERN, false)
	b.lathe(_at(p + Vector3(0, 1.6, 0)), [Vector4(0, 0.55, 0.55, 0), Vector4(0.10, 0.50, 0.50, 0), Vector4(0.36, 0.12, 0.12, 0), Vector4(0.52, 0.07, 0.07, 0)], 6, st, MeshBuilder.ROCK)


func _wild_props() -> void:
	# mossy scanned rocks along every shore, ferns and bushes under the trees
	var spot := func(p: Vector2, r: float) -> bool:
		for q in _blocked:
			if Vector2(q.x, q.y).distance_to(p) < q.z + r: return false
		return absf(p.x) > 126.0 or p.y < -140.0 or p.y > 101.0
	var rocks := 0
	for i in 9000:
		if rocks > 420: break
		var p := Vector2(_rng.randf_range(-430, 430), _rng.randf_range(-440, 430))
		if i % 2 == 0: p = LAKE + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(84, 124)
		elif i % 4 == 1: p = Vector2(river_x(p.y) + _rng.randf_range(-20, 20), _rng.randf_range(-430, -138))
		var h := height(p.x, p.y)
		if not spot.call(p, 2.0) or h < -0.9 or (h > 1.7 and _rng.randf() < 0.86) or _path_dist(p) < 4.0: continue
		var s := _rng.randf_range(0.7, 1.9)
		var set := "rock_moss_set_01" if _rng.randf() < 0.5 else "rock_moss_set_02"
		_rock_prop(set, _rng.randi() % 6, Vector3(p.x, h - 0.12 * s, p.y), _rng.randf() * TAU, s)
		rocks += 1
	for i in 8600:
		var p := Vector2(_rng.randf_range(-420, 420), _rng.randf_range(-430, 420))
		if i % 3 == 0: p = Vector2(-330, 40) + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 170.0
		elif i % 3 == 1: p = LAKE + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(98, 165)
		var h := height(p.x, p.y)
		if h < 1.1 or h > 60.0 or not spot.call(p, 1.0) or _path_dist(p) < 3.2: continue
		var at := Vector3(p.x, h - 0.05, p.y)
		if i % 5 < 3: _prop("fern_02", _at(at, _rng.randf() * TAU).scaled_local(Vector3.ONE * _rng.randf_range(0.9, 1.7)), i, 70.0)
		elif _rng.randf() < 0.55: _bush(at, _rng.randf_range(0.8, 1.9), ["", "", "", "f3e6d0", "e9a7b4", "c9b4e0"][_rng.randi() % 6])
	for k in _leaf_chunks:
		var mi := MeshInstance3D.new()
		mi.mesh = _leaf_chunks[k].mesh(_leaf)
		mi.visibility_range_end = 190.0
		add_child(mi)
	_leaf_chunks.clear()


func _rock_prop(kind: String, part: int, p: Vector3, yaw: float, s: float) -> void:
	_prop(kind, _at(p, yaw).scaled_local(Vector3.ONE * s), part, 230.0)
	var box: AABB = _prop_mesh[kind][part % _prop_mesh[kind].size()].get_aabb()
	var c := box.get_center() * s
	if box.size.y * s < 0.45: return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box.size * s * Vector3(0.72, 0.86, 0.72)
	cs.shape = bs
	cs.position = c
	body.add_child(cs)
	body.transform = _at(p, yaw)
	add_child(body)


func _process(dt: float) -> void:
	for w in windmills: w.rotate_z(-dt * 0.55)
