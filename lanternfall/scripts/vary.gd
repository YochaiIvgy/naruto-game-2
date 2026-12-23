extends RefCounted
## Natural differences on top of whatever move is playing, so no two jumps, landings or strides look the same.
## Only changes how he looks. Nothing here is read by the movement.
##
## A flavour is a small change of posture in degrees. b = whole body, c = chest, h = head: (back, turn left, tip left).
## aR aL = arms: (forward, outward, more elbow). lR lL = legs: (forward, outward, more knee). m = shift of the hips in metres.
## Every flavour is also used mirrored and in different strengths, and never twice in a row.
## In the air: arms and legs only. The body never turns or rolls.
const AIR := [
	{"aR": Vector3(34, 10, 6), "aL": Vector3(-10, 12, 8), "lR": Vector3(9, 0, 8)},
	{"lR": Vector3(14, 3, 20), "lL": Vector3(14, 3, 20), "aR": Vector3(-6, -10, 16), "aL": Vector3(-6, -10, 16), "c": Vector3(-6, 0, 0)},
	{"aR": Vector3(4, 14, -6), "aL": Vector3(4, 14, -6), "lL": Vector3(-10, 3, -8), "c": Vector3(4, 0, 0)},
	{"lR": Vector3(16, 0, -14), "lL": Vector3(-14, 0, 6), "aL": Vector3(18, 0, 10), "aR": Vector3(-14, 4, 0)},
	{"aR": Vector3(-22, -8, 0), "aL": Vector3(-22, -8, 0), "c": Vector3(-7, 0, 0), "h": Vector3(6, 0, 0)},
	{"lR": Vector3(-8, 4, -10), "lL": Vector3(12, 4, 16), "aR": Vector3(8, 8, 12), "aL": Vector3(-12, -4, 14)}]
## The tree jump: his run carried through the air. Small things only: a wider arm, a higher knee, a longer back leg.
const TREE := [
	{"aR": Vector3(8, 12, 4), "aL": Vector3(-4, 4, 0)},
	{"aR": Vector3(-8, -5, 0), "aL": Vector3(-8, -5, 0), "h": Vector3(4, 0, 0)},
	{"lL": Vector3(12, 0, 10), "aL": Vector3(4, 10, 0)},
	{"lR": Vector3(-10, 0, -8), "c": Vector3(4, 0, 0)},
	{"aR": Vector3(4, 16, 0), "aL": Vector3(4, 16, 0), "lL": Vector3(-6, 3, 8)},
	{"c": Vector3(-6, 0, 0), "h": Vector3(7, 0, 0), "lL": Vector3(8, 0, 22), "lR": Vector3(6, 0, 14)}]
## The long E, both legs together: the same on both sides, so it always stays one straight line.
const BOTH := [
	{"aR": Vector3(0, 6, 0), "aL": Vector3(0, 6, 0)},
	{"aR": Vector3(-10, -6, 0), "aL": Vector3(-10, -6, 0), "c": Vector3(-5, 0, 0)},
	{"aR": Vector3(8, 18, 0), "aL": Vector3(8, 18, 0), "c": Vector3(4, 0, 0)},
	{"aR": Vector3(-4, 10, 12), "aL": Vector3(-4, 10, 12), "h": Vector3(6, 0, 0)}]
## Standing at ease on a wall.
const EASE := [
	{"m": Vector3(0.03, -0.006, 0), "b": Vector3(0, 0, 2), "c": Vector3(0, 0, -4), "h": Vector3(0, 0, 2)},
	{"h": Vector3(3, 24, 0), "c": Vector3(0, 6, 0)},
	{"h": Vector3(-12, -10, 0)},
	{"m": Vector3(-0.03, -0.006, 0), "c": Vector3(3, 0, 3), "h": Vector3(4, 0, -4)},
	{"h": Vector3(0, -22, 3), "c": Vector3(0, -5, 0)}]
const IDLE := [
	{"m": Vector3(0.035, -0.008, 0), "b": Vector3(0, 0, 2.5), "c": Vector3(0, 0, -5), "h": Vector3(0, 0, 3)},
	{"h": Vector3(3, 26, 0), "c": Vector3(0, 7, 0)},
	{"h": Vector3(14, -10, 4), "c": Vector3(3, 0, 0)},
	{"h": Vector3(-17, -9, 0), "aR": Vector3(16, 2, 46), "c": Vector3(-3, 0, 0)},
	{"c": Vector3(7, 0, 0), "h": Vector3(5, 0, 0), "aR": Vector3(-10, 9, -4), "aL": Vector3(-10, 9, -4)},
	{"c": Vector3(0, -9, 4), "h": Vector3(0, 16, 0), "aR": Vector3(-9, 12, 10)},
	{"m": Vector3(-0.03, -0.012, 0), "b": Vector3(0, 4, -2), "c": Vector3(-2, 0, 4), "h": Vector3(2, 0, -9)},
	{"m": Vector3(0.0, -0.03, 0), "c": Vector3(-6, 5, 0), "h": Vector3(8, -5, 0), "aR": Vector3(9, 7, 18), "aL": Vector3(-5, 8, 10)}]
