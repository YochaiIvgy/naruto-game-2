import sys,re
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
edit('player.gd',[
("# Chain jump: Q snaps to the marked spot and holds there, E launches. In the air E touches the next\n# marked spot and launches straight off it. Anywhere else E is a dash.\n",
"""# Chain jump: Q jumps to the marked spot. E timed to the landing gives the big launch and lights the chain;
# mistimed, it is only a small hop. While the chain is lit, E in the air touches the next marked spot and
# launches straight off it. Anywhere else E is a dash.
"""),
("const LINK := 0.60               # launch within this time to grow the chain\n",
"""const Q_SPEED := 34.0            # the opening jump is slower, so the landing can be read and timed
const EARLY := 0.12              # E counts from this long before the landing
const LATE := 0.16               # until this long after it
const STUCK := 0.30              # pause after a mistimed E
const AIR_RANGE := 34.0
const AIR_TURN := 0.72           # in the air: furthest a spot can be to either side of his flight, radians
const AIR_RISE := 0.6            # in the air: furthest a spot can be above his feet
"""),
("var _through := false            # launch again as soon as he touches the spot\n",
"""var _through := false            # launch again as soon as he touches the spot
var strict := true               # realistic limits on what can be marked in the air
var lit := false                 # the chain is alive
var missed := false
var note := ""
var note_t := 9.0
"""),
("	_leaping = false\n	log_states","	_leaping = false\n	if s not in [S.AIR, S.DASH, S.GLIDE, S.HOP, S.PERCH]: lit = false\n	log_states"),
("""		S.PERCH, S.HOP: # pressed early it still counts
			_through = true; _launch_buf = 0.0
""","""		S.HOP:
			_launch_buf = 0.0
			if _through or missed: return
			if _path_len - _t <= EARLY: _timed()
			else: _miss("EARLY")
		S.PERCH:
			_launch_buf = 0.0
			if _through: return
			if not missed and _t <= LATE: _timed()
			elif not missed: _miss("LATE"); _small_hop()
			elif _t > STUCK: _small_hop()
"""),
("			if target: _start_hop(true)\n","			if target and lit: _start_hop(true)\n"),
("func _start_hop(through: bool) -> void:\n","""func _timed() -> void:
	_through = true; lit = true
	note = "TIMED"; note_t = 0.0
	sound.play("chime", 1.335, -7.0)


func _miss(why: String) -> void:
	missed = true; lit = false; chain = 0
	note = why; note_t = 0.0
	sound.play("land", 0.7, -4.0)


## What a mistimed E gives: off the spot, but no big jump and no chain.
func _small_hop() -> void:
	var d := _clear_dir(_launch_dir(), 9.5)
	h = d * 11.0
	velocity = h + Vector3.UP * 9.5
	_reset_air()
	_go(S.AIR)
	lit = false; chain = 0; _wall_cd = 0.25
	sound.play("jump")


func _start_hop(through: bool) -> void:
	missed = false
	var air := state in [S.AIR, S.GLIDE, S.DASH]
"""),
("	_path_len = clampf(d / (HOP_SPEED + 3.0 * mini(chain, 5)), 0.14, 0.50)\n	var v := Vector3(h.x, maxf(velocity.y, 0.0), h.z).limit_length(28.0)\n",
"""	_path_len = clampf(d / (HOP_SPEED + 3.0 * mini(chain, 5)), 0.14, 0.50) if through else clampf(d / Q_SPEED, 0.34, 0.80)
	var v := Vector3(h.x, maxf(velocity.y, -12.0 if air and strict else 0.0), h.z).limit_length(28.0)
	var lift := 0.0 if air and strict else 0.5 + d * 0.05 # with nothing to push off, he can only fall onto it
"""),
("v * _path_len * 0.30 + Vector3.UP * (0.5 + d * 0.05)","v * _path_len * 0.30 + Vector3.UP * lift"),
("World.P.TRUNK else 1.8), b]","World.P.TRUNK else (0.7 if air and strict else 1.8)), b]"),
("	chain = chain + 1 if _t < LINK else 1\n","	chain += 1\n"),
("	var look := -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, 0.10)\n",
"""	var limits := strict and state in [S.AIR, S.GLIDE, S.DASH]
	var look := -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, -0.08 if limits else 0.10)
	var reach := AIR_RANGE if limits else HOP_RANGE
"""),
("		if d < 5.0 or d > HOP_RANGE: continue\n","""		if d < 5.0 or d > reach: continue
		if limits:
			if q[0].y > global_position.y + AIR_RISE: continue
			if h.length() > 3.0 and absf(h.signed_angle_to((q[0] - global_position) * Vector3(1, 0, 1), Vector3.UP)) > AIR_TURN: continue
"""),
("	target_t += dt\n","	target_t += dt\n	note_t += dt\n"),
])
edit('hud.gd',[
('"E" if player.state in [Player.S.AIR, Player.S.GLIDE] else "Q"','"E" if player.lit and player.state in [Player.S.AIR, Player.S.GLIDE] else "Q"'),
("CTRL  roll     Q  jump to the marked spot, E  launch, then E in the air to keep chaining","CTRL  roll     Q  jump to the marked spot, E  as he lands to launch, then E in the air to keep chaining"),
("	box.position = Vector2(-190, -218)","	box.position = Vector2(-190, -246)"),
('	add.call("Quit",','''	var aim := Button.new()
	var name_it := func() -> void: aim.text = "Chain aiming   /   " + ("Realistic" if player.strict else "Free")
	name_it.call()
	aim.custom_minimum_size.y = 44
	aim.pressed.connect(func() -> void:
		player.strict = not player.strict
		name_it.call())
	box.add_child(aim)
	add.call("Quit",'''),
])
p=f"{root}/scripts/hud.gd"; raw=open(p,'rb').read().decode(); s=raw.replace('\r\n','\n')
i=s.index("	elif player.state == Player.S.PERCH:\n"); k=s.index("	if player.chain > 1:\n")
s=s[:i]+'''	elif player.state in [Player.S.HOP, Player.S.PERCH] and not player._through:
		# a ring closes onto the landing spot; press E as it touches
		var left := player._path_len - player._t if player.state == Player.S.HOP else -player._t
		var w: Vector3 = player._path[3] + Vector3.UP * 0.8
		if not cam.is_position_behind(w):
			var s := cam.unproject_position(w)
			var good := left <= Player.EARLY and left >= -Player.LATE and not player.missed
			var col := Color("e0523a") if player.missed else (Color("a8ffb0") if good else gold)
			c.draw_circle(s, 25, dark)
			c.draw_arc(s, 27, 0, TAU, 40, col, 6 if good else 3, true)
			if left > 0.0: c.draw_arc(s, 27.0 + 190.0 * left, 0, TAU, 56, col, 4, true)
			c.draw_string(font, s + Vector2(-20, 9), "E", HORIZONTAL_ALIGNMENT_CENTER, 40, 26, CREAM)
	if player.note_t < 0.7:
		var vs := c.get_viewport_rect().size
		var col := Color("a8ffb0") if player.note == "TIMED" else Color("ff8a6a")
		var fade := clampf((0.7 - player.note_t) * 4.0, 0.0, 1.0)
		var at := Vector2(vs.x * 0.5 - 150, vs.y * 0.34 - 14.0 * player.note_t)
		c.draw_string_outline(font, at, player.note, HORIZONTAL_ALIGNMENT_CENTER, 300, 30, 8, Color(0.11, 0.08, 0.13, fade))
		c.draw_string(font, at, player.note, HORIZONTAL_ALIGNMENT_CENTER, 300, 30, Color(col, fade))
'''+s[k:]
open(p,'wb').write((s.replace('\n','\r\n') if '\r\n' in raw else s).encode())

