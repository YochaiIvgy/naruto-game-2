extends RefCounted
## Two looks that none of his clips has: standing at ease, and the flight after the clone's throw.
## Standing is copied bone by bone from a character who simply stands there (scripts/bakestand.gd).
## Both keep the hands of his own stance. With straight fingers he looks like a doll.
const Chain := [["hips", ""], ["spine", "hips"], ["chest", "spine"], ["neck", "chest"], ["head", "neck"],
	["armR", "chest"], ["foreR", "armR"], ["handR", "foreR"], ["armL", "chest"], ["foreL", "armL"], ["handL", "foreL"],
	["legR", "hips"], ["shinR", "legR"], ["footR", "shinR"], ["legL", "hips"], ["shinL", "legL"], ["footL", "shinL"]]
## Degrees. x: forward (a knee and an elbow bend with it), y: turned to the left, z: outward to his right.
const CLOSER := Vector2(0.92, 1.0) # his feet stand a little closer together than under the long coat: sideways, front to back
## The throw, by how fast he goes up. Arms trail behind the movement, the way they really do: along him on the way up, floating
## out over the top, lifted on the way down. One knee leads.
const SOAR := [
	[41.0, {"hips": Vector3(-2, 0, 0), "spine": Vector3(3, 0, 0), "chest": Vector3(7, 5, 0), "neck": Vector3(8, 0, 0), "head": Vector3(14, -4, 0),
		"armR": Vector3(-14, 0, 17), "foreR": Vector3(16, 0, 0), "handR": Vector3(-6, 0, 0), "armL": Vector3(-5, 0, -21), "foreL": Vector3(22, 0, 0), "handL": Vector3(-6, 0, 0),
		"legR": Vector3(50, 0, 3), "shinR": Vector3(-78, 0, 0), "footR": Vector3(-34, 0, 0), "legL": Vector3(-16, 0, -3), "shinL": Vector3(-8, 0, 0), "footL": Vector3(-44, 0, 0)}],
	[20.0, {"hips": Vector3(-4, 0, 0), "spine": Vector3(0, 0, 0), "chest": Vector3(3, 7, 0), "neck": Vector3(6, 0, 0), "head": Vector3(10, -6, 0),
		"armR": Vector3(-6, 0, 30), "foreR": Vector3(30, 0, 0), "handR": Vector3(-4, 0, 0), "armL": Vector3(4, 0, -34), "foreL": Vector3(36, 0, 0), "handL": Vector3(-4, 0, 0),
		"legR": Vector3(74, 0, 3), "shinR": Vector3(-102, 0, 0), "footR": Vector3(-26, 0, 0), "legL": Vector3(-12, 0, -3), "shinL": Vector3(-24, 0, 0), "footL": Vector3(-38, 0, 0)}],
	[0.0, {"hips": Vector3(-8, 0, 0), "spine": Vector3(-7, 0, 0), "chest": Vector3(-6, 6, 0), "neck": Vector3(4, 0, 0), "head": Vector3(4, -5, 0),
		"armR": Vector3(6, 0, 46), "foreR": Vector3(46, 0, 0), "handR": Vector3(0, 0, 0), "armL": Vector3(20, 0, -56), "foreL": Vector3(54, 0, 0), "handL": Vector3(0, 0, 0),
		"legR": Vector3(88, 0, 4), "shinR": Vector3(-108, 0, 0), "footR": Vector3(-18, 0, 0), "legL": Vector3(22, 0, -4), "shinL": Vector3(-66, 0, 0), "footL": Vector3(-26, 0, 0)}],
	[-15.0, {"hips": Vector3(-8, 0, 0), "spine": Vector3(-9, 0, 0), "chest": Vector3(-7, 3, 0), "neck": Vector3(2, 0, 0), "head": Vector3(-2, -3, 0),
		"armR": Vector3(6, 0, 64), "foreR": Vector3(50, 0, 0), "handR": Vector3(6, 0, 0), "armL": Vector3(18, 0, -78), "foreL": Vector3(56, 0, 0), "handL": Vector3(6, 0, 0),
		"legR": Vector3(70, 0, 4), "shinR": Vector3(-84, 0, 0), "footR": Vector3(-14, 0, 0), "legL": Vector3(16, 0, -4), "shinL": Vector3(-46, 0, 0), "footL": Vector3(-22, 0, 0)}],
	[-34.0, {"hips": Vector3(-7, 0, 0), "spine": Vector3(-9, 0, 0), "chest": Vector3(-8, 0, 0), "neck": Vector3(0, 0, 0), "head": Vector3(-4, 0, 0),
		"armR": Vector3(4, 0, 82), "foreR": Vector3(52, 0, 0), "handR": Vector3(8, 0, 0), "armL": Vector3(12, 0, -96), "foreL": Vector3(56, 0, 0), "handL": Vector3(8, 0, 0),
		"legR": Vector3(52, 0, 4), "shinR": Vector3(-62, 0, 0), "footR": Vector3(-6, 0, 0), "legL": Vector3(14, 0, -4), "shinL": Vector3(-36, 0, 0), "footL": Vector3(-14, 0, 0)}]]
