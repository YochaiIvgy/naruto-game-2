import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
# higher, not further
("const LEAP := 48.0 ","const LEAP := 42.0 "),
("const LEAP_UP := 43.0\n","const LEAP_UP := 56.0\n"),
("const LEAP_GRAV := 46.0 ","const LEAP_GRAV := 62.0 "),
("const LEAP_RANGE := 92.0 ","const LEAP_RANGE := 80.0 "),
("absf(velocity.y) > 6.0 else 30.0 #","absf(velocity.y) > 7.0 else 40.0 #"),
("14.0, 38.0, 50.0)","14.0, 50.0, 62.0)"),
("(LEAP + 0.8 * k + 12.0 * big)","(LEAP + 0.8 * k + 8.0 * big)"),
("(up + 16.0 * big)","(up + 14.0 * big)"),
("-64.0 if _leaping","-72.0 if _leaping"),
("velocity.y * velocity.y - 86.0 * y","velocity.y * velocity.y - 118.0 * y"),
("maxf(under, 0.0)), 0.0) / 43.0","maxf(under, 0.0)), 0.0) / 59.0"),
("maxf(velocity.y, 0.0) * velocity.y / 86.0","maxf(velocity.y, 0.0) * velocity.y / 118.0"),
("to.y / time + 23.0 * time, 9.0, 42.0)","to.y / time + 31.0 * time, 10.0, 54.0)"),
("if g < 20.0 / slack or g > 78.0 * minf(slack, 1.2)","if g < 27.0 / slack or g > 102.0 * minf(slack, 1.2)"),
("absf(g - LEAP_GRAV) / 22.0","absf(g - LEAP_GRAV) / 30.0"),
("if g < 11.0 or g > 170.0: continue","if g < 14.0 or g > 220.0: continue"),
# Space breaks a zigzag
("	if state == S.HOP and _arc > 0.0 and _hop_buf","	if state in [S.HOP, S.KICK] and not (_through and _arc > 0.0) and not locked and Input.is_action_just_pressed(\"jump\"): _break_off()\n	if state == S.HOP and _arc > 0.0 and _hop_buf"),
("## A new target in the middle of a zigzag:","""## Space in the middle of a zigzag: forget the spot, he flies on free with the way he had.
func _break_off() -> void:
	var flat := _hop_v * Vector3(1, 0, 1)
	var up := clampf(_hop_v.y * 0.35, -4.0, 9.0) + 5.0
	if state == S.KICK: # off the surface he is standing on
		var n: Vector3 = _via[1]
		flat = _hop_dir * 22.0 + (n * 9.0 if n.y < 0.5 else Vector3.ZERO)
		up = 12.0
	h = flat.limit_length(26.0)
	velocity = h + Vector3.UP * up
	_let_loose()
	_flip = 0.40
	rig.set_state("flip", 0.05)
	sound.play("flip")
	fx.ring(global_position + Vector3.UP * 0.6, 1.0, 0.28, Color(1, 0.8, 0.45, 0.8), Vector3.UP)


## Shift on the spot: out of the stance and off he runs, where the keys say or where he looks.
func _run_off() -> void:
	var d := _launch_dir()
	if _perch[1] == World.P.TRUNK and d.dot(_n) < 0.3: d = (d - _n * d.dot(_n) + _n * 0.5).normalized()
	h = d * SPRINT
	velocity = h + Vector3.UP * (2.0 if _perch[1] == World.P.TRUNK else 0.0)
	_let_loose()
	if _perch_solid(): _go(S.GROUND)


func _perch_solid() -> bool:
	return not _ray(global_position + Vector3.UP * 0.3, global_position - Vector3.UP * 0.4, 1).is_empty()


## Nothing of the chain is left: no spot, no touches to come, no launch waiting.
func _let_loose() -> void:
	_reset_air()
	_via = []; _route = []; _next = []; _next_e = false; _arc = 0.0
	_through = false; lit = false; chain = 0; charge = 0.0; _holding = false
	_perch = []; target = []; _old_target = []; target_t = 0.0
	_hop_buf = 0.0; _launch_buf = 0.0; _buffer = 0.0; _dash_buf = 0.0
	_wall_cd = 0.20
	_peak = global_position.y
	_go(S.AIR)


## A new target in the middle of a zigzag:"""),
("func _hop() -> void:\n	var u := clampf(_t / _path_len, 0.0, 1.0)\n","func _hop() -> void:\n	var u := clampf(_t / _path_len, 0.0, 1.0)\n	var was := global_position\n"),
("	if u < 1.0: return\n	_reset_air()","	if u > 0.0 and u < 1.0: _hop_v = (global_position - was) / get_physics_process_delta_time()\n	if u < 1.0: return\n	_reset_air()"),
("var seek_us := 0 ","var _hop_v := Vector3.ZERO        # how fast the zigzag really moves him\nvar seek_us := 0 "),
("	if _buffer > 0.0:\n		h = _wish * 8.0\n		_jump(); return\n","	if not locked and _t > 0.03 and (Input.is_action_just_pressed(\"sprint\") or (_sprint and _wish.length() > 0.3 and not _pushing)): _run_off(); return\n	_pushing = _wish.length() > 0.3\n	if _buffer > 0.0:\n		h = _wish * 8.0\n		_jump(); return\n"),
("var _held := 0.0\n","var _held := 0.0\nvar _pushing := true             # a move key was already down\n"),
("	_go(S.PERCH)\n	h = Vector3.ZERO; velocity","	_go(S.PERCH)\n	_pushing = true\n	h = Vector3.ZERO; velocity"),
])
ed('chaintest.gd',[
("fastest < 95.0","fastest < 110.0"),
('		if args.has("--off"): await hop_offs(g); done(); return\n','		if args.has("--off"): await hop_offs(g); done(); return\n		if args.has("--free"): await breaking(g); done(); return\n'),
("func hop_offs(g: Callable) -> void:\n","""func breaking(g: Callable) -> void:
	var tried := 0; var stuck := 0; var slow := 0; var inside := 0; var again := 0; var late := 0; var jerk := 0.0
	var ran := 0; var stood := 0; var worst := 99.0
	for s: Vector3 in [Vector3(14, 3.4, 84), g.call(-190, 40), Vector3(-53, 3.4, 80), g.call(-300, 60)]:
		for wait: int in [3, 8, 16, 26, 40]:
			for part in 2: # Space on the way, Shift on the spot
				keys([]); p.place(s, 0.0); p.chain = 0; p.lit = false; p._perch = []; p.target = []
				main.cam.yaw = (0.0 if s.x > -100 else PI * 0.5) + wait * 0.03; main.cam.pitch = 0.02; main.cam.snap(); await ticks(30)
				await press()
				if part == 0:
					await ticks(wait)
					if p.state not in [Player.S.HOP, Player.S.KICK]: late += 1; continue
					var was := p.global_position; var from := was
					Input.action_press("jump"); await ticks(1); await ticks(1); Input.action_release("jump")
					tried += 1
					if p.state != Player.S.AIR or p._perch or p._via or p._route: stuck += 1; print("   not free: ", Player.S.keys()[p.state])
					for i in 24: jerk = maxf(jerk, p.global_position.distance_to(was)); was = p.global_position; await ticks(1)
					if p.state in [Player.S.HOP, Player.S.KICK, Player.S.PERCH]: stuck += 1
					if p.global_position.distance_to(from) < 1.0: slow += 1; print("   hardly moved from ", from, " state ", Player.S.keys()[p.state])
					if p.test_move(p.global_transform, Vector3.ZERO) and p.test_move(p.global_transform, Vector3.UP * 0.5) and p.test_move(p.global_transform, Vector3.FORWARD * 0.5): inside += 1; print("   inside something at ", p.global_position)
					Input.action_press("hop"); await ticks(3); Input.action_release("hop") # and Q goes again
					again += int(p.state in [Player.S.HOP, Player.S.KICK])
				else:
					while p.state in [Player.S.HOP, Player.S.KICK]: await ticks(1)
					await ticks(wait)
					if p.state != Player.S.PERCH: continue
					var from := p.global_position
					keys(["sprint", "fwd"]); await ticks(30)
					ran += 1
					var gone := ((p.global_position - from) * Vector3(1, 0, 1)).length()
					worst = minf(worst, gone)
					if p.state == Player.S.PERCH or gone < 1.0: stood += 1; print("   still there: ", Player.S.keys()[p.state], " ", gone, " m, from ", from)
	keys([])
	check("Space breaks a zigzag", tried > 6 and stuck == 0 and slow == 0 and inside == 0 and jerk < 0.6, "%d tries (%d were over already), stuck %d, hardly moved %d, inside something %d, biggest step %.2f m, Q went again %d" % [tried, late, stuck, slow, inside, jerk, again])
	check("Shift leaves the spot", ran > 12 and stood == 0, "%d tries, still there %d, at least %.1f m in a quarter second" % [ran, stood, worst])


func hop_offs(g: Callable) -> void:
"""),
])
