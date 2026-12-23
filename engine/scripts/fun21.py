import sys
R=sys.argv[1]
f=R+'/chaintest.gd'; s=open(f,'rb').read().decode()
for o,n in [
("		if args.has(\"--houses\"): await houses(); done(); return\n","		if args.has(\"--houses\"): await houses(); done(); return\n		if args.has(\"--forward\"): await forward_only(); done(); return\n"),
("## Running and jumping at house walls all over town",'''## Flying forward all over the map, then Q or E at something ahead: he must never travel backwards on the way.
func forward_only() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var tried := 0; var back := 0; var stalls := 0; var worst := 0.0; var free := 0; var late := 0; var field := 0
	var spots: Array = main.world.perches_near(Vector3(-250, 0, 0), 260.0) + main.world.perches_near(Vector3(40, 0, 0), 120.0)
	while tried < 90:
		var q: Array = spots[rng.randi() % spots.size()]
		var way := Vector3(0, 0, -1).rotated(Vector3.UP, rng.randf() * TAU)
		var from: Vector3 = q[0] + Vector3.UP * rng.randf_range(1.0, 6.0) + way * rng.randf_range(2.0, 14.0)
		if from.y < main.world.height(from.x, from.z) + 2.0 or not p._ray(from, from + way * 7.0).is_empty(): continue
		keys([]); p.place(from, 0.0); p._perch = q; p._stood = [q[0], Vector3.UP]; p.target = []; p._old_target = []; p._next = []
		main.cam.yaw = atan2(-way.x, -way.z) + rng.randf_range(-0.5, 0.5); main.cam.pitch = rng.randf_range(-0.25, 0.1); main.cam.snap()
		p.h = way * rng.randf_range(22.0, 32.0); p.velocity = p.h + Vector3.UP * rng.randf_range(-8.0, 6.0); p._leaping = true; p.lit = tried % 2 == 0
		var n := 0
		while p.target.is_empty() and p.state == Player.S.AIR and n < 20: n += 1; await ticks(1)
		if p.target.is_empty() or p.state != Player.S.AIR: late += 1; if late > 400: break
		if p.target.is_empty() or p.state != Player.S.AIR: continue
		var a := p.global_position; var h0 := p.h.normalized()
		Input.action_press("launch" if p.lit else "hop"); await ticks(1); await ticks(1); Input.action_release("launch"); Input.action_release("hop")
		if p.state != Player.S.HOP: continue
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
		if not ahead: continue
		field += 1
		worst = maxf(worst, drop)
		if drop > 0.8:
			back += 1
			if back < 6: print("   went backwards %.1f m (%s): from %s going %s to %s by way of %s" % [drop, "E" if p.lit else "Q", a, h0, p._perch[0], plan.map(func(z: Array) -> Vector3: return z[0])])
		if not first and most < 1.0: stalls += 1
	keys([])
	check("only ever forward", back == 0 and stalls == 0 and field > 40, "%d flights ahead, went backwards %d, stopped dead %d, most backwards %.1f m, %d of %d needed no touch" % [field, back, stalls, worst, free, tried])


## Running and jumping at house walls all over town'''),
]:
    assert s.count(o)==1,o[:60]; s=s.replace(o,n)
open(f,'wb').write(s.encode())
