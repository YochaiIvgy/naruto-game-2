import sys
R=sys.argv[1]
def edit(f,reps):
    b=open(f,'rb').read(); crlf=b'\r\n' in b
    s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:70])
        s=s.replace(o,n)
    if crlf: s=s.replace('\n','\r\n')
    open(f,'wb').write(s.encode('utf8'))
edit(R+'/player.gd',[
("var _seek_t := 0.0\n","var _seek_t := 0.0\nvar _next := []                  # Q pressed on the way to a spot: where to go after touching it\nvar _next_e := false             # and E pressed after that: launch off that one\n"),
("	if _hop_buf > 0.0 and target and state not in [S.HOP, S.PERCH, S.VAULT, S.SWIM] and not (_leaping and _t < 0.10): _start_hop(false)\n",
"""	if state == S.HOP and _hop_buf > 0.0 and not _through:
		if _next: _hop_buf = 0.0
		elif target:
			_next = _pick(); _hop_buf = 0.0
			target = _next
		else: _hop_buf = maxf(_hop_buf, 0.12) # nothing marked yet: keep the press until he lands
	if _hop_buf > 0.0 and target and not (state == S.PERCH and (_through or _t < TOUCH)) and state not in [S.HOP, S.VAULT, S.SWIM] and not (_leaping and _t < 0.10): _start_hop(false)
"""),
("const Q_SPEED := 50.0","const TOUCH := 0.05              # shortest time on a spot when Q goes straight to the next one\nconst Q_SPEED := 50.0"),
("""	if locked or state in [S.HOP, S.PERCH, S.VAULT, S.SWIM]:
		target = []; return
	var eye := global_position + Vector3.UP
""","""	if locked or state in [S.VAULT, S.SWIM] or (_through and state in [S.HOP, S.PERCH]):
		target = []; return
	if state == S.HOP and _next: return # already chosen
	var eye := _seek_from() + Vector3.UP
"""),
("## How good a spot is right now,","""## On the way to a spot, the next one is looked for from where he will land.
func _seek_from() -> Vector3:
	return _path[3] if state == S.HOP else global_position


## How good a spot is right now,"""),
("	var d: float = global_position.distance_to(q[0] - Vector3.UP)\n","	var d: float = _seek_from().distance_to(q[0] - Vector3.UP)\n"),
("_can_hop(_old_target, global_position + Vector3.UP): return","_can_hop(_old_target, _seek_from() + Vector3.UP): return"),
("""		S.HOP:
			_launch_buf = 0.0
			_go_on()
""","""		S.HOP:
			_launch_buf = 0.0
			if _next: _next_e = true
			else: _go_on()
"""),
("""	_hop_buf = 0.0; _launch_buf = 0.0
	_through = through
	_perch = _pick()
""","""	_hop_buf = 0.0; _launch_buf = 0.0
	_through = through
	_next = []; _next_e = false
	if state == S.PERCH and _t > FLOW: chain = 0
	_perch = _pick()
"""),
("	if _through and _t >= LOAD: _leap(); return\n","""	if _through and _t >= LOAD: _leap(); return
	if _next and _t >= TOUCH:
		var e := _next_e
		target = _next; target_t = 9.0
		_start_hop(false)
		if e: _go_on()
		return
"""),
("## Waiting on the spot with loaded legs. E launches,","## Waiting on the spot with loaded legs. E launches, Q zips to the next marked spot,"),
])
edit(R+'/hud.gd',[
("		c.draw_string_outline(font, Vector2(64, 92)","		c.draw_string_outline(font, Vector2(64, 92)"),
])
edit(R+'/chaintest.gd',[
("	# E launches whenever","""	await zips("Q to Q, forest", g.call(-190, 40), g.call(-470, 40), false)
	await zips("Q to Q, town", Vector3(14, 3.4, 84), Vector3(40, 3, -125), false)
	await zips("Q pressed mid-flight, forest", g.call(-190, 40), g.call(-470, 40), true)
	await zips("Q pressed mid-flight, town", Vector3(14, 3.4, 84), Vector3(40, 3, -125), true)
	keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys(["fwd"]); await ticks(90)
	await press(); await press(); await press("launch")
	var first := p._perch; var k := 0
	while not p._leaping and k < 200: k += 1; await ticks(1)
	check("Q, Q, E launches off the second spot", p._leaping and not is_same(first, p._perch), "")
	# E launches whenever"""),
("func done() -> void:","""## Goes from spot to spot with Q only.
func zips(label: String, start: Vector3, goal: Vector3, early: bool) -> void:
	keys([]); p.place(start, 0.0); turn_to(goal, 1.0); main.cam.pitch = -0.10; main.cam.snap()
	await ticks(40); keys(["fwd"]); await ticks(60)
	for i in 200:
		if p.target: break
		await ticks(1)
	await press()
	var done_n := 0; var unseen := 0; var ignored := 0; var stuck := 0; var from := p.global_position
	for i in 8:
		if Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length() < 25.0: break
		turn_to(goal, 1.0)
		if early:
			for t in 6: turn_to(goal, 1.0); await ticks(1)
		else:
			var n := 0
			while p.state == Player.S.HOP and n < 100: n += 1; await ticks(1)
			for t in 14: turn_to(goal, 0.3); await ticks(1)
		await snap()
		if p.target.is_empty(): unseen += 1
		var here := p._perch
		await press()
		var w := 0
		while is_same(p._perch, here) and w < 90: w += 1; await ticks(1)
		if is_same(p._perch, here): ignored += 1; break
		done_n += 1
	var m := 0
	while p.state == Player.S.HOP and m < 100: m += 1; await ticks(1)
	if p.state != Player.S.PERCH: stuck += 1
	keys([])
	check(label, done_n >= 5 and stuck == 0, "%d in a row, no target showing %d, ignored %d, %.0f m" % [done_n, unseen, ignored, from.distance_to(p.global_position)])


func done() -> void:"""),
('	film = args.has("--a")\n','	film = args.has("--a") or args.has("--zipfilm")\n	if args.has("--zipfilm"):\n		await zips("film forest", g.call(-190, 40), g.call(-470, 40), false)\n		await zips("film town", Vector3(14, 3.4, 84), Vector3(40, 3, -125), false)\n		done(); return\n'),
])
# the landing spot becomes a small green dot when there is a next target to show
edit(R+'/hud.gd',[
("	if player.target: spot = player.target[0]\n	elif player.state in","	if player.target: spot = player.target[0]\n	elif not player._next.is_empty(): spot = player._next[0]\n	elif player.state in"),
])
