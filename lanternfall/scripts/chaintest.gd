extends Node
## A bot that plays the chain jump with fake key presses, times every link and films it.
var main: Node
var p: Player
var fails := 0
var shots: Array[Image] = []
var film := false


func keys(names: Array) -> void:
	for a in ["fwd", "back", "left", "right", "jump", "sprint", "dash", "roll", "hop", "launch"]:
		if a in names: Input.action_press(a)
		else: Input.action_release(a)


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func press(a := "hop") -> void:
	Input.action_press(a); await ticks(3); Input.action_release(a)


func snap() -> void:
	if not film or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(640, 360); im.convert(Image.FORMAT_RGB8)
	shots.append(im)


## Watches every E flight: how fast, how suddenly the speed changes, and whether a mark sits on the ground or out of sight.
var _was := Vector3.ZERO
var _wasv := Vector3.ZERO
var _calm := 0
var air_n := 0
var air_ok := 0
var bumps := 0
var _last_t := 0.0
var fastest := 0.0
var seek_n := 0
var seek_sum := 0
var seek_top := 0
var seek_slow := 0
var sharpest := 0.0
var sharp_at := ""
var marks := 0
var on_ground := 0
var hidden := 0
func _physics_process(dt: float) -> void:
	if p == null or main == null: return
	var v := (p.global_position - _was) / dt
	_was = p.global_position
	var fly: bool = p.lit and (p.state == Player.S.AIR or (p.state == Player.S.HOP and p._through and p._arc > 0.0))
	_calm = _calm + 1 if fly and not (p.state == Player.S.AIR and p._t < _last_t and not p._leaping) else 0 # the test put him somewhere else
	_last_t = p._t
	if v.length() > 300.0: _calm = 0 # the test put him somewhere else
	if p._leaping: seek_n += 1; seek_sum += p.seek_us; seek_top = maxi(seek_top, p.seek_us); seek_slow += int(p.seek_us > 6000)
	if p.state == Player.S.AIR and p._leaping and p._t > 0.3:
		air_n += 1
		if p.target: air_ok += 1
	if p.get_slide_collision_count() and p.state == Player.S.AIR: # sliding along something, however long it takes
		if _calm > 4: bumps += 1
		_calm = 0
	if _calm > 4:
		fastest = maxf(fastest, v.length())
		var c := (v - _wasv).length()
		if c > sharpest: sharpest = c; sharp_at = "%s t %.2f, %.0f to %.0f m/s, from %s to %s at %s" % [Player.S.keys()[p.state], p._t, _wasv.length(), v.length(), _wasv.snapped(Vector3.ONE), v.snapped(Vector3.ONE), p.global_position]
	_wasv = v
	if p.target and p._clear_t < 0.005: # just looked around
		for q: Array in [p.target]:
			marks += 1
			var land: float = main.world.height(q[0].x, q[0].z)
			if q[1] == 0 and q[0].y < land + 1.2:
				var drop := 0.0
				for a in 8: drop = maxf(drop, q[0].y - main.world.height(q[0].x + cos(a * 0.785) * 4.0, q[0].z + sin(a * 0.785) * 4.0))
				if drop < 4.0: on_ground += 1
			if not p._seen(q): hidden += 1


## Hammers E (and Space) all the time, then holds it all the time: nothing may push him upwards in the air.
func mash(g: Callable) -> void:
	for place: Array in [["forest", g.call(-190, 40), PI * 0.5], ["town", Vector3(14, 22, 70), 0.0], ["meadow", g.call(-332, -184), 0.0], ["lake", Vector3(60, 30, 260), 0.0]]:
		for way in 3:
			var at: Vector3 = place[1]; at.y = maxf(at.y, main.world.height(at.x, at.z)) + 14.0
			keys([]); p.place(at, place[2]); main.cam.yaw = place[2]; main.cam.pitch = 0.25; main.cam.snap()
			p.lit = true; p.h = Vector3(-sin(place[2]), 0, -cos(place[2])) * 26.0; p.velocity = p.h + Vector3.UP * 20.0; p._leaping = true; p._double = false
			var pushes := 0; var flips := 0; var most := 0; var air := 0; var longest := 0; var touched := 0; var was := p.velocity.y; var before := p.state; var leaps := 0
			for i in 540:
				if way == 2:
					if i % 100 == 0: Input.action_press("launch")
					if i % 100 == 96: Input.action_release("launch")
				else:
					if i % 8 == 0: Input.action_press("jump" if way == 1 and i % 16 == 0 else "launch")
					if i % 8 == 4: Input.action_release("launch"); Input.action_release("jump")
				await ticks(1)
				var up: bool = p.state in [Player.S.AIR, Player.S.HOP, Player.S.DASH]
				if up and before in [Player.S.AIR, Player.S.HOP] and p.velocity.y > was + 2.0 and not (p._leaping and p._t < 0.02) and p._wall_cd < 0.15: # a launch off a landing is no push in the air
					if p._flip > 0.4: flips += 1
					else: pushes += 1; print("   pushed up in the air: ", Player.S.keys()[before], " to ", Player.S.keys()[p.state], " ", was, " to ", p.velocity.y, " at ", p.global_position)
				if p._leaping and p._t < 0.02: leaps += 1; air = 0; flips = 0
				if up: air += 1
				else: touched += int(air > 0); air = 0; flips = 0
				most = maxi(most, flips); longest = maxi(longest, air); was = p.velocity.y; before = p.state
			Input.action_release("launch"); Input.action_release("jump")
			check("%s, %s" % [["mashing E", "mashing E and Space", "holding E"][way], place[0]], pushes == 0 and most <= 1 and longest < 560, "pushed up in the air %d times, longest in the air %.1f s, launched %d times, touched something %d times" % [pushes, longest / 120.0, leaps, touched])
	# how big a launch gets: held 0, 0.35 and 1 second
	var tall: Array = []; var far: Array = []; var sees: Array = []
	for hold: int in [3, 50, 110]:
		var spot: Array = main.world.perches_near(Vector3(14, 9, 40), 40.0).filter(func(q: Array) -> bool: return q[1] == 0 and q[0].y > 9.0)[0]
		keys([]); p.place(spot[0] + Vector3(0, 0.1, 0), 0.0); main.cam.yaw = 0.0; main.cam.pitch = -0.10; main.cam.snap()
		p._perch = spot; p._go(Player.S.PERCH); p._through = false; p.lit = false; p.chain = 0; await ticks(20)
		Input.action_press("launch"); await ticks(1)
		var a := p.global_position; var high := 0.0; var t := 1; var up_n := 0; var up_ok := 0
		while t < 420 and (p.state == Player.S.PERCH or p._leaping):
			t += 1
			if t == hold: Input.action_release("launch")
			await ticks(1); high = maxf(high, p.global_position.y - a.y)
			if p._leaping: up_n += 1; up_ok += int(not p.target.is_empty())
		sees.append(100 * up_ok / maxi(up_n, 1)); tall.append(snappedf(high, 0.1)); far.append(snappedf(((p.global_position - a) * Vector3(1, 0, 1)).length(), 1.0))
	check("holding E launches bigger", tall[1] > tall[0] + 2.0 and tall[2] > tall[1] + 2.0, "held 0.03, 0.42 and 0.92 s: %s m high, %s m far, a next spot marked %s %% of the way" % [tall, far, sees])


