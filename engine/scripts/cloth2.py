import sys,shutil
R=sys.argv[1]; shutil.copy('clothmat.gdshader',R+'/../shaders/cloth.gdshader')
p=R+'/cloth.gd'; s=open(p,encoding='utf8').read()
def sub(o,n):
    global s
    assert s.count(o)==1,(s.count(o),o[:80]); s=s.replace(o,n)
sub('var _flow := Vector3.ZERO\n','var _flow := Vector3.ZERO\nvar _pull := Vector3.ZERO     # the cloth has weight: it swings past and settles\nvar _hero: Node3D\nvar _limbs := []\nvar _bent := Vector4.ZERO\n')
sub('func _init(hero: Node3D) -> void:\n','''func _init(hero: Node3D) -> void:
	_hero = hero
	for n: String in ["RightArm RightForeArm", "LeftArm LeftForeArm", "RightUpLeg RightLeg", "LeftUpLeg LeftLeg"]:
		var a: int = hero._bone(n.split(" ")[0]); var b: int = hero._bone(n.split(" ")[1])
		_limbs.append([a, b, hero.skel.get_bone_global_rest(a).basis.orthonormalized().get_rotation_quaternion().inverse() * hero.skel.get_bone_global_rest(b).basis.orthonormalized().get_rotation_quaternion()])
''')
sub('_made[key] = [_weave(mi, s, m, hero.skel), _dye(m)]','_made[key] = [_weave(mi, s, m, hero.skel), _dye(m, hero)]')
sub('func _dye(m: BaseMaterial3D) -> ShaderMaterial:\n','func _dye(m: BaseMaterial3D, hero: Node3D) -> ShaderMaterial:\n')
sub('	return out\n\n\n## The same body','	var joints := PackedVector3Array()\n	for l: Array in _limbs: joints.append(hero.skel.get_bone_global_rest(l[1]).origin)\n	out.set_shader_parameter("joints", joints)\n	return out\n\n\n## The same body')
sub('	_flow = _flow.lerp(to, 1.0 - exp(-dt * 12.0))\n','''	var left := minf(dt, 0.05)
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0); left -= h
		_pull += ((to - _flow) * 210.0 - _pull * 13.0) * h; _flow += _pull * h
	var bent := Vector4.ZERO
	for i in 4:
		var l: Array = _limbs[i]; var straight: Quaternion = l[2]
		var now := skel.get_bone_global_pose(l[0]).basis.orthonormalized().get_rotation_quaternion().inverse() * skel.get_bone_global_pose(l[1]).basis.orthonormalized().get_rotation_quaternion()
		bent[i] = smoothstep(0.25, 1.9, now.angle_to(straight))
	_bent = _bent.lerp(bent, 1.0 - exp(-dt * 22.0))
''')
sub('mi.set_instance_shader_parameter("life", _life)','mi.set_instance_shader_parameter("life", _life); mi.set_instance_shader_parameter("bent", _bent)')
open(p,'w',encoding='utf8',newline='\n').write(s)
p=R+'/poses.gd'; s=open(p,'rb').read().decode('utf8').replace('\r\n','\n')
sub('		high = maxf(high, at.y); _spot[n]','''		var top := skel.get_bone_global_pose(_leg[n][0]).origin; var knee := skel.get_bone_global_pose(_leg[n][1]).origin
		var long := (top.distance_to(knee) + knee.distance_to(at)) * 0.990 # legs as good as straight, never locked
		var there: Vector3 = middle + (at - middle) * Vector3(CLOSER.x, 1, CLOSER.y)
		high = maxf(high, top.y - sqrt(long * long - ((there - top) * Vector3(1, 0, 1)).length_squared())); _spot[n]''')
sub('_spot[n].y = high + 0.012; _reach','_spot[n].y = high; _reach')
sub('move.y -= 0.008 * log(1.0 + exp(clampf(over / 0.008, -30.0, 30.0)))','move.y -= 0.003 * log(1.0 + exp(clampf(over / 0.003, -30.0, 30.0)))')
open(p,'w',encoding='utf8',newline='\n').write(s)
p=R+'/clothfilm.gd'; s=open(p,encoding='utf8').read()
sub('		for k in 2: # big ones, in a sprint on land\n			p.place(Vector3(14, 3.4, 60), 0); main.cam.yaw = PI; main.cam.snap(); keys(["fwd", "sprint"]); await ticks(90)\n','		for k in 4: # big ones: two in a sprint on land, two standing\n			keys([]); p.place(Vector3(14, 3.4, 60), 0); main.cam.yaw = PI; main.cam.snap(); p.facing = PI\n			if k < 2: keys(["fwd", "sprint"])\n			await ticks(80 if k < 2 else 560)\n')
sub('[Vector3(2.4, 0.2, 0.5), Vector3(-1.0, 0.6, 2.3)][k]','[Vector3(2.4, 0.2, -0.2), Vector3(-1.0, 0.6, 2.3), Vector3(-1.1, 0.1, -2.6), Vector3(2.8, 0.1, 0)][k]')
open(p,'w',encoding='utf8',newline='\n').write(s)
