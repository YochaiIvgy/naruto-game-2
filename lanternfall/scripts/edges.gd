extends RefCounted
## Finds every edge worth zipping to around the hero: the outer rim of anything raised (roofs, storeys, balconies,
## walls, stalls, rocks) and the lip of real cliffs. Never plain ground.
## Feels the world from above with rays, through every storey, a few columns a tick, and remembers what it found.
const CELL := 24.0
const GRID := 1.5
const SIDE := 21                 # 16 samples across a patch and a few more on every side
const RAISED := 1.3              # lower than this above the ground is ground
const CLIFF := 4.0               # terrain counts only where it breaks off this deep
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


var _line := -1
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
		if _row == SIDE: _line = 2
		return
	if _line >= 0: # a little every tick, so it is never felt
		if _line < SIDE - 3:
			for r in 2:
				if _line < SIDE - 3: _gather(_line); _line += 1
			return
		_able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]) # corners last, they are taken first
		_line = -1; return
	for n in 8: # settle a few of them on the very edge
		if _able.is_empty():
			found[_now] = _spots; _spots = []; _row = -1
			return
		_settle(_able.pop_back())


func _choose(p: Vector3, look: Vector3) -> bool:
	var best := 1e9
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	var ahead := Vector2(look.x, look.z).normalized() * 20.0 + Vector2(p.x, p.z)
	for x in range(-4, 5):
		for z in range(-4, 5):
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


func _gather(j: int) -> void:
	var from := Vector2(_now) * CELL
	for only in 1:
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


func _under(x: float, z: float, y: float, up: float, down: float) -> Dictionary:
	return feel.call(Vector3(x, y + up, z), Vector3(x, y - down, z))


func _settle(a: Array) -> void:
	var p: Vector3 = a[1]
	var out: Vector2 = a[2]
	var room := 4.0 if a[3] else 1.9 # close together: the mark glides from one to the next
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
	_spots.append([p, World.P.TOP, 0.0, 2 if feel.call(p + Vector3.UP * 0.3, p + Vector3.UP * 4.0) else 1, Vector3(out.x, 0, out.y) if a[0] else Vector3(-a[4].x, 0, -a[4].y), p])
