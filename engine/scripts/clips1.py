import sys,re
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def cut(f,a,b,n):
    s=open(R+'/'+f,'rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n')
    i=s.index(a); k=s.index(b,i+len(a)); s=s[:i]+n+s[k:]
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
# ---------------------------------------------------------------- hero: which of his own clips each move uses
cut('hero.gd','func _motion() -> String:\n','func socket(key','''## Every move is made of his own clips. The falling clip (jmp1) is a full spin, so it is never used:
## going up and coming down are both the jump, held at the moment that fits the arc.
func _motion() -> String:
	match state:
		"climb", "wallrun": return "run1" # the normal run, leaned onto the wall
		"idle", "move":
			if _land > 0.0 and speed < 3.0: return "lan0"
			return "run1" if state == "move" else "nut0"
		"skid": return "nut0"
		"jump", "fall", "leap", "dive", "flip", "vault": return "jmp0"
		"hop", "swoop": return "dsh0l" if state_t < hop_len * 0.74 else "lan0"
		"perch", "trunk": return "lan0" if state_t < 0.24 else "nut0"
		"kick", "cling": return "lan0"
		"dash": return "dsh0s" if state_t <= 0.075 else "dsh0l"
	return ""


## The moment of the clip to show, or -1 to let it run by itself.
func _moment(dt: float) -> float:
	match state:
		"jump", "fall", "leap", "dive", "flip", "vault":
			var to := lerpf(0.38, 0.19, clampf(vy / 15.0, 0.0, 1.0)) if vy > 0.0 else lerpf(0.40, 0.53, clampf(-vy / 24.0, 0.0, 1.0))
			_air_t += clampf((to + sin(idle_t * 2.3) * 0.018 - _air_t) * 9.0, -1.2, 1.9) * dt
			return _air_t
		"hop", "swoop": return (0.13 if side > 0.0 else 0.33) + sin(state_t * 9.0) * 0.012 if state_t < hop_len * 0.74 else 0.30
		"perch", "trunk": if state_t < 0.24: return 0.15 + state_t * 0.95
		"kick": return 0.13
		"cling": return 0.20 + sin(idle_t * 2.0) * 0.012
	return -1.0


## How long one move melts into the next. Only the picture: the controls never wait for it.
func _melt(was: String, clip: String) -> float:
	var from := was.get_slice(":", 0)
	if from == "" or from == state and was.get_slice(":", 1) == clip: return 0.0
	match state:
		"idle": return 0.07 if clip == "lan0" else (0.34 if from in ["move", "skid"] else 0.22)
		"skid": return 0.14
		"move": return 0.16 if from in ["idle", "perch"] else 0.12
		"jump", "leap", "flip": return 0.08
		"kick": return 0.035
		"dash": return 0.04
		"hop", "swoop": return 0.07
		"perch", "trunk": return 0.07 if clip == "lan0" else 0.24
	return 0.13


func _play_motion(clip: String, dt: float) -> void:
	if state in IN_AIR and _was_state not in IN_AIR: _air_t = 0.07
	elif state == "flip" and _was_state != "flip": _air_t = 0.09
	_was_state = state
	if clip != _last_clip:
		if _last_clip == "": skel.reset_bone_poses()
		_clips.play("movement/" + clip, 0.0)
		_last_clip = clip
	var rate := 1.0
	if clip == "dsh0s": rate = _clips.current_animation_length / 0.075
	if clip == "dsh0l": rate = _clips.current_animation_length / 0.115
	if clip == "run1": rate = clampf(speed / 8.0, 0.55, 1.6)
	if clip == "lan0": rate = 0.43 / lerpf(0.16, 0.42, impact)
	var at := _moment(dt)
	if at >= 0.0: _clips.seek(clampf(at, 0.001, _clips.current_animation_length - 0.001), true)
	else: _clips.advance(dt * rate)
	vary.source(dt, state + ":" + clip, _melt(vary.playing, clip), true)
	# Removing Storm root travel also removes crouch height. Restore sole contact.
	var lift := 0.0
	if state in ["idle", "move", "skid", "perch"]:
		lift = INF
		for side_name: String in ["l", "r"]:
			var prefix := code + "00t0 " + side_name
			lift = minf(lift, skel.get_bone_global_pose(skel.find_bone(prefix + " toe0")).origin.y - 0.04)
			lift = minf(lift, skel.get_bone_global_pose(skel.find_bone(prefix + " foot")).origin.y - 0.105)
		if clip == "run1": lift = minf(lift, 0.13)
	vary.pose(dt, true)
	_lean(dt, -lift)


## Tips the whole body onto the wall, so the run itself stays the same one.
func _lean(dt: float, up: float) -> void:
	var goal := Quaternion.IDENTITY
	var out := 0.0 # moves him along his own upright, so the soles rest on whatever he stands on
	match state:
		"wallrun": goal = Quaternion(Vector3.BACK, deg_to_rad(34.0 * side))
		"climb": goal = Quaternion(Vector3.RIGHT, deg_to_rad(62.0))
		"cling": goal = Quaternion(Vector3.RIGHT, deg_to_rad(66.0)); out = 0.30
		"trunk": goal = Quaternion(Vector3.BACK, deg_to_rad(56.0 * side)); out = 0.39
		"kick":
			goal = Quaternion.from_euler(Vector3(deg_to_rad(-34.0 * maxf(kick_lean.y, 0.0)), 0, deg_to_rad(58.0 * side * kick_lean.x)))
			out = 0.40 * absf(kick_lean.x)
		"leap", "dive": goal = Quaternion(Vector3.RIGHT, deg_to_rad(clampf(-15.0 - vy * 0.45, -30.0, -8.0)))
		"hop", "swoop": goal = Quaternion(Vector3.RIGHT, deg_to_rad(clampf(hop_tilt * 0.8, -38.0, 38.0))); out = 0.30
	var f := 1.0 - exp(-dt * 20.0)
	_tip = _tip.slerp(goal, f)
	_out = lerpf(_out, out, f)
	# leans into a turn, with his feet staying where they are
	var bank := clampf(turn * 0.085, -0.26, 0.26) * clampf((speed - 3.0) / 6.0, 0.0, 1.0) if state == "move" else 0.0
	_bank = lerpf(_bank, bank, 1.0 - exp(-dt * 7.0))
	var into := Quaternion(Vector3.BACK, _bank)
	var hip := Vector3.UP * HIP_Y
	_model.quaternion = into * _tip * Quaternion(Vector3.UP, PI)
	_model.position = into * (hip + _tip * (Vector3(0, up + _out, -0.034) - hip) + Vector3(0, 0, 0.24) * maxf(_tip.x, 0.0) * float(state in ["climb", "cling"]))


''')
ed('hero.gd',[
('var _tip := Quaternion.IDENTITY\n','var _tip := Quaternion.IDENTITY\nvar _out := 0.0\nvar _bank := 0.0\nvar _air_t := 0.1\nvar _was_state := ""\nconst IN_AIR := ["jump", "fall", "leap", "dive", "flip", "vault"]\n'),
('	if not _animate_body(dt): vary.pose(dt, false)\n','	if not _animate_body(dt):\n		_was_state = state\n		vary.source(dt, state + ":", 0.0 if vary.playing in ["", state + ":"] or not _clips else 0.12, false)\n		vary.pose(dt, false)\n'),
])
# ---------------------------------------------------------------- rig: no spins
ed('rig.gd',[('var wall_gap := 0.42\n','var wall_gap := 0.42\nvar slope := Vector2.ZERO      # how steeply the ground rises to his right, ahead (metres per metre)\n')])
ed('player.gd',[
('	rig.jump_style = [0, 1, 2].pick_random() if h.length() > 9.0 else 0\n','	rig.jump_style = [0, 1].pick_random() if h.length() > 9.0 else 0\n'),
('	rig.leap_style = 0 if _leaps % 4 != 0 else 2 # mostly stretched out low, now and then a corkscrew\n','	rig.leap_style = 0 # no twisting or flipping on the way\n'),
('	rig.step_u = _step\n','''	rig.step_u = _step
	var rise := Vector2.ZERO
	if state in [S.GROUND, S.ROLL] and is_on_floor() and get_floor_normal().y > 0.5:
		var n := get_floor_normal(); var a := facing + _lag
		rise = Vector2(-n.dot(Vector3(cos(a), 0, -sin(a))), -n.dot(Vector3(-sin(a), 0, -cos(a)))) / n.y
	rig.slope = rig.slope.lerp(rise.limit_length(0.8), 1.0 - exp(-dt * 9.0))
'''),
])
# ---------------------------------------------------------------- vary: reasons instead of dice
s=open(R+'/vary.gd',encoding='utf8').read()
i=s.index('const AIR := ['); k=s.index('const IDLE := [')
s=s[:i]+'''## In the air: arms and legs only. The body never turns or rolls.
const AIR := [
	{"aR": Vector3(34, 10, 6), "aL": Vector3(-10, 12, 8), "lR": Vector3(9, 0, 8)},
	{"lR": Vector3(14, 3, 20), "lL": Vector3(14, 3, 20), "aR": Vector3(-6, -10, 16), "aL": Vector3(-6, -10, 16), "c": Vector3(-6, 0, 0)},
	{"aR": Vector3(4, 14, -6), "aL": Vector3(4, 14, -6), "lL": Vector3(-10, 3, -8), "c": Vector3(4, 0, 0)},
	{"lR": Vector3(16, 0, -14), "lL": Vector3(-14, 0, 6), "aL": Vector3(18, 0, 10), "aR": Vector3(-14, 4, 0)},
	{"aR": Vector3(-22, -8, 0), "aL": Vector3(-22, -8, 0), "c": Vector3(-7, 0, 0), "h": Vector3(6, 0, 0)},
	{"lR": Vector3(-8, 4, -10), "lL": Vector3(12, 4, 16), "aR": Vector3(8, 8, 12), "aL": Vector3(-12, -4, 14)}]
'''+s[k:]
i=s.index('const PERCH := ['); k=s.index('const LAND := [')
s=s[:i]+'''## In the crouch: shifts of weight, breathing, glances. The arms stay as they are in his own stance.
const PERCH := [
	{"m": Vector3(0.035, 0, 0), "b": Vector3(0, 0, 2), "c": Vector3(0, 0, -5), "h": Vector3(0, 0, 3)},
	{"c": Vector3(-7, 0, 0), "h": Vector3(8, 0, 0)},
	{"c": Vector3(4, 5, 0), "h": Vector3(-3, 6, 0)},
	{"m": Vector3(0, -0.045, 0), "c": Vector3(-4, -4, 0), "h": Vector3(6, 0, 0)},
	{"m": Vector3(-0.025, 0.03, 0), "c": Vector3(5, 0, 0), "h": Vector3(3, 0, -4)}]
'''+s[k:]
open(R+'/vary.gd','w',encoding='utf8',newline='\n').write(s)
ed('vary.gd',[
('"idle": [IDLE, 1.4,','"idle": [IDLE, 1.0,'),
('"move": [RUN, 1.0,','"move": [[], 0.0,'),('"swim": [RUN, 0.3,','"swim": [[], 0.0,'),
('"wallrun": [RUN, 0.9,','"wallrun": [[], 0.0,'),('"climb": [RUN, 0.8,','"climb": [[], 0.0,'),
('"cling": [IDLE, 0.7,','"cling": [PERCH, 0.6,'),
('"leap": [AIR, 0.55,','"leap": [AIR, 0.9,'),('"hop": [AIR, 0.22,','"hop": [[], 0.0,'),('"swoop": [AIR, 0.22,','"swoop": [[], 0.0,'),('"dash": [AIR, 0.25,','"dash": [[], 0.0,'),
('false, 0.8], "dash"','false, 0.8], "skid": [[], 0.0, 9.0, Vector2(9, 9), true, 0.3], "flip": [AIR, 0.9, 11.0, Vector2(9, 9), false, 0.3], "dash"'),
('const IN_AIR := ["jump", "fall", "leap", "dive"]','const IN_AIR := ["jump", "fall", "leap", "dive", "flip", "vault"]'),
('var _swing := 0.0; var _swing_goal := 0.0\n',''),
('		_swing_goal = _rng.randf_range(-0.35, 0.45)\n',''),
('	_swing = lerpf(_swing, _swing_goal if s == "move" and not off else 0.0, 1.0 - exp(-dt * 3.0))\n',''),
('var _twin := false; var _twin_much := 0.0\n','''var _twin := false
var playing := ""               # the move he shows, to notice when it changes
var _bones: Array[int] = []     # everything but the loose hair and ribbons
var _old: Array[Quaternion] = []; var _shown: Array[Quaternion] = []
var _old_hips := Vector3.ZERO; var _shown_hips := Vector3.ZERO
var _melt := 1.0; var _melt_len := 0.1
var _brake := 0.0; var _crouch := 0.0; var _narrow := 1.0
var _feet := {"R": Vector3.INF, "L": Vector3.INF}; var _hop_up := {"R": 0.0, "L": 0.0}
'''),
('	_rng.randomize()\n','	_rng.randomize()\n	for i in skel.get_bone_count(): if h.loose._kind(i) == "": _bones.append(i)\n'),
('''		if s == "jump" or (s == "fall" and _was in ["idle", "move"]): _twin = _rng.randf() < 0.5 and not off
		elif s not in ["fall", "idle", "move"]: _twin = false
''',''),
('	if s in ["idle", "move"] and hero._land < 0.35: _twin = false\n	_twin_much = move_toward(_twin_much, 1.0 if _twin else 0.0, dt / 0.11)\n',''),
('	elif _left <= 0.0:\n','	elif _left <= 0.0 and move[0].is_empty():\n		for k: String in SLOTS: _goal[k] = Vector3.ZERO\n	elif _left <= 0.0:\n'),
('	if clip and _twin_much > 0.0 and _all: _mirror(smoothstep(0.0, 1.0, _twin_much))\n',''),
('	var above := {}\n	_saved = []\n	_hips_at = skel.get_bone_pose_position(_id["body"])\n','	var above := {}\n'),
('		_saved.append([_id[k], skel.get_bone_pose_rotation(_id[k])])\n	_saved.reverse() # undone last to first, so the oldest one counts\n','		_saved.append([_id[k], skel.get_bone_pose_rotation(_id[k])])\n	_saved.reverse() # undone last to first, so the oldest one counts\n'),
('func pose(dt: float, clip: bool) -> void:\n	if not ready(): return\n	_choose(dt)\n','''## Takes the move as it is, swaps left and right if the other leg leads, and melts it out of whatever he did before.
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
			else: _twin = before in ["perch", "trunk", "kick", "hop", "swoop"] and _rng.randf() < 0.5
		elif s not in IN_AIR: _twin = false
		if fixed >= 0 and s in IN_AIR: _twin = fixed % 2 == 1
		playing = key
		if (melt > 0.0 or twin != _twin) and _shown.size() == _bones.size():
			_old = _shown.duplicate(); _old_hips = _shown_hips
			_melt = 0.0; _melt_len = maxf(melt, 0.08 if twin != _twin else 0.0)
	if clip and _twin and _all: _mirror(1.0)
	_melt = minf(1.0, _melt + dt / _melt_len)
	var w := smoothstep(0.0, 1.0, _melt)
	_shown.resize(_bones.size())
	if w < 1.0:
		for i in _bones.size():
			var q := skel.get_bone_pose_rotation(_bones[i])
			_saved.append([_bones[i], q])
			_shown[i] = _old[i].slerp(q, w)
			skel.set_bone_pose_rotation(_bones[i], _shown[i])
		_shown_hips = _old_hips.lerp(skel.get_bone_pose_position(_id["body"]), w)
		skel.set_bone_pose_position(_id["body"], _shown_hips)
	else:
		for i in _bones.size(): _shown[i] = skel.get_bone_pose_rotation(_bones[i])
		_shown_hips = skel.get_bone_pose_position(_id["body"])


func pose(dt: float, clip: bool) -> void:
	if not ready(): return
	_choose(dt)
'''),
])
s=open(R+'/vary.gd',encoding='utf8').read()
i=s.index('	if s == "move" and absf(_swing)'); k=s.index('	var hand := 0.0\n'); s=s[:i]+s[k:]
def rep(o,n):
    global s
    assert s.count(o)==1,(s.count(o),o[:80]); s=s.replace(o,n)
