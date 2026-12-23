import sys
root=sys.argv[1]
def edit(name, reps):
    p=f"{root}/scripts/{name}"
    raw=open(p,'rb').read().decode('utf-8'); crlf='\r\n' in raw
    s=raw.replace('\r\n','\n')
    for a,b in reps:
        n=s.count(a)
        if n!=1: raise SystemExit(f"{name}: {n} matches for {a[:70]!r}")
        s=s.replace(a,b)
    open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8'))
    print('ok',name)

# ---------------------------------------------------------------- landing spots
edit('world.gd',[
("var _blocked: Array[Vector3] = []", """var perches := {}                 # cell -> landing spots for the chain jump: [position, kind, radius, checked]
enum P { TOP, CROWN, TRUNK }      # solid top, leafy treetop, side of a trunk
var _blocked: Array[Vector3] = []"""),
("func height(x: float, z: float) -> float:", """func _perch(p: Vector3, kind := P.TOP, r := 0.0) -> void:
	var k := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	if not perches.has(k): perches[k] = []
	perches[k].append([p, kind, r, 0])


func perches_near(p: Vector3, reach: float) -> Array:
	var out := []
	for x in range(floori((p.x - reach) / 24.0), floori((p.x + reach) / 24.0) + 1):
		for z in range(floori((p.z - reach) / 24.0), floori((p.z + reach) / 24.0) + 1):
			out.append_array(perches.get(Vector2i(x, z), []))
	return out


func height(x: float, z: float) -> float:"""),
("	_lantern(b, p + Vector3(-0.42, 2.66, 0), 0.9)\n", "	_lantern(b, p + Vector3(-0.42, 2.66, 0), 0.9)\n	_perch(p + Vector3(0, 3.2, 0))\n"),
("		b.box(t * _at(e), Vector3(0.4, 0.55, 0.4), tile.darkened(0.35))\n", """		b.box(t * _at(e), Vector3(0.4, 0.55, 0.4), tile.darkened(0.35))
		_perch(t * (e + Vector3(0, 0.28, 0)))
		for q: float in [-1.0, 1.0]: _perch(t * Vector3(s * (fw * 0.5 + 0.85), y + 0.3, q * (fd * 0.5 + 0.85)))
"""),
("			w -= 1.5\n", "			for q in 4: _perch(p + Vector3((w * 0.5 + 1.9) * (1 if q % 2 else -1), y + 0.4, (w * 0.5 + 1.9) * (1 if q < 2 else -1)))\n			w -= 1.5\n"),
("			wisp_spots.append(p + Vector3(0, y + 11.4, 0))\n", "			wisp_spots.append(p + Vector3(0, y + 11.4, 0))\n			_perch(p + Vector3(0, y + 10.0, 0))\n"),
("Vector3(0.3, 7.0, 0.3), Color(\"5a4032\"), MeshBuilder.WOOD)\n", "Vector3(0.3, 7.0, 0.3), Color(\"5a4032\"), MeshBuilder.WOOD)\n			_perch(Vector3(s * 19.0, 9.8, z))\n"),
("Vector3(0.26, 5.8, 0.26), Color(\"5a4032\"), MeshBuilder.WOOD)\n", "Vector3(0.26, 5.8, 0.26), Color(\"5a4032\"), MeshBuilder.WOOD)\n		_perch(Vector3(-80 + cos(a) * 19, 8.7, -6 + sin(a) * 19))\n"),
("		wisp_spots.append(t * Vector3(0, 13.6, 0))\n", "		wisp_spots.append(t * Vector3(0, 13.6, 0))\n		for s: float in [-5.5, 0.0, 5.5]: _perch(t * Vector3(s, 12.2, 0))\n"),
("		wisp_spots.append(Vector3(q.x, g + hs[i] + 2.2, q.y))\n", "		wisp_spots.append(Vector3(q.x, g + hs[i] + 2.2, q.y))\n		_perch(Vector3(q.x, g + hs[i] + 0.5, q.y))\n"),
("		wisp_spots.append(p + Vector3(0, 19.8, 0))\n", "		wisp_spots.append(p + Vector3(0, 19.8, 0))\n		_perch(p + Vector3(0, 18.0, 0))\n"),
("		cells[ck][0].append(t)\n", """		cells[ck][0].append(t)
		match kind:
			"round": _perch(t * Vector3(0, 6.7, 0), P.CROWN)
			"pine": _perch(t * Vector3(0, 7.4, 0), P.TRUNK, 0.15 * s)
			"bamboo": _perch(t * Vector3(0, 7.0, 0), P.TRUNK, 0.45 * s)
			"cloud":
				for q: Vector3 in PADS: _perch(t * q)
"""),
("	cells[ck][1].append(Color(\"6d9238\"))\n", "	cells[ck][1].append(Color(\"6d9238\"))\n	for q: Vector3 in PADS: _perch(cells[ck][0][-1] * q)\n"),
("func _forests() -> void:\n", """const PADS := [Vector3(4.0, 7.9, 1.0), Vector3(-3.4, 10.5, -1.6), Vector3(2.6, 13.5, -2.8), Vector3(-2.0, 15.7, 2.2), Vector3(0.4, 18.9, 0)]

func _forests() -> void:
"""),
])

