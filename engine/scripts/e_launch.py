import sys
root=sys.argv[1]
def edit(name, reps):
    p=f"{root}/scripts/{name}"
    raw=open(p,'rb').read().decode('utf-8'); crlf='\r\n' in raw
    s=raw.replace('\r\n','\n')
    for a,b in reps:
        n=s.count(a)
        if n!=1: raise SystemExit(f"{name}: {n} matches for {a[:70]!r}")
        s=s.replace(a,b)
    open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8'))
    print('ok',name)
edit('main.gd',[
('"dash": [KEY_E], "hop": [KEY_Q],','"dash": [], "launch": [KEY_E], "hop": [KEY_Q],'),
('["dash", JOY_BUTTON_X],','["launch", JOY_BUTTON_X],'),
])
edit('player.gd',[
("# Chain jump: Q snaps to the marked spot and holds there, Q again launches, then pick the next one in the air.\n",
 "# Chain jump: Q snaps to the marked spot and holds there, E launches. In the air E touches the next\n# marked spot and launches straight off it. Anywhere else E is a dash.\n"),
("var _hop_buf := 0.0\n","var _hop_buf := 0.0\nvar _launch_buf := 0.0\nvar _through := false            # launch again as soon as he touches the spot\n"),
("""Input.is_action_just_pressed("hop"): _hop_buf = 0.32 if state == S.HOP else 0.16
	_seek(dt)
""","""Input.is_action_just_pressed("hop"): _hop_buf = 0.16
	_launch_buf -= dt
	if not locked and Input.is_action_just_pressed("launch"): _launch_buf = 0.18
	_seek(dt)
	if _launch_buf > 0.0: _use_launch()
"""),
("and not (_leaping and _t < 0.10): _start_hop()","and not (_leaping and _t < 0.10): _start_hop(false)"),
("func _start_hop() -> void:\n	_hop_buf = 0.0\n","""## What E means right now.
func _use_launch() -> void:
	match state:
		S.PERCH, S.HOP: # pressed early it still counts
			_through = true; _launch_buf = 0.0
		S.AIR, S.GLIDE:
			if _leaping and _t < 0.10: return # just left: keep the press for a moment
			if target: _start_hop(true)
			elif not (_leaping and _t < 0.25): _dash_buf = 0.14; _launch_buf = 0.0
		S.VAULT: pass
		_: _dash_buf = 0.14; _launch_buf = 0.0


func _start_hop(through: bool) -> void:
	_hop_buf = 0.0; _launch_buf = 0.0
	_through = through
"""),
("## Waiting on the spot with loaded legs. Q launches,","## Waiting on the spot with loaded legs. E launches,"),
("	if _hop_buf > 0.0 and _t >= LOAD: _leap(); return\n","	if _through and _t >= LOAD: _leap(); return\n"),
("	_hop_buf = 0.0\n	h = d * (LEAP","	_hop_buf = 0.0; _launch_buf = 0.0; _through = false\n	h = d * (LEAP"),
])
edit('hud.gd',[
("RIGHT MOUSE / E  dash     CTRL  roll     Q  snap to the marked spot, Q again to launch","RIGHT MOUSE / E  dash     CTRL  roll     Q  jump to the marked spot, E  launch, then E in the air to keep chaining"),
('c.draw_string(font, s + Vector2(-20, 9), "Q", HORI','c.draw_string(font, s + Vector2(-20, 9), "E" if player.state in [Player.S.AIR, Player.S.GLIDE] else "Q", HORI'),
('c.draw_string(font, s + Vector2(-20, 7), "Q", HORI','c.draw_string(font, s + Vector2(-20, 7), "E", HORI'),
])
edit('chaintest.gd',[
('"dash", "roll", "hop"]','"dash", "roll", "hop", "launch"]'),
('func press() -> void:\n	Input.action_press("hop"); await ticks(3); Input.action_release("hop")','func press(a := "hop") -> void:\n	Input.action_press(a); await ticks(3); Input.action_release(a)'),
("		await snap()\n		await press()\n		if p.state != Player.S.HOP: continue\n","		await snap()\n		var air := p.state == Player.S.AIR\n		await press(\"launch\" if air else \"hop\")\n		if p.state != Player.S.HOP: continue\n		if air: bounced += 1\n"),
("		await ticks(maxi(1, int(react * 120)))\n		await snap()\n		var b := p.global_position\n		await press()\n","""		var b := p.global_position
		if air:
			var n := 0
			while p.state == Player.S.PERCH and n < 60: n += 1; await ticks(1)
			held = maxi(held, n)
		else:
			await ticks(maxi(1, int(react * 120)))
			await snap()
			await press("launch")
"""),
("	var links := 0; var best := 0;","	var links := 0; var bounced := 0; var held := 0; var best := 0;"),
('"links %d, best chain x%d, %.0f m','"links %d (%d on E alone, longest touch %d ms), best chain x%d, %.0f m'),
("% [links, best, far,","% [links, bounced, held * 1000 / 120, best, far,"),
("	await press(); await ticks(6)\n	check(\"late launch restarts the chain\", p._leaping and p.chain == 1, \"chain %d\" % p.chain)\n","""	await press(); await ticks(20)
	check("Q does not launch", p.state == Player.S.PERCH, Player.S.keys()[p.state])
	await press("launch"); await ticks(6)
	check("late launch restarts the chain", p._leaping and p.chain == 1, "chain %d" % p.chain)
	for i in 200:
		await ticks(1)
		if p.target and p._t > 0.15: break
	await press(); await ticks(110)
	check("Q in the air lands and holds", p.state == Player.S.PERCH, Player.S.keys()[p.state])
	keys(["fwd"]); p.place(g.call(-190, 40), 0); turn_to(g.call(-470, 40), 1.0); await ticks(70)
	var had := not p.target.is_empty()
	p.log_states.clear(); await press("launch"); await ticks(4)
	check("E on the ground is still a dash", had and p.log_states.has("DASH") and not p.log_states.has("HOP"), str(p.log_states.keys()))
	keys(["fwd"]); p.place(Vector3(0, 60, 340), PI); main.cam.yaw = PI; main.cam.pitch = 0.6; await ticks(30)
	had = p.target.is_empty()
	p.log_states.clear(); await press("launch"); await ticks(4)
	check("E in the air with no target is an air dash", had and p.log_states.has("DASH"), str(p.log_states.keys()))
	p.place(g.call(-190, 40), 0); turn_to(g.call(-470, 40), 1.0); main.cam.pitch = -0.1; await ticks(70)
	Input.action_press("jump"); await ticks(20); Input.action_release("jump")
	had = not p.target.is_empty()
	p.log_states.clear(); await press("dash"); await ticks(4)
	check("right mouse always dashes", had and p.log_states.has("DASH") and not p.log_states.has("HOP"), str(p.log_states.keys()))
"""),
("		p._start_hop()\n","		p._start_hop(false)\n"),
])