## On the clone's hands: arms swung back low, ready to go.
const WIND := {"armR": Vector3(-44, 0, 20), "foreR": Vector3(26, 0, 0), "handR": Vector3(-8, 0, 0), "armL": Vector3(-36, 0, -24), "foreL": Vector3(32, 0, 0), "handL": Vector3(-8, 0, 0)}

var hero: Node3D
var skel: Skeleton3D
var _bones: Array[int] = []
var _mean: Array[Quaternion] = [] # his wide stance, averaged over the whole clip
var _saved: Array[Quaternion] = [] # how the bones were before anything here touched them this frame
var _saved_at := {}
var _movers := {}              # the bones his stance also shifts -> [the middle of it, where they belong at ease]
var _finger: Array[bool] = []
var upright := false           # some characters simply stand there already: they keep what they have
var _idle := []                # the standing clip: the rotation of every bone, picture by picture
var _sway: Array[Vector3] = []
var _length := 2.5
var _clock := 0.0
static var _ready_made := {}   # the same for everybody with this body
var _spot := {}                # where his ankles are when he stands at ease
var _floor := 0.0
var _now := {}                 # the flight pose, always a little behind
var _leg := {}


func _init(h: Node3D) -> void:
	hero = h; skel = h.skel; _bones = h.vary._bones
	var clips: AnimationPlayer = h._clips
	var sum: Array[Quaternion] = []; var many := 24
	for b: int in [skel.find_bone(h.code + "00t0"), skel.find_bone(h.code + "00t0 trall"), h._hips]: if b >= 0: _movers[b] = [Vector3.ZERO, skel.get_bone_rest(b).origin]
	clips.play("movement/nut0", 0.0)
	for k in many:
		clips.seek(clips.current_animation_length * k / many, true)
		for b: int in _movers: _movers[b][0] += skel.get_bone_pose_position(b) / many
		for i in _bones.size():
			var q := skel.get_bone_pose_rotation(_bones[i])
			if k == 0: sum.append(q)
			else: sum[i] = sum[i] + (q if sum[i].dot(q) > 0.0 else -q)
	for q in sum: _mean.append(q.normalized())
	for i in _bones.size(): skel.set_bone_pose_rotation(_bones[i], _mean[i])
	for b: int in _movers: skel.set_bone_pose_position(b, _movers[b][0])
	upright = (skel.get_bone_global_pose(h._hips).origin.y - _low(h)) > skel.get_bone_global_rest(h._hips).origin.y * 0.90
	clips.stop(); skel.reset_bone_poses()
	for b in _bones:
		var up := skel.get_bone_parent(b); var on := false
		while up >= 0 and not on: on = up in [h._bone("RightHand"), h._bone("LeftHand")]; up = skel.get_bone_parent(up)
		_finger.append(on)
	for n: String in ["R", "L"]:
		var s := "Right" if n == "R" else "Left"
		_leg[n] = [h._bone(s + "UpLeg"), h._bone(s + "Leg"), h._bone(s + "Foot"), skel.find_bone("%s00t0 %s toe0" % [h.code, n.to_lower()])]
	_load_idle()
	for i in _bones.size(): skel.set_bone_pose_rotation(_bones[i], _idle[0][i])
	for b: int in _movers: skel.set_bone_pose_position(b, _movers[b][1])
	var middle := skel.get_bone_global_pose(h._hips).origin
	var high := -INF
	for n: String in _leg:
		var at := skel.get_bone_global_pose(_leg[n][2]).origin
		var top := skel.get_bone_global_pose(_leg[n][0]).origin; var knee := skel.get_bone_global_pose(_leg[n][1]).origin
		var long := (top.distance_to(knee) + knee.distance_to(at)) * 0.9985 # legs as good as straight, never locked
		var there: Vector3 = middle + (at - middle) * Vector3(CLOSER.x, 1, CLOSER.y)
		high = maxf(high, top.y - sqrt(long * long - ((there - top) * Vector3(1, 0, 1)).length_squared())); _spot[n] = middle + (at - middle) * Vector3(CLOSER.x, 1, CLOSER.y)
	for n: String in _leg: _spot[n].y = high; _reach(n, _spot[n]) # knees never quite straight
	_floor = _ground()
	skel.reset_bone_poses()