# ---------------------------------------------------------------- the move
edit('player.gd',[
("GLIDE, WATER, SWIM }","GLIDE, WATER, SWIM, HOP, PERCH }"),
("var _since_land := 9.0\n", """var _since_land := 9.0
# Chain jump: Q snaps to the marked spot and holds there, Q again launches, then pick the next one in the air.
const HOP_RANGE := 38.0
const HOP_CONE := 0.60           # how far from the middle of the view a spot can be, radians
const HOP_SPEED := 46.0
const LOAD := 0.085              # shortest time spent loading the legs
const LINK := 0.60               # launch within this time to grow the chain
const LEAP := 23.5
const LEAP_UP := 13.5
var target := []                 # marked spot
var target_t := 0.0
var chain := 0
var _perch := []
var _hop_buf := 0.0
var _hop_dir := Vector3.FORWARD
var _hop_side := 1.0
var _seek_t := 0.0
var _leaping := false
"""),
("	state = s\n	_t = 0.0\n","	state = s\n	_t = 0.0\n	_leaping = false\n"),
("	if _since_land > 1.2 and state == S.GROUND: flow = 0\n", """	if _since_land > 1.2 and state == S.GROUND: flow = 0
	if _since_land > 0.8 and state in [S.GROUND, S.WATER, S.SWIM]: chain = 0
	_hop_buf -= dt
	if not locked and Input.is_action_just_pressed("hop"): _hop_buf = 0.32 if state == S.HOP else 0.16
	_seek(dt)
	if _hop_buf > 0.0 and target and state not in [S.HOP, S.PERCH, S.VAULT, S.SWIM] and not (_leaping and _t < 0.10): _start_hop()
"""),
("state not in [S.VAULT, S.SWIM, S.DASH] and","state not in [S.VAULT, S.SWIM, S.DASH, S.HOP] and"),
("		S.SWIM: _swim(dt)\n","		S.SWIM: _swim(dt)\n		S.HOP: _hop()\n		S.PERCH: _hold_perch()\n"),
("	if absf(velocity.y) < 2.2 and Input.is_action_pressed(\"jump\"): g *= 0.55","	if _leaping: g = 21.0 if velocity.y > 0.0 else 25.0\n	if absf(velocity.y) < 2.2 and Input.is_action_pressed(\"jump\"): g *= 0.55"),
("	else: h = h.move_toward(Vector3.ZERO, 5.0 * dt)\n	velocity.x = h.x; velocity.z = h.z\n	_peak = maxf","	else: h = h.move_toward(Vector3.ZERO, (1.5 if _leaping else 5.0) * dt)\n	velocity.x = h.x; velocity.z = h.z\n	_peak = maxf"),
("			_double = false; _buffer = 0.0; _flip = 0.46\n","			_double = false; _buffer = 0.0; _flip = 0.46; _leaping = false\n"),
("func _roll(dt: float) -> void:\n", '''# ------------------------------------------------------------ chain jump
## Marks the landing spot closest to where the player is looking.
func _seek(dt: float) -> void:
	target_t += dt
	_seek_t -= dt
	if _seek_t > 0.0: return
	_seek_t = 0.04
	if locked or state in [S.HOP, S.PERCH, S.VAULT, S.SWIM]:
		target = []; return
	var from := cam.cam.global_position
	var look := -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, 0.10)
	var eye := global_position + Vector3.UP
	var best := []
	for q: Array in world.perches_near(eye, HOP_RANGE):
		if q[3] < 0 or is_same(q, _perch): continue
		var d: float = eye.distance_to(q[0])
		if d < 5.0 or d > HOP_RANGE: continue
		var ang := look.angle_to(q[0] + Vector3.UP * 0.6 - from)
		if ang > HOP_CONE: continue
		var s := ang / HOP_CONE + absf(d - 21.0) / 45.0
		if is_same(q, target): s -= 0.16 # do not flicker between neighbours
		best.append([s, q])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(best.size(), 7):
		var q: Array = best[i][1]
		if not _can_hop(q, eye): continue
		if not is_same(q, target): target_t = 0.0
		target = q
		return
	target = []


func _can_hop(q: Array, eye: Vector3) -> bool:
	if q[3] == 0: # first look: settle the spot onto the real surface
		q[3] = 1
		if q[1] == World.P.TOP:
			var hit := _ray(q[0] + Vector3.UP * 1.3, q[0] - Vector3.UP * 1.3)
			if hit.is_empty() or hit.normal.y < 0.3 or not _ray(hit.position + Vector3.UP * 0.2, hit.position + Vector3.UP * 1.7).is_empty():
				q[3] = -1
				return false
			q[0] = hit.position
	var goal: Vector3 = q[0] + Vector3.UP * 0.8
	var block := _ray(eye, goal)
	return block.is_empty() or goal.distance_to(block.position) < 1.5


func _start_hop() -> void:
	_hop_buf = 0.0
	_perch = target
	target = []
	var a := global_position
	var b: Vector3 = _perch[0]
	var flat := (b - a) * Vector3(1, 0, 1)
	_hop_dir = flat.normalized() if flat.length() > 0.5 else Vector3(-sin(facing), 0, -cos(facing))
	if _perch[1] == World.P.TRUNK: # land on the side of the trunk, alternating left and right
		_hop_side = -_hop_side
		_n = _hop_dir.cross(Vector3.UP) * -_hop_side
		b += _n * (float(_perch[2]) + 0.42) - Vector3.UP * 0.5
	var d := a.distance_to(b)
	_path_len = clampf(d / (HOP_SPEED + 3.0 * mini(chain, 5)), 0.17, 0.62)
	var v := Vector3(h.x, maxf(velocity.y, 0.0), h.z).limit_length(28.0)
	_path = [a, a + v * _path_len * 0.30 + Vector3.UP * (0.5 + d * 0.05), b - _hop_dir * minf(d * 0.22, 4.0) + Vector3.UP * (0.3 if _perch[1] == World.P.TRUNK else 1.8), b]
	_reset_air()
	_go(S.HOP)
	h = _hop_dir * minf(d / _path_len, 30.0)
	velocity = h
	rig.hop_len = _path_len
	sound.play("snap", 0.95 + 0.05 * mini(chain, 5))
	cam.kick(0.55)
	var c := a + Vector3.UP * 0.9
	fx.ring(c, 1.1, 0.28, Color(1, 0.8, 0.45, 0.9), (b - a).normalized())
	fx.dust(a, 5, 2.0, _ground_col())


func _hop() -> void:
	var u := clampf(_t / _path_len, 0.0, 1.0)
	global_position = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], lerpf(u, u * u, 0.4))
	if u < 1.0: return
	_go(S.PERCH)
	h = Vector3.ZERO; velocity = Vector3.ZERO
	stamina = STAMINA
	_peak = global_position.y
	rig.side = _hop_side
	cam.kick(-0.55)
	sound.play("thunk", randf_range(0.92, 1.08))
	var up := _n if _perch[1] == World.P.TRUNK else Vector3.UP
	if _perch[1] == World.P.TOP: fx.dust(global_position, 7, 2.2, Color("d8c9ae"))
	else:
		sound.play("rustle", randf_range(0.9, 1.1))
		_leaves(14, _hop_dir * 3.0)
	fx.ring(global_position + up * 0.06, 1.3, 0.34, Color(1, 0.8, 0.45, 0.9), up)


func _leaves(amount: int, push: Vector3) -> void:
	for i in amount:
		var o := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1))
		fx.puff(global_position + o * 0.7, o * randf_range(1.5, 4.5) + push, randf_range(0.035, 0.075), randf_range(0.5, 1.1), [Color("6f9a3a"), Color("8fb04a"), Color("55803a")].pick_random())


## Waiting on the spot with loaded legs. Q launches, jump hops off, roll drops down.
func _hold_perch() -> void:
	velocity = Vector3.ZERO
	h = Vector3.ZERO
	if _hop_buf > 0.0 and _t >= LOAD: _leap(); return
	if _buffer > 0.0:
		h = _wish * 8.0
		_jump(); return
	if not locked and Input.is_action_just_pressed("roll"):
		h = _n * 2.0 if _perch[1] == World.P.TRUNK else _launch_dir() * 3.0
		velocity = h
		_go(S.AIR)


func _launch_dir() -> Vector3:
	return _wish.normalized() if _wish.length() > 0.2 else Vector3(-sin(cam.yaw), 0, -cos(cam.yaw))


func _leap() -> void:
	var d := _launch_dir()
	if _perch[1] == World.P.TRUNK and d.dot(_n) < 0.25: d = (d - _n * d.dot(_n) + _n * 0.25).normalized()
	chain = chain + 1 if _t < LINK else 1
	var k := mini(chain - 1, 5)
	_hop_buf = 0.0
	h = d * (LEAP + 1.3 * k)
	velocity = h + Vector3.UP * (clampf(LEAP_UP + (cam.pitch + 0.16) * 11.0, 8.5, 20.0) + 0.3 * k)
	_reset_air()
	_go(S.AIR)
	_leaping = true
	_since_land = 0.0
	rig.leap_style = (rig.leap_style + 1) % 3
	sound.play("leap", 0.95 + 0.04 * k)
	if k > 0: sound.play("chime", [1.0, 1.122, 1.335, 1.498, 1.682, 2.0][k], -11.0)
	cam.kick(1.0)
	var c := global_position + Vector3.UP * 0.4
	fx.ring(c, 1.7 + 0.2 * k, 0.36, Color(1, 0.8, 0.45, 0.95), velocity.normalized())
	for i in 12 + 3 * k: fx.ember(c + Vector3(randf_range(-.4, .4), randf_range(-.4, .4), randf_range(-.4, .4)), -d * randf_range(1, 8) + Vector3.UP * randf_range(-3, 1), 0.045, 0.5)
	if _perch[1] == World.P.TOP: fx.dust(global_position, 8, 3.2, Color("d8c9ae"))
	else: _leaves(18, -d * 4.0)


func _roll(dt: float) -> void:
'''),
("		S.VAULT: want = atan2(-_after.x, -_after.z)\n","		S.VAULT: want = atan2(-_after.x, -_after.z)\n		S.HOP: want = atan2(-_hop_dir.x, -_hop_dir.z)\n		S.PERCH:\n			var ld := _hop_dir if _perch[1] == World.P.TRUNK else _launch_dir()\n			want = atan2(-ld.x, -ld.z)\n"),
("[S.CLIMB, S.WALLRUN, S.DASH] else 14.0","[S.CLIMB, S.WALLRUN, S.DASH, S.HOP] else 14.0"),
("			elif velocity.y > -2.0: rig.set_state(\"jump\", 0.09)\n","			elif _leaping and velocity.y > -9.0: rig.set_state(\"leap\", 0.05)\n			elif velocity.y > -2.0: rig.set_state(\"jump\", 0.09)\n"),
("		S.SWIM: rig.set_state(\"swim\", 0.18)\n","		S.SWIM: rig.set_state(\"swim\", 0.18)\n		S.HOP: rig.set_state(\"hop\", 0.05)\n		S.PERCH: rig.set_state(\"trunk\" if _perch[1] == World.P.TRUNK else \"perch\", 0.055)\n"),
("[S.GROUND, S.AIR, S.DASH, S.WATER] else 0.0","[S.GROUND, S.AIR, S.DASH, S.WATER, S.HOP] else 0.0"),
])