## In the crouch: shifts of weight, breathing, glances. The arms stay as they are in his own stance.
const PERCH := [
	{"m": Vector3(0.035, 0, 0), "b": Vector3(0, 0, 2), "c": Vector3(0, 0, -5), "h": Vector3(0, 0, 3)},
	{"c": Vector3(-7, 0, 0), "h": Vector3(8, 0, 0)},
	{"c": Vector3(4, 5, 0), "h": Vector3(-3, 6, 0)},
	{"m": Vector3(0, -0.045, 0), "c": Vector3(-4, -4, 0), "h": Vector3(6, 0, 0)},
	{"m": Vector3(-0.025, 0.03, 0), "c": Vector3(5, 0, 0), "h": Vector3(3, 0, -4)}]
const LAND := [
	{"m": Vector3(0, -0.10, 0), "c": Vector3(-14, 0, 0), "h": Vector3(8, 0, 0), "aR": Vector3(-20, 20, 0), "aL": Vector3(-20, 20, 0)},
	{"m": Vector3(0.04, -0.14, 0), "c": Vector3(-12, 10, -6), "h": Vector3(8, 0, 0), "aR": Vector3(10, 32, 10), "aL": Vector3(-30, 14, 0)},
	{"m": Vector3(0, -0.06, 0), "c": Vector3(-6, 0, 0), "aR": Vector3(0, 46, 0), "aL": Vector3(0, 46, 0)},
	{"m": Vector3(-0.04, -0.12, 0), "c": Vector3(-10, -14, 5), "h": Vector3(6, 6, 0), "aR": Vector3(36, 10, 22), "aL": Vector3(-20, 30, 0)},
	{"m": Vector3(0, -0.09, 0), "c": Vector3(-13, 0, 0), "h": Vector3(16, 0, 0), "aL": Vector3(-34, 24, -10), "hand": Vector3.ONE}]
#             flavours, strength, how fast it settles in, new one after (from, to) seconds, feet stay planted, legs may change, how far he looks round
const MOVES := {
	"idle": [IDLE, 1.0, 2.4, Vector2(2.2, 5.0), true, 1.0], "wallstand": [EASE, 1.0, 2.4, Vector2(2.2, 5.0), true, 0.9], "move": [[], 0.0, 3.0, Vector2(1.1, 2.6), true, 0.85],
	"jump": [AIR, 1.0, 11.0, Vector2(9, 9), false, 0.4], "fall": [AIR, 0.9, 6.0, Vector2(0.9, 1.7), false, 0.5], "dive": [AIR, 0.4, 5.0, Vector2(1.0, 2.0), false, 0.3],
	"leap": [AIR, 0.9, 8.0, Vector2(9, 9), false, 0.3], "hop": [[], 0.0, 10.0, Vector2(9, 9), false, 0.0], "swoop": [[], 0.0, 10.0, Vector2(9, 9), false, 0.0],
	"wallrun": [[], 0.0, 6.0, Vector2(0.7, 1.5), false, 0.5], "climb": [[], 0.0, 5.0, Vector2(0.8, 1.6), false, 0.2], "cling": [PERCH, 0.6, 3.0, Vector2(1.5, 3.0), false, 0.8],
	"perch": [PERCH, 1.0, 3.6, Vector2(1.3, 3.0), true, 1.0], "trunk": [PERCH, 0.6, 3.6, Vector2(1.3, 3.0), false, 0.8], "skid": [[], 0.0, 9.0, Vector2(9, 9), true, 0.3], "flip": [AIR, 0.9, 11.0, Vector2(9, 9), false, 0.3], "dash": [[], 0.0, 14.0, Vector2(9, 9), false, 0.0]}
const CLIMBING := ["wallrun", "climb", "cling", "trunk"] # his feet are on something, so the legs are left alone
const IN_AIR := ["jump", "fall", "leap", "dive", "flip", "vault"]
const SLOTS := ["b", "c", "h", "aR", "aL", "lR", "lL", "m"]
const PARTS := {"body": "Hips", "chest": "Spine", "head": "Head", "armR": "RightArm", "foreR": "RightForeArm", "handR": "RightHand", "armL": "LeftArm", "foreL": "LeftForeArm", "handL": "LeftHand",
	"legR": "RightUpLeg", "shinR": "RightLeg", "footR": "RightFoot", "legL": "LeftUpLeg", "shinL": "LeftLeg", "footL": "LeftFoot"}

