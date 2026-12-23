import sys,re
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def ed(f,reps):
    s,cr=rd(f)
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    wr(f,s,cr)
def cut(f,a,b,new):
    s,cr=rd(f); assert s.count(a)==1,(f,a); i=s.index(a); j=s.index(b,i+1); wr(f,s[:i]+new+s[j:],cr)

# ---------------------------------------------------------------- edges: raised things only, every storey of them
_,cr=rd('edges.gd')
wr('edges.gd','''extends RefCounted
## Finds every edge worth zipping to around the hero: the outer rim of anything raised (roofs, storeys, balconies,
## walls, stalls, rocks) and the lip of real cliffs. Never plain ground.
## Feels the world from above with rays, through every storey, a few columns a tick, and remembers what it found.
const CELL := 24.0
const GRID := 1.5
const SIDE := 21                 # 16 samples across a patch and a few more on every side
const RAISED := 1.3              # lower than this above the ground is ground
const CLIFF := 5.0               # terrain counts only where it breaks off this deep
const LINES := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var world: World
var feel: Callable               # (from, to) -> what a ray hits, trees left out
var found := {}                  # patch -> spots, in the same form as World.perches
var _now := Vector2i.ZERO
var _row := -1
var _tops: Array = []            # column -> heights of the surfaces in it, highest first
var _able: Array = []
var _spots: Array = []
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
	if _row < SIDE:
		for r in 2:
			if _row >= SIDE: break
			var from := Vector2(_now) * CELL
			for i in SIDE: _tops[_row * SIDE + i] = _column(from.x + (i - 2) * GRID, from.y + (_row - 2) * GRID)
			_row += 1
		if _row == SIDE: _gather()
		return
	for n in 12: # settle a few of them on the very edge
		if _able.is_empty():
			found[_now] = _spots; _spots = []; _row = -1
			return
		_settle(_able.pop_back())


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
	_tops.resize(SIDE * SIDE)
	_able = []; _spots = []
	return true


## Every surface he could stand on in this column.
func _column(x: float, z: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if absf(x) > World.SIZE * 0.5 - 10.0 or absf(z) > World.SIZE * 0.5 - 10.0: return out
	var h := world.height(x, z)
	var y := h + 60.0
	for n in 7:
		var hit: Dictionary = feel.call(Vector3(x, y, z), Vector3(x, h - 1.0, z))
		if hit.is_empty(): break
		if absf(hit.normal.y) > 0.5: out.append(hit.position.y)
		if hit.position.y < h + 0.6: break
		y = hit.position.y - 0.25
	return out


## The surface of a column closest to this height, or far below everything.
func _by(at: int, y: float, slack: float) -> float:
	var best := -999.0
	for t: float in _tops[at]:
		if absf(t - y) < slack and absf(t - y) < absf(best - y): best = t
	return best


func _gather() -> void:
	var from := Vector2(_now) * CELL
	for j in range(2, SIDE - 3):
		for i in range(2, SIDE - 3):
			var at := j * SIDE + i
			var x := from.x + (i - 2) * GRID; var z := from.y + (j - 2) * GRID
			var h := world.height(x, z)
			for y: float in _tops[at]:
				if y < 0.4: continue
				var ground := y < h + RAISED
				var out := Vector2.ZERO; var drops := 0
				for d: Vector2i in DIRS:
					if ground:
						var low := _by((j + d.y * 2) * SIDE + i + d.x * 2, y, 900.0)
						if low > -900.0 and y - low > CLIFF: drops += 1; out += Vector2(d)
					elif _by((j + d.y) * SIDE + i + d.x, y, 1.6) < -900.0: drops += 1; out += Vector2(d)
				if drops == 4: out = Vector2(1, 0) # a post: any side will do
				if drops and out != Vector2.ZERO: _able.append([drops, Vector3(x, y, z), out.normalized(), ground, Vector2.ZERO]); continue
				if ground or drops: continue
				for d: Vector2i in LINES: # the ridge of a roof: lower on both sides
					var by := (d.y * SIDE + d.x) * 2
					var a := _by(at + by, y, 6.0); var b := _by(at - by, y, 6.0)
					if a > -900.0 and b > -900.0 and y - a > 0.6 and y - b > 0.6: _able.append([0, Vector3(x, y, z), out, ground, Vector2(d).normalized()]); break
	_able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]) # corners last, they are taken first


func _under(x: float, z: float, y: float, up: float, down: float) -> Dictionary:
	return feel.call(Vector3(x, y + up, z), Vector3(x, y - down, z))


func _settle(a: Array) -> void:
	var p: Vector3 = a[1]
	var out: Vector2 = a[2]
	var room := 16.0 if a[3] else (4.4 if a[0] else 8.0)
	for q: Array in _spots:
		if q[0].distance_squared_to(p) < room * 0.6: return
	var at := Vector2(p.x, p.z); var y := p.y
	if a[0]: # feel for the very edge
		var lo := 0.0; var hi := GRID * (2.0 if a[3] else 1.0)
		for k in 4:
			var mid := (lo + hi) * 0.5
			var t := _under(at.x + out.x * mid, at.y + out.y * mid, y, 1.0, 1.3)
			if t and absf(t.normal.y) > 0.5: lo = mid; y = t.position.y
			else: hi = mid
		at += out * maxf(lo - 0.10, 0.0)
	else: # feel for the very top of the ridge
		var c := at
		for k in 5:
			var m: Vector2 = c + a[4] * (k - 2) * 0.4
			var t := _under(m.x, m.y, p.y, 1.0, 1.0)
			if t and t.position.y > y: y = t.position.y; at = m
	var hit := _under(at.x, at.y, y, 0.6, 0.9)
	if hit.is_empty() or absf(hit.normal.y) < 0.5: return
	p = hit.position
	if not a[3] and p.y < world.height(p.x, p.z) + RAISED: return
	if a[0]: # it has to be the outer rim: free air beside it, and a drop
		var o := Vector3(out.x, 0, out.y)
		var head := p + Vector3.UP * 0.5
		var far := 3.0 if a[3] else 0.9
		if feel.call(head, head + o * far): return
		if feel.call(head + o * far, head + o * far - Vector3.UP * (CLIFF if a[3] else 1.7)): return
	if feel.call(p + Vector3.UP * 0.2, p + Vector3.UP * 1.7): return # no room to stand
	for q: Array in _spots:
		if q[0].distance_squared_to(p) < room: return
	_spots.append([p, World.P.TOP, 0.0, 2 if feel.call(p + Vector3.UP * 0.3, p + Vector3.UP * 4.0) else 1, Vector3.ZERO])
''',cr)

