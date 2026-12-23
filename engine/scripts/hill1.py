import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('rig.gd',[('var slope := Vector2.ZERO ','var swing := 0.0               # how fast the camera is being turned, radians a second: he leans and looks into it\nvar slope := Vector2.ZERO ')])
ed('player.gd',[
('func _go(s: int) -> void:\n','''var _ran_off := false          # in the air only because the ground dropped away under his feet
var _cam_was := 0.0

func _go(s: int) -> void:
	_ran_off = false
'''),
('		_peak = global_position.y\n		_go(S.AIR)\n\n\nfunc _step_up','		_peak = global_position.y\n		_go(S.AIR); _ran_off = true\n\n\nfunc _step_up'),
('	if state in [S.GROUND, S.ROLL] and is_on_floor() and get_floor_normal().y > 0.5:\n		var n := get_floor_normal(); var a','''	var n := Vector3.ZERO
	if state in [S.GROUND, S.ROLL] and is_on_floor(): n = get_floor_normal()
	elif _still_running(): n = _under
	if n.y > 0.45:
		var a'''),
('	rig.slope = rig.slope.lerp(rise.limit_length(0.8), 1.0 - exp(-dt * 9.0))\n','''	rig.slope = rig.slope.lerp(rise.limit_length(1.7), 1.0 - exp(-dt * 11.0))
	if dt > 0.0: rig.swing = lerpf(rig.swing, clampf(wrapf(cam.yaw - _cam_was, -PI, PI) / dt, -7.0, 7.0), 1.0 - exp(-dt * 12.0))
	_cam_was = cam.yaw
'''),
('func _turn_body(want: float, dt: float) -> void:\n','''var _under := Vector3.UP

## Over a bump or down a steep hill his feet leave the ground for a moment. That is still running, not falling.
func _still_running() -> bool:
	if not _ran_off or state != S.AIR or _t > 0.45 or _flip > 0.0: return false
	var hit := _ray(shown + Vector3.UP * 0.4, shown - Vector3.UP * 1.1)
	if hit.is_empty() or hit.normal.y < 0.45: return false
	_under = hit.normal
	return true


func _turn_body(want: float, dt: float) -> void:
'''),
('			if _flip > 0.0: rig.set_state("flip", 0.05)\n','			if _still_running() and sp > 0.7: rig.set_state("move", 0.10)\n			elif _flip > 0.0: rig.set_state("flip", 0.05)\n'),
('	rig.load_up = big\n','	rig.load_up = big; rig.fresh_leap()\n'),
('	if through and not air: rig.load_up = 0.0\n','	if through and not air: rig.load_up = 0.0; rig.fresh_leap()\n'),
])
ed('rig.gd',[('## True when the leap itself also shows','## A new leap starts here.\nfunc fresh_leap() -> void: pass\n\n\n## True when the leap itself also shows')])
ed('hero.gd',[
# --- running: springs, hills
('var _off := 0.0; var _in := 0.0','''var _bank_v := 0.0             # the lean is a spring: goes in, comes back a touch past upright, settles
var lean_in := 0.0             # -1 to 1: how far he leans into a turn, for his arms and shoulders
var _hill := Quaternion.IDENTITY # his whole body turned with a steep hill
var ground := Vector2.ZERO     # what is left of the slope for his feet
var pair := 0.0                # 1: this leap is with both legs together
var tuck := 0.5                # how far the knees come up on top of it
var arc_u := 0.0               # 0 taking off, 1 coming down
var _new_leap := false
var _off := 0.0; var _in := 0.0'''),
('	var bank := clampf(turn * 0.085, -0.26, 0.26) * clampf((speed - 3.0) / 6.0, 0.0, 1.0) if state == "move" else 0.0\n	_bank = lerpf(_bank, bank, 1.0 - exp(-dt * 7.0))\n	var into := Quaternion(Vector3.BACK, _bank)\n',
'''	var bank := clampf(turn * 0.075 + swing * 0.045, -0.40, 0.40) * clampf((speed - 3.0) / 6.0, 0.0, 1.0) if state == "move" else 0.0
	for k in 2:
		_bank_v += ((bank - _bank) * 120.0 - _bank_v * 13.0) * minf(dt, 0.05) * 0.5
		_bank += _bank_v * minf(dt, 0.05) * 0.5
	lean_in = clampf(_bank / 0.36, -1.1, 1.1)
	var into := _hill * Quaternion(Vector3.BACK, _bank)
	into = into.normalized()
'''),
('	_model.position = into * (hip +','	_model.position = Vector3.DOWN * _sunk() + into * (hip +'),
('## Tips the whole body onto the wall','''## A steep hill turns his whole body with it, the way a wall does, and only what is left goes to his feet.
func _face_hill(dt: float) -> void:
	var goal := Quaternion.IDENTITY
	var normal := Vector3(-slope.x, 1.0, slope.y).normalized()
	if state in ["move", "idle", "skid"] and slope.length() > 0.05:
		var much := smoothstep(0.20, 1.10, slope.length()) * (0.62 if state == "move" else 0.25)
		goal = Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, normal), much)
	_hill = _hill.slerp(goal, 1.0 - exp(-dt * 13.0))
	var rest := _hill.inverse() * normal
	ground = Vector2(-rest.x, rest.z) / maxf(rest.y, 0.3) if state in ["move", "idle", "skid"] else Vector2.ZERO


## On a slope the round bottom of what carries him touches beside him, so he stands higher than the ground right below.
func _sunk() -> float:
	return 0.32 * (sqrt(1.0 + slope.length_squared()) - 1.0) if state in ["move", "idle", "skid"] else 0.0


## Tips the whole body onto the wall'''),
('	vary.source(dt, state + ":" + clip,','	_face_hill(dt)\n	vary.source(dt, state + ":" + clip,'),
# --- the long E
('func _fly_pose(dt: float, fresh: bool) -> void:\n	if state == "leap": _held_for = clampf(load_up, 0.0, 1.0)\n	elif','''func _fly_pose(dt: float, fresh: bool) -> void:
	if _new_leap and state == "leap": # both legs when he goes for height: a long E, or a short one that has to go steeply up
		_new_leap = false
		var steep := rad_to_deg(atan2(vy, maxf(Vector2(world_vel.x, world_vel.z).length(), 4.0)))
		pair = maxf(smoothstep(0.10, 0.45, load_up), smoothstep(49.0, 56.0, steep))
		tuck = vary._rng.randf()
	elif fresh and state != "leap": pair = 0.0
	if state == "leap": _held_for = pair
	elif'''),
('	var to := _held_for * (1.0 - 0.8 * smoothstep(9.0, 30.0, -vy))\n','	var to := _held_for * (1.0 - 0.8 * smoothstep(9.0, 30.0, -vy) * (1.0 if pair <= 0.0 else 0.0))\n'),
('	if _open > 0.985 and down <= 0.0: return\n','	if _open > 0.985 and down <= 0.0 and pair <= 0.0: return\n'),
('	for b in bones: jump.append(skel.get_bone_pose_rotation(b))\n	var hips','	if pair > 0.0: _clips.seek(0.105, true) # straight, not open\n	for b in bones: jump.append(skel.get_bone_pose_rotation(b))\n	var hips'),
('	_clips.play("movement/run1", 0.0); _clips.seek(lerpf(0.004 + 0.205 * u, 0.236, down), true)\n','''	arc_u = maxf(u, down)
	_clips.play("movement/run1", 0.0); _clips.seek(lerpf(0.004 + 0.205 * u, 0.236, down), true)
	if pair > 0.0: # the arms stay back, as in the run
		for i in bones.size(): if vary.is_arm(bones[i]): jump[i] = skel.get_bone_pose_rotation(bones[i])
'''),
('	if down * _held_for > 0.01: # after a big jump','	if down * _held_for > 0.01 and pair <= 0.0: # after a big jump'),
('func whole_arc() -> bool: return _clips != null\n','func whole_arc() -> bool: return _clips != null\n\n\nfunc fresh_leap() -> void: _new_leap = true\n'),
('			var down := 1.0 - smoothstep(0.03, 0.26, near)\n','''			if pair > 0.0: goal = goal.slerp(Quaternion(Vector3.RIGHT, deg_to_rad(lerpf(-20.0, -32.0, arc_u * 2.0) if arc_u < 0.5 else lerpf(-32.0, -6.0, arc_u * 2.0 - 1.0))), pair)
			var down := 1.0 - smoothstep(0.03, 0.26, near)
'''),
])
ed('vary.gd',[
('const IDLE := [','''## The long E, both legs together: the same on both sides, so it always stays one straight line.
const BOTH := [
	{"aR": Vector3(0, 6, 0), "aL": Vector3(0, 6, 0)},
	{"aR": Vector3(-10, -6, 0), "aL": Vector3(-10, -6, 0), "c": Vector3(-5, 0, 0)},
	{"aR": Vector3(8, 18, 0), "aL": Vector3(8, 18, 0), "c": Vector3(4, 0, 0)},
	{"aR": Vector3(-4, 10, 12), "aL": Vector3(-4, 10, 12), "h": Vector3(6, 0, 0)}]
const IDLE := ['''),
('		var got := _pick(TREE if tree else move[0], "tree" if tree else s, 0 if tree else','		var two: bool = s in ["leap", "fall", "dive"] and hero.pair > 0.5\n		if two: tree = true\n		var got := _pick(BOTH if two else (TREE if tree else move[0]), "both" if two else ("tree" if tree else s), 0 if tree else'),
('Vector2(1.1, 2.6), true, 0.55]','Vector2(1.1, 2.6), true, 0.85]'),
('	var hill: Vector2 = hero.slope if clip','	var hill: Vector2 = hero.ground if clip'),
('	if s == "move": v["c"].x -= clampf(hill.y * 22.0, -14.0, 12.0); v["h"].x += clampf(hill.y * 22.0, -14.0, 12.0) * 0.8\n','''	if s == "move":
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
'''),
('var _legs := {}\n','var _legs := {}\nvar _lead := 0.0\n'),
('func _is_arm(b: int)','func is_arm(b: int) -> bool:\n	if _slow.is_empty(): for i in _bones: _slow[i] = _is_arm(i)\n	return _slow.get(b, false)\n\n\nfunc _is_arm(b: int)'),
('## Legs belong together in the air:','''## The long E: both feet side by side. Stretched out behind him taking off, knees up over the top, reaching ahead to land.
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


## Legs belong together in the air:'''),
('func _tidy(s: String) -> void:\n','func _tidy(s: String) -> void:\n	if s in ["leap", "fall", "dive"] and hero.pair > 0.02: _both_legs()\n'),
])
ed('posefilm.gd',[
('			h.vy = 30.0 + 20.0 * h.load_up; var top := h.vy\n','			h.vy = 30.0 + 20.0 * h.load_up; var top := h.vy; h.world_vel = Vector3(0, h.vy, -32); h.fresh_leap()\n'),
('		"turnrun": h.turn = [0.0, 1.0, 2.0, 3.0, 4.0, 0.0, -1.0, -2.0, -3.0, -4.0][i];','		"turnrun": h.turn = [0.0, 1.0, 2.0, 3.0, 4.0, 0.0, -1.0, -2.0, -3.0, -4.0][i]; h.swing = h.turn * 0.8;'),
('h.near = 9.0; h.push = -1.0;','h.near = 9.0; h.swing = 0.0; h.push = -1.0;'),
('		"hill": h.slope = Vector2(0, [0.0, 0.2, 0.4, 0.6, 0.8, 0.0, -0.2, -0.4, -0.6, -0.8][i])','		"hill": h.slope = Vector2(0, [0.0, 0.3, 0.7, 1.1, 1.5, 0.0, -0.3, -0.7, -1.1, -1.5][i])'),
])