var hero: Node3D
var skel: Skeleton3D
var off := false                # for comparing
var fixed := -1                 # for pictures: always this flavour
var picks := {}                 # for the check: which ones were used
var _rng := RandomNumberGenerator.new()
var _id := {}; var _over := {}
var _to_body: Quaternion       # skeleton space to his own space, not counting his tilt
var _unit := 1.0
var _goal := {}; var _mid := {}; var _now := {}
var _landing := {}
var _was := ""; var _left := 0.0; var _last := {}
var _look := Vector2.ZERO; var _slow_look := Vector2.ZERO
var _time := 0.0
var _touching := false; var _touch := 0.0; var _touch_left := 0.0; var _touch_at := Vector2.ZERO
var _saved := []; var _hips_at := Vector3.ZERO
var _p := {}; var _r := {}; var _e := {}; var _at := {}
var _tilt := Quaternion.IDENTITY
# the other foot first: a whole jump and its landing with left and right swapped
const PAIRS := {"body": "pelvis", "waist": "spine", "chest": "spine1", "neck": "neck", "head": "head", "clavR": "r clavicle", "clavL": "l clavicle"}
var _twin := false; var _led := false
var playing := ""               # the move he shows, to notice when it changes
var _bones: Array[int] = []     # everything but the loose hair and ribbons
var _old: Array[Quaternion] = []; var _shown: Array[Quaternion] = []
var _old_hips := Vector3.ZERO; var _shown_hips := Vector3.ZERO
var _melt := 1.0; var _melt_len := 0.1
var _legs := {}
var _lead := 0.0
var _soles := {"R": Vector3.ZERO, "L": Vector3.ZERO} # where his feet are, in his own space
var _plant := {}               # where they came down
var _down_t := 9.0; var _drop := 0.5; var _fell := 0.0
var _slow := {}                # his arms take longer to follow
var _brake := 0.0; var _crouch := 0.0; var _narrow := 1.0
var _feet := {"R": Vector3.INF, "L": Vector3.INF}; var _hop_up := {"R": 0.0, "L": 0.0}
var _all := {}                  # every part that is swapped -> bone
var _rest := {}


func _init(h: Node3D) -> void:
	hero = h; skel = h.skel
	_rng.randomize()
	for i in skel.get_bone_count(): if h.loose._kind(i) == "": _bones.append(i)
	for k: String in PARTS:
		var i: int = h._bone(PARTS[k])
		if i >= 0: _id[k] = i
	if h._clips:
		for k: String in PAIRS:
			var i := skel.find_bone(h.code + "00t0 " + PAIRS[k])
			if i >= 0: _all[k] = i
		for k: String in _id: _all[k] = _id[k]
		if _all.size() < PARTS.size() + 4: _all = {}
		for k: String in _all: _rest[k] = skel.get_bone_global_rest(_all[k]).basis.orthonormalized().get_rotation_quaternion()
	for k: String in _id: # the nearest part above it that moves too
		var b := skel.get_bone_parent(_id[k])
		while b >= 0 and _id.find_key(b) == null: b = skel.get_bone_parent(b)
		_over[k] = _id.find_key(b) if b >= 0 else ""
	var t := Transform3D.IDENTITY
	var n: Node = skel
	while n != h._model: t = n.transform * t; n = n.get_parent()
	_to_body = Quaternion(Vector3.UP, PI) * t.basis.orthonormalized().get_rotation_quaternion()
	_unit = t.basis.get_scale().y * h._model.scale.y
	for s: String in SLOTS: _goal[s] = Vector3.ZERO; _mid[s] = Vector3.ZERO; _now[s] = Vector3.ZERO


func is_leg(b: int) -> bool:
	if _legs.is_empty():
		for i in _bones: _legs[i] = _under(i, "R") or _under(i, "L")
	return _legs.get(b, false)


func _under(b: int, side: String) -> bool:
	while b >= 0:
		if b == _id["leg" + side]: return true
		b = skel.get_bone_parent(b)
	return false


func is_arm(b: int) -> bool:
	if _slow.is_empty(): for i in _bones: _slow[i] = _is_arm(i)
	return _slow.get(b, false)


func _is_arm(b: int) -> bool:
	while b >= 0:
		if b == _id["armR"] or b == _id["armL"]: return true
		b = skel.get_bone_parent(b)
	return false


## Which foot is in front in what he shows now: more than 0 the right one.
func lead() -> float: return _soles["L"].z - _soles["R"].z


## The moves that are not clips turn his hips instead of all of him: takes the tilt along, so nothing jumps.
func keep_tip(tip: Quaternion) -> void:
	if _shown.is_empty() or _bones.find(_id["body"]) < 0: return
	var i := _bones.find(_id["body"])
	var above := skel.get_bone_global_pose(skel.get_bone_parent(_id["body"])).basis.orthonormalized().get_rotation_quaternion()
	_shown[i] = (above.inverse() * (_to_body.inverse() * tip * _to_body) * above * _shown[i]).normalized()


func ready() -> bool:
	return _id.size() == PARTS.size() and _over["armR"] != "" and _over["legR"] == "body"


func _pick(set_of: Array, name: String, mirrored: int = -1) -> Dictionary:
	var i := _rng.randi() % set_of.size()
	if i == _last.get(name, -1): i = (i + 1 + _rng.randi() % (set_of.size() - 1)) % set_of.size()
	if fixed >= 0: i = fixed % set_of.size()
	_last[name] = i
	var flip := _rng.randf() < 0.5 if mirrored < 0 else mirrored == 1
	picks[name] = picks.get(name, []); picks[name].append(i * 2 + int(flip))
	var much := _rng.randf_range(0.75, 1.15)
	var out := {}
	for s: String in set_of[i]:
		var v: Vector3 = set_of[i][s] * much
		if s != "hand": v *= Vector3(_rng.randf_range(0.8, 1.2), _rng.randf_range(0.8, 1.2), _rng.randf_range(0.8, 1.2))
		var to := s
		if flip:
			if s in ["b", "c", "h"]: v = Vector3(v.x, -v.y, -v.z)
			elif s == "m": v.x = -v.x
			elif s.length() == 2: to = s[0] + ("L" if s[1] == "R" else "R")
		out[to] = v
	out["flip"] = flip
	return out


