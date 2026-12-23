import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
s=open(R+'/poses.gd',encoding='utf8').read().replace('\r\n','\n')
def cut(a,b,new):
    global s
    i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
cut('## Two looks','const Chain','''## Two looks that none of his clips has: standing at ease, and the flight after the clone's throw.
## Standing is the idle of the Universal Animation Library by Quaternius (CC0), put on his body by engine/bakeidle.py.
## Both keep the hands of his own stance. With straight fingers he looks like a doll.
''')
cut('const EASE :=','## The throw, by how','const CLOSER := Vector2(0.82, 0.78) # his feet stand a little closer together than in the recording: sideways, front to back\n')
cut('var _ease: Array[Quaternion]','var _spot','var _idle := []                # the standing clip: the rotation of every bone, picture by picture\nvar _sway: Array[Vector3] = []\nvar _length := 2.5\nvar _clock := 0.0\nstatic var _ready_made := {}   # the same for everybody with this body\n')
cut('	_ease = made(EASE)\n','	skel.reset_bone_poses()\n\n\n## Turns','''	_load_idle()
	for i in _bones.size(): skel.set_bone_pose_rotation(_bones[i], _idle[0][i])
	for b: int in _movers: skel.set_bone_pose_position(b, _movers[b][1])
	var middle := skel.get_bone_global_pose(h._hips).origin
	var high := -INF
	for n: String in _leg:
		var at := skel.get_bone_global_pose(_leg[n][2]).origin
		high = maxf(high, at.y); _spot[n] = middle + (at - middle) * Vector3(CLOSER.x, 1, CLOSER.y)
	for n: String in _leg: _spot[n].y = high + 0.012; _reach(n, _spot[n]) # knees never quite straight
	_floor = _ground()
''')
s=s.replace('## Turns a list of angles into the rotation of every bone.\n','''func _load_idle() -> void:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/idle.json"))
	_length = file.length
	for v: Array in file.hips: _sway.append(Vector3(v[0], v[1], v[2]) * (hero.THIGH + hero.SHIN))
	if not _ready_made.has(hero.code):
		var all := []
		for f: Dictionary in file.frames:
			var d := {}
			for k: String in f: d[k] = Quaternion(f[k][0], f[k][1], f[k][2], f[k][3])
			d["spine"] = d["mid"]
			all.append(_locals(d))
		_ready_made[hero.code] = all
	_idle = _ready_made[hero.code]


## Turns a list of angles into the rotation of every bone.
''')
cut('	g["mid"] = ','	return out\n\n\n## How high','''	g["mid"] = (g["spine"] as Quaternion).slerp(g["chest"], 0.5)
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
''')
cut('## Out of the wide stance and up','## Bends a leg so','''## Out of the wide stance and up. His weight goes over one leg, the other heel comes off the ground and steps in, then the same
## with the other foot, and he is standing. u: 0 the wide stance, 1 standing.
func stand(dt: float, u: float) -> void:
	_clock = fmod(_clock + dt * 0.85, _length)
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
	var above := skel.get_bone_global_pose(skel.get_bone_parent(hero._hips)).basis
	skel.set_bone_pose_position(hero._hips, skel.get_bone_pose_position(hero._hips) + above.inverse() * move)
	for n: String in _leg:
		var tip := 0.0
		if u < 1.0: tip = 0.52 * sin(PI * smoothstep(0.0, 0.55, go[n])) - 0.12 * sin(PI * smoothstep(0.55, 1.0, go[n]))
		_reach(n, ends[n], tip)


''')
s=s.replace('The foot keeps its direction.\nfunc _reach(n: String, to: Vector3) -> void:','The foot keeps its direction; tip lifts its heel.\nfunc _reach(n: String, to: Vector3, tip := 0.0) -> void:')
s=s.replace('(nk.inverse() * qf).normalized()','(nk.inverse() * Quaternion(Vector3.RIGHT, tip) * qf).normalized()')
for w in ('EASE','LIVELY','_ease'): assert w not in s,w
open(R+'/poses.gd','w',encoding='utf8',newline='\n').write(s)
ed('hero.gd',[('	if clip == "nut0": rate = lerpf(1.0, 0.62, calm)\n',''),('poses.stand(calm)','poses.stand(dt, calm)'),('calm + dt / 1.25','calm + dt / 1.15')])
ed('standfilm.gd',[
('rows[0].size() < 7 and t > [1.8, 2.4, 2.75, 3.1, 3.5, 5.0, 7.5][rows[0].size()]','rows[0].size() < 10 and t > [1.8, 2.35, 2.5, 2.65, 2.8, 2.95, 3.1, 3.3, 3.6, 6.0][rows[0].size()]'),
('await big(to + r * 3.4 + Vector3.UP * 0.2, to)','await big(to - r * 3.4 + Vector3.UP * 0.2, to)'),
('for i in 400:','for i in 6000:'),
])
