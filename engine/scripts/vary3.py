import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('vary.gd',[
('{"m": Vector3(0, -0.22, 0), "c": Vector3(-28, 0, 0), "h": Vector3(22, 0, 0), "aL": Vector3(-40, 22, -10), "hand": Vector3.ONE}','{"m": Vector3(0, -0.09, 0), "c": Vector3(-13, 0, 0), "h": Vector3(16, 0, 0), "aL": Vector3(-34, 24, -10), "hand": Vector3.ONE}'),
('"idle": [IDLE, 1.0,','"idle": [IDLE, 1.4,'),
('var _tilt := Quaternion.IDENTITY\n','''var _tilt := Quaternion.IDENTITY
# the other foot first: a whole jump and its landing with left and right swapped
const PAIRS := {"body": "pelvis", "waist": "spine", "chest": "spine1", "neck": "neck", "head": "head", "clavR": "r clavicle", "clavL": "l clavicle"}
var _twin := false; var _twin_much := 0.0
var _all := {}                  # every part that is swapped -> bone
var _rest := {}
'''),
('''	for k: String in _id: # the nearest''','''	if h._clips:
		for k: String in PAIRS:
			var i := skel.find_bone(h.code + "00t0 " + PAIRS[k])
			if i >= 0: _all[k] = i
		for k: String in _id: _all[k] = _id[k]
		if _all.size() < PARTS.size() + 4: _all = {}
		for k: String in _all: _rest[k] = skel.get_bone_global_rest(_all[k]).basis.orthonormalized().get_rotation_quaternion()
	for k: String in _id: # the nearest'''),
('		if s == "wallrun": _touching =','''		if s == "jump" or (s == "fall" and _was in ["idle", "move"]): _twin = _rng.randf() < 0.5 and not off
		elif s not in ["fall", "idle", "move"]: _twin = false
		if s == "wallrun": _touching ='''),
('	_swing = lerpf(','''	if s in ["idle", "move"] and hero._land < 0.35: _twin = false
	_twin_much = move_toward(_twin_much, 1.0 if _twin else 0.0, dt / 0.11)
	_swing = lerpf('''),
('	for k: String in _id: skel.set_bone_pose_rotation(_id[k], _saved[_id.keys().find(k)])\n','	for d: Array in _saved: skel.set_bone_pose_rotation(d[0], d[1])\n'),
('''func pose(dt: float, clip: bool) -> void:
''','''## Turns the pose into its mirror image, or part of the way there.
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


func pose(dt: float, clip: bool) -> void:
'''),
('''	var above := {}
	_saved = []
''','''	var above := {}
	_saved = []
	_hips_at = skel.get_bone_pose_position(_id["body"])
	if clip and _twin_much > 0.0 and _all: _mirror(smoothstep(0.0, 1.0, _twin_much))
'''),
('		_saved.append(skel.get_bone_pose_rotation(_id[k]))\n	_hips_at = skel.get_bone_pose_position(_id["body"])\n','		_saved.append([_id[k], skel.get_bone_pose_rotation(_id[k])])\n	_saved.reverse() # undone last to first, so the oldest one counts\n	var hips_now := skel.get_bone_pose_position(_id["body"])\n'),
('_hips_at + above["body"].inverse() * shift','hips_now + above["body"].inverse() * shift'),
('''			_put("arm" + n, "fore" + n, "hand" + n, into * Vector3(0.20 if n == "R" else -0.20, 0.10, -0.38), hand, 1.0)''','''			var up := _dir(Vector3.UP)
			var sole: float = minf(_p["footR"].dot(up), _p["footL"].dot(up)) - 0.105 / _unit # the ground is under his feet
			var spot: Vector3 = into * Vector3(0.22 if n == "R" else -0.22, 0.0, -0.36)
			_put("arm" + n, "fore" + n, "hand" + n, spot + up * (sole + 0.15 / _unit - spot.dot(up)), hand, 1.0)'''),
])
s=open(R+'/varyfilm.gd',encoding='utf8').read()
s=s.replace('		if what == "wallrun": h.vary._touching','		if what in ["jump", "fall"]: h.vary._twin = i % 2 == 1; h.vary._rng.seed = 5 + i\n		if what == "wallrun": h.vary._touching')
s=s.replace('		else: for k in int(time * 60.0): h.animate(1.0 / 60.0)\n','''		else:
			for k in int(time * 60.0):
				h.animate(1.0 / 60.0)
				if what in ["jump", "fall"]: h.vary._twin = i % 2 == 1
		if what == "wallrun" and not side_view: print("hand to wall %.2f m, touching %s" % [0.42 - h.to_local(h.socket("handR")).x, h.vary._touching])
		if what == "land" and not side_view: print("landing: lowest hand %.2f, feet %.2f %.2f" % [minf(h.to_local(h.socket("handR")).y, h.to_local(h.socket("handL")).y), h.to_local(h.socket("footR")).y, h.to_local(h.socket("footL")).y])
''')
open(R+'/varyfilm.gd','w',encoding='utf8').write(s)
