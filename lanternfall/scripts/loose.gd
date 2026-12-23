extends RefCounted
## Real physics for whatever hangs loose on a skeleton: hair and headband tails.
## Every bone chain is a string of weights with gravity, air, its own weight lagging behind the body,
## a fixed length (so nothing ever stretches) and the head and back in its way.
const STEP := 1.0 / 120.0
const FABRIC := ["wear", "sleeve", "hem"]
const TAILS := ["ponytail", "ribbon", "muffler"]
#                 pull to rest shape, how far a joint bends, air grip, flutter, gravity, slowing down
const HAIR := {"pull": 0.034, "bend": 0.62, "air": 0.80, "flutter": 0.34, "fall": 1.5, "slow": 11.0, "lag": 0.45}
## The jacket hem, the cuffs of the sleeves and of the trousers: his model has bones for them that no move ever used.
const CLOTH := {"pull": 0.030, "bend": 0.62, "air": 1.25, "flutter": 0.60, "fall": 1.0, "slow": 8.0, "lag": 0.55}
const TAIL := {"pull": 0.0012, "bend": 0.70, "air": 1.9, "flutter": 0.42, "fall": 9.8, "slow": 5.0, "lag": 0.40}

var skel: Skeleton3D
var chains: Array[Dictionary] = []
var _head := -1
var _hips := -1
var _neck := -1
var _speed := Vector3.ZERO
var _was := Vector3.INF
var _left := 0.0
var _time := 0.0
var swing := {}                # how far each kind hangs away from its own shape right now, in degrees


func _init(s: Skeleton3D, head: int, neck: int, hips: int) -> void:
	skel = s; _head = head; _neck = neck; _hips = hips
	for i in skel.get_bone_count():
		if _kind(i) != "" and (skel.get_bone_parent(i) < 0 or _kind(skel.get_bone_parent(i)) == ""): _grow(i)


func _kind(i: int) -> String:
	var n := skel.get_bone_name(i).to_lower()
	for t: String in TAILS: if t in n: return "tail"
	for t: String in FABRIC: if t in n: return "cloth"
	return "hair" if "hair" in n else ""


func _grow(i: int) -> void:
	var kids: Array = Array(skel.get_bone_children(i)).filter(func(k: int) -> bool: return _kind(k) != "")
	if kids.size() > 1: # a knot: it stays put, what hangs from it moves
		for k: int in kids: _grow(k)
		return
	var bones: Array[int] = []
	var tip := Vector3.ZERO
	var at := i
	while true:
		bones.append(at)
		var next: Array = Array(skel.get_bone_children(at)).filter(func(k: int) -> bool: return _kind(k) != "")
		if next.is_empty(): break
		if skel.get_bone_name(next[0]).to_lower().ends_with("nub"): tip = skel.get_bone_rest(next[0]).origin; break
		at = next[0]
	var kind := _kind(i)
	if tip.length() < 0.0001:
		var last := skel.get_bone_global_rest(at)
		if bones.size() > 1: tip = last.basis.inverse() * (last.origin - skel.get_bone_global_rest(bones[-2]).origin)
		elif kind == "cloth": # a cuff points down the limb
			var way := Vector3.DOWN
			if "sleeve" in skel.get_bone_name(i).to_lower(): way = Vector3(signf(last.origin.x) * 0.72, -0.69, 0)
			tip = last.basis.inverse() * (way * 0.10 / maxf(skel.global_basis.get_scale().y, 0.0001))
		elif _head >= 0: # a single spike points away from the middle of the head
			var size := skel.global_basis.get_scale().y
			var middle := skel.get_bone_global_rest(_head).origin + skel.global_basis.inverse() * Vector3.UP * 0.10 
			tip = last.basis.inverse() * ((last.origin - middle).normalized() * 0.10 / maxf(size, 0.0001))
	if tip.length() < 0.0001: return
	chains.append({"bones": bones, "tip": tip, "tail": kind == "tail", "out": _outward(i) if kind == "cloth" else Vector3.ZERO, "set": TAIL if kind == "tail" else CLOTH if kind == "cloth" else HAIR, "p": [], "o": [], "seed": chains.size() * 2.39})


## Away from the body, for a flap of the jacket: it never swings into him.
func _outward(i: int) -> Vector3:
	if not "wear" in skel.get_bone_name(i).to_lower(): return Vector3.ZERO
	var at := skel.get_bone_global_rest(i).origin * Vector3(1, 0, 1)
	return (skel.get_bone_global_rest(skel.get_bone_parent(i)).basis.orthonormalized().inverse() * at).normalized()


## Before the body is posed: lets an animation set these bones again, or puts them back in their own shape.
func begin() -> void:
	for c in chains:
		for b: int in c.bones: skel.set_bone_pose_rotation(b, skel.get_bone_rest(b).basis.get_rotation_quaternion())