# test bot
p=f"{root}/scripts/chaintest.gd"; s=open(p).read()
i=s.index("## Chains from start towards goal."); k=s.index("## Side view of every leap style")
s=s[:i]+'''## Lands with Q and presses E `early` seconds before the landing (negative = after it).
func opening(early: float) -> void:
	while p.state == Player.S.HOP and p._path_len - p._t > early: await ticks(1)
	if early < 0.0: await ticks(int(-early * 120))
	await press("launch")


## Chains from start towards goal, and counts how often a launch finds a next spot.
func run(label: String, start: Vector3, goal: Vector3, need: int) -> void:
	keys([])
	p.place(start, 0.0)
	p.chain = 0
	turn_to(goal, 1.0)
	main.cam.pitch = -0.10
	main.cam.snap()
	await ticks(40)
	keys(["fwd", "sprint"])
	await ticks(50)
	var links := 0; var bounced := 0; var best := 0; var dry := 0; var bad := 0; var lost := 0; var rise := 0.0; var turn := 0.0
	var t0 := Time.get_ticks_msec(); var from := p.global_position; var was_lit := false
	while links < 14 and dry < 260 and Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length() > 25.0:
		turn_to(goal, 0.06)
		await ticks(1)
		dry += 1
		if was_lit and not p.lit: lost += 1
		was_lit = p.lit
		var g := p.global_position
		if not g.is_finite() or g.y < main.world.height(g.x, g.z) - 1.5: bad += 1
		if p.target.is_empty() or (p._leaping and p._t < 0.42): continue
		if p.state not in [Player.S.AIR, Player.S.GROUND, Player.S.WALLRUN, Player.S.CLIMB, Player.S.ROLL]: continue
		var bounce := p.lit and p.state == Player.S.AIR
		var air := p.state == Player.S.AIR
		var a := p.global_position; var hv := p.h
		await snap()
		await press("launch" if bounce else "hop")
		if p.state != Player.S.HOP: continue
		var to: Vector3 = p._perch[0] - a
		if air: rise = maxf(rise, to.y); turn = maxf(turn, absf(rad_to_deg(hv.signed_angle_to(to * Vector3(1, 0, 1), Vector3.UP))))
		if not bounce:
			await ticks(int(p._path_len * 70)); await snap()
			await opening(0.05)
		var n := 0
		while p.state in [Player.S.HOP, Player.S.PERCH] and n < 200: n += 1; await ticks(1)
		var b: Vector3 = p._path[3]
		await ticks(9)
		if not p._leaping: bad += 1; print("   no launch, state ", Player.S.keys()[p.state])
		await ticks(12); await snap()
		if p.global_position.distance_to(b) < 2.0: bad += 1; print("   stuck after launch at ", b)
		links += 1; dry = 0; best = maxi(best, p.chain); bounced += int(bounce); was_lit = p.lit
	keys([])
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var far := Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length()
	check(label, best >= need and bad == 0, "links %d (%d on E), best chain x%d, chain lost %d times, %.0f m at %.1f m/s, in the air: up %.1f m, turn %.0f deg, bad %d" % [links, bounced, best, lost, far, far / maxf(secs, 0.1), rise, turn, bad])


'''+s[k:]
s=re.sub(r'(await run\(.*), 0\.\d+, (\d)\)',r'\1, \2)',s)
i=s.index("	# waiting on a perch holds him there"); k=s.index("\n\nfunc done()")
s=s[:i]+'''	# timing: [name, seconds before the landing, should it light the chain]
	var free := OS.get_cmdline_user_args().has("--free")
	for q: Array in [["E 0.25 s early", 0.25, false], ["E 0.10 s early", 0.10, true], ["E on the landing", 0.01, true], ["E 0.12 s late", -0.12, true], ["E 0.30 s late", -0.30, false]]:
		keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys(["fwd"]); await ticks(90)
		await press(); await opening(q[1])
		var note := p.note
		var n := 0
		while p.state in [Player.S.HOP, Player.S.PERCH] and n < 50: n += 1; await ticks(1)
		check(q[0], p.lit == q[2] and p._leaping == q[2], "%s, lit %s, %s, %.0f m/s" % [note, p.lit, Player.S.keys()[p.state], p.h.length()])
	keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); keys(["fwd"]); await ticks(90)
	await press()
	while p.state == Player.S.HOP: await ticks(1)
	var at := p.global_position
	await ticks(200)
	check("holds the spot", p.state == Player.S.PERCH and p.global_position.distance_to(at) < 0.05, "")
	await press("launch"); await ticks(70)
	check("small hop does not chain", not p.lit and p.chain == 0, "target in view %s" % [not p.target.is_empty()])
	p.log_states.clear(); await press("launch"); await ticks(4)
	check("E without a lit chain is a dash", p.log_states.has("DASH") and not p.log_states.has("HOP"), str(p.log_states.keys()))
	keys(["fwd"]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); await ticks(90)
	var had := not p.target.is_empty()
	p.log_states.clear(); await press("launch"); await ticks(4)
	check("E on the ground is a dash", had and p.log_states.has("DASH") and not p.log_states.has("HOP"), "")
'''+s[k:]
s=s.replace("	main.clock_speed = 0.0\n	var w: World","	main.clock_speed = 0.0\n	p.strict = not OS.get_cmdline_user_args().has(\"--free\")\n	var w: World",1)
s=s.replace("	var free := OS.get_cmdline_user_args().has(\"--free\")\n","	if not p.strict: return\n")
open(p,'w',newline='\n').write(s); print('ok bot')