# ---------------------------------------------------------------- poses
edit('rig.gd',[
("var jump_style := 0\n","var jump_style := 0\nvar leap_style := 0\nvar hop_len := 0.3\n"),
('		"dive":\n','''		"hop": # stretched out like an arrow, then the legs swing through to catch the spot
			var a := smoothstep(0.50, 0.95, t / hop_len)
			p = {"hips": Vector3(lerpf(-6, -14, a), 0, 0), "spine": Vector3(lerpf(4, -20, a), 0, 0), "chest": Vector3(lerpf(6, -20, a), 0, 0), "neck": Vector3(lerpf(20, 14, a), 0, 0), "head": Vector3(20, 0, 0),
				"legR": Vector3(lerpf(-14, 86, a), 0, 5), "shinR": Vector3(lerpf(-12, -74, a), 0, 0), "legL": Vector3(lerpf(26, 66, a), 0, -5), "shinL": Vector3(lerpf(-74, -86, a), 0, 0)}
			_both(p, "foot", Vector3(lerpf(-42, 14, a), 0, 0)); _both(p, "arm", Vector3(lerpf(-40, 34, a), 0, lerpf(12, 52, a))); _both(p, "fore", Vector3(lerpf(5, 30, a), 0, 0)); _both(p, "hand", Vector3(-14, 0, 0))
			p["_pitch"] = lerpf(-52, 12, a)
		"perch", "trunk": # sinks into the crouch, then keeps winding up while he waits
			var c := 1.0 - 0.22 * exp(-t * 9.0) * cos(t * 26.0) + 0.05 * sin(idle_t * 2.4)
			p = {"hips": Vector3(-20 * c, 0, 0), "spine": Vector3(-26 * c, 5, 0), "chest": Vector3(-22 * c, 7, 0), "neck": Vector3(26, -4, 0), "head": Vector3(28, -8, 0),
				"legR": Vector3(108 * c, 0, 15), "shinR": Vector3(-126 * c, 0, 0), "footR": Vector3(36, 0, -6), "legL": Vector3(84 * c, 0, -17), "shinL": Vector3(-132 * c, 0, 0), "footL": Vector3(22, 0, 6),
				"armR": Vector3(66, 0, 8), "foreR": Vector3(10, 0, 0), "handR": Vector3(26, 0, 0), "armL": Vector3(-34, 0, -30), "foreL": Vector3(12, 0, 0), "handL": Vector3(-14, 0, 0)}
			if state == "perch": p["_ground"] = true
			else:
				p["_roll"] = 56.0 * side
				var hn := "R" if side > 0 else "L"
				var far := "L" if side > 0 else "R"
				p["arm" + hn] = Vector3(46, 0, side * 34.0); p["fore" + hn] = Vector3(16, 0, 0); p["hand" + hn] = Vector3(24, 0, 0)
				p["arm" + far] = Vector3(-38, 0, side * -34.0); p["fore" + far] = Vector3(12, 0, 0)
		"leap":
			var a := smoothstep(0.10, 0.34, t) # full extension off the feet, then the travelling shape
			p = {"hips": Vector3(lerpf(4, -8, a), 0, 0), "spine": Vector3(lerpf(8, -6, a), 0, 0), "chest": Vector3(lerpf(10, -6, a), lerpf(0, 10, a), 0), "neck": Vector3(18, 0, 0), "head": Vector3(18, lerpf(0, -8, a), 0),
				"legR": Vector3(lerpf(-10, 72, a), 0, 4), "shinR": Vector3(lerpf(-4, -92, a), 0, 0), "legL": Vector3(lerpf(-22, -26, a), 0, -4), "shinL": Vector3(lerpf(-6, -26, a), 0, 0)}
			_both(p, "foot", Vector3(-40, 0, 0)); _both(p, "arm", Vector3(-44 + sin(idle_t * 14.0) * 2.0, 0, lerpf(8, 20, a))); _both(p, "fore", Vector3(6, 0, 0)); _both(p, "hand", Vector3(-16, 0, 0))
			p["_pitch"] = lerpf(-50, -34, a)
			var u := clampf((t - 0.16) / 0.50, 0.0, 1.0)
			var tuck := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.70, 1.0, u))
			if leap_style == 1: # tucked front flip
				p["_spin"] = -TAU * (u * u * (3.0 - 2.0 * u))
				p["_pitch"] = lerpf(p["_pitch"], 0.0, tuck)
				for n in ["R", "L"]:
					p["leg" + n] = p["leg" + n].lerp(Vector3(120, 0, 5 if n == "R" else -5), tuck); p["shin" + n] = p["shin" + n].lerp(Vector3(-124, 0, 0), tuck)
					p["arm" + n] = p["arm" + n].lerp(Vector3(60, 0, 12 if n == "R" else -12), tuck); p["fore" + n] = p["fore" + n].lerp(Vector3(88, 0, 0), tuck)
				p["spine"] += Vector3(-30 * tuck, 0, 0); p["chest"] += Vector3(-26 * tuck, 0, 0)
			elif leap_style == 2: # corkscrew along the line of flight
				p["_yaw"] = 360.0 * (u * u * (3.0 - 2.0 * u)) * side
				p["_pitch"] = lerpf(p["_pitch"], -72.0, tuck)
				_both(p, "leg", p["legR"].lerp(Vector3(-4, 0, 3), tuck)); _both(p, "shin", p["shinR"].lerp(Vector3(-14, 0, 0), tuck))
				_both(p, "arm", p["armR"].lerp(Vector3(24, 0, 10), tuck)); _both(p, "fore", p["foreR"].lerp(Vector3(96, 0, 0), tuck))
		"dive":
'''),
('(2.4 if state in ["flip", "roll", "dash"] else 1.0)','(2.4 if state in ["flip", "roll", "dash", "hop", "perch", "trunk", "leap"] else 1.0)'),
])