func flow_check(label: String) -> void:
	check(label + ", marks", on_ground == 0 and hidden <= marks * 0.02, "%d marks, %d on the ground, %d out of sight" % [marks, on_ground, hidden])
	print("   looking for spots in a leap: %.2f ms a tick, %.1f at worst, over 6 ms %d of %d times" % [seek_sum / 1000.0 / maxi(seek_n, 1), seek_top / 1000.0, seek_slow, seek_n])
	check(label + ", smooth", sharpest < 1.6 and fastest < 75.0, "fastest %.0f m/s, most sudden change %.1f m/s (%s), brushed something %d times, something in reach %d%% of the leap" % [fastest, sharpest, sharp_at, bumps, 100 * air_ok / maxi(air_n, 1)])


func check(n: String, ok: bool, info: String) -> void:
	if not ok: fails += 1
	print(("PASS  " if ok else "FAIL  ") + n + "  " + info)


func turn_to(goal: Vector3, amount: float) -> void:
	var d := goal - p.global_position
	main.cam.yaw = lerp_angle(main.cam.yaw, atan2(-d.x, -d.z), amount)
	main.cam._still = 0.0


## Lands with Q and presses E `early` seconds before the landing (negative = after it).
func opening(early: float) -> void:
	while p.state in [Player.S.HOP, Player.S.KICK] and p._path_len - p._t > early: await ticks(1)
	if early < 0.0: await ticks(int(-early * 120))
	await press("launch")


## Chains from start towards goal, and counts how often a launch finds a next spot.
func run(label: String, start: Vector3, goal: Vector3, need: int) -> void:
	keys([])
	p.place(start, 0.0)
	p.chain = 0; p.lit = false; p.target = []; p._perch = []
	turn_to(goal, 1.0)
	main.cam.pitch = -0.10
	main.cam.snap()
	await ticks(40)
	keys(["fwd", "sprint"])
	await ticks(50)
	var presses := 0; var refused := 0; var swapped := 0; var links := 0; var bounced := 0; var best := 0; var dry := 0; var bad := 0; var lost := 0; var rise := 0.0; var turn := 0.0
	var styles := [0, 0, 0]
	var meadow := false # crossing open ground with nothing within 30 m may end a chain
	var kicks0 := p.kicks
	var t0 := Time.get_ticks_msec(); var from := p.global_position; var was_lit := false
	while links < 14 and dry < 520 and Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length() > 25.0:
		turn_to(goal, 0.06)
		await ticks(1)
		dry += 1
		if dry > 60 and dry % 40 == 0 and p.state == Player.S.AIR:
			var eye: Vector3 = p.global_position + Vector3.UP
			var all: Array = main.world.perches_near(eye, p._range()) + p.edges.near(eye, p._range())
			var fit: Array = all.filter(func(q: Array) -> bool: return p._score(q) < 9.0)
			print("   nothing marked: at %s going %s up %.0f look %s, range %.0f, %d spots around, %d fit, %d reachable, ahead %s" % [eye.snapped(Vector3.ONE), p.h.normalized().snapped(Vector3.ONE * 0.1), p.velocity.y, p._look().snapped(Vector3.ONE * 0.1), p._range(), all.size(), fit.size(), fit.filter(func(q: Array) -> bool: return p._can_hop(q, eye)).size(), all.filter(func(q: Array) -> bool: return (q[0] - eye).normalized().dot(p.h.normalized()) > 0.5).slice(0, 6).map(func(q: Array) -> Vector3: return q[0].snapped(Vector3.ONE))])
		if was_lit and not p.lit:
			lost += 1
			var near9 := []
			for q: Array in main.world.perches_near(p.global_position, 44.0): near9.append([snappedf(p._score(q), 0.01), snappedf(p.global_position.distance_to(q[0]), 0.1), q[1], q[3]])
			near9.sort(); meadow = meadow or near9.all(func(z: Array) -> bool: return z[1] > 30.0)
			print("   chain lost at %s going %.0f m/s, last landed %.2f s ago, marked %s, spots [score, metres, kind]: %s" % [p.global_position, p.h.length(), p._since_land, not p.target.is_empty(), near9.slice(0, 8)])
		was_lit = p.lit
		var g := p.global_position
		if not g.is_finite() or g.y < main.world.height(g.x, g.z) - 1.5: bad += 1
		if p.target.is_empty() or (p._leaping and p._t < 0.42): continue
		if p.state not in [Player.S.AIR, Player.S.GROUND, Player.S.WALLRUN, Player.S.CLIMB, Player.S.ROLL]: continue
		var bounce := p.lit
		var air := p.state == Player.S.AIR
		var a := p.global_position; var hv := p.h
		await snap()
		var seen := p.target
		if seen.is_empty(): continue
		await ticks(12) # a tenth of a second to react, like a person
		presses += 1
		await press("launch" if bounce else "hop")
		var over := 0
		while p.state == Player.S.VAULT and over < 70: over += 1; await ticks(1) # over the edge first
		if over: await ticks(2)
		if bounce and p.state == Player.S.HOP: styles[0 if p._arc > 0.0 else 1 if p._route.is_empty() else 2] += 1
		if p.state != Player.S.HOP:
			refused += 1; print("   refused: %s from %s now %s t %.2f, target %d, lit %s, old age %.2f, dist %.0f, at %s" % ["E" if bounce else "Q", air, Player.S.keys()[p.state], p._t, p.target.size(), p.lit, p.target_t, a.distance_to(seen[0]), p.global_position]); continue
		if p._perch[0].distance_to(seen[0]) > 3.0:
			swapped += 1
			print("   swapped: wanted %s, went %s, from %s, mark age %.2f" % [seen[0], p._perch[0], p._path[0], p.target_t])
		var to: Vector3 = p._perch[0] - a
		if air: rise = maxf(rise, to.y); turn = maxf(turn, absf(rad_to_deg(hv.signed_angle_to(to * Vector3(1, 0, 1), Vector3.UP))))
		if not bounce:
			await ticks(6); await snap()
			await press("launch") # one-two
		var n := 0
		while p.state in [Player.S.HOP, Player.S.KICK, Player.S.PERCH] and n < 300: n += 1; await ticks(1)
		var b: Vector3 = p._path[3]
		await ticks(9)
		if not p._leaping: bad += 1; print("   no launch, state ", Player.S.keys()[p.state], " kind ", p._perch[1], " spot ", p._perch[0], " he ", p.global_position, " through ", p._through, " t ", p._t)
		await ticks(12); await snap()
		if p.global_position.distance_to(b) < 2.0: bad += 1; print("   stuck after launch at ", b)
		links += 1; dry = 0; best = maxi(best, p.chain); bounced += int(bounce); was_lit = p.lit
	keys([])
	if dry >= 520: print("   gave up waiting: %s for %.1f s at %s going %.0f m/s, lit %s, target %s, clear %.2f, near spots %d" % [Player.S.keys()[p.state], p._t, p.global_position, p.h.length(), p.lit, p.target, p._clear_t, (main.world.perches_near(p.global_position, 38.0) + p.edges.near(p.global_position, 38.0)).filter(func(q: Array) -> bool: return p._score(q) < 9.0).size()])
	print("   E flights: %d straight arcs, %d one tap, %d zigzags; row " % styles)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var far := Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length()
	check(label, (best >= need or (meadow and links >= need)) and bad == 0, "links %d (%d on E), best chain x%d, chain lost %d times, %.0f m at %.1f m/s, presses %d, refused %d, went elsewhere %d, bad %d" % [links, bounced, best, lost, far, far / maxf(secs, 0.1), presses, refused, swapped, bad])


