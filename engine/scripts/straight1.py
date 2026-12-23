import sys,os
R=sys.argv[1]
exec(open(os.path.dirname(os.path.abspath(__file__))+'/sides2.py',encoding='utf8').read())
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('## when it goes left, and the sharper the angle the more. A straight zip leans the way he turns for it.\n','## when it goes left, and the sharper the angle the more. Straight ahead there is nothing to lean for: only when he was\n## already flying another way does he lean into the turn.\n'),
('	if absf(angle) < 0.05: angle = -Vector3(-sin(facing), 0, -cos(facing)).signed_angle_to(flat, Vector3.UP) * 0.6\n	rig.zip = clampf(rad_to_deg(angle) / 32.0, -1.0, 1.0)\n',
'''	if _via.is_empty() and global_position.distance_to(_zip_from) < 1.0: # no touch on the way: one straight leap
		angle = -_flew.signed_angle_to(flat, Vector3.UP) * 0.7 if _flew.length() > 7.0 else 0.0
	rig.zip = signf(angle) * smoothstep(7.0, 32.0, rad_to_deg(absf(angle)))
'''),
('func _start_hop(through: bool) -> void:\n','var _flew := Vector3.ZERO      # how he was moving when he pressed\n\nfunc _start_hop(through: bool) -> void:\n	_flew = h\n'),
])
ed('hero.gd',[
('		var way: float = zip if absf(zip) > 0.3 or push == 0.0 else -push * 0.7\n		_zip = lerpf(_zip, clampf(way * 1.6, -1.0, 1.0), 0.45)\n','		var turning := smoothstep(0.05, 0.55, absf(zip)) # leaning is for a change of direction, straight ahead he simply leaps\n		_zip = lerpf(_zip, clampf(zip * 1.6, -1.0, 1.0), 0.45)\n'),
('		_add("dsh0l", 0.343, 0.5 - 0.5 * _zip)\n','		_add("dsh0l", 0.343, 0.5 - 0.5 * _zip)\n		_add("run1", (STRIKE_L if next == STRIKE_R else STRIKE_R) + 0.172 + 0.030 * clampf(state_t / maxf(hop_len, 0.1), 0.0, 1.0), 1.0 - turning)\n'),
])
ed('posecheck.gd',[
('					if was_t < 0.62 and u >= 0.62 and absf(rig.zip) > 0.35:\n','''					if was_t < 0.5 and u >= 0.5 and absf(rig.zip) < 0.03 and rig.lean_to == 0.0:
						await get_tree().process_frame
						var sk := rig.skel
						var top: Vector3 = rig.to_local(sk.to_global(sk.get_bone_global_pose(rig._bone("neck")).origin)) - rig.to_local(sk.to_global(sk.get_bone_global_pose(rig._bone("Hips")).origin))
						level.append(roundi(rad_to_deg(atan2(top.x, Vector2(top.y, top.z).length()))))
					if was_t < 0.62 and u >= 0.62 and absf(rig.zip) > 0.35:
'''),
('	# E: a tap is the tree jump','	var worst := 0\n	for v: int in level: worst = maxi(worst, absi(v))\n	check("straight ahead he does not lean", worst <= 6, "%d straight legs, degrees to the side %s" % [level.size(), level])\n	# E: a tap is the tree jump'),
])
s=open(R+'/posecheck.gd','rb').read().decode('utf8')
import re
i=s.index('log_of'); 
m=re.search(r'\n(\t+)(var [^\n]*log_of[^\n]*)',s); assert m,'log_of'
s=s[:m.start()]+'\n'+m.group(1)+'var level := []'+s[m.start():]
open(R+'/posecheck.gd','wb').write(s.encode('utf8'))
