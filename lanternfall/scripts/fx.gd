class_name Fx
extends Node3D
## Dust, embers, ripples and light trails, drawn from small reusable pools.

var _puffs := []
var _embers := []
var _rings := []
var _ripples := []
var _mm := {}
var _i := {"puff": 0, "ember": 0, "ring": 0, "ripple": 0}
var _trail: ImmediateMesh
var _hist := [[], [], [], []]
const GOLD := Color("ffc25a")
const CHAKRA := Color(0.36, 0.74, 1.0, 0.95)


func _ready() -> void:
	var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/puff.gdshader")
	var em := ShaderMaterial.new(); em.shader = load("res://shaders/fx.gdshader")
	pm.render_priority = 2; em.render_priority = 2 # after the water, or it paints over every splash
	var b := MeshBuilder.new()
	b.quad([Vector3(-1, -1, 0), Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(1, -1, 0)], [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], Color.WHITE, 0, false)
	_pool("puff", b.mesh(pm), 460)
	b = MeshBuilder.new()
	b.ball(Transform3D.IDENTITY, Vector3.ONE, Color.WHITE, 3, false, 5, 3)
	_pool("ember", b.mesh(em), 320)
	b = MeshBuilder.new()
	for i in 40:
		var a := TAU * i / 40.0
		var c := TAU * (i + 1) / 40.0
		var o := Vector3(cos(a), 0, sin(a)); var q := Vector3(cos(c), 0, sin(c))
		b.quad([o * 0.90, o, q, q * 0.90], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color.WHITE, 1, false)
	_pool("ring", b.mesh(em), 72)
	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/ripple.gdshader"); rm.render_priority = 1
	b = MeshBuilder.new()
	b.quad([Vector3(-1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], Color.WHITE, 0, false)
	_pool("ripple", b.mesh(rm), 64)
	_trail = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _trail
	mi.material_override = em
	mi.extra_cull_margin = 50.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _pool(n: String, m: Mesh, count: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-800, -50, -800), Vector3(1600, 500, 1600))
	add_child(mi)
	_mm[n] = mm
	var arr: Array = {"puff": _puffs, "ember": _embers, "ring": _rings, "ripple": _ripples}[n]
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -40, 0)))
		arr.append({"t": 1.0, "life": 0.0})


func _emit(n: String, arr: Array, d: Dictionary) -> void:
	arr[_i[n]] = d
	_i[n] = (_i[n] + 1) % arr.size()


func puff(p: Vector3, v: Vector3, size: float, life: float, c: Color) -> void:
	_emit("puff", _puffs, {"p": p, "v": v, "s": size, "life": life, "t": 0.0, "c": c})


func ember(p: Vector3, v: Vector3, size := 0.035, life := 0.5, c := GOLD) -> void:
	_emit("ember", _embers, {"p": p, "v": v, "s": size, "life": life, "t": 0.0, "c": c})


func ring(p: Vector3, size: float, life: float, c: Color, up := Vector3.UP) -> void:
	_emit("ring", _rings, {"p": p, "s": size, "life": life, "t": 0.0, "c": c, "b": Basis(Quaternion(Vector3.UP, up)) if absf(up.y) < 0.999 else Basis.IDENTITY})


func dust(p: Vector3, amount: int, spread: float, c: Color, up := Vector3.UP) -> void:
	for i in amount:
		var a := TAU * (i + randf()) / amount
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
		var d := side.rotated(up, a)
		puff(p + d * 0.15, d * spread * randf_range(0.6, 1.0) + up * randf_range(0.4, 1.4), randf_range(0.10, 0.22) * (0.8 + spread * 0.12), randf_range(0.35, 0.65), c)


func splash(p: Vector3, strength: float) -> void:
	for i in int(12 + 40 * strength):
		var a := randf() * TAU
		drop(p, Vector3(cos(a) * randf_range(0.5, 3.4), randf_range(2.5, 8.0) * (0.5 + strength), sin(a) * randf_range(0.5, 3.4)), randf_range(0.03, 0.09), randf_range(0.5, 1.0))
	ripple(p, 2.0 + 3.0 * strength, 1.8, 1.0)
	for i in int(5 + 8 * strength): puff(p + Vector3.UP * 0.15, Vector3(randf_range(-1.4, 1.4), randf_range(0.8, 2.6), randf_range(-1.4, 1.4)), randf_range(0.16, 0.30), randf_range(0.35, 0.6), Color(0.88, 0.97, 1.0))


## A foot hitting the water at speed: a crown of drops, a sheet thrown up behind the heel, spreading ripples.
func water_step(p: Vector3, v: Vector3) -> void:
	var hard := clampf(v.length() / 16.0, 0.25, 1.0)
	var back := -v.normalized() if v.length() > 0.5 else Vector3.ZERO
	for i in int(8 + 8 * hard): # crown
		var a := TAU * (i + randf()) / (8 + 8 * hard)
		var out := Vector3(cos(a), 0, sin(a))
		drop(p + out * 0.10, out * randf_range(0.9, 2.4) * hard + v * randf_range(0.05, 0.40) + Vector3.UP * randf_range(2.4, 5.0) * hard, randf_range(0.030, 0.065), randf_range(0.40, 0.70))
	var side := back.cross(Vector3.UP)
	for i in int(14 * hard): # sheet off the heel
		var w := randf_range(-1.0, 1.0)
		drop(p + back * 0.12 + side * w * 0.10, v * randf_range(0.0, 0.30) + side * w * 2.4 * hard + Vector3.UP * randf_range(1.8, 5.2) * hard * (1.0 - 0.4 * absf(w)), randf_range(0.030, 0.075), randf_range(0.40, 0.75))
	for i in 3: puff(p + Vector3.UP * 0.10, back * randf_range(0.6, 2.0) + Vector3(randf_range(-0.7, 0.7), randf_range(0.5, 1.3), randf_range(-0.7, 0.7)), randf_range(0.14, 0.20), randf_range(0.28, 0.45), Color(0.88, 0.97, 1.0))
	ripple(p, 1.5 + 1.0 * hard, 1.5, 0.75)


