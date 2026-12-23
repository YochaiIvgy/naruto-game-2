class_name MeshBuilder
extends RefCounted
## Collects simple shapes into one mesh, plus matching collision triangles.

enum { PLAIN, TILE, WOOD, WINDOW, LANTERN, STONE, LEAF, PLASTER, CLOTH, ROCK, BARK }

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()
var faces := PackedVector3Array()


func quad(p: Array, nr: Array, uvs: Array, color: Color, kind := PLAIN, solid := true) -> void:
	var geo: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if geo.length_squared() < 1e-12:
		geo = (p[3] - p[0]).cross(p[2] - p[0])
	var avg: Vector3 = nr[0] + nr[1] + nr[2] + nr[3]
	var b := v.size()
	for i in 4:
		v.append(p[i]); n.append(nr[i]); c.append(color); uv.append(uvs[i]); uv2.append(Vector2(kind, 0))
	var order := [0, 1, 2, 0, 2, 3] if geo.dot(avg) >= 0.0 else [0, 2, 1, 0, 3, 2]
	for o: int in order:
		idx.append(b + o)
		if solid:
			faces.append(p[o])


func box(t: Transform3D, s: Vector3, color: Color, kind := PLAIN, solid := true) -> void:
	var h := s * 0.5
	var shift := Vector2(fposmod(t.origin.x * 0.37 + t.origin.z * 0.61, 1.9), fposmod(t.origin.y * 0.53 + t.origin.x * 0.29, 1.9)) if kind == WOOD else Vector2.ZERO
	for ax in 3:
		var a1 := (ax + 1) % 3
		var a2 := (ax + 2) % 3
		if ax == 0: a1 = 2; a2 = 1
		elif ax == 1: a1 = 0; a2 = 2
		else: a1 = 0; a2 = 1
		for sg: float in [-1.0, 1.0]:
			var pts := []
			var uvs := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var l := Vector3.ZERO
				l[ax] = sg * h[ax]; l[a1] = q.x * h[a1]; l[a2] = q.y * h[a2]
				pts.append(t * l)
				uvs.append((Vector2(q.y * h[a2], q.x * h[a1]) if kind == WOOD and s[a2] > s[a1] else Vector2(q.x * h[a1], q.y * h[a2])) + shift)
			var nn := Vector3.ZERO
			nn[ax] = sg
			nn = (t.basis * nn).normalized()
			quad(pts, [nn, nn, nn, nn], uvs, color, kind, solid)


## Rings of Vector4(y, radius_x, radius_z, z_offset) from bottom to top, closed at both ends.
func lathe(t: Transform3D, rings: Array, segs: int, color: Color, kind := PLAIN, solid := true, top_color = null) -> void:
	var rows := rings.duplicate()
	var f: Vector4 = rows[0]
	var l: Vector4 = rows[-1]
	if f.y > 0.001: rows.push_front(Vector4(f.x, 0, 0, f.w))
	if l.y > 0.001: rows.append(Vector4(l.x, 0, 0, l.w))
	for r in rows.size() - 1:
		var a: Vector4 = rows[r]
		var b: Vector4 = rows[r + 1]
		var slope := Vector2(b.x - a.x, a.y - b.y)
		if slope.length_squared() < 1e-10: continue
		slope = slope.normalized()
		var na := _ring_slope(rows, r, slope)
		var nb := _ring_slope(rows, r + 1, slope)
		var col := color
		if top_color != null: col = color.lerp(top_color, float(r) / maxf(1.0, rows.size() - 2.0))
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var p := [
				t * Vector3(d0.x * a.y, a.x, d0.z * a.z + a.w), t * Vector3(d0.x * b.y, b.x, d0.z * b.z + b.w),
				t * Vector3(d1.x * b.y, b.x, d1.z * b.z + b.w), t * Vector3(d1.x * a.y, a.x, d1.z * a.z + a.w)]
			var ns := []
			for e in [[d0, na], [d0, nb], [d1, nb], [d1, na]]:
				var sl: Vector2 = e[1]
				ns.append((t.basis * Vector3(e[0].x * sl.x, sl.y, e[0].z * sl.x)).normalized())
			var u0 := a0 * maxf(a.y, b.y)
			var u1 := a1 * maxf(a.y, b.y)
			quad(p, ns, [Vector2(u0, a.x), Vector2(u0, b.x), Vector2(u1, b.x), Vector2(u1, a.x)], col, kind, solid)


## Smooths a normal between neighbouring segments unless the corner between them is sharp.
func _ring_slope(rows: Array, i: int, own: Vector2) -> Vector2:
	var s := own
	for k: int in [i - 1, i]:
		if k < 0 or k >= rows.size() - 1: continue
		var o := Vector2(rows[k + 1].x - rows[k].x, rows[k].y - rows[k + 1].y)
		if o.length_squared() < 1e-10: continue
		o = o.normalized()
		if o.dot(own) > 0.45: s += o
	return s.normalized()


func ball(t: Transform3D, r: Vector3, color: Color, kind := PLAIN, solid := false, segs := 12, rows := 7, top_color = null) -> void:
	var a := []
	for i in rows + 1:
		var th := PI * i / rows - PI * 0.5
		a.append(Vector4(sin(th) * r.y, maxf(cos(th), 0.0) * r.x, maxf(cos(th), 0.0) * r.z, 0))
	lathe(t, a, segs, color, kind, solid, top_color)


