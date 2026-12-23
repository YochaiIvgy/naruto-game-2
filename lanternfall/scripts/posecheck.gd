extends "res://scripts/chaintest.gd"
## Plays the main character through the real controls and watches only his body: twisting, turning on the spot, stopping, cost.
func _ready() -> void:
	p = main.player; p.choose_character("2nrt"); main.clock_speed = 0.0
	await ticks(20)
	var rig: Hero = p.rig
	var hips := func() -> float:
		var s := rig.skel
		var d: Vector3 = rig.to_local(s.to_global(s.get_bone_global_pose(rig._bone("RightUpLeg")).origin)) - rig.to_local(s.to_global(s.get_bone_global_pose(rig._bone("LeftUpLeg")).origin))
		return rad_to_deg(atan2(-d.z, d.x))
	# jumps from a run: he never turns his body
	keys([]); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = 0.0; main.cam.snap(); await ticks(40)
	var most := 0.0; var used := {}
	for n in 6:
		p.place(Vector3(14, 3.4, 84), 0); keys(["fwd", "sprint"]); await ticks(70 + n * 7); press("jump")
		if n % 2 == 1: await ticks(40); press("jump")
		for k in 150:
			await ticks(1)
			if p.state == Player.S.AIR: most = maxf(most, absf(hips.call()))
		used[str(rig.vary._last.get("jump", -1)) + str(rig.vary._twin)] = true
	check("no twisting in the air", most < 50.0, "hips turned %d degrees at most, also in a double jump" % most)
	# stopping: the same way down in speed as ever, and the feet end up still
	keys(["fwd", "sprint"]); p.place(Vector3(14, 3.4, 84), 0); await ticks(150)
	keys([]); var t := 0; var from := p.global_position
	while p.h.length() > 0.05 and t < 240: t += 1; await ticks(1)
	print("   stops in %.2f s and %.1f m" % [t / 120.0, from.distance_to(p.global_position)])
	await ticks(70)
	var foot: Vector3 = rig.socket("footR"); var slid := 0.0
	for k in 60: await ticks(1); slid = maxf(slid, Vector2(rig.socket("footR").x - foot.x, rig.socket("footR").z - foot.z).length())
	check("feet are still after stopping", slid < 0.12, "%.2f m" % slid)
	# turning on the spot
	p.place(Vector3(14, 3.4, 84), 0); await ticks(60)
	p._perch = [p.global_position, World.P.TOP, 0.0, -1, Vector3.ZERO]; p.lit = true; p._through = false; p._go(Player.S.PERCH)
	await ticks(60)
	var steps := 0; var inside := false; var head := 0.0
	for k in 120:
		main.cam.yaw += deg_to_rad(150.0 / 120.0); await ticks(1)
		if p._step >= 0.0 and not inside: steps += 1
		inside = p._step >= 0.0; head = maxf(head, absf(rig.look.x))
	await ticks(200)
	var off := rad_to_deg(absf(wrapf(main.cam.yaw - p.facing - p._lag, -PI, PI)))
	check("turns on the spot", p.state == Player.S.PERCH and steps >= 1 and off < 20.0, "%d steps for 150 degrees, looked %d degrees ahead of his body, ends %d degrees off" % [steps, head, off])
	press("launch"); await ticks(20)
	check("E still leaves at once", p.state != Player.S.PERCH, "state %d" % p.state)
	await ticks(200)
	# zigzags: he leans to the side each leg goes
	var level := []
	var legs := 0; var right := 0; var log_of := []; var both := [0, 0]
	for start: Vector3 in [Vector3(14, 3.4, 84), Vector3(-150, 30, 40), Vector3(-190, 30, 60)]:
		keys([]); p.place(start, 0); turn_to(Vector3(40, 3, -125) if start.x > 0 else Vector3(-230, 14, 60), 1.0); keys(["fwd"]); await ticks(90)
		for n in 7:
			press("hop"); var was_t := 9.0
			for k in 170:
				await ticks(1)
				if p.state == Player.S.HOP and p._arc <= 0.0 and p._path_len > 0.12:
					var u := p._t / p._path_len
					if was_t < 0.5 and u >= 0.5 and absf(rig.zip) < 0.03 and rig.lean_to == 0.0:
						await get_tree().process_frame
						var sk := rig.skel
						var top: Vector3 = rig.to_local(sk.to_global(sk.get_bone_global_pose(rig._bone("neck")).origin)) - rig.to_local(sk.to_global(sk.get_bone_global_pose(rig._bone("Hips")).origin))
						level.append(roundi(rad_to_deg(atan2(top.x, Vector2(top.y, top.z).length()))))
					if was_t < 0.62 and u >= 0.62 and absf(rig.zip) > 0.35:
						await get_tree().process_frame
						var s := rig.skel
						var up: Vector3 = rig.to_local(s.to_global(s.get_bone_global_pose(rig._bone("neck")).origin)) - rig.to_local(s.to_global(s.get_bone_global_pose(rig._bone("Hips")).origin))
						legs += 1; right += int(signf(up.x) == signf(rig.zip)); both[int(rig.zip > 0.0)] += 1
						log_of.append("%.1f:%d" % [rig.zip, rad_to_deg(atan2(up.x, Vector2(up.y, up.z).length()))])
					was_t = u
				else: was_t = 0.0
	check("leans into every leg of a zigzag", legs > 3 and right >= legs * 0.9, "%d of %d legs, %d left and %d right (way:lean) %s" % [right, legs, both[0], both[1], log_of])
	var worst := 0
	for v: int in level: worst = maxi(worst, absi(v))
	check("straight ahead he does not lean", worst <= 6, "%d straight legs, degrees to the side %s" % [level.size(), level])
	# E: a tap is the tree jump, a hold opens up into the jump
	var seen := []; var apart := 9.0
	for hold: float in [0.03, 0.03, 0.40, 0.90, 0.91]: # the last one: full, and looking up
		keys([]); p.place(Vector3(14, 3.4, 84), 0); await ticks(30)
		p._perch = [p.global_position, World.P.TOP, 0.0, -1, Vector3.ZERO]; p.lit = true; p._through = false; p._go(Player.S.PERCH); await ticks(40)
		main.cam.pitch = 0.35 if hold > 0.905 else -0.16
		Input.action_press("launch"); await ticks(int(hold * 120)); Input.action_release("launch")
		for k in 60: await ticks(1); if p._leaping: break
		await ticks(30)
		seen.append([snappedf(rig._open, 0.01), rig.vary._twin])
		if hold > 0.905:
			var sk := rig.skel; apart = sk.to_global(sk.get_bone_global_pose(rig._bone("RightFoot")).origin).distance_to(sk.to_global(sk.get_bone_global_pose(rig._bone("LeftFoot")).origin))
	check("E pose fits the press", seen[0][0] < 0.1 and seen[1][0] < 0.1 and seen[2][0] < 0.1 and seen[3][0] < 0.1 and seen[4][0] > 0.9 and apart < 0.24, "tap %s, tap %s, half %s, full %s, full straight up %s (0 = one leg, 1 = both legs, other leg first), feet %.2f m apart in the long one" % (seen + [apart]))
	check("the other leg leads next time", seen[0][1] != seen[1][1], "")
	await ticks(200)
	# cost
	keys(["fwd", "sprint"]); p.place(Vector3(14, 3.4, 84), 0); await ticks(60)
	var sum := 0; var top := 0; var slow := 0
	for k in 200:
		await get_tree().process_frame
		var a := Time.get_ticks_usec(); rig.animate(0.0001); var us := Time.get_ticks_usec() - a; sum += us; top = maxi(top, us); slow += int(us > 2000)
	print("   his whole animation takes %.2f ms a frame, %.2f at most, over 2 ms in %d of 200" % [sum / 200000.0, top / 1000.0, slow])
	keys([]); print("RESULT  %d failed" % fails); get_tree().quit()


func check(n: String, ok: bool, info: String) -> void:
	if not ok: fails += 1
	print(("PASS  " if ok else "FAIL  ") + n + "  " + info)
