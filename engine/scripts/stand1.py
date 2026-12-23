import sys
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
s,cr=rd('poses.gd')
def sub(o,n,c=1):
    global s
    assert s.count(o)==c,(s.count(o),o[:90]); s=s.replace(o,n)
i=s.index('func _load_idle() -> void:'); j=s.index('## Turns a list of angles',i)
s=s[:i]+'''func _load_idle() -> void:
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


'''+s[j:]
i=s.index('const CLOSER'); s=s[:i]+'const CLOSER := Vector2(0.92, 1.0) # his feet stand a little closer together than under the long coat: sideways, front to back\n'+s[s.index('\n',i)+1:]
i=s.index('## Standing is the idle'); s=s[:i]+'## Standing is copied bone by bone from a character who simply stands there (scripts/bakestand.gd).\n'+s[s.index('\n',i)+1:]
sub('_clock + dt * 0.85','_clock + dt')
sub('var _finger: Array[bool] = []\n','var _finger: Array[bool] = []\nvar upright := false           # some characters simply stand there already: they keep what they have\n')
sub('	for q in sum: _mean.append(q.normalized())\n','	for q in sum: _mean.append(q.normalized())\n	for i in _bones.size(): skel.set_bone_pose_rotation(_bones[i], _mean[i])\n	for b: int in _movers: skel.set_bone_pose_position(b, _movers[b][0])\n	upright = (skel.get_bone_global_pose(h._hips).origin.y - _low(h)) > skel.get_bone_global_rest(h._hips).origin.y * 0.90\n')
sub('func _load_idle() -> void:','''static func _low(h: Node3D) -> float: return minf(h.skel.get_bone_global_pose(h._bone("RightFoot")).origin.y, h.skel.get_bone_global_pose(h._bone("LeftFoot")).origin.y) - 0.105


func _load_idle() -> void:''')
wr('poses.gd',s,cr)
s,cr=rd('hero.gd')
sub('	if poses and calm > 0.0: poses.stand(dt, calm)\n','	if poses and calm > 0.0 and not poses.upright: poses.stand(dt, calm)\n')
wr('hero.gd',s,cr)
s,cr=rd('afterstand.gd')
sub('keys(keys_on); await ticks(70)','keys(keys_on); await ticks(34)'); sub('for f in 60:','for f in 40:'); sub('low[30]','low[20]'); sub('hips[30]','hips[20]'); sub('legs[30]','legs[20]')
wr('afterstand.gd',s,cr); open('afterstand.gd','w',encoding='utf8',newline='\n').write(s)
