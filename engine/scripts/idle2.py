import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('poses.gd',[
('	clips.stop(); skel.reset_bone_poses()\n','''	for b: int in _movers: # his stance may leave one of them alone, then nobody puts it back for us
		var moves := false; var clip := clips.get_animation("movement/nut0"); var name := skel.get_bone_name(b)
		for i in clip.get_track_count(): moves = moves or clip.track_get_type(i) == Animation.TYPE_POSITION_3D and clip.track_get_path(i).get_concatenated_subnames() == name
		_movers[b].append(moves)
	clips.stop(); skel.reset_bone_poses()
'''),
('	_clock = fmod(_clock + dt * 0.85, _length)\n','	_clock = fmod(_clock + dt * 0.85, _length)\n	for m: int in _movers: if not _movers[m][2]: skel.set_bone_pose_position(m, _movers[m][0])\n'),
])
ed('standfilm.gd',[
('if drift or n > 8 or deep < -0.35 or p.state == Player.S.WATER:','if n > 12 or deep < -0.35:'),
('"walks in and out over beaches"','"no flicker and no sinking at the water\'s edge"'),
('		if was and t > 1.5:\n			for k in 2: if now[k].y - p.shown.y < 0.135:','		if was and t > 1.5 and dt > 0.004:\n			for k in 2: if now[k].y - p.shown.y < 0.125:'),
])