func _keep() -> void:
	if not _saved.is_empty(): return
	for b in _bones: _saved.append(skel.get_bone_pose_rotation(b))
	for b: int in _movers: _saved_at[b] = skel.get_bone_pose_position(b)


## Before anything else moves him: takes everything off again that was put on here. No clip sets every bone, so whatever
## stayed on one of them would bend the next run or jump.
func undo() -> void:
	if _saved.is_empty(): return
	for i in _bones.size(): skel.set_bone_pose_rotation(_bones[i], _saved[i])
	for b: int in _saved_at: skel.set_bone_pose_position(b, _saved_at[b])
	_saved = []; _saved_at = {}


static func _low(h: Node3D) -> float: return minf(h.skel.get_bone_global_pose(h._bone("RightFoot")).origin.y, h.skel.get_bone_global_pose(h._bone("LeftFoot")).origin.y) - 0.105


func _load_idle() -> void:
	if not _ready_made.has(hero.code):
		var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/idle.json"))
		var all := []; var there := {}; var prefix: String = hero.code + "00t0 "
		for i in skel.get_bone_count():
			var n := skel.get_bone_name(i).trim_prefix(prefix)
			if file.bones.has(n): there[i] = file.bones[n]
		for f in (file.hips as Array).size():
			var done := []; var local := {}
			for i in skel.get_bone_count():
				var par := skel.get_bone_parent(i); var pg: Quaternion = done[par] if par >= 0 else Quaternion.IDENTITY
				if there.has(i):
					var q: Array = there[i][f]
					done.append((Quaternion(q[0], q[1], q[2], q[3]).normalized() * (hero._rest[i] as Quaternion)).normalized())
					local[i] = (pg.inverse() * done[i]).normalized()
				else:
					local[i] = skel.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion(); done.append(pg * local[i])
			var out: Array[Quaternion] = []
			for b in _bones: out.append(local[b])
			all.append(out)
		_ready_made[hero.code] = [all, file.hips, file.length]
	_idle = _ready_made[hero.code][0]; _length = _ready_made[hero.code][2]
	for v: Array in _ready_made[hero.code][1]: _sway.append(Vector3(v[0], v[1], v[2]) * (hero.THIGH + hero.SHIN))


## Turns a list of angles into the rotation of every bone.
func made(p: Dictionary) -> Array[Quaternion]:
	var g := {}
	for c: Array in Chain:
		var q := Quaternion.from_euler((p.get(c[0], Vector3.ZERO) as Vector3) * PI / 180.0)
		g[c[0]] = g[c[1]] * q if c[1] != "" else q
	g["mid"] = (g["spine"] as Quaternion).slerp(g["chest"], 0.5)
	for k: String in g: g[k] = hero.FLIP.inverse() * (g[k] as Quaternion) * hero.FLIP
	return _locals(g)


## d: how each part of the body is turned from standing straight with its limbs hanging down, seen from the model.
func _locals(d: Dictionary) -> Array[Quaternion]:
	var done := []; done.resize(skel.get_bone_count())
	var local := {}
	var shoulder := {skel.find_bone(hero.code + "00t0 r clavicle"): "clavR", skel.find_bone(hero.code + "00t0 l clavicle"): "clavL"}
	for i in _bones.size(): if _finger[i]: local[_bones[i]] = _mean[i]
	for i in skel.get_bone_count():
		var par := skel.get_bone_parent(i)
		var pg: Quaternion = done[par] if par >= 0 else Quaternion.IDENTITY
		var n: String = hero._aliases.get(i, "")
		var key: String = hero.MAP[n][0] if hero.MAP.has(n) else shoulder.get(i, "")
		if d.has(key):
			done[i] = (hero._axis.inverse() * ((d[key] as Quaternion) * (hero._fix.get(i, Quaternion.IDENTITY) as Quaternion)) * hero._axis * (hero._rest[i] as Quaternion)).normalized()
			local[i] = (pg.inverse() * done[i]).normalized()
		else:
			if not local.has(i): local[i] = skel.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
			done[i] = pg * local[i]
	var out: Array[Quaternion] = []
	for b in _bones: out.append(local[b])
	return out