## Side view of every leap style and both kinds of landing, frame by frame.
func poses() -> void:
	var w: World = main.world
	main.hud.visible = false
	var c := Camera3D.new(); c.fov = 34; add_child(c)
	var out := Image.create(260 * 10, 286 * 6, false, Image.FORMAT_RGB8)
	for r in 6:
		var spot := []
		var want: int = [0, 0, 0, 2, 2, 2][r]
		var home := Vector3(14, 3, 20) if want == 0 else Vector3(-160, 0, 150)
		var near := 1e9
		for q: Array in w.perches_near(home + Vector3(r * 6, 0, r * 9), 110.0):
			var d: float = q[0].distance_to(home)
			if q[1] == want and d < near and q[3] >= 0 and (want == 2 or q[0].y > 8.0) and p._can_hop(q, q[0] + Vector3(0, 2, 12)): near = d; spot = q
		keys([])
		p.place(spot[0] + Vector3(0, 1.0, 15), 0.0); main.cam.yaw = 0.0; main.cam.cam.current = true
		await ticks(2)
		p.target = spot; spot[3] = -1
		p.rig.leap_style = (r + 2) % 3
		p._start_hop(false)
		c.current = true
		var t0 := p._path_len
		for f in 10:
			var when: float = [0.12, t0 * 0.8, t0 + 0.02, t0 + 0.07, t0 + 0.13, t0 + 0.20, t0 + 0.28, t0 + 0.37, t0 + 0.47, t0 + 0.60][f]
			while clock < when:
				await get_tree().process_frame
				clock += get_process_delta_time()
				if p.state == Player.S.PERCH and p._t > 0.12: p._leap()
			var look := p.shown + Vector3.UP * 0.9
			c.global_position = look + Vector3(4.6, 0.5, -1.0); c.look_at(look)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			var s := im.get_height()
			var part := im.get_region(Rect2i(im.get_width() / 2 - int(s * 0.455), 0, int(s * 0.91), s)); part.resize(260, 286)
			out.blit_rect(part, Rect2i(0, 0, 260, 286), Vector2i(f * 260, r * 286))
		clock = 0.0
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/poses.jpg"), 0.9)
	print("poses saved")


var clock := 0.0


func _ready() -> void:
	p = main.player
	p.choose_character("original")
	main.clock_speed = 0.0
	var w: World = main.world
	var counts := [0, 0, 0]
	for k in w.perches:
		for q: Array in w.perches[k]: counts[q[1]] += 1
	print("landing spots: tops %d, treetops %d, trunks %d" % counts)
	var g := func(x: float, z: float) -> Vector3: return Vector3(x, w.height(x, z) + 0.5, z)
	var args := OS.get_cmdline_user_args()
	if args.has("--poses"):
		await poses(); get_tree().quit(); return
	film = args.has("--a") or args.has("--zipfilm")
	if args.has("--zipfilm"):
		await zips("film forest", g.call(-190, 40), g.call(-470, 40), false)
		await zips("film town", Vector3(14, 3.4, 84), Vector3(40, 3, -125), false)
		done(); return
	if args.has("--c"):
		if args.has("--off"): await hop_offs(g); done(); return
		if args.has("--free"): await breaking(g); done(); return
		if args.has("--edging"): await edging(g); done(); return
		if args.has("--aiming"): await aiming(); done(); return
		if args.has("--houses"): await houses(); done(); return
		if args.has("--forward"): await forward_only(); done(); return
		if args.has("--mash"): await mash(g); done(); return
		if not args.has("--town"): await zigzags("zigzag, forest", [g.call(-190, 40), g.call(-300, 60), g.call(-160, 150)])
		if args.has("--town"): await zigzags("zigzag, town", [Vector3(14, 3.4, 84), Vector3(-53, 3.4, 80), Vector3(14, 3.4, -20)])
		done(); return
	if args.has("--water"):
		await water_view(); get_tree().quit(); return
	if args.has("--side"):
		await side_view(); get_tree().quit(); return
	if args.has("--b"): await part_b(w, g); done(); return
	await run("cloudpine wood", g.call(-190, 40), g.call(-470, 40), 2)
	await run("town roofs", Vector3(14, 3.4, 84), Vector3(40, 3, -125), 2) # longer leaps, fewer of them
	done()


func part_b(w: World, g: Callable) -> void:
	if OS.get_cmdline_user_args().has("--keys"): await part_keys(w, g); return
	await run("forest west", g.call(-160, 150), g.call(-420, 260), 2)
	await run("forest north", g.call(-150, -170), g.call(-430, -190), 2)
	await run("bamboo", g.call(170, 230), g.call(360, 300), 2)
	await run("town west", Vector3(-53, 3.4, 80), Vector3(-90, 3, -120), 2)
	await run("spires", g.call(240, 20), g.call(345, -30), 1)