## Waves running out over the surface.
func ripple(p: Vector3, size: float, life: float, strength: float) -> void:
	_emit("ripple", _ripples, {"p": Vector3(p.x, p.y + 0.02, p.z), "s": size, "life": life, "t": 0.0, "c": Color(randf(), randf(), 1.0, strength), "b": Basis.IDENTITY})


## A drop of water: falls like water instead of floating like dust.
func drop(p: Vector3, v: Vector3, size: float, life: float) -> void:
	_emit("puff", _puffs, {"p": p, "v": v, "s": size, "life": life, "t": 0.0, "c": Color("e6f7fb"), "g": -15.0})


func glow_step(p: Vector3, up: Vector3) -> void:
	ring(p + up * 0.04, 0.75, 0.42, CHAKRA, up)
	for i in 5: ember(p + up * 0.05, up * randf_range(0.6, 2.4) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 1.2, randf_range(0.02, 0.045), randf_range(0.3, 0.7), CHAKRA)


## What holds him on a wall: small flames licking up around his soles, and now and then a ring running out over the wall.
func hold_foot(p: Vector3, up: Vector3, pulse: bool) -> void:
	var a := up.cross(Vector3.UP if absf(up.y) < 0.8 else Vector3.RIGHT).normalized().rotated(up, randf() * TAU)
	for i in 2: ember(p + a.rotated(up, i * 2.4) * randf_range(0.06, 0.16) + up * 0.06, up * randf_range(0.35, 1.0) + a * 0.15, randf_range(0.026, 0.052), randf_range(0.30, 0.55), CHAKRA)
	if pulse: ring(p + up * 0.07, 0.42, 0.9, Color(CHAKRA, 0.7), up)


func _process(dt: float) -> void:
	_step("puff", _puffs, dt)
	_step("ember", _embers, dt)
	_step("ring", _rings, dt)
	_step("ripple", _ripples, dt)


func _step(n: String, arr: Array, dt: float) -> void:
	var mm: MultiMesh = _mm[n]
	for i in arr.size():
		var d: Dictionary = arr[i]
		if d.t >= d.life:
			if d.life > 0.0:
				d.life = 0.0
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -40, 0)))
			continue
		d.t += dt
		var u: float = clampf(d.t / d.life, 0.0, 1.0)
		var c: Color = d.c
		if n == "ring" or n == "ripple":
			mm.set_instance_transform(i, Transform3D((d.b as Basis).scaled(Vector3.ONE * d.s * (0.2 + 0.8 * sqrt(u))), d.p))
			c.a *= 1.0 - u
		else:
			d.v *= pow(0.12 if n == "puff" else 0.3, dt)
			d.v.y += (d.g if d.has("g") else -7.0 if d.s < 0.14 and n == "puff" else 1.4) * dt
			d.p += d.v * dt
			var s: float = d.s * (0.9 + 2.6 * sqrt(u)) if n == "puff" and d.s >= 0.14 else d.s * (0.9 + 0.5 * u) if n == "puff" else d.s * (1.0 - u)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.0001)), d.p))
			if n == "puff": c.a = (1.0 - u) * (1.0 - u) * (0.55 if d.s >= 0.14 else 0.9)
		mm.set_instance_color(i, c)


## Ribbons behind the hands and feet. strength 0 lets them run out.
func trails(points: Array, strengths: Array, dt: float) -> void:
	_trail.clear_surfaces()
	for k in points.size():
		var h: Array = _hist[k]
		h.push_front([points[k], strengths[k], 0.0])
		for e in h: e[2] += dt
		while h.size() > 2 and h[-1][2] > 0.20: h.pop_back()
		if h.size() < 3: continue
		_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var cam := get_viewport().get_camera_3d().global_position
		for i in h.size():
			var p: Vector3 = h[i][0]
			var d: Vector3 = h[maxi(i - 1, 0)][0] - h[mini(i + 1, h.size() - 1)][0]
			var side := d.cross(cam - p)
			side = side.normalized() * 0.028 * smoothstep(0.5, 1.6, cam.distance_to(p)) if side.length() > 1e-6 else Vector3.ZERO
			var u := clampf(h[i][2] / 0.20, 0.0, 1.0)
			_trail.surface_set_color(Color(1.0, 0.80, 0.42, h[i][1] * (1.0 - u) * 0.75))
			_trail.surface_set_uv2(Vector2(1.5, 0)); _trail.surface_add_vertex(p + side * (1.0 - u))
			_trail.surface_set_uv2(Vector2(1.5, 0)); _trail.surface_add_vertex(p - side * (1.0 - u))
		_trail.surface_end()