edit('camera_rig.gd',[
("(1.6 if player.state == Player.S.GLIDE else 0.0)","(1.6 if player.state == Player.S.GLIDE else 0.0) + (1.3 if player._leaping or player.state in [Player.S.HOP, Player.S.PERCH] else 0.0)"),
])
edit('sound.gd',[
('	_s["chime"] =','	_s["snap"] = _noise(0.26, 900, 12.0, 0.65, 3200.0)\n	_s["leap"] = _noise(0.55, 500, 6.5, 0.85, 3000.0)\n	_s["thunk"] = _noise(0.18, 330, 24.0, 1.1)\n	_s["rustle"] = _noise(0.34, 4200, 10.0, 0.30)\n	_s["chime"] ='),
])
edit('main.gd',[
('"dash": [KEY_E],','"dash": [KEY_E], "hop": [KEY_Q],'),
('["dash", JOY_BUTTON_X],','["dash", JOY_BUTTON_X], ["hop", JOY_BUTTON_LEFT_SHOULDER],'),
('	elif args.has("--strips"):','	elif args.has("--chaintest"):\n		var t: Node = load("res://scripts/chaintest.gd").new()\n		t.main = self\n		add_child(t)\n	elif args.has("--strips"):'),
])
edit('hud.gd',[
('CTRL  roll     Sprint at a wall','CTRL  roll     Q  snap to the marked spot, Q again to launch\\nSprint at a wall'),
('from a jump\\nSprint across water','from a jump     Sprint across water'),
('	if player.stamina < Player.STAMINA - 0.05:\n','''	_paint_chain(c)
	if player.stamina < Player.STAMINA - 0.05:
'''),
('func _paint() -> void:\n','''## The marker on the next landing spot, the launch window on a perch, and the chain count.
func _paint_chain(c: Control) -> void:
	var cam := player.cam.cam
	var font := ThemeDB.fallback_font
	var gold := Color("ffc25a")
	var dark := Color(0.08, 0.05, 0.09, 0.6)
	if player.target:
		var w: Vector3 = player.target[0] + Vector3.UP * 0.7
		if not cam.is_position_behind(w):
			var s := cam.unproject_position(w)
			var pop := exp(-player.target_t * 14.0)
			var r := 17.0 + 16.0 * pop
			var hex := PackedVector2Array()
			for i in 7: hex.append(s + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0 + pop * 1.2) * r)
			c.draw_colored_polygon(hex.slice(0, 6), dark)
			c.draw_polyline(hex, gold, 3.0, true)
			c.draw_string(font, s + Vector2(-20, 7), "Q", HORIZONTAL_ALIGNMENT_CENTER, 40, 20, CREAM)
	elif player.state == Player.S.PERCH:
		var w := player.shown + Vector3.UP * 0.8 + cam.global_basis.x * 0.95
		if not cam.is_position_behind(w):
			var s := cam.unproject_position(w)
			var left := clampf(1.0 - player._t / Player.LINK, 0.0, 1.0)
			c.draw_circle(s, 19, dark)
			if left > 0.0: c.draw_arc(s, 19, -PI * 0.5, -PI * 0.5 + TAU * left, 32, gold, 4, true)
			c.draw_string(font, s + Vector2(-20, 7), "Q", HORIZONTAL_ALIGNMENT_CENTER, 40, 20, CREAM)
	if player.chain > 1:
		var vs := c.get_viewport_rect().size
		var at := Vector2(vs.x * 0.5 - 150, vs.y * 0.86 if _help_t <= 0.0 else vs.y * 0.80)
		c.draw_string_outline(font, at, "CHAIN  x%d" % player.chain, HORIZONTAL_ALIGNMENT_CENTER, 300, 30, 8, Color("1c1420"))
		c.draw_string(font, at, "CHAIN  x%d" % player.chain, HORIZONTAL_ALIGNMENT_CENTER, 300, 30, gold)


func _paint() -> void:
'''),
])
