import sys,re
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
for f in ['poses.gd','hero.gd']:
    s,cr=rd(f); s='\n'.join(l for l in s.split('\n') if '#DBG' not in l); wr(f,s,cr)
def ed(f,reps):
    s,cr=rd(f)
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    wr(f,s,cr)
ed('poses.gd',[
('	clips.stop(); skel.reset_bone_poses()\n','''	var turned := {}
	var stance := clips.get_animation("movement/nut0")
	for i in stance.get_track_count(): if stance.track_get_type(i) == Animation.TYPE_ROTATION_3D: turned[String(stance.track_get_path(i).get_concatenated_subnames())] = true
	for i in _bones.size(): if not turned.has(skel.get_bone_name(_bones[i])): _alone.append(i)
	clips.stop(); skel.reset_bone_poses()
'''),
('var _movers := {} ','var _alone: Array[int] = []    # bones his stance never turns: what was put on them last frame has to go again\nvar _movers := {} '),
('	for m: int in _movers: if not _movers[m][2]: skel.set_bone_pose_position(m, _movers[m][0])\n','	for m: int in _movers: if not _movers[m][2]: skel.set_bone_pose_position(m, _movers[m][0])\n	if u < 1.0: for i in _alone: skel.set_bone_pose_rotation(_bones[i], _mean[i])\n'),
])
s,cr=rd('clothfilm.gd')