## How high the ground is under the pose he has now.
func _ground() -> float:
	var low := INF
	for n: String in _leg:
		low = minf(low, skel.get_bone_global_pose(_leg[n][3]).origin.y - 0.04)
		low = minf(low, skel.get_bone_global_pose(_leg[n][2]).origin.y - 0.105)
	return low


## Out of the wide stance and up. His weight goes over one leg, the other heel comes off the ground and steps in, then the same
## with the other foot, and he is standing. u: 0 the wide stance, 1 standing.
func stand(dt: float, u: float) -> void:
	_clock = fmod(_clock + dt, _length)
	_keep()
	var at := _clock / _length * _idle.size()
	var a: Array[Quaternion] = _idle[int(at) % _idle.size()]; var b: Array[Quaternion] = _idle[(int(at) + 1) % _idle.size()]
	var sway: Vector3 = _sway[int(at) % _idle.size()].lerp(_sway[(int(at) + 1) % _idle.size()], fmod(at, 1.0))
	var from := {}; var g0 := 0.0
	if u < 1.0:
		g0 = _ground()
		for n: String in _leg: from[n] = skel.get_bone_global_pose(_leg[n][2]).origin
	var body := smoothstep(0.06, 0.94, u); var arms := smoothstep(0.10, 1.0, u)
	for i in _bones.size():
		var to := a[i].slerp(b[i], fmod(at, 1.0))
		if u < 1.0: to = skel.get_bone_pose_rotation(_bones[i]).slerp(to, arms if hero.vary.is_arm(_bones[i]) else body)
		skel.set_bone_pose_rotation(_bones[i], to)
	for m: int in _movers: skel.set_bone_pose_position(m, skel.get_bone_pose_position(m).lerp(_movers[m][1], body))
	var first := "L"
	if u < 1.0 and (hero.vary._to_body * from["R"]).z > (hero.vary._to_body * from["L"]).z: first = "R" # the one behind comes up to the other
	var go := {}
	for n: String in _leg: go[n] = 1.0 if u >= 1.0 else clampf(u / 0.46, 0.0, 1.0) if n == first else clampf((u - 0.44) / 0.48, 0.0, 1.0)
	var hips := skel.get_bone_global_pose(hero._hips).origin
	var move := sway * body
	var ends := {}
	for n: String in _leg:
		var to: Vector3 = _spot[n]
		if u < 1.0:
			var w := smoothstep(0.22, 0.88, go[n]) # up first, then across, then down
			to = (from[n] as Vector3).lerp(to, w)
			to.y = lerpf(g0, _floor, body) + lerpf(from[n].y - g0, _spot[n].y - _floor, w) + pow(sin(PI * go[n]), 0.7) * 0.065
		ends[n] = to
	if u < 1.0:
		for n: String in _leg: # over the leg that stays
			var on: Vector3 = ends["L" if n == "R" else "R"]
			move += (on - hips) * Vector3(0.34, 0, 0.34) * pow(sin(PI * go[n]), 2.0) - Vector3.UP * 0.018 * sin(PI * go[n])
	var over := -1.0 # he only comes up as far as his legs reach, so no foot is pulled along
	for n: String in _leg:
		var top := skel.get_bone_global_pose(_leg[n][0]).origin; var knee := skel.get_bone_global_pose(_leg[n][1]).origin; var foot := skel.get_bone_global_pose(_leg[n][2]).origin
		var most := (top.distance_to(knee) + knee.distance_to(foot)) * 0.9995
		var side: Vector3 = (ends[n] - top - move) * Vector3(1, 0, 1)
		var high: float = top.y + move.y - ends[n].y - sqrt(maxf(most * most - side.length_squared(), 0.01))
		over = maxf(over, high)
	move.y -= 0.001 * log(1.0 + exp(clampf(over / 0.001, -30.0, 30.0)))
	var above := skel.get_bone_global_pose(skel.get_bone_parent(hero._hips)).basis
	skel.set_bone_pose_position(hero._hips, skel.get_bone_pose_position(hero._hips) + above.inverse() * move)
	for n: String in _leg:
		var tip := 0.0
		if u < 1.0: tip = 0.52 * sin(PI * smoothstep(0.0, 0.55, go[n])) - 0.12 * sin(PI * smoothstep(0.55, 1.0, go[n]))
		var was := skel.get_bone_pose_rotation(_leg[n][2])
		_reach(n, ends[n], tip)
		if tip > 0.01: # the toes stay on the ground while the heel comes up
			var low := lerpf(g0, _floor, body) + 0.04 - skel.get_bone_global_pose(_leg[n][3]).origin.y
			if low > 0.0: skel.set_bone_pose_rotation(_leg[n][2], was); _reach(n, ends[n] + Vector3.UP * low, tip)


