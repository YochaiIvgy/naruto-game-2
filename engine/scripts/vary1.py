import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('hero.gd',[
('const Loose := preload("res://scripts/loose.gd")\nvar loose: Loose\n','const Loose := preload("res://scripts/loose.gd")\nvar loose: Loose\nconst Vary := preload("res://scripts/vary.gd")\nvar vary: Vary\n'),
('	loose = Loose.new(skel, _bone("Head"), _bone("neck"), _bone("Hips"))\n','	loose = Loose.new(skel, _bone("Head"), _bone("neck"), _bone("Hips"))\n	vary = Vary.new(self)\n'),
('func animate(dt: float) -> void:\n	loose.begin()\n','func land(strength: float) -> void:\n	super.land(strength)\n	vary.landed(strength)\n\n\nfunc animate(dt: float) -> void:\n	loose.begin()\n	vary.undo()\n'),
('	_animate_body(dt)\n	loose.step(dt)\n','	if not _animate_body(dt): vary.pose(dt, false)\n	loose.step(dt)\n'),
('func _animate_body(dt: float) -> void:\n','## True when one of his own clips is playing, which gets its differences right there.\nfunc _animate_body(dt: float) -> bool:\n'),
('			_play_motion(clip, dt)\n			return\n','			_play_motion(clip, dt)\n			return true\n'),
('		skel.set_bone_pose_position(_hips, Vector3(-p.x, p.y, -p.z + 2.225))\n','		skel.set_bone_pose_position(_hips, Vector3(-p.x, p.y, -p.z + 2.225))\n	return false\n'),
('	_clips.advance(dt * rate)\n','	_clips.advance(dt * rate)\n	vary.pose(dt, true)\n'),
])
ed('rig.gd',[
('var _spring := {}  ','var mirror := false            # left and right swapped, chosen anew for each move\nvar look := Vector2.ZERO       # where he looks compared to where his body points: to the left, up (degrees)\nvar wall_gap := 0.42\nvar step_u := -1.0             # 0..1 while he steps round on the spot\nvar step_dir := 1.0            # +1 = to the left\nvar _dice := RandomNumberGenerator.new()\nconst SWAPS := ["leap", "hop", "swoop", "jump", "fall", "dive", "vault", "perch", "skid", "cling"]\nvar _spring := {}  '),
('	if s == state: return\n	_snapshot()\n','	if s == state: return\n	_snapshot()\n	if s in SWAPS and (state not in SWAPS or state in ["perch", "skid", "cling"]): mirror = _dice.randf() < 0.5\n'),
('	var p := _pose()\n	# landing','	var p := _pose()\n	if mirror and state in SWAPS: p = _swapped(p)\n	if step_u >= 0.0 and state == "perch": _step_round(p)\n	# landing'),
('func _both(p: Dictionary','''func _swapped(p: Dictionary) -> Dictionary:
	var out := {}
	for k: String in p:
		var to := k
		if not k.begins_with("_") and k[-1] in ["R", "L"]: to = k.left(-1) + ("L" if k[-1] == "R" else "R")
		if p[k] is Vector3: out[to] = Vector3(p[k].x, -p[k].y, -p[k].z)
		else: out[to] = -p[k] if k in ["_yaw", "_roll"] else p[k]
	return out


## Turning in the crouch: the foot on the inside goes first, the other one follows, the arms keep the balance.
func _step_round(p: Dictionary) -> void:
	var a := sin(PI * clampf(step_u / 0.56, 0.0, 1.0))
	var b := sin(PI * clampf((step_u - 0.44) / 0.56, 0.0, 1.0))
	var one := "L" if step_dir > 0.0 else "R"
	var two := "R" if step_dir > 0.0 else "L"
	var all := sin(PI * clampf(step_u, 0.0, 1.0))
	for n: String in ["R", "L"]: # up a little, so there is room to step
		p["leg" + n] *= Vector3(1.0 - 0.16 * all, 1, 1); p["shin" + n] *= Vector3(1.0 - 0.16 * all, 1, 1)
	for d: Array in [[one, a], [two, b]]:
		var out := 1.0 if d[0] == "R" else -1.0
		p["leg" + d[0]] += Vector3(17 * d[1], 0, out * 13 * d[1]); p["shin" + d[0]] += Vector3(-24 * d[1], 0, 0); p["foot" + d[0]] += Vector3(-14 * d[1], 0, 0)
	p["hips"] += Vector3(0, 0, step_dir * (b - a) * 5.0)
	p["spine"] += Vector3(5 * all, step_dir * 9.0 * all, 0)
	p["chest"] += Vector3(5 * all, step_dir * 8.0 * all, 0)
	p["armR"] = p["armR"].lerp(Vector3(12, 0, 50), all * 0.75); p["armL"] = p["armL"].lerp(Vector3(12, 0, -50), all * 0.75)


func _both(p: Dictionary'''),
])
ed('player.gd',[
('	rig.global_position = shown\n	rig.rotation = Vector3(0, facing, 0)\n','	_turn_body(want, dt)\n	rig.global_position = shown\n	rig.rotation = Vector3(0, facing + _lag, 0)\n'),
('# ------------------------------------------------------------ drawing\n','''# ------------------------------------------------------------ drawing
var _lag := 0.0       # how far his body still is behind the way he is facing. Only for show.
var _step := -1.0
var _step_from := 0.0
var _step_by := 0.0
var _step_wait := 0.0
var _step_two := false

## Waiting on a spot he follows the camera like a person: eyes and head first, then the shoulders, and when that is
## not enough he steps round on his feet. Everywhere else the body goes where he is going.
func _turn_body(want: float, dt: float) -> void:
	var crouched: bool = state == S.PERCH and _perch[1] != World.P.TRUNK and _t > 0.10 and not _through
	if crouched:
		var body := _step_from
		if _step_wait < 0.0: body = facing + _lag; _step_from = body; _step_wait = 0.0
		var rest := wrapf(want - body, -PI, PI)
		if _step >= 0.0:
			_step_by += wrapf(want - _step_from - _step_by, -PI, PI) # he goes on to wherever the camera is by now
			_step += dt / lerpf(0.26, 0.44, clampf(absf(_step_by) / PI, 0.0, 1.0))
			body = _step_from + _step_by * smoothstep(0.0, 1.0, _step)
			if _step > 0.5 and not _step_two: _step_two = true; sound.play("step", randf_range(1.1, 1.3), -13.0)
			if _step >= 1.0: _step = -1.0; _step_from = body; _step_wait = 0.0
		else:
			_step_wait = _step_wait + dt if absf(rest) > 0.30 else 0.0
			if absf(rest) > 0.95 or _step_wait > 1.1:
				_step = 0.0; _step_two = false; _step_from = body; _step_by = rest
				sound.play("step", randf_range(1.0, 1.2), -12.0)
		_lag = wrapf(body - facing, -PI, PI)
		rig.step_dir = signf(_step_by)
	else:
		_step = -1.0; _step_wait = -1.0
		_lag *= exp(-dt * 24.0)
	rig.step_u = _step
	var to := Vector2(rad_to_deg(wrapf(cam.yaw - facing - _lag, -PI, PI)), rad_to_deg(cam.pitch + 0.16))
	if target and target[0].distance_to(shown) > 2.0: # the spot he would go to next
		var d: Vector3 = target[0] - shown - Vector3.UP * 1.3
		to = Vector2(rad_to_deg(wrapf(atan2(-d.x, -d.z) - facing - _lag, -PI, PI)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))
	if absf(to.x) > 115.0: to = Vector2.ZERO # behind him: he does not twist his neck off
	rig.look = Vector2(clampf(to.x, -72.0, 72.0), clampf(to.y, -30.0, 38.0))


'''),
])