## A new landing: a different one each time, and after a real drop sometimes with a hand on the ground.
func landed(strength: float) -> void:
	_landing = _pick(LAND if strength > 0.45 and hero.speed < 4.0 else LAND.slice(0, 4), "land")


func _choose(dt: float) -> void:
	var s: String = hero.state
	_time += dt
	_left -= dt
	var look_of := "wallstand" if s == "idle" and hero.calm > 0.5 else s # at ease on the ground is the same as at ease on a wall
	var move: Array = MOVES.get(look_of, [])
	if hero.soar and s in IN_AIR: move = [[], 0.0, 8.0, Vector2(9, 9), false, 0.3]; _left = 0.0 # one clean shape, no arm of its own
	if s != _was:
		var flying: bool = _was in ["leap", "hop", "swoop"] and s in ["leap", "hop", "swoop"]
		if not flying: _left = 0.0
		if s == "wallrun": _touching = _rng.randf() < 0.6; _touch_left = _rng.randf_range(0.12, 0.3); _new_touch()
		_was = s
	if move.is_empty():
		for k: String in SLOTS: _goal[k] = Vector3.ZERO
	elif _left <= 0.0 and move[0].is_empty():
		for k: String in SLOTS: _goal[k] = Vector3.ZERO
	elif _left <= 0.0:
		_left = _rng.randf_range(move[3].x, move[3].y)
		var tree: bool = s in ["leap", "fall", "dive"] and hero._open < 0.5
		var two: bool = s in ["leap", "fall", "dive"] and hero.pair > 0.5
		if two: tree = true
		var got := _pick(BOTH if two else (TREE if tree else move[0]), "both" if two else ("tree" if tree else look_of), 0 if tree else int(hero.mirror) if s == "perch" else -1)
		for k: String in SLOTS: _goal[k] = got.get(k, Vector3.ZERO) * float(move[1])
	if off:
		for k: String in SLOTS: _goal[k] = Vector3.ZERO
	var rate: float = (move[2] if move else 9.0) * 1.8
	var f := 1.0 - exp(-dt * rate)
	for k: String in SLOTS:
		_mid[k] = _mid[k].lerp(_goal[k], f)
		_now[k] = _now[k].lerp(_mid[k], f)
	# the head follows first, the shoulders after it
	var far: float = move[5] if move and not off else 0.0
	var want: Vector2 = hero.look * far
	_look = _look.lerp(want, 1.0 - exp(-dt * 11.0))
	_slow_look = _slow_look.lerp(want, 1.0 - exp(-dt * 4.5))
	# a hand on the wall: sometimes the whole way, sometimes just a brush, sometimes not at all
	_touch_left -= dt
	if s == "wallrun" and _touch_left <= 0.0:
		_touching = not _touching if _rng.randf() < 0.75 else _touching
		_touch_left = _rng.randf_range(0.25, 0.9); _new_touch()
	_touch = lerpf(_touch, 1.0 if s == "wallrun" and _touching and not off else 0.0, 1.0 - exp(-dt * 13.0))


## The long E: both feet side by side. Stretched out behind him taking off, knees up over the top, reaching ahead to land.
func _both_legs() -> void:
	var u: float = hero.arc_u
	var flat := Vector2(-0.655, 0.20).lerp(Vector2(-0.64, 0.24), smoothstep(0.0, 0.5, u))
	var knees := Vector2(-0.655, 0.20).lerp(Vector2(-0.40, 0.13), smoothstep(0.10, 0.5, u))
	var at := flat.lerp(knees, 0.25 + 0.75 * hero.tuck).lerp(Vector2(-0.60, -0.24), smoothstep(0.52, 0.97, u))
	var hip: Vector3 = _to_body * _at["body"] * _unit
	for n: String in ["R", "L"]:
		var side := 1.0 if n == "R" else -1.0
		var to := hip + Vector3(side * 0.095, at.x, at.y + side * 0.025)
		_put("leg" + n, "shin" + n, "foot" + n, _to_body.inverse() * to / _unit, hero.pair, -1.0)


## Legs belong together in the air: no foot far out to the side. On a touch the knee gives and the foot is right under him.
func _tidy(s: String) -> void:
	if s in ["leap", "fall", "dive"] and hero.pair > 0.02: _both_legs()
	var up := _to_body.inverse() * Vector3.UP / _unit
	for n: String in ["R", "L"]:
		var side := 1.0 if n == "R" else -1.0
		var at: Vector3 = _at["foot" + n]
		var x: float = (_to_body * at * _unit).x
		var most := 0.16 if s in ["hop", "swoop", "kick"] else 0.19
		var goal := side * clampf(x * side, -0.02, most)
		var to := at + _to_body.inverse() * Vector3(goal - x, 0, 0) / _unit
		if s == "kick" and side == signf(hero.reach):
			to = _to_body.inverse() * Vector3(side * 0.05, 0, 0) / _unit + to - _to_body.inverse() * Vector3(goal, 0, 0) / _unit
			to += up * 0.16
		if to.distance_to(at) * _unit > 0.004: _put("leg" + n, "shin" + n, "foot" + n, to, 1.0, -1.0)


func _new_touch() -> void:
	if _touch < 0.15: _touch_at = Vector2(_rng.randf_range(0.28, 0.52), _rng.randf_range(-0.34, 0.06))