func cyl(t: Transform3D, r0: float, r1: float, h: float, color: Color, kind := PLAIN, solid := true, segs := 8) -> void:
	lathe(t, [Vector4(0, r0, r0, 0), Vector4(h, r1, r1, 0)], segs, color, kind, solid)


## A box stretched between two points.
func beam(a: Vector3, b: Vector3, w: float, h: float, color: Color, kind := WOOD, solid := true) -> void:
	var d := b - a
	if d.length() < 0.001: return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	box(Transform3D(Basis.looking_at(d.normalized(), up), (a + b) * 0.5), Vector3(w, h, d.length()), color, kind, solid)


## Curved tiled roof between an outer eave rectangle and an inner ridge rectangle (half sizes).
func roof(t: Transform3D, outer: Vector2, inner: Vector2, h: float, lift: float, color: Color, under: Color) -> void:
	var sg := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var nu := 6
	var nt := 4
	for s in 4:
		var a: Vector2 = sg[s] * outer
		var b: Vector2 = sg[(s + 1) % 4] * outer
		var ra: Vector2 = sg[s] * inner
		var rb: Vector2 = sg[(s + 1) % 4] * inner
		var grid := []
		for j in nt + 1:
			var tt := float(j) / nt
			var row := []
			for i in nu + 1:
				var u := float(i) / nu
				var e := a.lerp(b, u).lerp(ra.lerp(rb, u), tt)
				row.append(Vector3(e.x, h * pow(tt, 1.35) + lift * pow(1.0 - tt, 2.0) * pow(absf(2.0 * u - 1.0), 2.6), e.y))
			grid.append(row)
		var run := (a.lerp(b, 0.5) - ra.lerp(rb, 0.5)).length()
		var drop := Vector3(0, -0.24, 0)
		for j in nt:
			for i in nu:
				var p := [grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]]
				var nn: Vector3 = (p[2] - p[0]).cross(p[1] - p[3])
				if nn.length_squared() < 1e-9: continue
				if nn.y < 0.0: nn = -nn
				nn = (t.basis * nn).normalized()
				var uvs := []
				var ws := []
				for q in 4:
					var along: Vector3 = p[q]
					uvs.append(Vector2(along.x if s % 2 == 0 else along.z, (float(j + (1 if q in [1, 2] else 0)) / nt) * run))
					ws.append(t * p[q])
				quad(ws, [nn, nn, nn, nn], uvs, color, TILE, true)
		for i in nu:
			var e0: Vector3 = grid[0][i]
			var e1: Vector3 = grid[0][i + 1]
			var out2 := (a + b).normalized()
			var on := (t.basis * Vector3(out2.x, 0, out2.y)).normalized()
			quad([t * e0, t * e1, t * (e1 + drop), t * (e0 + drop)], [on, on, on, on], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], under.darkened(0.2), PLAIN, true)
			var k := 0.55
			var w0 := Vector3(lerpf(e0.x, ra.lerp(rb, float(i) / nu).x, k), 0.02, lerpf(e0.z, ra.lerp(rb, float(i) / nu).y, k))
			var w1 := Vector3(lerpf(e1.x, ra.lerp(rb, float(i + 1) / nu).x, k), 0.02, lerpf(e1.z, ra.lerp(rb, float(i + 1) / nu).y, k))
			var dn := (t.basis * Vector3.DOWN).normalized()
			quad([t * (e0 + drop), t * (e1 + drop), t * w1, t * w0], [dn, dn, dn, dn], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], under, PLAIN, true)


## One leaf card. The shading normal is separate from the way the card faces, so crowns look round.
func card(p: Vector3, face: Vector3, size: float, shade: Vector3, color: Color, tile: int, sway := 1.0) -> void:
	var f := face.normalized()
	var r := f.cross(Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT).normalized().rotated(f, randf() * TAU) * size * 0.5
	var u := r.cross(f)
	var o := Vector2(tile % 2, tile / 2) * 0.5
	var b := v.size()
	var nn := shade.normalized()
	for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		v.append(p + r * q.x + u * q.y); n.append(nn); c.append(color); uv2.append(Vector2(LEAF, sway))
		uv.append(o + Vector2(0.25 + q.x * 0.245, 0.25 + q.y * 0.245))
	for i: int in [0, 1, 2, 0, 2, 3]: idx.append(b + i)


## A puff of leaves: cards scattered over an ellipsoid and shaded from the crown's centre.
func puff(p: Vector3, r: Vector3, count: int, size: float, color: Color, tile: int, core: Vector3, low := -0.55, sway := 1.0) -> void:
	for i in count:
		var y := lerpf(low, 1.0, (i + randf()) / count)
		var a := i * 2.39996 + randf() * 0.8
		var ring := sqrt(maxf(1.0 - y * y, 0.0))
		var d := Vector3(cos(a) * ring, y, sin(a) * ring)
		var at := p + d * r * randf_range(0.72, 1.02)
		var sh := (d * 0.65 + (at - core).normalized() * 0.5 + Vector3(0, 0.12, 0)).normalized()
		var cc := color * (0.88 + randf() * 0.24)
		cc.a = clampf(0.30 + 0.5 * (y + 0.6) * 0.7 + clampf((at.y - core.y) * 0.10, -0.2, 0.35), 0.05, 1.0)
		card(at, (d + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.75), size * randf_range(0.8, 1.2), sh, cc, tile, sway)


func mesh(mat: Material, into: ArrayMesh = null) -> ArrayMesh:
	var m := into if into else ArrayMesh.new()
	if v.is_empty(): return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(m.get_surface_count() - 1, mat)
	return m


func shape() -> ConcavePolygonShape3D:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	return s