# ---------------------------------------------------------------- what he looks at: raised things and trunks, never the ground
cut('player.gd',"## The place he looks at:","func _range() -> float:",'''## The raised surface or trunk right where he looks, or nothing. Never the ground.
func _aim() -> Array:
	var look := _look()
	var from: Vector3 = cam.cam.global_position
	from += look * maxf((shown + Vector3.UP - from).dot(look), 0.0)
	var hit := _ray(from, from + look * (_range() + 4.0))
	if hit.is_empty(): return []
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	if n.dot(look) > 0.0: n = -n
	if n.y > 0.5:
		if at.y < maxf(world.height(at.x, at.z), 0.0) + 2.0 or not _ray(at + Vector3.UP * 0.2, at + Vector3.UP * 1.7).is_empty(): return []
		_aim_cost = 0.45 # an edge close by is better
		return [at, World.P.TOP, 0.0, 2 if _tucked(at) else 1, Vector3.ZERO]
	if n.y > -0.5 and hit.collider is CollisionObject3D and hit.collider.collision_layer & 2 and at.y > world.height(at.x, at.z) + 3.0:
		_aim_cost = 0.3
		return [at, World.P.TRUNK, 0.0, 1, Vector3(n.x, 0, n.z).normalized()]
	return []


## Can the player see it? Walls, roofs and hills hide a spot, trees do not.
func _seen(q: Array) -> bool:
	var at: Vector3 = q[0] + Vector3.UP * 0.12
	var block := _ray(cam.cam.global_position, at, 1)
	return block.is_empty() or at.distance_to(block.position) < 0.8


## What E can do from here: only spots that one jump really reaches.
func _in_flow() -> bool:
	return leaping_mode() and (state != S.HOP or _arc > 0.0) and state not in [S.KICK, S.PERCH]


func _reach(q: Array, eye: Vector3) -> bool:
	if not _seen(q): return false
	if not _in_flow(): return _can_hop(q, eye)
	if q[3] == 0 and not _settled(q): return false
	return not _throw(q[0], state in [S.AIR, S.HOP, S.DASH]).is_empty()


''')
ed('player.gd',[
("func _ray(a: Vector3, b: Vector3) -> Dictionary:\n	var q := PhysicsRayQueryParameters3D.create(a, b)\n","func _ray(a: Vector3, b: Vector3, mask := 0xFFFFFFFF) -> Dictionary:\n	var q := PhysicsRayQueryParameters3D.create(a, b, mask)\n"),
("edges.feel = _ray\n","edges.feel = func(a: Vector3, b: Vector3) -> Dictionary: return _ray(a, b, 1)\n"),
("			if _can_hop(o, eye): others.append(o)","			if _reach(o, eye): others.append(o)"),
("		if _can_hop(q, eye):\n			_clear_t","		if _reach(q, eye):\n			_clear_t"),
("_score(_old_target, true) < 9.0 and _can_hop(_old_target, _seek_from() + Vector3.UP): return","_score(_old_target, true) < 9.0 and _reach(_old_target, _seek_from() + Vector3.UP): return"),
("""	if q[3] == 0: # first look: settle the spot onto the real surface
		q[3] = 1
		if q[1] == World.P.TOP:
			var hit := _ray(q[0] + Vector3.UP * 1.3, q[0] - Vector3.UP * 1.3)
			if hit.is_empty() or hit.normal.y < 0.3 or not _ray(hit.position + Vector3.UP * 0.2, hit.position + Vector3.UP * 1.7).is_empty():
				q[3] = -1
				return false
			q[0] = hit.position
			if _tucked(q[0]): q[3] = 2
""","	if q[3] == 0 and not _settled(q): return false\n"),
("func _can_hop(q: Array, eye: Vector3) -> bool:\n","""## First look at a spot: puts it onto the real surface, or drops it for good.
func _settled(q: Array) -> bool:
	q[3] = 1
	if q[1] != World.P.TOP: return true
	var hit := _ray(q[0] + Vector3.UP * 1.3, q[0] - Vector3.UP * 1.3)
	if hit.is_empty() or hit.normal.y < 0.3 or hit.position.y < maxf(world.height(q[0].x, q[0].z), 0.0) + Edges.RAISED or not _ray(hit.position + Vector3.UP * 0.2, hit.position + Vector3.UP * 1.7).is_empty():
		q[3] = -1
		return false
	q[0] = hit.position
	if _tucked(q[0]): q[3] = 2
	return true


func _can_hop(q: Array, eye: Vector3) -> bool:
"""),
("	return LEAP_RANGE if _leaping and state == S.AIR else HOP_RANGE","	return LEAP_RANGE if (_leaping and state == S.AIR) or (state == S.HOP and _arc > 0.0 and _through) else HOP_RANGE"),
# E: one curve or nothing
("			elif _through and target and _arc > 0.0: _let_go(); _start_hop(true)\n","			elif _through and _arc > 0.0:\n				if target and _throw(_pick()[0], true): _let_go(); _start_hop(true)\n				else: _launch_buf = maxf(_launch_buf, 0.05)\n"),
("			if target and lit: _start_hop(true)\n			elif lit and _launch_buf > 0.02: return # a spot may come into reach within this press\n",
 "			if target and lit: _start_hop(true)\n			elif lit: return # a spot may come into reach within this press, and there is no other way to get further\n"),
("	_perch = _pick()\n	target = []; _old_target = []\n	_land_at = _perch[0]\n	_arc = _carry(_perch[0]) if air else 0.0\n	var free := _throw(_perch[0], air) if through else []\n",
 "	_perch = _pick()\n	var free := _throw(_perch[0], air) if through else []\n	if through and free.is_empty(): _perch = []; _launch_buf = 0.05; return # E is one jump or nothing\n	target = []; _old_target = []\n	_land_at = _perch[0]\n	_arc = _carry(_perch[0]) if air else 0.0\n"),
("		_arc = free[0]\n		velocity.y = free[1]\n	else:\n		if through: _route = _one_tap(_perch[0], air)\n		if _route.is_empty(): _route = _weave(","		_arc = free[0]\n		if not air: h = free[1] * Vector3(1, 0, 1); velocity = free[1]\n	else:\n		_route = _weave("),
('	sound.play("snap", 0.95 + 0.05 * mini(chain, 5))\n	cam.kick(0.55)\n','	if through: sound.play("snap", 0.95 + 0.05 * mini(chain, 5), -9.0)\n	else:\n		sound.play("snap", 0.95 + 0.05 * mini(chain, 5))\n		cam.kick(0.55)\n'),
("	fx.ring(c, 1.1, 0.28, Color(1, 0.8, 0.45, 0.9), (_path[3] - global_position).normalized())\n	if not air:","	if not through: fx.ring(c, 1.1, 0.28, Color(1, 0.8, 0.45, 0.9), (_path[3] - global_position).normalized())\n	if not air:"),
("		_path = [a, a + (over + Vector3.UP * velocity.y) * _arc / 3.0, b - (over + Vector3.UP * (velocity.y - g * _arc)) * _arc / 3.0, b]\n",
 """		var into := h if _through else over # E: starts with exactly the speed he has and bends evenly
		_path = [a, a + (into + Vector3.UP * velocity.y) * _arc / 3.0, b - (over * 2.0 - into + Vector3.UP * (velocity.y - g * _arc)) * _arc / 3.0, b]
"""),
("		if last: _arc = last[0]; velocity.y = last[1] # E: off the touch in one real arc\n","		if last: _arc = last[0]; velocity = last[1]; h = velocity * Vector3(1, 0, 1) # E: off the touch in one real arc\n"),
("	rig.side = _hop_side\n	cam.kick(-0.55)\n","	rig.side = _hop_side\n	cam.kick(-0.25 if _through else -0.55)\n"),
("	cam.kick(1.0)\n	var c := global_position + Vector3.UP * 0.4\n","	cam.kick(0.8 if k == 0 else 0.25) # the first one is a burst, after that it flows\n	var c := global_position + Vector3.UP * 0.4\n"),
])
cut('player.gd',"## The single real jump that ends on b:","## One leg of a zigzag:",'''## The single real jump that ends on b: [time, speed at the start], or nothing if physics or something solid says no.
## In the air he goes on with the speed he has: only as much steering and falling as a body could do.
## With something under his feet he can push off as hard as it takes.
const STEER := 20.0
func _throw(b: Vector3, air: bool, a := global_position) -> Array:
	var to := b - a
	var flat := to * Vector3(1, 0, 1)
	var far := flat.length()
	if far < 4.0: return []
	var now := velocity if state == S.HOP else Vector3(h.x, velocity.y, h.z)
	var run := now * Vector3(1, 0, 1)
	if air and (run.length() < 8.0 or run.dot(flat) < 0.0): return []
	var ways := []
	for s: float in ([1.0, 1.08, 0.93, 1.17, 0.86, 1.27, 0.78, 0.70] if air else [27.0, 23.0, 30.0, 19.0]):
		var time := far / (run.length() * s if air else s)
		if time > 1.9 or time < 0.25: continue
		var start := now if air else flat / time + Vector3.UP * clampf(to.y / time + 15.0 * time, 8.0, 34.0)
		var g := 2.0 * (start.y * time - to.y) / (time * time)
		var pull := 2.0 * (flat - start * Vector3(1, 0, 1) * time) / (time * time)
		if g < 17.0 or g > 44.0 or pull.length() > STEER: continue
		ways.append([absf(g - 30.0) / 14.0 + pull.length() / STEER, time, start, g, pull])
	ways.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in mini(ways.size(), 2):
		var time: float = ways[i][1]
		var was := a + Vector3.UP * 0.9
		var open := true
		for k in 7:
			var t := time * (0.94 if k == 6 else (k + 1.0) / 7.0)
			var at: Vector3 = a + Vector3.UP * 0.9 + ways[i][2] * t + (ways[i][4] - Vector3.UP * ways[i][3]) * 0.5 * t * t
			if not _ray(was, at).is_empty(): open = false; break
			was = at
		if open: return [time, ways[i][2]]
	return []


''')
ed('hud.gd',[
("	if cam.is_position_behind(spot + Vector3.UP * 0.7): return\n	var s := cam.unproject_position(spot + Vector3.UP * 0.7)\n	var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)\n	c.draw_circle(s, 7.0",
 "	if cam.is_position_behind(spot): return\n	var s := cam.unproject_position(spot + Vector3.UP * 0.12)\n	var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)\n	c.draw_circle(s, 7.0"),
])
s,cr=rd('hud.gd'); s=s.replace("spot + Vector3.UP * 0.7","spot + Vector3.UP * 0.12"); wr('hud.gd',s,cr)
# the view keeps its distance through a chain instead of pumping at every touch
ed('camera_rig.gd',[
("	var sp := player.h.length()\n","	var sp := player.h.length()\n	_flow = maxf(sp, move_toward(_flow, 0.0, dt * 9.0)) if player.lit else sp\n	sp = _flow\n"),
("var _still := 0.0\n","var _still := 0.0\nvar _flow := 0.0 # speed as the view feels it: a touch between two leaps does not stop it\n"),
])