func part_keys(w: World, g: Callable) -> void:
	await zips("Q to Q, forest", g.call(-190, 40), g.call(-470, 40), false)
	await zips("Q to Q, town", Vector3(14, 3.4, 84), Vector3(40, 3, -125), false)
	await zips("Q pressed mid-flight, forest", g.call(-190, 40), g.call(-470, 40), true)
	await zips("Q pressed mid-flight, town", Vector3(14, 3.4, 84), Vector3(40, 3, -125), true)
	keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys(["fwd"]); await ticks(90)
	await press(); var first := p._perch; await press(); await press("launch")
	var k := 0
	while not p._leaping and k < 200: k += 1; await ticks(1)
	check("Q, Q, E launches off the second spot", p._leaping and not is_same(first, p._perch), "")
	# a new target in the middle of a zigzag
	var moved := 0; var tried := 0
	for deg: float in [50.0, -50.0, 80.0, -80.0, 30.0, -30.0, 65.0, -65.0]:
		keys([]); p.place(Vector3(14, 12.0, 84), 0); p.lit = false; p._perch = []; turn_to(Vector3(40, 12, -125), 1.0); main.cam.pitch = -0.05; main.cam.snap()
		p.h = Vector3(0, 0, -26); p.velocity = p.h + Vector3.UP * 6.0
		await ticks(20)
		if p.target.is_empty(): continue
		await press()
		var was := p._perch
		main.cam.yaw += deg_to_rad(deg)
		for i in 12:
			await ticks(1)
			if p.target and (p._via or p._arc > 0.0): break
		if p.target.is_empty() or (p._via.is_empty() and p._arc <= 0.0): continue
		tried += 1
		await press()
		var k2 := 0
		while p.state in [Player.S.HOP, Player.S.KICK] and k2 < 300: k2 += 1; await ticks(1)
		moved += int(p.state == Player.S.PERCH and not is_same(was, p._perch))
	check("changing target mid-zigzag", tried >= 3 and moved == tried, "%d of %d went to the new one" % [moved, tried])
	# E launches whenever it is pressed: [name, seconds before the landing]
	for q: Array in [["Q then E right away", 9.0], ["E on the landing", 0.01], ["E 0.3 s after", -0.30], ["E 2 s after", -2.0]]:
		keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys(["fwd"]); await ticks(90); p.lit = false; p.chain = 0
		await press()
		var zip := p._path_len
		await opening(q[1])
		var n := 0
		while p.state in [Player.S.HOP, Player.S.KICK, Player.S.PERCH] and n < 240: n += 1; await ticks(1)
		check(q[0], p.lit and p._leaping and p.chain == 1 and absf(p.h.length() - Player.LEAP) < 6.0 and p.velocity.y > 22.0, "zip %.2f s, %s, %.0f m/s forward, %.1f up" % [zip, Player.S.keys()[p.state], p.h.length(), p.velocity.y])
	keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); keys(["fwd"]); await ticks(90)
	await press()
	while p.state in [Player.S.HOP, Player.S.KICK]: await ticks(1)
	var at := p.global_position
	await ticks(200)
	check("Q alone zips and stays", p.state == Player.S.PERCH and p.global_position.distance_to(at) < 0.05, "")
	keys(["fwd"]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); await ticks(90); p.lit = false; p.chain = 0
	var had := not p.target.is_empty()
	p.log_states.clear(); await press("launch"); await ticks(4)
	check("E on the ground is a dash", had and p.log_states.has("DASH") and not p.log_states.has("HOP"), "")


## Goes from spot to spot with Q only.
func zips(label: String, start: Vector3, goal: Vector3, early: bool) -> void:
	keys([]); p.place(start, 0.0); turn_to(goal, 1.0); main.cam.pitch = -0.10; main.cam.snap()
	await ticks(40); keys(["fwd"]); await ticks(60)
	for i in 200:
		if p.target: break
		await ticks(1)
	await press()
	var hops := []; var k0 := p.kicks; var done_n := 0; var unseen := 0; var ignored := 0; var stuck := 0; var from := p.global_position
	for i in 8:
		if Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length() < 25.0: break
		turn_to(goal, 1.0)
		if early:
			for t in 6: turn_to(goal, 1.0); await ticks(1)
		else:
			var n := 0
			while p.state in [Player.S.HOP, Player.S.KICK] and n < 100: n += 1; await ticks(1)
			for t in 14: turn_to(goal, 0.3); await ticks(1)
		await snap()
		if p.target.is_empty(): unseen += 1
		var here := p._perch
		await press()
		if film: await ticks(9); await snap()
		var w := 0
		while is_same(p._perch, here) and w < 90: w += 1; await ticks(1)
		if not is_same(p._perch, here): hops.append("%s kind %d %.0f m" % [p._perch[0].snapped(Vector3.ONE), p._perch[1], here[0].distance_to(p._perch[0]) if here else 0.0])
		if is_same(p._perch, here): print("   hops ", hops, " roof over him ", p._ray(p.global_position + Vector3.UP, p.global_position + Vector3.UP * 6.0).get("position")); ignored += 1; print("   around: ", (main.world.perches_near(p.global_position, 38.0) + p.edges.near(p.global_position, 38.0)).filter(func(q: Array) -> bool: return p._score(q) < 9.0).map(func(q: Array) -> Array: return [q[0].snapped(Vector3.ONE * 0.1), q[1], q[3], snappedf(p._score(q), 0.01), p._can_hop(q, p.global_position + Vector3.UP)]).slice(0, 14), " look ", p._look(), " normal ", p._stood); print("   ignored in ", Player.S.keys()[p.state], " at ", p.global_position, " via ", p._via, " target ", p.target, " from ", p._seek_from()); break
		done_n += 1
	var m := 0
	while p.state in [Player.S.HOP, Player.S.KICK] and m < 240: m += 1; await ticks(1)
	if p.state != Player.S.PERCH: stuck += 1; print("   did not end on a spot: %s after %d ticks at %s, spot %s" % [Player.S.keys()[p.state], m, p.global_position, p._perch])
	keys([])
	check(label, done_n >= 5 and stuck == 0, "%d in a row, no target showing %d, ignored %d, kicked off things %d times, %.0f m" % [done_n, unseen, ignored, p.kicks - k0, from.distance_to(p.global_position)])