rep('			for k: String in SLOTS: v[k] += _landing.get(k, Vector3.ZERO) * l\n','			for k: String in SLOTS: if s == "idle" or k in ["m", "c", "h"]: v[k] += _landing.get(k, Vector3.ZERO) * l * 0.7\n')
rep('	if s in CLIMBING or planted:\n','''	# coming to a stop: his weight runs on over his feet for a moment, then settles back
	_brake = lerpf(_brake, clampf(-hero.accel / 40.0, 0.0, 1.0) if s in ["idle", "move", "skid"] and not off else 0.0, 1.0 - exp(-dt * (14.0 if hero.accel < -8.0 else 5.0)))
	if clip and s in ["idle", "skid"]:
		v["b"].x += _brake * (13.0 if s == "skid" else 7.0); v["m"] += Vector3(0, -0.07, -0.05) * _brake
		v["c"].x -= _brake * 5.0; v["aR"].y += _brake * 14.0; v["aL"].y += _brake * 14.0
	# hills: into the slope going up, sitting back going down, soles flat on it
	var hill: Vector2 = hero.slope if clip and s in ["idle", "move", "skid"] and not off else Vector2.ZERO
	if hill.length() < 0.03: hill = Vector2.ZERO
	v["m"].y -= hill.length() * 0.13
	if s == "move": v["c"].x -= clampf(hill.y * 22.0, -14.0, 12.0); v["h"].x += clampf(hill.y * 22.0, -14.0, 12.0) * 0.8
	# the crouch on a spot: his own stance, lower and with the feet closer together
	var low: bool = clip and s in ["perch", "trunk"]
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
	if s in CLIMBING or planted:
''')
rep('''			_put("leg" + n, "shin" + n, "foot" + n, _p["foot" + n], 1.0, -1.0)
			_e["foot" + n] = Quaternion.IDENTITY
''','''			var to: Vector3 = _p["foot" + n]
			var mine := _to_body * to * _unit # in his own space, metres
			var move := Vector3(mine.x * (_narrow - 1.0), step[n] * 0.17, mine.z * (_narrow - 1.0)) + Vector3(side * 0.05 * step[n], hill.x * mine.x - hill.y * mine.z, 0)
			if clip and s in ["idle", "perch"]: # a foot that has to go somewhere is picked up, never dragged
				var far: float = 0.0 if _feet[n] == Vector3.INF or dt <= 0.0 else Vector2(mine.x - _feet[n].x, mine.z - _feet[n].z).length() / dt
				_hop_up[n] = lerpf(_hop_up[n], clampf((far - 0.35) * 0.045, 0.0, 0.10) if _melt < 1.0 and hero._land <= 0.0 else 0.0, 1.0 - exp(-dt * 22.0))
				move.y += _hop_up[n]
			else: _hop_up[n] = 0.0
			_feet[n] = mine
			if move.length() > 0.001 or shift.length() * _unit > 0.0005 or v["b"].length() > 0.05:
				_put("leg" + n, "shin" + n, "foot" + n, to + _to_body.inverse() * move / _unit, 1.0, -1.0)
			_e["foot" + n] = _to_body.inverse() * Quaternion.from_euler(Vector3(atan(hill.y), 0, atan(hill.x))) * _to_body if hill != Vector2.ZERO else Quaternion.IDENTITY
''')
open(R+'/vary.gd','w',encoding='utf8',newline='\n').write(s)
