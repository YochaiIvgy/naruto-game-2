import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('rig.gd',[('var zip := 0.0 ','var load_up := 0.0             # how long E was held for this leap: 0 a tap, 1 fully loaded\nvar zip := 0.0 ')])
ed('player.gd',[
('	rig.leap_style = 0 # no twisting or flipping on the way\n','	rig.leap_style = 0 # no twisting or flipping on the way\n	rig.load_up = big\n'),
('	if through: sound.play("snap", 0.95 + 0.05 * mini(chain, 5), -9.0)\n','	if through and not air: rig.load_up = 0.0\n	if through: sound.play("snap", 0.95 + 0.05 * mini(chain, 5), -9.0)\n'),
('	rig.world_vel = velocity if state != S.VAULT else _after\n','	rig.world_vel = velocity if state != S.VAULT else _after\n	if state == S.HOP and _arc > 0.0: # the end of an arc: he points where he is really heading, and tucks right before he lands\n		rig.hop_len = minf(rig.hop_len, 0.26); rig.hop_tilt = clampf(velocity.normalized().y * 40.0, -40.0, 30.0)\n'),
])
ed('hero.gd',[
('var _air_t := 0.1\n','''var _air_t := 0.1
var _v0 := 15.0                # how fast he went up when this flight began
var _held_for := 1.0           # 0 = the tree jump: leaning into it, arms back, one long stride. 1 = the open jump
var _open := 1.0
'''),
('''## How long one move melts into the next.''','''## Every angle of an arc has its own look. A tapped E is the run carried through the air: pushes off in full stride, gathers
## the legs over the top, reaches ahead coming down. The longer E was held the more it opens up into the jump, and coming
## down fast he always dives with his arms back.
func _fly_pose(dt: float, fresh: bool) -> void:
	if state == "leap": _held_for = clampf(load_up, 0.0, 1.0)
	elif state in ["jump", "flip", "vault"] or fresh: _held_for = 1.0
	if fresh or _was_state != "leap" and state == "leap": _v0 = maxf(vy, 12.0)
	var to := _held_for * (1.0 - 0.8 * smoothstep(9.0, 30.0, -vy))
	_open = to if fresh else lerpf(_open, to, 1.0 - exp(-dt * 9.0))
	if _open > 0.985: return
	var bones: Array[int] = vary._bones
	var jump: Array[Quaternion] = []
	for b in bones: jump.append(skel.get_bone_pose_rotation(b))
	var hips := skel.get_bone_pose_position(_hips)
	var u := smoothstep(0.0, 1.0, clampf((_v0 - vy) / (2.0 * _v0), 0.0, 1.0))
	_clips.play("movement/run1", 0.0); _clips.seek(0.004 + 0.205 * u, true)
	for i in bones.size(): skel.set_bone_pose_rotation(bones[i], skel.get_bone_pose_rotation(bones[i]).slerp(jump[i], _open))
	skel.set_bone_pose_position(_hips, skel.get_bone_pose_position(_hips).lerp(hips, _open))
	_clips.play("movement/jmp0", 0.0)


## How long one move melts into the next.'''),
('	if state in IN_AIR and _was_state not in IN_AIR: _air_t = 0.07\n','	var fresh: bool = state in IN_AIR and _was_state not in IN_AIR\n	if fresh: _air_t = 0.07\n'),
('	_was_state = state\n	if clip != _last_clip:\n','	if clip != _last_clip:\n'),
('	vary.source(dt, state + ":" + clip,','	if clip == "jmp0": _fly_pose(dt, fresh)\n	_was_state = state\n	vary.source(dt, state + ":" + clip,'),
('		"leap", "dive": goal = Quaternion(Vector3.RIGHT, deg_to_rad(clampf(-15.0 - vy * 0.45, -30.0, -8.0)))\n','''		"leap", "dive", "fall", "jump":
			var path := rad_to_deg(atan2(vy, maxf(Vector2(world_vel.x, world_vel.z).length(), 6.0)))
			var open := clampf(-15.0 - vy * 0.45, -30.0, -8.0) if state in ["leap", "dive"] else 0.0
			goal = Quaternion(Vector3.RIGHT, deg_to_rad(lerpf(clampf(path * 0.55, -30.0, 26.0), open, _open))) # along the curve: up, over, down
'''),
])
ed('vary.gd',[
('const IDLE := [','''## The tree jump: his run carried through the air. Small things only: a wider arm, a higher knee, a longer back leg.
const TREE := [
	{"aR": Vector3(8, 12, 4), "aL": Vector3(-4, 4, 0)},
	{"aR": Vector3(-8, -5, 0), "aL": Vector3(-8, -5, 0), "h": Vector3(4, 0, 0)},
	{"lL": Vector3(12, 0, 10), "aL": Vector3(4, 10, 0)},
	{"lR": Vector3(-10, 0, -8), "c": Vector3(4, 0, 0)},
	{"aR": Vector3(4, 16, 0), "aL": Vector3(4, 16, 0), "lL": Vector3(-6, 3, 8)},
	{"c": Vector3(-6, 0, 0), "h": Vector3(7, 0, 0), "lL": Vector3(8, 0, 22), "lR": Vector3(6, 0, 14)}]
const IDLE := ['''),
('		var got := _pick(move[0], s, int(hero.mirror) if s == "perch" else -1)\n','		var tree: bool = s in ["leap", "fall", "dive"] and hero._open < 0.5\n		var got := _pick(TREE if tree else move[0], "tree" if tree else s, 0 if tree else int(hero.mirror) if s == "perch" else -1)\n'),
('			else: _twin = before in ["perch", "trunk", "kick", "hop", "swoop"] and _rng.randf() < 0.5\n','			elif before in ["perch", "trunk", "kick", "hop", "swoop"]: _led = not _led; _twin = _led # left, right, left, from tree to tree\n			else: _twin = false\n'),
('var _twin := false\n','var _twin := false; var _led := false\n'),
])
ed('posefilm.gd',[
('		"leap":\n','''		"tap", "half", "held":
			h.load_up = {"tap": 0.0, "half": 0.5, "held": 1.0}[what]; h.vary._led = false
			h.set_state("perch", 0.05)
			for k in 6: h.animate(D)
			h.vy = 30.0 + 20.0 * h.load_up; var top := h.vy
			for k in int(i * (2.0 * top / 42.0) / 9.0 * 60.0) + 3:
				h.vy -= 42.0 * D; h.world_vel = Vector3(0, h.vy, -32); h.set_state("leap" if h.vy > -18.0 else "fall" if h.vy > -24.0 else "dive", 0.05); h.animate(D); if each: each.call(h)
		"leap":
'''),
('["jump", "leap", "zip", "touch"]','["tap", "half", "held", "jump", "zip"]'),
('["jump", "leap", "zip", "stop", "stance"]','["tap", "half", "held", "jump", "zip", "stop", "stance"]'),
])
