import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('rig.gd',[('var zip := 0.0 ','''var push := 0.0                # the foot this leg of a zip pushes off with: -1 left, 1 right, 0 none
var reach := 1.0               # the foot that touches next
var both := false              # both feet together on the next touch
var lean_to := 0.0             # how far the next surface is tipped, degrees: walls and trunks
var near := 9.0                # seconds until a leap comes down
var zip := 0.0 ''')])
ed('player.gd',[
('func _lean_into(leg: Vector3) -> void:\n','''func _lean_into(leg: Vector3) -> void:
	_choose_feet(leg)
'''),
('var _zip_from := Vector3.ZERO\n','''var _zip_from := Vector3.ZERO
var _on_foot := false          # this leg starts from a touch, so the foot is already chosen

## Which foot pushes and which one touches next. Off to the right he pushes with the left foot, off a wall with the foot
## on that side, straight on they take turns, and when he has to turn right round he lands on both.
func _choose_feet(leg: Vector3) -> void:
	var flat := leg * Vector3(1, 0, 1)
	var dir := flat.normalized() if flat.length() > 0.5 else _hop_dir
	var front := Vector3(-sin(facing), 0, -cos(facing))
	if _on_foot: rig.push = rig.reach
	elif state_before in [S.AIR, S.DASH]: rig.push = 0.0
	else: rig.push = -1.0 if front.signed_angle_to(dir, Vector3.UP) < 0.0 else 1.0
	rig.both = false; rig.lean_to = 0.0
	rig.reach = -rig.push if rig.push != 0.0 else -signf(rig.reach)
	var n := Vector3.UP
	var on := dir
	if _via:
		n = _via[1]
		var to: Vector3 = ((_route[0][0] if _route else _perch[0]) - _via[0]) * Vector3(1, 0, 1)
		if to.length() > 0.5: on = to.normalized()
		var turn := dir.signed_angle_to(on, Vector3.UP)
		if absf(turn) > 0.18: rig.reach = 1.0 if turn > 0.0 else -1.0
		rig.both = absf(turn) > 1.75
	elif _perch[1] == World.P.TRUNK: n = _n
	if n.y < 0.5:
		var beside := n.dot(on.cross(Vector3.UP))
		if absf(beside) > 0.35: rig.reach = -signf(beside); rig.lean_to = 57.0 * rig.reach * absf(beside); rig.both = false
		else: rig.both = true
	_on_foot = false

'''),
('	_zip_from = global_position\n','	_zip_from = global_position; _on_foot = false; state_before = state\n'),
('func _touch_down() -> void:\n','func _touch_down() -> void:\n	_on_foot = true\n'),
('	if state == S.HOP and _arc > 0.0: # the end','	rig.near = _path_len - _t if state == S.HOP and _arc > 0.0 else 9.0\n	if state == S.HOP and _arc > 0.0: # the end'),
('"leap" if _arc > 0.0 and _path_len - _t > 0.26 else','"leap" if _arc > 0.0 and (_path_len - _t > 0.26 or rig.whole_arc()) else'),
('var _hop_side := 1.0\n','var _hop_side := 1.0\nvar state_before := S.GROUND\n'),
])
ed('rig.gd',[('func animate(dt: float) -> void:\n','## True when the leap itself also shows how he comes down.\nfunc whole_arc() -> bool: return false\n\n\nfunc animate(dt: float) -> void:\n')])
ed('hero.gd',[
('			if _land > 0.0 and speed < 3.0: return "lan0"\n','			if _land > 0.0 and speed < 3.0: return "nut0"\n'),
('		"hop", "swoop": return "dsh0l" if state_t < hop_len * 0.74 else "lan0"\n		"perch", "trunk": return "lan0" if state_t < 0.24 else "nut0"\n		"kick", "cling": return "lan0"\n',
 '		"hop", "swoop": return "dsh0l"\n		"perch": return "nut0"\n		"kick": return "run1"\n'),
('		"hop", "swoop": return 0.235 - _zip * 0.10 + sin(state_t * 9.0) * 0.008 if state_t < hop_len * 0.74 else 0.30\n		"perch", "trunk": if state_t < 0.24: return 0.15 + state_t * 0.95\n		"kick": return 0.13\n		"cling": return 0.20 + sin(idle_t * 2.0) * 0.012\n',
 '		"hop", "swoop", "kick": return 0.14 # see _zip_pose\n'),
('## Every angle of an arc has its own look.','''func whole_arc() -> bool: return _clips != null


## Shows one moment of a clip, mixed into what he shows now.
func _add(clip: String, t: float, much: float) -> void:
	if much < 0.01: return
	var bones: Array[int] = vary._bones
	var was: Array[Quaternion] = []
	if much < 0.99: for b in bones: was.append(skel.get_bone_pose_rotation(b))
	var hips := skel.get_bone_pose_position(_hips)
	_clips.play("movement/" + clip, 0.0); _clips.seek(t, true)
	if much < 0.99:
		for i in bones.size(): skel.set_bone_pose_rotation(bones[i], was[i].slerp(skel.get_bone_pose_rotation(bones[i]), much))
		skel.set_bone_pose_position(_hips, hips.lerp(skel.get_bone_pose_position(_hips), much))


const STRIKE_L := 0.004; const STRIKE_R := 0.2205 # the moments of his run in which the left and the right foot come down

## A zip is one bound of his run: pushes off with one foot and stretches it out behind him, flies with his body leaning the
## way he goes, and brings the next foot forward for the touch.
func _zip_pose(clip: String) -> void:
	var next: float = STRIKE_R if reach > 0.0 else STRIKE_L
	if state == "kick":
		_off = 0.0; _in = 1.0
		if both: _add("jmp0", 0.50, 1.0)
		else: _add("run1", next + lerpf(0.03, 0.115, clampf(state_t / 0.045, 0.0, 1.0)), 1.0)
	else:
		_off = 0.0 if push == 0.0 else 1.0 - smoothstep(0.045, clampf(hop_len * 0.6, 0.09, 0.19), state_t)
		_in = 1.0 - smoothstep(0.015, clampf(hop_len * 0.5, 0.06, 0.15), hop_len - state_t)
		var way: float = zip if absf(zip) > 0.3 or push == 0.0 else -push * 0.7
		_zip = lerpf(_zip, clampf(way * 1.6, -1.0, 1.0), 0.45)
		_add("dsh0l", 0.143, 1.0)
		_add("dsh0l", 0.343, 0.5 - 0.5 * _zip)
		if push != 0.0: _add("run1", (STRIKE_R if push > 0.0 else STRIKE_L) + 0.172, _off)
		if both: _add("jmp0", 0.50, _in)
		else: _add("run1", next, _in)
	_clips.play("movement/" + clip, 0.0)


## Every angle of an arc has its own look.'''),
('var _v0 := 15.0 ','var _off := 0.0; var _in := 0.0 # how much he still pushes off, and how much he already reaches\nvar _v0 := 15.0 '),
('	if _open > 0.985: return\n	var bones','''	var down := 1.0 - smoothstep(0.03, 0.30, near) # the last moment before he comes down: the front leg goes for the spot
	if _open > 0.985 and down <= 0.0: return
	var bones'''),
('	_clips.play("movement/run1", 0.0); _clips.seek(0.004 + 0.205 * u, true)\n','	_clips.play("movement/run1", 0.0); _clips.seek(lerpf(0.004 + 0.205 * u, 0.236, down), true)\n'),
('	skel.set_bone_pose_position(_hips, skel.get_bone_pose_position(_hips).lerp(hips, _open))\n','''	skel.set_bone_pose_position(_hips, skel.get_bone_pose_position(_hips).lerp(hips, _open))
	if down * _held_for > 0.01: # after a big jump both legs come down, nearly side by side
		var now: Array[Quaternion] = []
		for b in bones: now.append(skel.get_bone_pose_rotation(b))
		var at := skel.get_bone_pose_position(_hips)
		_clips.play("movement/jmp0", 0.0); _clips.seek(0.635, true)
		for i in bones.size(): skel.set_bone_pose_rotation(bones[i], now[i].slerp(skel.get_bone_pose_rotation(bones[i]), down * _held_for) if vary.is_leg(bones[i]) else now[i])
		skel.set_bone_pose_position(_hips, at)
'''),
('		"idle": return 0.07 if clip == "lan0" else (0.34 if from in ["move", "skid"] else 0.22)\n','		"idle": return 0.34 if from in ["move", "skid"] else (0.22 if from in ["perch", "idle"] else 0.08)\n'),
('		"kick": return 0.035\n','		"kick": return 0.03\n'),
('		"hop", "swoop": return 0.07\n		"perch", "trunk": return 0.07 if clip == "lan0" else 0.24\n','		"hop", "swoop": return 0.045 if from in ["kick", "hop", "swoop"] else 0.07\n		"perch": return 0.08\n'),
('		_clips.play("movement/" + clip, 0.0)\n		_last_clip = clip\n	var rate','		_clips.play("movement/" + clip, 0.0)\n		if clip == "run1" and state == "move" and _was_state != "idle": _clips.seek(STRIKE_R if vary.lead() > 0.0 else STRIKE_L, true) # runs on with the foot that is in front\n		_last_clip = clip\n	var rate'),
('	_zip = lerpf(_zip, zip, 1.0 - exp(-dt * 22.0))\n',''),
('	if clip == "jmp0": _fly_pose(dt, fresh)\n','	if clip == "jmp0": _fly_pose(dt, fresh)\n	if state in ["hop", "swoop", "kick"]: _zip_pose(clip)\n'),
('			out = 0.40 * absf(kick_lean.x)\n','			out = lerpf(-0.25, 0.05, clampf(maxf(absf(kick_lean.x), kick_lean.y), 0.0, 1.0)) + (-0.14 if both else 0.0)\n'),
('open, _open))) # along the curve: up, over, down\n','''open, _open))) # along the curve: up, over, down
			var down := 1.0 - smoothstep(0.03, 0.26, near)
			if down > 0.0: goal = Quaternion.IDENTITY.slerp(goal, 1.0 - 0.75 * down); goal = Quaternion(Vector3.BACK, deg_to_rad(lean_to * 0.8 * down)) * goal
'''),
('"hop", "swoop": goal = Quaternion(Vector3.BACK, deg_to_rad(-15.0 * _zip)) * Quaternion(Vector3.RIGHT, deg_to_rad(clampf(hop_tilt * 0.8, -38.0, 38.0))); out = 0.30\n','''"hop", "swoop":
			goal = Quaternion(Vector3.BACK, deg_to_rad(-17.0 * _zip * (1.0 - _in) + lean_to * 0.7 * _in)) * Quaternion(Vector3.RIGHT, deg_to_rad(clampf(hop_tilt * 0.8, -38.0, 38.0) * (1.0 - 0.6 * maxf(_in, _off))))
			out = lerpf(0.30, -0.10, maxf(_in, _off))
'''),
('	var f := 1.0 - exp(-dt * 20.0)\n	_tip','	var f := 1.0 - exp(-dt * (34.0 if state in ["hop", "swoop", "kick"] else 20.0))\n	_tip'),
('			_clips.stop()\n			skel.reset_bone_poses()\n','			_clips.stop()\n			vary.keep_tip(_tip)\n			skel.reset_bone_poses()\n'),
])
ed('vary.gd',[
('func ready() -> bool:\n','''func is_leg(b: int) -> bool:
	if _legs.is_empty():
		for i in _bones: _legs[i] = _under(i, "R") or _under(i, "L")
	return _legs.get(b, false)


func _under(b: int, side: String) -> bool:
	while b >= 0:
		if b == _id["leg" + side]: return true
		b = skel.get_bone_parent(b)
	return false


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
'''),
('var _brake := 0.0; ','''var _legs := {}
var _soles := {"R": Vector3.ZERO, "L": Vector3.ZERO} # where his feet are, in his own space
var _plant := {}               # where they came down
var _down_t := 9.0; var _drop := 0.5; var _fell := 0.0
var _slow := {}                # his arms take longer to follow
var _brake := 0.0; '''),
('		elif s not in IN_AIR: _twin = false\n','''		elif s not in IN_AIR:
			var stands := key.ends_with(":nut0")
			if stands and not playing.ends_with(":nut0") and before != "": # he stands with the foot in front that is in front already
				_twin = lead() > 0.0
				if before not in ["move", "skid", "dash", "trunk", "cling"]: _come_down(before)
			elif not stands: _twin = false
		if s in IN_AIR and before in ["perch", "trunk", "kick"] and hero.lean_to != 0.0: _twin = hero.lean_to < 0.0 # the foot next to the trunk goes first
'''),
('	var w := smoothstep(0.0, 1.0, _melt)\n	_shown.resize','	var w := smoothstep(0.0, 1.0, _melt)\n	var late := 1.0\n	if _down_t < 0.30 and _drop >= 0.0: late = smoothstep(0.02, 0.28, _down_t) # the arms swing in after the rest\n	_shown.resize'),
('	if w < 1.0:\n		for i in _bones.size():\n','	if w < 1.0 or late < 1.0:\n		if _slow.is_empty(): for b in _bones: _slow[b] = _is_arm(b)\n		for i in _bones.size():\n'),
('			_shown[i] = _old[i].slerp(q, w)\n','			_shown[i] = _old[i].slerp(q, minf(w, late) if _slow[_bones[i]] else w)\n'),
('func pose(dt: float, clip: bool) -> void:\n','''## His feet stay where they came down, he sinks over them, and only then steps into his stance.
func _come_down(from: String) -> void:
	_down_t = 0.0
	_drop = clampf(-_fell / 36.0, 0.25, 1.0) if from in IN_AIR else 0.45
	for n: String in ["R", "L"]:
		var side := 1.0 if n == "R" else -1.0
		var p: Vector3 = _soles[n]
		_plant[n] = Vector3(side * clampf(p.x * side, 0.07, 0.17), 0.0, clampf(p.z, -0.40, 0.36))


func pose(dt: float, clip: bool) -> void:
'''),
('	# hills: into the slope going up','''	# coming down: sinks deep over the feet and rises into the stance
	_down_t += dt
	if s in IN_AIR: _fell = hero.vy
	if _down_t < 0.45 and not (clip and planted and s != "move"): _down_t = 9.0
	if _down_t < 0.45:
		var deep := smoothstep(0.0, 0.07, _down_t) * (1.0 - smoothstep(0.10, 0.40, _down_t)) * _drop
		v["m"] += Vector3(0, -0.17, -0.05) * deep; v["c"].x -= 20.0 * deep; v["h"].x += 14.0 * deep
	# hills: into the slope going up'''),
('			if clip and s in ["idle", "perch"]: # a foot','''			if _down_t < 0.45:
				var front: bool = _plant[n].z < _plant["L" if n == "R" else "R"].z
				var go := smoothstep(0.24, 0.42, _down_t) if front else smoothstep(0.12, 0.30, _down_t) # the back foot steps first
				var stay: Vector3 = _plant[n] - mine; stay.y = 0.0
				move = stay.lerp(move, go) + Vector3.UP * sin(PI * go) * 0.05
				_hop_up[n] = 0.0
			elif clip and s in ["idle", "perch"]: # a foot'''),
('	if _touch > 0.01 or hand > 0.01:\n		var into','''	if clip and s in ["hop", "swoop", "kick", "leap", "fall", "dive", "jump"] and not off: _tidy(s)
	for n: String in ["R", "L"]:
		var hip := Vector3.UP * float(hero.HIP_Y)
		var here: Vector3 = _to_body * _at["foot" + n] * _unit
		_soles[n] = hip + hero._tip * (here - hip) if clip else here
	if _touch > 0.01 or hand > 0.01:
		var into'''),
('func _new_touch() -> void:\n','''## Legs belong together in the air: no foot far out to the side. On a touch the knee gives and the foot is right under him.
func _tidy(s: String) -> void:
	var up := _to_body.inverse() * Vector3.UP / _unit
	for n: String in ["R", "L"]:
		var side := 1.0 if n == "R" else -1.0
		var at: Vector3 = _at["foot" + n]
		var x: float = (_to_body * at * _unit).x
		var most := 0.16 if s in ["hop", "swoop", "kick"] else 0.24
		var goal := side * clampf(x * side, -0.02, most)
		var to := at + _to_body.inverse() * Vector3(goal - x, 0, 0) / _unit
		if s == "kick" and (hero.both or side == signf(hero.reach)):
			to = _to_body.inverse() * Vector3(side * (0.11 if hero.both else 0.05), 0, 0) / _unit + to - _to_body.inverse() * Vector3(goal, 0, 0) / _unit
			to += up * (0.0 if hero.both else 0.16)
		if to.distance_to(at) * _unit > 0.004: _put("leg" + n, "shin" + n, "foot" + n, to, 1.0, -1.0)


func _new_touch() -> void:
'''),
])
ed('posefilm.gd',[
('		"tap", "half", "held":\n			h.load_up = {"tap": 0.0, "half": 0.5, "held": 1.0}[what]','		"tap", "half", "held", "tapland", "heldland":\n			h.load_up = {"tap": 0.0, "half": 0.5, "held": 1.0, "tapland": 0.0, "heldland": 1.0}[what]'),
('			for k in int(i * (2.0 * top / 42.0) / 9.0 * 60.0) + 3:\n				h.vy -=','''			var air := int(2.0 * top / 42.0 * 60.0)
			var stop := int(i * air / 9.0) + 3 if not what.ends_with("land") else air + [-14, -7, -2, 1, 4, 8, 13, 19, 26, 60][i]
			for k in stop:
				if k >= air: h.near = 9.0; h.set_state("perch", 0.05); h.animate(D); if each: each.call(h); continue
				if what.ends_with("land"): h.near = (air - k) * D
				h.vy -='''),
('		"touch":\n','''		"zigzag": # to the right off the left foot, a touch, to the left off the right foot, a touch, to the right
			var k := 0; var shot: int = [4, 9, 15, 18, 21, 26, 32, 36, 39, 44][i]
			for leg in 3:
				h.push = -1.0 if leg % 2 == 0 else 1.0; h.reach = -h.push; h.zip = -h.push; h.both = false; h.hop_len = 0.28; h.lean_to = 0.0; h.hop_tilt = 0.0
				h.state = ""; h.set_state("swoop", 0.05)
				for q in 17:
					h.animate(D); if each: each.call(h)
					k += 1; if k >= shot: return
				h.kick_lean = Vector2.ZERO; h.set_state("kick", 0.03)
				for q in 3:
					h.animate(D); if each: each.call(h)
					k += 1; if k >= shot: return
		"trunk":
			h.side = 1.0 if i < 6 else -1.0; h.lean_to = 57.0 * h.side; h.push = -h.side; h.reach = h.side; h.zip = 0.3 * h.side; h.hop_len = 0.35; h.set_state("hop", 0.05)
			for k in 21: h.animate(D); if i == 0 and k == 17: return
			h.set_state("trunk", 0.05)
			for k in [0, 1, 4, 9, 40, 100, 1, 6, 40, 100][i]: h.animate(D); if each: each.call(h)
		"walls":
			var wall: float = [1, 1, 1, -1, -1, -1, 0, 0, 0, 0][i]
			h.side = wall if wall else 1.0; h.lean_to = 57.0 * wall; h.push = -h.side; h.reach = h.side; h.both = wall == 0.0; h.hop_len = 0.28; h.set_state("swoop", 0.05)
			for k in 17: h.animate(D); if i % 3 == 0 and i < 9 and k == 14: return
			h.kick_lean = Vector2(absf(wall), 0.0 if wall or i > 7 else 0.8); h.set_state("kick", 0.03)
			for k in 1 + i % 3: h.animate(D)
		"cling":
			h.set_state("climb", 0.1); h.speed = 10.0
			for k in 20 + i: h.animate(D)
			h.set_state("cling", 0.1)
			for k in i * 5: h.animate(D)
		"touch":
'''),
('		await _sheet("air_%d" % int(v < 0), ["tap", "half", "held", "jump", "zip"])\n','		await _sheet("legs_%d" % int(v < 0), ["tapland", "heldland", "zigzag", "walls", "trunk", "cling"])\n		await _sheet("air_%d" % int(v < 0), ["tap", "half", "held", "jump", "zip"])\n'),
('	for v: float in [PI * 0.70, -PI * 0.5]:\n','	for v: float in [PI * 0.70, -PI * 0.5, PI]:\n'),
('"legs_%d" % int(v < 0)','"legs_%d" % (2 if v == PI else int(v < 0))'),
('	if what in ["touch", "turnrun", "hill"]: return\n','	if what in ["touch", "turnrun", "hill", "walls", "cling"]: return\n'),
('h.hop_tilt = 0.0\n	h.state = ""','h.hop_tilt = 0.0\n	h.near = 9.0; h.push = -1.0; h.reach = 1.0; h.both = false; h.lean_to = 0.0; h.zip = 0.0\n	h.state = ""'),
])
