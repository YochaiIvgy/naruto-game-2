import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('	rig.hop_tilt = (b - a).normalized().y * 50.0\n','	rig.hop_tilt = (b - a).normalized().y * 50.0\n	_lean_into(b - a)\n'),
('	rig.hop_tilt = clampf((b - a).normalized().y * 50.0, -50.0, 30.0)\n','	rig.hop_tilt = clampf((b - a).normalized().y * 50.0, -50.0, 30.0)\n	_lean_into(b - a)\n'),
('func _start_hop(through: bool) -> void:\n','''var _zip_from := Vector3.ZERO

## Every leg of a zigzag has its own lean: to the right when it goes off to the right of the way to the goal, to the left
## when it goes left, and the sharper the angle the more. A straight zip leans the way he turns for it.
func _lean_into(leg: Vector3) -> void:
	var way: Vector3 = (_perch[0] - _zip_from) * Vector3(1, 0, 1)
	var flat := leg * Vector3(1, 0, 1)
	if flat.length() < 1.0 or way.length() < 1.0: rig.zip = 0.0; return
	var angle := -way.signed_angle_to(flat, Vector3.UP)
	if absf(angle) < 0.05: angle = -Vector3(-sin(facing), 0, -cos(facing)).signed_angle_to(flat, Vector3.UP) * 0.6
	rig.zip = clampf(rad_to_deg(angle) / 32.0, -1.0, 1.0)


func _start_hop(through: bool) -> void:
	_zip_from = global_position
'''),
])
ed('rig.gd',[('var wall_gap := 0.42\n','var wall_gap := 0.42\nvar zip := 0.0                 # which way this leg of a zip goes off: -1 left, 1 right\n')])
ed('hero.gd',[
('(0.13 if side > 0.0 else 0.33) + sin(state_t * 9.0) * 0.012 if state_t','0.235 - _zip * 0.10 + sin(state_t * 9.0) * 0.008 if state_t'),
('var _bank := 0.0\n','var _bank := 0.0\nvar _zip := 0.0\n'),
('	var at := _moment(dt)\n','	_zip = lerpf(_zip, zip, 1.0 - exp(-dt * 22.0))\n	var at := _moment(dt)\n'),
('		"hop", "swoop": goal = Quaternion(Vector3.RIGHT, deg_to_rad(clampf(hop_tilt * 0.8, -38.0, 38.0))); out = 0.30\n','		"hop", "swoop": goal = Quaternion(Vector3.BACK, deg_to_rad(-15.0 * _zip)) * Quaternion(Vector3.RIGHT, deg_to_rad(clampf(hop_tilt * 0.8, -38.0, 38.0))); out = 0.30\n'),
])
ed('posefilm.gd',[('h.hop_tilt = 15.0; h.set_state("hop", 0.05)','h.hop_tilt = 0.0; h.zip = lerpf(-1.0, 1.0, i / float(N - 1)); h.set_state("hop", 0.05)'),
('			for k in i * 4 + 1:\n				if h.state_t >= h.hop_len','			for k in 14:\n				if h.state_t >= h.hop_len')])
ed('posecheck.gd',[('	# cost\n','''	# zigzags: he leans to the side each leg goes
	var legs := 0; var right := 0; var log_of := []; var both := [0, 0]
	for start: Vector3 in [Vector3(14, 3.4, 84), Vector3(-150, 30, 40), Vector3(-190, 30, 60)]:
		keys([]); p.place(start, 0); turn_to(Vector3(40, 3, -125) if start.x > 0 else Vector3(-230, 14, 60), 1.0); keys(["fwd"]); await ticks(90)
		for n in 7:
			press("hop"); var was_t := 9.0
			for k in 170:
				await ticks(1)
				if p.state == Player.S.HOP and p._arc <= 0.0 and p._path_len > 0.12:
					var u := p._t / p._path_len
					if was_t < 0.62 and u >= 0.62 and absf(rig.zip) > 0.35:
						await get_tree().process_frame
						var s := rig.skel
						var up: Vector3 = rig.to_local(s.to_global(s.get_bone_global_pose(rig._bone("neck")).origin)) - rig.to_local(s.to_global(s.get_bone_global_pose(rig._bone("Hips")).origin))
						legs += 1; right += int(signf(up.x) == signf(rig.zip)); both[int(rig.zip > 0.0)] += 1
						log_of.append("%.1f:%d" % [rig.zip, rad_to_deg(atan2(up.x, Vector2(up.y, up.z).length()))])
					was_t = u
				else: was_t = 0.0
	check("leans into every leg of a zigzag", legs > 3 and right >= legs * 0.9, "%d of %d legs, %d left and %d right (way:lean) %s" % [right, legs, both[0], both[1], log_of])
	# cost
''')])
