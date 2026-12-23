import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('hero.gd',[
('			_last_clip = ""\n	var inv := ','			_last_clip = ""\n	_coded_bones()\n	return false\n\n\n## Puts the coded pose on his bones.\nfunc _coded_bones() -> void:\n	var inv := '),
('		skel.set_bone_pose_position(_hips, Vector3(-p.x, p.y, -p.z + 2.225))\n	return false\n','		skel.set_bone_pose_position(_hips, Vector3(-p.x, p.y, -p.z + 2.225))\n'),
('	if clip == "jmp0": _fly_pose(dt, fresh)\n','	if clip == "jmp0": _fly_pose(dt, fresh)\n	if state == "wallstand": skel.reset_bone_poses(); _coded_bones() # not his fighting stance: straight legs, arms hanging\n'),
])
ed('rig.gd',[('			if fid > 0.0 and fid < 3.4:','			if fid > 0.0 and fid < 3.4 and state == "idle":')])
ed('vary.gd',[
('const IDLE := [\n','''## Standing at ease on a wall.
const EASE := [
	{"m": Vector3(0.03, -0.006, 0), "b": Vector3(0, 0, 2), "c": Vector3(0, 0, -4), "h": Vector3(0, 0, 2)},
	{"h": Vector3(3, 24, 0), "c": Vector3(0, 6, 0)},
	{"h": Vector3(-12, -10, 0)},
	{"m": Vector3(-0.03, -0.006, 0), "c": Vector3(3, 0, 3), "h": Vector3(4, 0, -4)},
	{"h": Vector3(0, -22, 3), "c": Vector3(0, -5, 0)}]
const IDLE := [
'''),
('"wallstand": [IDLE, 0.8,','"wallstand": [EASE, 1.0,'),
])
ed('player.gd',[('rad_to_deg(asin(clampf(own.y, -1.0, 1.0))))\n','maxf(rad_to_deg(asin(clampf(own.y, -1.0, 1.0))), -10.0))\n')])