## Puts the bones back as the move itself had them.
func undo() -> void:
	if _saved.is_empty(): return
	for d: Array in _saved: skel.set_bone_pose_rotation(d[0], d[1])
	skel.set_bone_pose_position(_id["body"], _hips_at)
	_saved = []


func _dir(v: Vector3) -> Vector3:
	return _to_body.inverse() * (_tilt * v)


func _rot(v: Vector3) -> Quaternion:
	return _to_body.inverse() * (_tilt * Quaternion.from_euler(v * PI / 180.0) * _tilt.inverse()) * _to_body


func _place(k: String) -> void:
	var o: String = _over[k]
	_e[k] = _e[o] if o != "" else Quaternion.IDENTITY
	_at[k] = _at[o] + _e[o] * (_p[k] - _p[o]) if o != "" else _p[k]


## Upper arm or thigh, then elbow or knee. bend is +1 for elbows (they close forward) and -1 for knees.
func _limb(top: String, low: String, end: String, side: float, v: Vector3, bend: float) -> void:
	_place(top)
	var e: Quaternion = _e[top]
	var across: Vector3 = e * _dir(Vector3.RIGHT)
	e = Quaternion(across, deg_to_rad(v.x)) * e
	var line: Vector3 = (e * (_p[low] - _p[top])).normalized()
	var axis := line.cross(across * side)
	if axis.length() > 0.05: e = Quaternion(axis.normalized(), deg_to_rad(v.y) * minf(1.0, axis.length() * 1.4)) * e
	_e[top] = e
	_place(low)
	if absf(v.z) > 0.01: _bend(top, low, end, deg_to_rad(v.z), bend)
	_place(end)


func _bend(top: String, low: String, end: String, more: float, bend: float) -> void:
	var a: Vector3 = (_e[top] * (_p[low] - _p[top])).normalized()
	var b: Vector3 = (_e[low] * (_p[end] - _p[low])).normalized()
	var axis: Vector3 = a.cross(b) + _e[top] * _dir(Vector3.RIGHT) * bend * 0.08
	var is_now := a.angle_to(b)
	_e[low] = Quaternion(axis.normalized(), clampf(is_now + more, minf(0.07, is_now), maxf(2.45, is_now)) - is_now) * _e[low]


## Bends a limb so its end comes to rest on a point.
func _put(top: String, low: String, end: String, to: Vector3, much: float, bend: float) -> void:
	if much < 0.01: return
	var a: float = _p[low].distance_to(_p[top])
	var b: float = _p[end].distance_to(_p[low])
	var d := clampf(to.distance_to(_at[top]), absf(a - b) + 0.02 * a, (a + b) * 0.995)
	var need := PI - acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))
	var is_now: float = (_e[top] * (_p[low] - _p[top])).angle_to(_e[low] * (_p[end] - _p[low]))
	_bend(top, low, end, (need - is_now) * much, bend)
	_place(end)
	var q := Quaternion.IDENTITY.slerp(Quaternion((_at[end] - _at[top]).normalized(), (to - _at[top]).normalized()), much)
	_e[top] = q * _e[top]
	var knee: Quaternion = q * _e[low]
	_place(low); _e[low] = knee
	_place(end)


## Turns the pose into its mirror image, or part of the way there.
func _mirror(much: float) -> void:
	var g := {}; var was := {}; var over := {}
	for k: String in _all:
		g[k] = skel.get_bone_global_pose(_all[k]).basis.orthonormalized().get_rotation_quaternion()
		over[k] = skel.get_bone_global_pose(skel.get_bone_parent(_all[k])).basis.orthonormalized().get_rotation_quaternion()
		was[k] = skel.get_bone_pose_rotation(_all[k])
	var made := {}
	for k: String in _all:
		var o: String = k.left(-1) + ("L" if k[-1] == "R" else "R") if k[-1] in ["R", "L"] else k
		var d: Quaternion = _to_body * (g[o] * _rest[o].inverse()) * _to_body.inverse()
		d = _to_body.inverse() * Quaternion(d.x, -d.y, -d.z, d.w) * _to_body
		made[k] = g[k].slerp((d * _rest[k]).normalized(), much)
	for k: String in _all:
		var b := skel.get_bone_parent(_all[k])
		var name: Variant = _all.find_key(b)
		var held: Quaternion = made[name] if name != null else over[k]
		_saved.append([_all[k], was[k]])
		skel.set_bone_pose_rotation(_all[k], (held.inverse() * made[k]).normalized())
	var hips: int = _id["body"]
	var above := skel.get_bone_global_pose(skel.get_bone_parent(hips))
	var at: Vector3 = _to_body * (above * _hips_at)
	at.x *= 1.0 - 2.0 * much
	skel.set_bone_pose_position(hips, above.affine_inverse() * (_to_body.inverse() * at))