## Q, then Space off the spot, then Q again: he has to push off something, never be yanked out of the air.
func breaking(g: Callable) -> void:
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
					was = p.global_position # from here on he flies by himself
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
	var bad := 0; var tried := 0; var step := 0.0; var fast_t := 9.0
	for s: Vector3 in [Vector3(14, 3.4, 84), g.call(-190, 40), Vector3(-53, 3.4, 80)]:
		for wait: int in [2, 10, 30]:
			for walk: Array in [[], ["fwd"], ["left"]]:
				keys([]); p.place(s, 0.0); p.chain = 0; p.lit = false; p._perch = []
				main.cam.yaw = 0.0 if s.x > -100 else PI * 0.5; main.cam.pitch = -0.05; main.cam.snap(); await ticks(30)
				await press()
				while p.state in [Player.S.HOP, Player.S.KICK]: await ticks(1)
				await ticks(20)
				if p.state != Player.S.PERCH: continue
				keys(walk + ["jump"]); await ticks(wait)
				keys(walk + ["jump", "hop"]); await ticks(2); keys(walk)
				if p.state == Player.S.AIR: await ticks(12)
				if p.state != Player.S.HOP: print("   no Q: state ", Player.S.keys()[p.state], " target ", p.target.size()); continue
				tried += 1
				if p._via.is_empty() and not p._just_below(p._perch[0]): bad += 1; print("   yanked: wait %d walk %s from %s to %s" % [wait, walk, p._path[0], p._land_at])
				var was := p.global_position; var t := 0
				while p.state in [Player.S.HOP, Player.S.KICK] and t < 300: t += 1; await ticks(1); step = maxf(step, was.distance_to(p.global_position)); was = p.global_position
				fast_t = minf(fast_t, t / 120.0)
	keys([])
	check("Q, Space, Q pushes off first", bad == 0 and tried > 15 and step < 0.85, "%d tries, yanked %d, biggest step %.2f m, quickest %.2f s" % [tried, bad, step, fast_t])


## Jumps, looks somewhere at an angle to the flight and presses Q in the air.
## Checks that he is only ever pulled inside the lane, and otherwise touches something solid first.
func zigzags(label: String, starts: Array) -> void:
	var tried := 0; var kicked := 0; var direct := 0; var ignored := 0; var pulled := 0; var ghost := 0; var blocked := 0; var walls := 0
	var many := []; many.resize(13); many.fill(0)
	var twice := 0; var back := 0; var sharp := 0.0; var ahead := 0; var down := 0; var ups := 0; var think := 0
	var slow := 0.0; var total := 0.0; var missed := 0; var jerk := 0.0
	for s: Vector3 in starts:
		for deg: float in [0.0, 35.0, -60.0, 90.0, -90.0, 130.0, -150.0, 180.0]:
			for speed: float in [0.0, 26.0]:
				keys([]); p.place(s + Vector3.UP * (0.0 if speed == 0.0 else 9.0), 0.0); p.chain = 0; p.lit = false; p.target = []; p._perch = []
				main.cam.yaw = deg_to_rad(deg); main.cam.pitch = -0.05; main.cam.snap()
				if speed == 0.0:
					await ticks(20); await press("jump"); await ticks(12)
				else:
					p.h = Vector3(0, 0, -speed); p.velocity = p.h + Vector3.UP * 6.0
					await ticks(14)
				var n := 0
				while (p.target.is_empty() or p._clear_t > 0.06) and p.state == Player.S.AIR and n < 40: n += 1; await ticks(1)
				if p.target.is_empty() or p.state != Player.S.AIR: missed += 1; continue
				tried += 1
				var k0 := p.kicks
				Input.action_press("hop"); await ticks(1); await ticks(1); Input.action_release("hop")
				if p.state != Player.S.HOP: ignored += 1; print("   ignored: %s %.0f %.0f state %s target %s old %s age %.2f clear %.2f buf %.2f score %.2f" % [s, deg, speed, Player.S.keys()[p.state], p.target, p._old_target, p.target_t, p._clear_t, p._hop_buf, p._score(p._old_target, true) if p._old_target else -1.0]); continue
				var via: Array = p._via.duplicate()
				if via: many[p._route.size()] += 1
				# does the plan carry his momentum?
				if via:
					var all: Array = [via] + p._route
					var t9 := Time.get_ticks_usec()
					p._weave(p._path[0], p._perch[0], true, Vector3(0, 0, -speed), false)
					think = maxi(think, Time.get_ticks_usec() - t9)
					var start9: Vector3 = p._path[0]; var to9: Vector3 = p._perch[0] - start9
					var on := -0.5 if to9.dot(Vector3(0, 0, -1)) > 0.2 * to9.length() or speed == 0.0 else -99.0
					for i9 in all.size():
						var pos: Vector3 = all[i9][0]
						if i9 > 0 and all.slice(0, i9 + 1).filter(func(z: Array) -> bool: return z.size() > 3 and z[3]).size() > 1 and all[i9][3]: twice += 1
						var o9 := (pos - start9).dot(to9.normalized())
						if o9 < on: back += 1
						on = o9
						if i9 > 0 and to9.y > to9.length() * 0.35: ups += 1; down += int(pos.y < all[i9 - 1][0].y - 1.5)
					if speed > 0.0 and absf(deg) < 40.0:
						var leg: Vector3 = (via[0] - start9) * Vector3(1, 0, 1)
						if leg.length() > 1.0: ahead += 1; sharp += absf(rad_to_deg(Vector3(0, 0, -1).signed_angle_to(leg, Vector3.UP)))
				var need := int(not via.is_empty()) + p._route.size()
				if via.is_empty():
					direct += 1
					var to: Vector3 = p._perch[0] - p._path[0]
					if p._arc <= 0.0 and (-to.y < 1.4 or -to.y < (to * Vector3(1, 0, 1)).length() * 0.95): pulled += 1; print("   pulled: ", deg, " ", speed, " ", to)
				else:
					kicked += 1; walls += int(via[1].y < 0.5)
					var c: Vector3 = via[0] + Vector3.UP * 0.5
					var solid: bool = via[2] or not p._ray(c, c - via[1] * 1.6 if via[1].y > 0.5 else via[0] + Vector3.UP * 0.5 - via[1] * 1.0).is_empty()
					for q: Array in main.world.perches_near(via[0], 3.0): solid = solid or (q[0].distance_to(via[0]) < 0.1) # treetops are soft
					if not solid: ghost += 1; print("   nothing there: ", via)
					var end9: Array = p._route[-1] if p._route else via
					var eye: Vector3 = end9[0] + Vector3.UP * 0.9 + end9[1] * 0.2
					var goal: Vector3 = p._perch[0] + Vector3.UP * 0.8
					var b := p._ray(eye, goal)
					if not b.is_empty() and goal.distance_to(b.position) > 1.6: blocked += 1
				var t := 0; var was := p.global_position
				while p.state in [Player.S.HOP, Player.S.KICK] and t < 300:
					t += 1; await ticks(1)
					jerk = maxf(jerk, p.global_position.distance_to(was)); was = p.global_position
				if p.state != Player.S.PERCH or p.global_position.distance_to(p._land_at) > 0.1 or p.kicks - k0 != need: ignored += 1; print("   did not arrive: ", Player.S.keys()[p.state])
				slow = maxf(slow, t / 120.0); total += t / 120.0
	keys([])
	print("   momentum: off the ground more than once %d, backwards %d, flying ahead his first touch is %.0f degrees off his line (%d), going up he dropped %d of %d, planning at most %.1f ms" % [twice, back, sharp / maxf(ahead, 1), ahead, down, ups, think / 1000.0])
	check(label, ignored == 0 and twice == 0 and back == 0 and pulled == 0 and ghost == 0 and kicked > 10 and jerk < 0.95 and slow < 2.0, "%d presses: %d straight, %d kicked (%d off walls), pulled %d, nothing under him %d, way blocked %d, ignored %d, avg %.2f s, longest %.2f s, biggest step %.2f m, no target %d, touches 1, 2, 3...: %s" % [tried, direct, kicked, walls, pulled, ghost, blocked, ignored, total / maxf(tried, 1), slow, jerk, missed, many])