## Bends a leg so the ankle comes to rest on a point. The foot keeps its direction; tip lifts its heel.
func _reach(n: String, to: Vector3, tip := 0.0) -> void:
	var ids: Array = _leg[n]
	var t := skel.get_bone_global_pose(ids[0]); var k := skel.get_bone_global_pose(ids[1]); var f := skel.get_bone_global_pose(ids[2])
	var a := t.origin.distance_to(k.origin); var b := k.origin.distance_to(f.origin)
	var way := to - t.origin
	var d := clampf(way.length(), absf(a - b) * 1.05, (a + b) * 0.9995)
	way = way.normalized()
	var pole := k.origin - t.origin
	pole = (pole - way * pole.dot(way)).normalized()
	var x := (a * a + d * d - b * b) / (2.0 * d)
	var knee := t.origin + way * x + pole * sqrt(maxf(a * a - x * x, 0.0))
	var qt := t.basis.orthonormalized().get_rotation_quaternion(); var qk := k.basis.orthonormalized().get_rotation_quaternion(); var qf := f.basis.orthonormalized().get_rotation_quaternion()
	var nt := Quaternion((k.origin - t.origin).normalized(), (knee - t.origin).normalized()) * qt
	var nk := Quaternion((f.origin - k.origin).normalized(), (t.origin + way * d - knee).normalized()) * qk
	var above := skel.get_bone_global_pose(skel.get_bone_parent(ids[0])).basis.orthonormalized().get_rotation_quaternion()
	skel.set_bone_pose_rotation(ids[0], (above.inverse() * nt).normalized())
	skel.set_bone_pose_rotation(ids[1], (nt.inverse() * nk).normalized())
	skel.set_bone_pose_rotation(ids[2], (nk.inverse() * Quaternion(Vector3.RIGHT, tip) * qf).normalized())


## much: how far this has taken over. wind: still on the clone's hands, only his arms.
func soar(dt: float, vy: float, wind: bool, much: float) -> void:
	_keep()
	var goal := {}
	if wind: goal = SOAR[0][1].duplicate(); goal.merge(WIND, true)
	else:
		var i := 0
		while i < SOAR.size() - 2 and vy < SOAR[i + 1][0]: i += 1
		var u := smoothstep(0.0, 1.0, clampf(inverse_lerp(SOAR[i][0], SOAR[i + 1][0], vy), 0.0, 1.0)) * 0.5 + 0.5 * clampf(inverse_lerp(SOAR[i][0], SOAR[i + 1][0], vy), 0.0, 1.0)
		for k: String in SOAR[i][1]: goal[k] = (SOAR[i][1][k] as Vector3).lerp(SOAR[i + 1][1][k], u)
	for k: String in goal:
		var quick := 11.0 if k.begins_with("arm") else 8.5 if k.begins_with("fore") or k.begins_with("hand") else 14.0
		_now[k] = (_now[k] as Vector3).lerp(goal[k], 1.0 - exp(-dt * quick * (1.6 if wind else 1.0))) if _now.has(k) and much > 0.02 else goal[k]
	var to := made(_now)
	for i in _bones.size():
		var b := _bones[i]
		var w := much if not wind or hero.vary.is_arm(b) else 0.0
		if w > 0.0: skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp(to[i], w))
	if not wind: skel.set_bone_pose_position(hero._hips, skel.get_bone_pose_position(hero._hips).lerp(hero._hips_rest, much))