func step(dt: float) -> void:
	if chains.is_empty() or dt <= 0.0: return
	var world := skel.global_transform
	var here := (world * skel.get_bone_global_pose(maxi(_head, 0))).origin
	var fresh := _was == Vector3.INF or here.distance_to(_was) > 4.0 or dt > 0.12
	var moved := Vector3.ZERO if fresh else here - _was
	_was = here
	var before := _speed
	_speed = Vector3.ZERO if fresh else _speed.lerp(moved / dt, 1.0 - exp(-dt * 20.0))
	var jolt := ((_speed - before) / dt).limit_length(70.0)
	_left = minf(_left + dt, 0.05)
	var steps := int(_left / STEP)
	_left -= steps * STEP
	var wind := -_speed + Vector3(sin(_time * 0.7), 0.0, cos(_time * 0.53)) * (1.2 + 0.8 * sin(_time * 0.31))
	wind = wind.normalized() * minf(wind.length(), 24.0)
	var side := wind.cross(Vector3.UP).normalized() if absf(wind.normalized().y) < 0.95 else Vector3.RIGHT
	var lift := side.cross(wind).normalized()
	var skull := here + world.basis.orthonormalized() * Vector3.UP * 0.09
	var spine: Array[Vector3] = []
	for b: int in [_neck, _hips]: spine.append((world * skel.get_bone_global_pose(maxi(b, 0))).origin)
	# read everything first, write afterwards: every write makes the skeleton work out its pose again
	var parents: Array[Transform3D] = []
	for c in chains: parents.append(world * skel.get_bone_global_pose(skel.get_bone_parent(c.bones[0])))
	swing = {}
	for n in chains.size():
		var c := chains[n]
		var base := parents[n]
		var bones: Array[int] = c.bones
		var count := bones.size()
		var shape: Array[Quaternion] = []; var local: Array[Vector3] = []
		for i in count:
			shape.append(skel.get_bone_pose_rotation(bones[i]))
			local.append(skel.get_bone_pose_position(bones[i + 1]) if i < count - 1 else c.tip)
		var root := base * skel.get_bone_pose_position(bones[0])
		var turn := base.basis.orthonormalized().get_rotation_quaternion()
		var size := world.basis.get_scale().y
		var p: Array = c.p; var o: Array = c.o
		if fresh or p.size() != count + 1:
			p.clear(); o.clear()
			var q := turn; var at := root
			p.append(at)
			for i in count: q = q * shape[i]; at += q * local[i] * size; p.append(at)
			o.assign(p)
		else:
			var shift: Vector3 = root - p[0]
			for i in p.size(): p[i] += shift; o[i] += shift # rides along; the lag comes back in as weight below
		var s: Dictionary = c.set
		var keep := exp(-STEP * float(s.slow))
		var push: Vector3 = Vector3.DOWN * float(s.fall) + wind * float(s.air) - jolt * float(s.lag)
		var reach := minf(0.105, root.distance_to(skull) * 0.94)
		for k in steps:
			_time += STEP / chains.size()
			var q := turn
			for i in count:
				var beat: float = _time * 1.0 * (15.0 + wind.length() * 0.9) - i * 1.5 + float(c.seed)
				var wave: Vector3 = (side * sin(beat) + lift * 0.7 * sin(beat * 0.73 + 1.3)) * wind.length() * float(s.flutter)
				var now: Vector3 = p[i + 1]
				var to: Vector3 = now + (now - o[i + 1]) * keep + (push + wave) * STEP * STEP
				o[i + 1] = now
				q = q * shape[i]
				var rest: Vector3 = q * local[i]
				var length := rest.length() * size
				rest = rest.normalized()
				to = to.lerp(p[i] + rest * length, float(s.pull))
				if c.tail: # not through the head or the back
					var out := to - skull
					if out.length() < reach: to = skull + out.normalized() * reach
					var line := spine[1] - spine[0]
					var foot: Vector3 = spine[0] + line * clampf((to - spine[0]).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
					out = to - foot
					if out.length() < 0.135: to = foot + out.normalized() * 0.135
				var dir: Vector3 = (to - p[i]).normalized()
				if c.out != Vector3.ZERO:
					var away: Vector3 = turn * (c.out as Vector3); var into := (dir - rest).dot(away) + 0.05
					if into < 0.0: dir = (dir - away * into).normalized()
				var angle := rest.angle_to(dir)
				var most := 2.6 if c.tail and i == 0 else float(s.bend) # a tail hangs freely from its knot
				if angle > most and angle < 3.1: dir = rest.slerp(dir, most / angle).normalized()
				p[i + 1] = p[i] + dir * length
				if rest.dot(dir) > -0.999: q = Quaternion(rest, dir) * q
		# turn the bones so they follow the string
		var g := turn
		for i in count:
			var mine := g * shape[i]
			var rest := (mine * local[i]).normalized()
			var dir: Vector3 = (p[i + 1] - p[i]).normalized()
			var aimed := (Quaternion(rest, dir) * mine if rest.dot(dir) > -0.999 else mine).normalized()
			skel.set_bone_pose_rotation(bones[i], (g.inverse() * aimed).normalized())
			if i == 0: var kind := _kind(bones[0]); swing[kind] = maxf(swing.get(kind, 0.0), rad_to_deg(rest.angle_to(dir)))
			g = aimed