## Flying forward all over the map, then Q or E at something ahead: he must never travel backwards on the way.
func forward_only() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 78 if OS.get_cmdline_user_args().has("--two") else 77
	var began := Time.get_ticks_msec()
	var tried := 0; var back := 0; var stalls := 0; var worst := 0.0; var free := 0; var late := 0; var field := 0
	var spots: Array = main.world.perches_near(Vector3(-250, 0, 0), 260.0) + main.world.perches_near(Vector3(40, 0, 0), 120.0)
	var dead := 0; var missed := 0; var slow_e := 0; var longest_e := 0
	while tried < 60 and Time.get_ticks_msec() - began < 55000:
		var q: Array = spots[rng.randi() % spots.size()]
		var way := Vector3(0, 0, -1).rotated(Vector3.UP, rng.randf() * TAU)
		var from: Vector3 = q[0] + Vector3.UP * rng.randf_range(1.0, 6.0) + way * rng.randf_range(2.0, 14.0)
		if from.y < main.world.height(from.x, from.z) + 2.0 or not p._ray(from, from + way * 7.0).is_empty(): continue
		keys([]); p.place(from, 0.0); p._perch = q; p._stood = [q[0], Vector3.UP]; p.target = []; p._old_target = []; p._next = []
		main.cam.yaw = atan2(-way.x, -way.z) + rng.randf_range(-0.5, 0.5); main.cam.pitch = rng.randf_range(-0.25, 0.1); main.cam.snap()
		p.h = way * rng.randf_range(22.0, 32.0); p.velocity = p.h + Vector3.UP * rng.randf_range(-8.0, 6.0); p._leaping = true; p.lit = tried % 2 == 0
		var n := 0
		while (p.target.is_empty() or n < 14) and p.state == Player.S.AIR and n < 30: n += 1; await ticks(1)
		if p.target.is_empty() or p.state != Player.S.AIR: late += 1
		if p.target.is_empty() or p.state != Player.S.AIR: continue
		var a := p.global_position; var h0 := p.h.normalized()
		Input.action_press("launch" if p.lit else "hop"); await ticks(1); await ticks(1); Input.action_release("launch"); Input.action_release("hop")
		var wait := 0
		while p.lit and p.state == Player.S.AIR and wait < 40: wait += 1; await ticks(1) # the press is remembered for a moment
		if wait: slow_e += 1; longest_e = maxi(longest_e, wait)
		if p.state != Player.S.HOP:
			if p.lit: dead += 1; print("   marked, but E did nothing: ", Player.S.keys()[p.state], " at ", p.global_position, " mark ", p.target)
			continue
		tried += 1
		var plan: Array = ([p._via] if p._via else []) + p._route
		if plan.is_empty(): free += 1
		var goal: Vector3 = p._perch[0] - a; var flat := goal * Vector3(1, 0, 1); var dir := flat.normalized()
		var ahead := h0.dot(dir) > 0.3 and flat.length() > 6.0
		var top := 0.0; var drop := 0.0; var t := 0; var first := true; var most := 0.0
		while p.state in [Player.S.HOP, Player.S.KICK] and t < 300:
			t += 1; await ticks(1)
			var on := (p.global_position - a).dot(dir)
			top = maxf(top, on); drop = maxf(drop, top - on)
			if first and p.state == Player.S.KICK: first = false; most = (p.global_position - a).dot(h0)
			if p.global_position.distance_to(p._land_at) < 1.6 and p._via.is_empty(): break
		if p.lit and p.global_position.distance_to(p._land_at) > 2.0: missed += 1
		if not ahead: continue
		field += 1
		worst = maxf(worst, drop)
		if drop > 0.8:
			back += 1
			if back < 6: print("   went backwards %.1f m (%s): from %s going %s to %s by way of %s" % [drop, "E" if p.lit else "Q", a, h0, p._perch[0], plan.map(func(z: Array) -> Vector3: return z[0])])
		if not first and most < 1.0: stalls += 1; print("   stopped dead %.1f m (%s): from %s going %s to %s by way of %s" % [most, "E" if p.lit else "Q", a, h0, p._perch[0], plan.map(func(z: Array) -> Vector3: return z[0])])
	keys([])
	check("what is marked is reached", dead == 0 and missed == 0, "E did nothing %d times, missed the mark %d times, answered late %d times, %.2f s at most" % [dead, missed, slow_e, longest_e / 120.0])
	check("only ever forward", back == 0 and stalls == 0 and field > 15, "%d flights ahead, went backwards %d, stopped dead %d, most backwards %.1f m, %d of %d needed no touch" % [field, back, stalls, worst, free, tried])