## Takes the move as it is, swaps left and right if the other leg leads, and melts it out of whatever he did before.
func source(dt: float, key: String, melt: float, clip: bool) -> void:
	_saved = []
	_hips_at = skel.get_bone_pose_position(_id["body"])
	var s: String = hero.state
	if key != playing:
		var before := playing.get_slice(":", 0)
		var twin := _twin
		if s == "flip" and before != "flip": _twin = not _twin # pushes off with the other leg
		elif s in IN_AIR and before not in IN_AIR:
			if before == "move" and _p: _twin = _p["shinL"].dot(_dir(Vector3.FORWARD)) > _p["shinR"].dot(_dir(Vector3.FORWARD)) # the knee that is up in the run stays up
			elif before in ["perch", "trunk", "kick", "hop", "swoop"]: _led = not _led; _twin = _led # left, right, left, from tree to tree
			else: _twin = false
		elif s not in IN_AIR:
			var stands := key.ends_with(":nut0")
			if stands and not playing.ends_with(":nut0") and before != "": # he stands with the foot in front that is in front already
				_twin = lead() > 0.0
				if before not in ["move", "skid", "dash", "trunk", "cling", "wallhit", "wallrun", "climb", "wallstand"] and s not in ["wallhit", "wallstand"]: _come_down(before)
			elif not stands: _twin = false
		if s in IN_AIR and before in ["perch", "trunk", "kick"] and hero.lean_to != 0.0: _twin = hero.lean_to < 0.0 # the foot next to the trunk goes first
		if fixed >= 0 and s in IN_AIR: _twin = fixed % 2 == 1
		playing = key
		if (melt > 0.0 or twin != _twin) and _shown.size() == _bones.size():
			_old = _shown.duplicate(); _old_hips = _shown_hips
			_melt = 0.0; _melt_len = maxf(melt, 0.08 if twin != _twin else 0.0)
	if clip and _twin and _all: _mirror(1.0)
	_melt = minf(1.0, _melt + dt / _melt_len)
	var w := smoothstep(0.0, 1.0, _melt)
	var late := 1.0
	if _down_t < 0.30 and _drop >= 0.0: late = smoothstep(0.02, 0.28, _down_t) # the arms swing in after the rest
	_shown.resize(_bones.size())
	if w < 1.0 or late < 1.0:
		if _slow.is_empty(): for b in _bones: _slow[b] = _is_arm(b)
		for i in _bones.size():
			var q := skel.get_bone_pose_rotation(_bones[i])
			_saved.append([_bones[i], q])
			_shown[i] = _old[i].slerp(q, minf(w, late) if _slow[_bones[i]] else w)
			skel.set_bone_pose_rotation(_bones[i], _shown[i])
		_shown_hips = _old_hips.lerp(skel.get_bone_pose_position(_id["body"]), w)
		skel.set_bone_pose_position(_id["body"], _shown_hips)
	else:
		for i in _bones.size(): _shown[i] = skel.get_bone_pose_rotation(_bones[i])
		_shown_hips = skel.get_bone_pose_position(_id["body"])


## His feet stay where they came down, he sinks over them, and only then steps into his stance.
func _come_down(from: String) -> void:
	_down_t = 0.0
	_drop = clampf(-_fell / 36.0, 0.25, 1.0) if from in IN_AIR else 0.45
	for n: String in ["R", "L"]:
		var side := 1.0 if n == "R" else -1.0
		var p: Vector3 = _soles[n]
		_plant[n] = Vector3(side * clampf(p.x * side, 0.07, 0.17), 0.0, clampf(p.z, -0.40, 0.36))
	var first := minf(_plant["R"].z, _plant["L"].z) # never on his knees: the front foot is always ahead of him
	for n: String in ["R", "L"]: _plant[n].z = minf(_plant[n].z + minf(0.0, -0.22 - first), 0.30)


