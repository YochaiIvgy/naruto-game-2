import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('poses.gd',[
('	for m: int in _movers: if not _movers[m][2]: skel.set_bone_pose_position(m, _movers[m][0])\n	if u < 1.0: for i in _alone: skel.set_bone_pose_rotation(_bones[i], _mean[i])\n','	_keep()\n'),
('var _alone: Array[int] = []    # bones his stance never turns: what was put on them last frame has to go again\n','var _saved: Array[Quaternion] = [] # how the bones were before anything here touched them this frame\nvar _saved_at := {}\n'),
('''	for b: int in _movers: # his stance may leave one of them alone, then nobody puts it back for us
		var moves := false; var clip := clips.get_animation("movement/nut0"); var name := skel.get_bone_name(b)
		for i in clip.get_track_count(): moves = moves or clip.track_get_type(i) == Animation.TYPE_POSITION_3D and clip.track_get_path(i).get_concatenated_subnames() == name
		_movers[b].append(moves)
	var turned := {}
	var stance := clips.get_animation("movement/nut0")
	for i in stance.get_track_count(): if stance.track_get_type(i) == Animation.TYPE_ROTATION_3D: turned[String(stance.track_get_path(i).get_concatenated_subnames())] = true
	for i in _bones.size(): if not turned.has(skel.get_bone_name(_bones[i])): _alone.append(i)
''',''),
('func _load_idle() -> void:','''func _keep() -> void:
	if not _saved.is_empty(): return
	for b in _bones: _saved.append(skel.get_bone_pose_rotation(b))
	for b: int in _movers: _saved_at[b] = skel.get_bone_pose_position(b)


## Before anything else moves him: takes everything off again that was put on here. No clip sets every bone, so whatever
## stayed on one of them would bend the next run or jump.
func undo() -> void:
	if _saved.is_empty(): return
	for i in _bones.size(): skel.set_bone_pose_rotation(_bones[i], _saved[i])
	for b: int in _saved_at: skel.set_bone_pose_position(b, _saved_at[b])
	_saved = []; _saved_at = {}


func _load_idle() -> void:'''),
('	var goal := {}\n	if wind: goal = SOAR','	_keep()\n	var goal := {}\n	if wind: goal = SOAR'),
])
ed('hero.gd',[('	vary.undo()\n','	vary.undo()\n	if poses: poses.undo()\n')])