## Stands somewhere, looks at the edges around him one after another: each has to be markable, and the search has to stay cheap.
func edging(g: Callable) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var worst := 0; var sum := 0; var calls := 0
	for place: Array in [["town street", Vector3(14, 3.4, 60)], ["town roof", Vector3(20.6, 16.0, 46)], ["forest", g.call(-190, 40)], ["hills", g.call(-332, -184)], ["mountain side", g.call(-250, -330)], ["lake", g.call(4, 226)]]:
		keys([]); p.place(place[1], 0.0); p._perch = []; p.target = []; p._old_target = []; p.lit = false
		await ticks(150)
		var all: Array = p.edges.near(p.global_position, 36.0).filter(func(q: Array) -> bool: return q[0].distance_to(p.global_position) > 9.0 and q[0].distance_to(p.global_position) < 36.0)
		var old: int = main.world.perches_near(p.global_position, 36.0).filter(func(q: Array) -> bool: return q[0].distance_to(p.global_position) < 36.0).size()
		var seen := 0; var got := 0; var miss := []; var whole := all.size()
		for n in 60:
			if seen >= 14 or all.is_empty(): break
			if all.is_empty(): break
			var q: Array = all.pop_at(rng.randi() % all.size()) # every place once
			if whole < 14: all.append(q) # too few for that
			var far := p._ray(p.global_position + Vector3.UP * 1.6, q[0] + Vector3.UP * 0.5)
			if not far.is_empty() and far.position.distance_to(q[0]) > 1.2: continue
			for i in 3:
				var c: Vector3 = main.cam.cam.global_position if i else p.global_position + Vector3.UP * 1.3
				var d: Vector3 = q[0] + Vector3.UP * (0.6 if q[1] != 1 else -0.6) - c
				main.cam.yaw = atan2(-d.x, -d.z); main.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.10, -1.2, 0.98); main.cam.snap(); main.cam._still = 0.0
				for k in 5: await get_tree().process_frame
			await ticks(7)
			if not p._seen(q) or not p._can_hop(q, p.global_position + Vector3.UP) or p._look().angle_to(q[0] + Vector3.UP * (0.6 if q[1] != 1 else -0.6) - main.cam.cam.global_position) > 0.03: continue
			seen += 1
			var t0 := Time.get_ticks_usec(); p._seek_t = 0.0; p._seek(0.0); t0 = Time.get_ticks_usec() - t0
			worst = maxi(worst, t0); sum += t0; calls += 1
			if p.target and p.target[0].distance_to(q[0]) < 4.0: got += 1
			else: miss.append([q[0].snapped(Vector3.ONE * 0.1), p.target[0].snapped(Vector3.ONE * 0.1) if p.target else null, "score %.2f against %.2f, look off by %.3f and %.3f, pitch %.2f" % [p._score(q), p._score(p.target), p._look().angle_to(q[0] + Vector3.UP * 0.6 - main.cam.cam.global_position), p._look().angle_to(p.target[0] + Vector3.UP * 0.6 - main.cam.cam.global_position), main.cam.pitch] if p.target else ""])
		check("edges, " + place[0], (seen > 3 or place[0] == "hills") and got >= seen * 0.8, "%d places to go within 36 m (was %d), looked at %d, marked %d %s" % [whole + old, old, seen, got, miss.slice(0, 3)])
	check("search is cheap", sum / maxf(calls, 1) < 2500, "%.2f ms on average, %.2f ms at worst, 25 times a second" % [sum / maxf(calls, 1) / 1000.0, worst / 1000.0])


## Looks straight at things from all over: does that mark them, and does E then fly there in one jump when it can?
func aiming() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var spots: Array = main.world.perches_near(Vector3(-250, 0, 0), 240.0) + main.world.perches_near(Vector3(0, 0, -20), 110.0)
	var began := Time.get_ticks_msec()
	var seen := [0, 0, 0]; var got := [0, 0, 0]; var surf := 0; var none := 0; var arcs := 0; var kicked := 0; var lost := 0; var flown := 0; var wrong := 0; var longest := 0.0; var tap := 0; var far := 0
	while Time.get_ticks_msec() - began < 62000 and seen[0] + seen[1] + seen[2] < 90:
		var q: Array = spots[rng.randi() % spots.size()]
		var off := Vector3(rng.randf_range(12, 32), 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		var at: Vector3 = q[0] + off
		var low := main.world.height(at.x, at.z) as float
		if low < 0.5 or q[0].y - low > 24.0: continue
		var roof := p._ray(Vector3(at.x, q[0].y + 12.0, at.z), Vector3(at.x, low - 1.0, at.z))
		if roof.is_empty() or roof.normal.y < 0.6: continue
		at = roof.position
		keys([]); p.place(at, 0.0); p._perch = []; p.target = []; p._old_target = []; p.lit = false; p.chain = 0; p.velocity = Vector3.ZERO; p.h = Vector3.ZERO
		await ticks(6)
		var d: Vector3 = q[0] + Vector3.UP * (0.6 if q[1] != 1 else -1.0) - (p.global_position + Vector3.UP * 1.3)
		main.cam.yaw = atan2(-d.x, -d.z); main.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.10, -1.2, 0.98); main.cam.snap(); main.cam._still = 0.0
		for i in 12: await get_tree().process_frame
		var c: Vector3 = main.cam.cam.global_position
		d = q[0] + Vector3.UP * (0.6 if q[1] != 1 else -1.0) - c
		main.cam.yaw = atan2(-d.x, -d.z); main.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.10, -1.2, 0.98); main.cam._still = 0.0
		for i in 6: await get_tree().process_frame
		await ticks(8)
		c = main.cam.cam.global_position
		var sight := p._ray(p.global_position + Vector3.UP * 1.5, q[0] + Vector3.UP * 0.9)
		if not sight.is_empty() and sight.position.distance_to(q[0]) > 2.0 or not p._seen(q): continue
		if q[3] < 0: continue
		seen[q[1]] += 1
		if p.target.is_empty(): none += 1; continue
		if p.target[0].distance_to(q[0]) < 3.6: got[q[1]] += 1
		surf += int(is_same(p.target, p._aimed))
		# E from here
		p.lit = true; p._touch_t = 0.0
		await ticks(10)
		if p.target.is_empty(): far += 1; continue
		var to: Vector3 = p.target[0]; var k0 := p.kicks
		await press("launch")
		if p.state != Player.S.HOP: lost += 1; continue
		flown += 1; to = p._perch[0]
		var one := p._arc > 0.0
		if one: arcs += 1
		else: kicked += 1
		var t := 0
		while p.state in [Player.S.HOP, Player.S.KICK] and t < 330: t += 1; await ticks(1)
		longest = maxf(longest, t / 120.0)
		if p.global_position.distance_to(to) > 2.5 and not p._leaping: wrong += 1
		if not one and p.kicks == k0 + 1 and p._arc > 0.0: tap += 1
	keys([])
	var all: int = seen[0] + seen[1] + seen[2]
	check("looking at a thing marks it", got[0] + got[1] + got[2] > all * 0.85 and all > 30, "solid tops %d of %d, treetops %d of %d, trunks %d of %d, nothing marked %d, %d were free surfaces" % [got[0], seen[0], got[1], seen[1], got[2], seen[2], none, surf])
	check("E flies straight there", wrong == 0 and lost < 3 and arcs + tap > flown * 0.9, "%d flights: %d in one jump, %d touched something first (%d of those one tap then an arc), %d not started, %d missed the spot, longest %.2f s" % [flown, arcs, kicked, tap, lost, wrong, longest])


