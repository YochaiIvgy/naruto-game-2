import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
open(R+'/edges.gd','w',newline='\n').write('''extends RefCounted
## Finds every edge worth zipping to around the hero: roof edges and corners, cliff lips, rocks, branches.
## Feels the world from above with rays, one patch at a time and a few rays a tick, and remembers what it found.
const CELL := 24.0
const GRID := 2.0
const SIDE := 17                 # 13 samples across a patch and two more on every side
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var world: World
var feel: Callable               # (from, to) -> what a ray hits
var found := {}                  # patch -> spots, in the same form as World.perches
var _now := Vector2i.ZERO
var _row := -1
var _y := PackedFloat32Array()
var _up := PackedFloat32Array()
var _rest := 0.0


func near(p: Vector3, reach: float) -> Array:
	var out := []
	for x in range(floori((p.x - reach) / CELL), floori((p.x + reach) / CELL) + 1):
		for z in range(floori((p.z - reach) / CELL), floori((p.z + reach) / CELL) + 1):
			var k := Vector2i(x, z)
			if found.has(k): out.append_array(found[k])
			if world.extras.has(k): out.append_array(world.extras[k])
	return out


func step(p: Vector3, look: Vector3, dt: float) -> void:
	if _row < 0:
		_rest -= dt
		if _rest > 0.0: return
		if not _choose(p, look): _rest = 0.2; return
	for r in 3:
		var from := Vector2(_now) * CELL
		for i in SIDE:
			var hit := _top(from.x + (i - 2) * GRID, from.y + (_row - 2) * GRID)
			var at := _row * SIDE + i
			_y[at] = hit.position.y if hit else -99.0
			_up[at] = absf(hit.normal.y) if hit else 0.0
		_row += 1
		if _row == SIDE:
			_row = -1
			found[_now] = _pick_out()
			return


func _choose(p: Vector3, look: Vector3) -> bool:
	var best := 1e9
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	var ahead := Vector2(look.x, look.z).normalized() * 14.0 + Vector2(p.x, p.z)
	for x in range(-3, 4):
		for z in range(-3, 4):
			var k := c + Vector2i(x, z)
			if found.has(k): continue
			var d := ((Vector2(k) + Vector2(0.5, 0.5)) * CELL).distance_to(ahead)
			if d < best and d < 66.0: best = d; _now = k
	if best > 1e8: return false
	_row = 0
	_y.resize(SIDE * SIDE); _up.resize(SIDE * SIDE)
	return true


func _top(x: float, z: float) -> Dictionary:
	if absf(x) > World.SIZE * 0.5 - 10.0 or absf(z) > World.SIZE * 0.5 - 10.0: return {}
	var h := world.height(x, z)
	return feel.call(Vector3(x, h + 60.0, z), Vector3(x, h - 1.0, z))


func _pick_out() -> Array:
	var from := Vector2(_now) * CELL
	var able := []
	for j in range(2, SIDE - 3):
		for i in range(2, SIDE - 3):
			var y := _y[j * SIDE + i]
			if y < 0.4 or _up[j * SIDE + i] < 0.55: continue
			var x := from.x + (i - 2) * GRID; var z := from.y + (j - 2) * GRID
			var ground := y < world.height(x, z) + 0.6
			var far := 2 if ground else 1
			var out := Vector2.ZERO; var drops := 0
			for d: Vector2i in DIRS:
				if y - _y[(j + d.y * far) * SIDE + i + d.x * far] > (3.4 if ground else 1.8): drops += 1; out += Vector2(d)
			if drops: able.append([drops, x, z, y, out, ground])
	able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]) # corners first
	var spots := []
	for a: Array in able:
		var at := Vector2(a[1], a[2])
		var out: Vector2 = a[4]
		if out.length() > 0.1: # feel for the very edge
			out = out.normalized()
			var lo := 0.0; var hi := GRID * (2.0 if a[5] else 1.0)
			for k in 3:
				var mid := (lo + hi) * 0.5
				var t := _top(at.x + out.x * mid, at.y + out.y * mid)
				if t and t.position.y > a[3] - 0.9 and absf(t.normal.y) > 0.5: lo = mid
				else: hi = mid
			at += out * maxf(lo - 0.15, 0.0)
		var room := 25.0 if a[5] else 11.5
		if spots.any(func(q: Array) -> bool: return Vector2(q[0].x, q[0].z).distance_squared_to(at) < room): continue
		var hit := _top(at.x, at.y)
		if hit.is_empty() or absf(hit.normal.y) < 0.5: continue
		spots.append([hit.position, World.P.TOP, 0.0, 1, Vector3.ZERO])
	return spots
''')
ed('world.gd',[
("func perches_near(p: Vector3, reach: float) -> Array:\n","""## More places to look at and zip to. Kept apart from the perches, which the zigzag planner uses.
var extras := {}

func _extra(p: Vector3, kind := P.TOP, r := 0.0) -> void:
	var k := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	if not extras.has(k): extras[k] = []
	extras[k].append([p, kind, r, 0, Vector3.ZERO])


func perches_near(p: Vector3, reach: float) -> Array:
"""),
('			"round": _perch(t * Vector3(0, 6.7, 0), P.CROWN)\n','''			"round":
				_perch(t * Vector3(0, 6.7, 0), P.CROWN)
				for a in 4: _extra(t * Vector3(cos(a * 1.571 + 0.5) * 2.5, 5.3, sin(a * 1.571 + 0.5) * 2.5), P.CROWN, 1.2)
'''),
('			"pine": _perch(t * Vector3(0, 7.4, 0), P.TRUNK, 0.15 * s)\n','''			"pine":
				_perch(t * Vector3(0, 7.4, 0), P.TRUNK, 0.15 * s)
				_extra(t * Vector3(0, 4.4, 0), P.TRUNK, 0.24 * s)
				_extra(t * Vector3(0, 9.6, 0), P.TRUNK, 0.07 * s)
'''),
("				for q: Vector3 in PADS: _perch(t * q)\n","""				for q: Vector3 in PADS:
					_perch(t * q)
					for a in 4: _extra(t * (q + Vector3(cos(a * 1.571 + q.y) * 2.5, -0.25, sin(a * 1.571 + q.y) * 2.5)))
"""),
])
ed('player.gd',[
("var _aimed := [] ","const Edges := preload(\"res://scripts/edges.gd\")\nvar edges: Edges                # every edge around him\nvar _aimed := [] "),
("	if _seek_t > 0.0: return\n	_seek_t = 0.04\n","""	if edges == null: edges = Edges.new(); edges.world = world; edges.feel = _ray
	edges.step(global_position, _look(), dt)
	if _seek_t > 0.0: return
	_seek_t = 0.04
"""),
("	for q: Array in world.perches_near(eye, _range() + 6.0):\n","""	var lens: Vector3 = cam.cam.global_position
	var ray := _look()
	for q: Array in world.perches_near(eye, _range() + 6.0) + edges.near(eye, _range()):
		var line: Vector3 = q[0] - lens
		if line.dot(ray) < line.length() * 0.62: continue # far outside the view
"""),
("	for i in mini(best.size(), 7):\n","	for i in mini(best.size(), 14):\n"),
("	var size: float = SIZES[q[1]] # looking at any part of a treetop counts as looking at it\n","	var size: float = q[2] if q[1] == World.P.CROWN and q[2] > 0.0 else SIZES[q[1]] # looking at any part of a treetop counts as looking at it\n"),
("(0.6 if q[1] != World.P.CROWN else -1.2)","(0.6 if q[1] != World.P.CROWN else -0.6)"),
("const SIZES := [1.6, 2.8, 1.9]","const SIZES := [1.3, 1.9, 1.6]"),
("	for up: float in [1.5, 4.0, 7.0]:","	for up: float in [1.5, 4.0, 7.0, 12.0]:"),
("		_aim_cost = 0.3\n		return [at, World.P.TRUNK, 0.0, 1, n]\n	return []\n","""		_aim_cost = 0.3
		return [at, World.P.TRUNK, 0.0, 1, n]
	var face := at + n * 0.6
	if _ray(face, face - Vector3.UP * 3.0).is_empty(): # a tall bare face: cling to it
		_aim_cost = 0.6
		return [at, World.P.TRUNK, 0.0, 1, n]
	return []
"""),
])
ed('chaintest.gd',[
("## Looks straight at things from all over:","""## Stands somewhere, looks at the edges around him one after another: each has to be markable, and the search has to stay cheap.
func edging(g: Callable) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var worst := 0; var sum := 0; var calls := 0
	for place: Array in [["town street", Vector3(14, 3.4, 60)], ["town roof", Vector3(20.6, 16.0, 46)], ["forest", g.call(-190, 40)], ["hills", g.call(-332, -184)], ["mountain side", g.call(-250, -330)], ["lake", g.call(4, 226)]]:
		keys([]); p.place(place[1], 0.0); p._perch = []; p.target = []; p._old_target = []; p.lit = false
		await ticks(150)
		var all: Array = p.edges.near(p.global_position, 36.0).filter(func(q: Array) -> bool: return q[0].distance_to(p.global_position) > 9.0 and q[0].distance_to(p.global_position) < 36.0)
		var old: int = main.world.perches_near(p.global_position, 36.0).filter(func(q: Array) -> bool: return q[0].distance_to(p.global_position) < 36.0).size()
		var seen := 0; var got := 0; var miss := []
		for n in 60:
			if seen >= 14 or all.is_empty(): break
			var q: Array = all[rng.randi() % all.size()]
			var far := p._ray(p.global_position + Vector3.UP * 1.6, q[0] + Vector3.UP * 0.5)
			if not far.is_empty() and far.position.distance_to(q[0]) > 1.2: continue
			for i in 3:
				var c: Vector3 = main.cam.cam.global_position if i else p.global_position + Vector3.UP * 1.3
				var d: Vector3 = q[0] + Vector3.UP * (0.6 if q[1] != 1 else -0.6) - c
				main.cam.yaw = atan2(-d.x, -d.z); main.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.10, -1.2, 0.74); main.cam.snap(); main.cam._still = 0.0
				for k in 5: await get_tree().process_frame
			await ticks(7)
			if not p._can_hop(q, p.global_position + Vector3.UP): continue
			seen += 1
			var t0 := Time.get_ticks_usec(); p._seek_t = 0.0; p._seek(0.0); t0 = Time.get_ticks_usec() - t0
			worst = maxi(worst, t0); sum += t0; calls += 1
			if p.target and p.target[0].distance_to(q[0]) < 4.0: got += 1
			else: miss.append([q[0].snapped(Vector3.ONE * 0.1), p.target[0].snapped(Vector3.ONE * 0.1) if p.target else null])
		check("edges, " + place[0], seen > 3 and got >= seen * 0.8 and all.size() > old, "%d places to go within 36 m (was %d), looked at %d, marked %d %s" % [all.size() + old, old, seen, got, miss.slice(0, 3)])
	check("search is cheap", sum / maxf(calls, 1) < 2500, "%.2f ms on average, %.2f ms at worst, 25 times a second" % [sum / maxf(calls, 1) / 1000.0, worst / 1000.0])


## Looks straight at things from all over:"""),
('		if args.has("--aiming"): await aiming()','		if args.has("--edging"): await edging(g); done(); return\n		if args.has("--aiming"): await aiming()'),
])