func pose(dt: float, clip: bool) -> void:
	if not ready(): return
	_choose(dt)
	var s: String = hero.state
	_tilt = Quaternion.IDENTITY if clip else hero.pivot.quaternion
	var above := {}
	for k: String in _id: # read everything first: each write makes the skeleton work itself out again
		var g := skel.get_bone_global_pose(_id[k])
		_p[k] = g.origin; _r[k] = g.basis.orthonormalized().get_rotation_quaternion()
		var parent := skel.get_bone_parent(_id[k])
		above[k] = skel.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		_saved.append([_id[k], skel.get_bone_pose_rotation(_id[k])])
	_saved.reverse() # undone last to first, so the oldest one counts
	var hips_now := skel.get_bone_pose_position(_id["body"])
	var v := {}
	for k: String in SLOTS: v[k] = _now[k]
	var planted: bool = MOVES[s][4] if MOVES.has(s) else false
	# never quite still
	var br := sin(_time * 1.7); var sway := sin(_time * 0.83 + 1.0)
	if s in IN_AIR and not off:
		var w := 4.0 if s == "fall" else 2.5
		v["aR"] += Vector3(sin(_time * 5.3) * w, cos(_time * 4.1) * w, 0); v["aL"] += Vector3(cos(_time * 4.7) * w, sin(_time * 5.9) * w, 0)
	elif s in ["idle", "wallstand", "perch", "trunk"] and not off:
		v["c"] += Vector3(br * 1.2, 0, sway * 0.9); v["aR"] += Vector3(0, br * 1.2, 0); v["aL"] += Vector3(0, br * 1.2, 0)
	var hand := 0.0
	if not _landing.is_empty():
		var l: float = hero._land * hero._land * (0.35 + 0.65 * hero.impact) * (1.0 if clip else 0.5)
		if hero._land <= 0.0 or off or not s in ["idle", "move"]: _landing = {}
		else:
			for k: String in SLOTS: if s == "idle" or k in ["m", "c", "h"]: v[k] += _landing.get(k, Vector3.ZERO) * l * 0.7
			if _landing.has("hand") and s == "idle": hand = smoothstep(0.0, 0.35, hero._land) * (1.0 if clip else 0.5)
	# coming to a stop: his weight runs on over his feet for a moment, then settles back
	_brake = lerpf(_brake, clampf(-hero.accel / 40.0, 0.0, 1.0) if s in ["idle", "move", "skid"] and not off else 0.0, 1.0 - exp(-dt * (14.0 if hero.accel < -8.0 else 5.0)))
	if clip and s in ["idle", "skid"]:
		v["b"].x += _brake * (13.0 if s == "skid" else 7.0); v["m"] += Vector3(0, -0.07, -0.05) * _brake
		v["c"].x -= _brake * 5.0; v["aR"].y += _brake * 14.0; v["aL"].y += _brake * 14.0
	# coming down: sinks deep over the feet and rises into the stance
	_down_t += dt
	if s in IN_AIR: _fell = hero.vy
	if _down_t < 0.45 and not (clip and planted and s != "move"): _down_t = 9.0
	if _down_t < 0.45:
		var deep := smoothstep(0.0, 0.07, _down_t) * (1.0 - smoothstep(0.10, 0.40, _down_t)) * _drop
		v["m"] += Vector3(0, -0.17, -0.05) * deep; v["c"].x -= 20.0 * deep; v["h"].x += 14.0 * deep
	# hills: into the slope going up, sitting back going down, soles flat on it
	var hill: Vector2 = hero.ground if clip and s in ["idle", "move", "skid"] and not off else Vector2.ZERO
	if hill.length() < 0.03: hill = Vector2.ZERO
	v["m"].y -= hill.length() * 0.13
	if s == "move":
		v["c"].x -= clampf(hill.y * 22.0, -14.0, 12.0); v["h"].x += clampf(hill.y * 22.0, -14.0, 12.0) * 0.8
		var pitched: float = rad_to_deg(hero._hill.get_euler().x) # down a steep hill: chest and head stay up, he looks where he goes
		v["c"].x -= pitched * 0.28; v["h"].x -= pitched * 0.42
		# turning: the head goes first, the shoulders follow, then all of him leans in. The inside arm dips, the outside one lifts.
		var lead: float = clampf(hero.swing * 0.16 + hero.turn * 0.16, -1.0, 1.0)
		_lead = lerpf(_lead, lead, 1.0 - exp(-dt * 12.0))
		var lean: float = hero.lean_in
		v["h"] += Vector3(0, 16.0 * _lead, -11.0 * lean)
		v["c"] += Vector3(-4.0 * absf(lean), 11.0 * _lead, 5.0 * lean)
		v["aL"] += Vector3(-6.0 * lean, -13.0 * lean, 0); v["aR"] += Vector3(6.0 * lean, 13.0 * lean, 0)
	else: _lead = 0.0
	# the crouch on a spot: his own stance, lower and with the feet closer together
	var low: bool = clip and s in ["perch", "trunk", "wallhit"]
	if clip and hero.brace > 0.01 and s in ["idle", "perch", "wallhit"]: v["m"].y -= 0.24 * hero.brace; v["c"].x -= 12.0 * hero.brace; v["h"].x += 10.0 * hero.brace
	if s == "wallhit": hand = maxf(hand, smoothstep(0.0, 0.08, hero.state_t))
	if hero.lift_w > 0.01: v["h"].x += 34.0 * hero.lift_w; v["c"].x += 10.0 * hero.lift_w
	_crouch = lerpf(_crouch, 1.0 if low and hero.state_t >= 0.20 else 0.0, 1.0 - exp(-dt * (9.0 if low else 25.0)))
	_narrow = lerpf(_narrow, 0.62 if low else 1.0, 1.0 - exp(-dt * 16.0))
	if low:
		planted = true
		v["m"].y -= 0.09 * _crouch; v["c"].x -= 5.0 * _crouch; v["h"].x += 5.0 * _crouch
	var step := {"R": 0.0, "L": 0.0}
	if clip and s == "perch" and hero.step_u >= 0.0: # steps round: the inside foot first, the other one follows
		var a := sin(PI * clampf(hero.step_u / 0.56, 0.0, 1.0)); var b := sin(PI * clampf((hero.step_u - 0.44) / 0.56, 0.0, 1.0))
		step = {"L": a, "R": b} if hero.step_dir > 0.0 else {"R": a, "L": b}
		var all := sin(PI * clampf(hero.step_u, 0.0, 1.0))
		v["m"].y += 0.11 * all; v["b"].z += hero.step_dir * (b - a) * 5.0; v["c"].x += 7.0 * all; v["c"].y += hero.step_dir * 12.0 * all
		for n: String in ["aR", "aL"]: v[n] += Vector3(0, 34.0, -22.0) * all
	if hero.pair > 0.0 and s in ["leap", "fall", "dive"]: # he looks where he is going, not at the ground
		v["h"].x += 24.0 * hero.pair; v["c"].x += 9.0 * hero.pair
	if s in CLIMBING or planted:
		v["lR"] = Vector3.ZERO; v["lL"] = Vector3.ZERO
	if not planted: v["m"] = Vector3.ZERO
	if s in CLIMBING: v["b"] = Vector3.ZERO
	# the body, top down
	var turn := Vector2(clampf(_look.x, -72.0, 72.0), clampf(_look.y, -30.0, 38.0))
	var slow := Vector2(clampf(_slow_look.x, -72.0, 72.0), clampf(_slow_look.y, -30.0, 38.0))
	var shift: Vector3 = _dir(v["m"]) / _unit
	_e["body"] = _rot(v["b"]); _at["body"] = _p["body"] + shift
	_place("chest"); _e["chest"] = _rot(v["c"] + Vector3(slow.y * 0.2, slow.x * 0.36, 0)) * _e["chest"]
	_place("head"); _e["head"] = _rot(v["h"] + Vector3(turn.y * 0.8, turn.x - slow.x * 0.36, 0)) * _e["head"]
	for n: String in ["R", "L"]:
		var side := 1.0 if n == "R" else -1.0
		_limb("arm" + n, "fore" + n, "hand" + n, side, v["a" + n], 1.0)
		_limb("leg" + n, "shin" + n, "foot" + n, side, v["l" + n], -1.0)
		if planted: # the feet stay exactly where the move put them
			var to: Vector3 = _p["foot" + n]
			var mine := _to_body * to * _unit # in his own space, metres
			var move := Vector3(mine.x * (_narrow - 1.0), step[n] * 0.17, mine.z * (_narrow - 1.0)) + Vector3(side * 0.05 * step[n], hill.x * mine.x - hill.y * mine.z, 0)
			if _down_t < 0.45:
				var front: bool = _plant[n].z < _plant["L" if n == "R" else "R"].z
				var go := smoothstep(0.24, 0.42, _down_t) if front else smoothstep(0.12, 0.30, _down_t) # the back foot steps first
				var stay: Vector3 = _plant[n] - mine; stay.y = 0.0
				move = stay.lerp(move, go) + Vector3.UP * sin(PI * go) * 0.05
				_hop_up[n] = 0.0
			elif clip and s in ["idle", "wallstand", "perch"]: # a foot that has to go somewhere is picked up, never dragged
				var far: float = 0.0 if _feet[n] == Vector3.INF or dt <= 0.0 else Vector2(mine.x - _feet[n].x, mine.z - _feet[n].z).length() / dt
				_hop_up[n] = lerpf(_hop_up[n], clampf((far - 0.35) * 0.045, 0.0, 0.10) if _melt < 1.0 and hero._land <= 0.0 else 0.0, 1.0 - exp(-dt * 22.0))
				move.y += _hop_up[n]
			else: _hop_up[n] = 0.0
			_feet[n] = mine
			if move.length() > 0.001 or shift.length() * _unit > 0.0005 or v["b"].length() > 0.05:
				_put("leg" + n, "shin" + n, "foot" + n, to + _to_body.inverse() * move / _unit, 1.0, -1.0)
			_e["foot" + n] = _to_body.inverse() * Quaternion.from_euler(Vector3(atan(hill.y), 0, atan(hill.x))) * _to_body if hill != Vector2.ZERO else Quaternion.IDENTITY
	if clip and s in ["hop", "swoop", "kick", "leap", "fall", "dive", "jump"] and not off: _tidy(s)
	for n: String in ["R", "L"]:
		var hip := Vector3.UP * float(hero.HIP_Y)
		var here: Vector3 = _to_body * _at["foot" + n] * _unit
		_soles[n] = hip + hero._tip * (here - hip) if clip else here
	if hero.lift_w > 0.01:
		for k in 2:
			var n: String = ["R", "L"][k]
			if _id.has("hand" + n): _put("arm" + n, "fore" + n, "hand" + n, skel.global_transform.affine_inverse() * (hero.lift_at[k] as Vector3), hero.lift_w, 1.0)
	if _touch > 0.01 or hand > 0.01:
		var into := skel.global_transform.affine_inverse() * hero.global_transform
		if _touch > 0.01:
			var n := "R" if hero.side > 0.0 else "L"
			var point: Vector3 = into * Vector3(hero.side * (hero.wall_gap - 0.09), hero.HIP_Y + _touch_at.x + sin(_time * 9.0) * 0.02, _touch_at.y + sin(_time * 6.0) * 0.04)
			_put("arm" + n, "fore" + n, "hand" + n, point, _touch, 1.0)
		if hand > 0.01:
			var n := "L" if _landing.get("flip", false) else "R"
			var up := _dir(Vector3.UP)
			var sole: float = minf(_p["footR"].dot(up), _p["footL"].dot(up)) - 0.105 / _unit # the ground is under his feet
			var spot: Vector3 = into * Vector3(0.22 if n == "R" else -0.22, 0.0, -0.36)
			_put("arm" + n, "fore" + n, "hand" + n, spot + up * (sole + 0.15 / _unit - spot.dot(up)), hand, 1.0)
	for k: String in _id:
		var o: String = _over[k]
		var held: Quaternion = (_e[o] if o != "" else Quaternion.IDENTITY) * above[k].orthonormalized().get_rotation_quaternion()
		skel.set_bone_pose_rotation(_id[k], (held.inverse() * _e[k] * _r[k]).normalized())
	if shift.length_squared() > 0.0: skel.set_bone_pose_position(_id["body"], hips_now + above["body"].inverse() * shift)