## Running and jumping at house walls all over town: he must never end up inside one.
func houses() -> void:
	var tried := 0; var inside := 0; var vaults := 0
	for i in 17:
		var z := -112.0 + i * 12.0
		for s: float in [1.0, -1.0]:
			var at := Vector3(14 * s, 6.0, z)
			var hit := p._ray(at, at + Vector3(20 * s, 0, 0))
			if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
			var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			for way in 2: # along the wall, then straight at it
				tried += 1
				keys([]); p.place(hit.position + n * (0.8 if way == 0 else 3.0) - Vector3.UP * (0.0 if way == 0 else 2.4), 0.0); p.log_states.clear()
				var dir: Vector3 = (n.cross(Vector3.UP) - n * 0.35).normalized() if way == 0 else -n
				main.cam.yaw = atan2(-dir.x, -dir.z); main.cam.snap()
				keys(["fwd", "sprint"]); p.h = dir * 15.0; p.velocity = p.h + Vector3.UP * 3.0; p._go(Player.S.AIR if way == 0 else Player.S.GROUND)
				await ticks(75)
				vaults += int(p.log_states.has("VAULT"))
				var c := p.global_position + Vector3.UP
				var shut := not p._ray(c, c + Vector3.UP * 12.0).is_empty()
				for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]: shut = shut and not p._ray(c, c + d * 14.0).is_empty()
				if shut: inside += 1; print("   stuck inside a house at ", p.global_position, " started ", hit.position, " way ", way)
	keys([])
	check("house walls are solid", inside == 0 and tried > 20, "%d walls tried, %d vaults, ended inside %d" % [tried, vaults, inside])


## Running on the river, seen from close behind and from the side.
func water_view() -> void:
	main.hud.visible = false
	var out := Image.create(640 * 4, 360 * 3, false, Image.FORMAT_RGB8)
	var c := Camera3D.new(); c.fov = 45; add_child(c)
	p.place(Vector3(main.world.river_x(60.0), 0.3, 60.0), 0.0); main.cam.yaw = 0.0; main.cam.snap()
	keys(["fwd", "sprint"]); p.h = Vector3(0, 0, -15); p.velocity = p.h; await ticks(90)
	for i in 12:
		if i >= 4:
			c.current = true
			c.global_position = p.shown + (Vector3(3.0, 0.7, 0.8) if i < 8 else Vector3(1.4, 0.8, 2.6)); c.look_at(p.shown + Vector3.UP * 0.45)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.resize(640, 360); im.convert(Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(i % 4 * 640, i / 4 * 360))
		await ticks(9)
	print("saved, state ", Player.S.keys()[p.state])
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/water.jpg"), 0.9)


## A fixed camera from the side, one picture every few hundredths of a second: zigzags, then both wall runs.
func side_view() -> void:
	main.hud.visible = false
	var c := Camera3D.new(); c.fov = 50; add_child(c)
	for who: String in ["original"]:
		p.choose_character(who); main.cam.cam.current = true; await ticks(10)
		var out := Image.create(256 * 12, 216 * 6, false, Image.FORMAT_RGB8)
		var starts := [[Vector3(14, 3.4, 84), 60.0], [Vector3(-53, 3.4, 60), -70.0], [Vector3(-190, 0, 40), 100.0], [Vector3(-300, 0, 60), 60.0]]
		for row in 6:
			keys([])
			if row < 4:
				var at: Vector3 = starts[row][0]
				if at.y == 0.0: at.y = main.world.height(at.x, at.z)
				p.place(at + Vector3.UP * 9.0, 0.0); p._perch = []; main.cam.yaw = deg_to_rad(starts[row][1]); main.cam.pitch = -0.05; main.cam.snap(); main.cam.cam.current = true
				p.h = Vector3(0, 0, -26); p.velocity = p.h + Vector3.UP * 6.0
				await ticks(14)
				for i in 40:
					if p.target: break
					await ticks(1)
				if p.target.is_empty(): continue
				p._start_hop(false)
				print("   row %d: %d touches" % [row, p._route.size() + int(not p._via.is_empty())])
			else: # 4 along a wall, 5 straight up it
				main.cam.cam.current = true
				p.place(Vector3(14, 3.4, 20), 0.0); await ticks(5)
				var hit := p._ray(Vector3(14, 6.0, 20), Vector3(60, 6.0, 20))
				if hit.is_empty(): print("no wall"); continue
				var n: Vector3 = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
				p.place(hit.position + n * (0.8 if row == 4 else 2.5) - Vector3.UP * (0.0 if row == 4 else 2.4), 0.0)
				var along := n.cross(Vector3.UP)
				var dir := (along - n * 0.35).normalized() if row == 4 else -n
				main.cam.yaw = atan2(-dir.x, -dir.z); main.cam.snap()
				keys(["fwd", "sprint"]); p.h = dir * 15.0; p.velocity = p.h + Vector3.UP * 3.0; p._go(Player.S.AIR if row == 4 else Player.S.GROUND)
				var tries := 0
				while p.state not in [Player.S.WALLRUN, Player.S.CLIMB] and tries < 90: tries += 1; await ticks(1)
				await ticks(12)
				print("   row %d: %s" % [row, Player.S.keys()[p.state]])
			c.current = true
			for f in 12:
				var look := p.shown + Vector3.UP * 0.9
				var off := p._hop_dir.cross(Vector3.UP) * 4.6 if row < 4 else p._n * 3.6 + Basis(Vector3.UP, main.cam.yaw) * Vector3(0, 0.3, 1.6)
				c.global_position = look + off + Vector3.UP * 0.5; c.look_at(look)
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
				var ih := im.get_height(); var iw := int(ih * 256.0 / 216.0)
				var part := im.get_region(Rect2i((im.get_width() - iw) / 2, 0, iw, ih)); part.resize(256, 216)
				out.blit_rect(part, Rect2i(0, 0, 256, 216), Vector2i(f * 256, row * 216))
				if row >= 4: print("   row %d frame %d: %s at %s, over him %s, under him %s" % [row, f, Player.S.keys()[p.state], p.global_position, p._ray(p.global_position + Vector3.UP, p.global_position + Vector3.UP * 12.0).get("position", "open"), p._ray(p.global_position + Vector3.UP, p.global_position - Vector3.UP * 12.0).get("position", "open")])
				await ticks(8 if row < 4 else 5)
		out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/side_%s.jpg" % who), 0.9)
	print("side view saved")


func done() -> void:
	if marks > 0: flow_check("flow")
	print("RESULT  %d failed, %.0f fps" % [fails, Performance.get_monitor(Performance.TIME_FPS)])
	if shots:
		var n := mini(shots.size(), 32)
		var sheet := Image.create(640 * 4, 360 * ceili(n / 4.0), false, Image.FORMAT_RGB8)
		for i in n: sheet.blit_rect(shots[i], Rect2i(0, 0, 640, 360), Vector2i(i % 4 * 640, i / 4 * 360))
		sheet.save_jpg(ProjectSettings.globalize_path("res://../test_shots/chain.jpg"), 0.85)
	get_tree().quit()
