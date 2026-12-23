extends Node
const Loose := preload("res://scripts/loose.gd")
## Numbers for the loose hair and tails of whichever models are installed: do they hang, stream, swing and keep their length?
var main: Node3D


func _tails(l: Loose) -> Array:
	var out := []
	for c in l.chains: if c.tail: out.append((c.p[-1] - c.p[0]).normalized())
	return out


func _ready() -> void:
	var p: Player = main.player
	var fails := 0
	main.clock_speed = 0.0
	var codes := ["original", "2nrt"]
	for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): codes = Array(a.substr(6).split(","))
	for code: String in codes:
		p.choose_character(code)
		var l: Loose = p.rig.loose
		var tails := l.chains.filter(func(c: Dictionary) -> bool: return c.tail).size()
		if l.chains.is_empty(): print("PASS  %s has nothing loose" % code); continue
		p.place(Vector3(14, 3.4, 84), 0.0); main.cam.yaw = 0.0; main.cam.snap()
		await get_tree().create_timer(2.0).timeout
		var hang := 0.0
		for d: Vector3 in _tails(l): hang += d.dot(Vector3.DOWN) / maxf(tails, 1)
		var swing := 0.0; var sway := 0.0; var bent := 0.0; var stream := 0.0; var seen := 0; var sound_ok := true; var stretch := 0.0; var was := []; var before := _dirs(l)
		var lens := _lens(l)
		Input.action_press("fwd"); Input.action_press("sprint")
		for i in 150:
			await get_tree().process_frame
			await get_tree().physics_frame
			var t := _tails(l)
			if i > 90:
				for d: Vector3 in t: stream += d.dot(-p.h.normalized()); seen += 1
				for k in was.size(): sway = maxf(sway, rad_to_deg((was[k] as Vector3).angle_to(t[k])))
			if i % 6 == 0: was = t
			var now := _dirs(l)
			for k in now.size(): if not l.chains[k].tail: bent = maxf(bent, rad_to_deg((now[k] as Vector3).angle_to(before[k])))
			var ln := _lens(l)
			for k in ln.size(): stretch = maxf(stretch, absf(ln[k] / lens[k] - 1.0)); sound_ok = sound_ok and is_finite(ln[k])
		Input.action_release("fwd"); Input.action_release("sprint")
		var a0 := _tails(l)
		for i in 40:
			await get_tree().process_frame
			var t := _tails(l)
			for k in t.size(): swing = maxf(swing, rad_to_deg((a0[k] as Vector3).angle_to(t[k])))
		var t0 := Time.get_ticks_usec()
		for i in 60: l.begin(); l.step(1.0 / 60.0)
		var ms := (Time.get_ticks_usec() - t0) / 60000.0
		stream /= maxf(seen, 1)
		var ok := sound_ok and stretch < 0.01 and ms < 1.5 and (tails == 0 or (hang > 0.75 and stream > 0.5 and sway > 3.0 and swing > 20.0))
		fails += int(not ok)
		print("%s  %s  %d hair, %d tails | standing: hangs down %.2f | sprinting: streams back %.2f, ripples %.0f deg, hair moves %.0f deg | stopping: swings %.0f deg | stretch %.4f, %.2f ms a frame" % ["PASS" if ok else "FAIL", code, l.chains.size() - tails, tails, hang, stream, sway, bent, swing, stretch, ms])
	print("RESULT  %d failed" % fails)
	get_tree().quit()


func _dirs(l: Loose) -> Array:
	var out := []
	for c in l.chains: out.append(main.player.rig.global_basis.inverse() * (c.p[-1] - c.p[0]).normalized())
	return out


func _lens(l: Loose) -> Array:
	var out := []
	for c in l.chains:
		for i in c.p.size() - 1: out.append(c.p[i].distance_to(c.p[i + 1]))
	return out
