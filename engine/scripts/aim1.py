import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("var others: Array = [] ","var _aimed := []                 # the surface right where the player looks, as a spot of its own\nvar _aim_cost := 0.0\nvar others: Array = [] "),
("	_seek_t -= dt\n	if _seek_t > 0.0: return\n",
"""	_seek_t -= dt
	if target and is_same(target, _aimed): # glides along with the look
		var now := _aim()
		if now and now[1] == _aimed[1] and now[0].distance_to(_aimed[0]) < 2.5: _aimed[0] = now[0]; _aimed[4] = now[4]
	if _seek_t > 0.0: return
"""),
("		if v < 9.0: best.append([v, q])\n",
"""		if v < 9.0: best.append([v, q])
	var here := _aim()
	if here:
		if is_same(target, _aimed) and here[1] == _aimed[1] and here[0].distance_to(_aimed[0]) < 2.5: _aimed[0] = here[0]; _aimed[4] = here[4]
		else: _aimed = here
		var v := _score(_aimed)
		if v < 9.0: best.append([v + _aim_cost, _aimed])
"""),
("				_old_target = target\n				target = q;","				_old_target = target.duplicate() if is_same(target, _aimed) else target\n				target = q;"),
("	if target: _old_target = target; target_t = 0.0\n","	if target: _old_target = target.duplicate() if is_same(target, _aimed) else target; target_t = 0.0\n"),
("	if q[3] < 0 or is_same(q, _perch): return 9.0\n","	if q[3] < 0 or is_same(q, _perch) or (_perch and q[0].distance_squared_to(_perch[0]) < 6.0): return 9.0\n"),
("	var look := -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, 0.10)\n	var ang := look.angle_to(q[0] + Vector3.UP * 0.6 - cam.cam.global_position)\n",
"""	var size: float = SIZES[q[1]] # looking at any part of a treetop counts as looking at it
	var to_it: Vector3 = q[0] + Vector3.UP * (0.6 if q[1] != World.P.CROWN else -1.2) - cam.cam.global_position
	var ang := _look().angle_to(to_it)
	ang = maxf(ang - atan(size / maxf(to_it.length(), 1.0)), 0.0) + 0.15 * ang if not is_same(q, _aimed) else 0.0
"""),
("	return ang / HOP_CONE + want - (0.35 if held else 0.0)\n","	return ang / 0.22 + want * (0.55 if _leaping else 0.35) - (0.25 if held else 0.0) # where he looks decides, distance only settles a tie\n"),
("func _range() -> float:\n",
"""const SIZES := [1.6, 2.8, 1.9] # by kind: solid top, treetop, trunk

func _look() -> Vector3:
	return -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, 0.10)


## The place he looks at: a roof, a branch, the edge above a wall, a trunk to cling to, or open ground if there is nothing better.
func _aim() -> Array:
	var look := _look()
	var from: Vector3 = cam.cam.global_position
	from += look * maxf((shown + Vector3.UP - from).dot(look), 0.0)
	var hit := _ray(from, from + look * (_range() + 4.0))
	if hit.is_empty(): return []
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	if n.dot(look) > 0.0: n = -n
	if n.y > 0.5:
		if at.y < 0.1 or not _ray(at + Vector3.UP * 0.2, at + Vector3.UP * 1.7).is_empty(): return []
		_aim_cost = 0.9 if at.y < world.height(at.x, at.z) + 0.7 else 0.2
		return [at, World.P.TOP, 0.0, 1, Vector3.ZERO]
	if n.y < -0.5: return []
	n = Vector3(n.x, 0, n.z).normalized()
	for up: float in [1.5, 4.0, 7.0]:
		var over := at - n * 0.8 + Vector3.UP * up
		var top := _ray(over, over - Vector3.UP * (up + 0.2))
		if top.is_empty() or top.normal.y < 0.5: continue
		if not _ray(top.position + Vector3.UP * 0.2, top.position + Vector3.UP * 1.7).is_empty(): continue
		_aim_cost = 0.2
		return [top.position, World.P.TOP, 0.0, 1, Vector3.ZERO]
	if hit.collider is CollisionObject3D and hit.collider.collision_layer & 2 and at.y > world.height(at.x, at.z) + 3.0:
		_aim_cost = 0.3
		return [at, World.P.TRUNK, 0.0, 1, n]
	return []


func _range() -> float:
"""),
("_can_hop(_old_target, _seek_from() + Vector3.UP): return _old_target\n	return target\n","_can_hop(_old_target, _seek_from() + Vector3.UP): return _old_target\n	return target.duplicate() if is_same(target, _aimed) else target\n"),
("	return block.is_empty() or goal.distance_to(block.position) < 1.5\n\n\n## What E means","	return block.is_empty() or goal.distance_to(block.position) < [1.5, 5.0, 2.5][q[1]] # a tree's own branches do not hide its top\n\n\n## What E means"),
("	_route = _weave(global_position, _perch[0], air, Vector3(h.x, velocity.y, h.z), state in [S.GROUND, S.ROLL, S.WATER])\n	if _route:",
"""	var free := _throw(_perch[0], air) if through else []
	if free: # E: one jump gets him there, so that is all he does
		_arc = free[0]
		velocity.y = free[1]
	else:
		if through: _route = _one_tap(_perch[0], air)
		if _route.is_empty(): _route = _weave(global_position, _perch[0], air, Vector3(h.x, velocity.y, h.z), state in [S.GROUND, S.ROLL, S.WATER])
	if _route:"""),
("	else: _fly(false)\n	cam.kick(0.35 if more","	else:\n		var last := _throw(_perch[0], false) if _through else []\n		if last: _arc = last[0]; velocity.y = last[1] # E: off the touch in one real arc\n		_fly(false)\n	cam.kick(0.35 if more"),
("clampf(h.length() * 1.15, 24.0, 42.0)","clampf(h.length() * 1.3, 24.0, 46.0)"),
("clampf(vel.length() / LEAP, 0.0, 1.3)","clampf(vel.length() / 29.0, 0.0, 1.3)"),
("## One leg of a zigzag: head first",
"""## The single real jump that ends on b: [time, speed upwards], or nothing if physics or something solid says no.
## In the air he only has the speed he already has. With something under his feet he can push off as hard as it takes.
func _throw(b: Vector3, air: bool, a := global_position) -> Array:
	var to := b - a
	var flat := to * Vector3(1, 0, 1)
	var far := flat.length()
	if far < 4.0: return []
	if air and (h.length() < 9.0 or h.angle_to(flat) > 1.0): return []
	for s: float in ([1.0, 1.2, 0.85, 1.4] if air else [27.0, 32.0, 23.0, 19.0, 38.0, 15.0]):
		var time := far / (clampf(h.length() * s, 18.0, 44.0) if air else s)
		var up := velocity.y if air else clampf(to.y / time + 15.0 * time, 8.0, 40.0)
		var g := 2.0 * (up * time - to.y) / (time * time)
		if g < 8.0 or g > 75.0: continue
		var was := a + Vector3.UP * 0.9
		var open := true
		for i in 7:
			var t := time * (0.94 if i == 6 else (i + 1.0) / 7.0)
			var at := a + Vector3.UP * (0.9 + up * t - 0.5 * g * t * t) + flat * (t / time)
			if not _ray(was, at).is_empty(): open = false; break
			was = at
		if open: return [time, up]
	return []


## No clean jump from here: one thing on the way he can touch, from where a single jump does get there.
func _one_tap(goal: Vector3, air: bool) -> Array:
	var start := global_position
	var flat := (goal - start) * Vector3(1, 0, 1)
	if flat.length() < 4.0: return []
	flat = flat.normalized()
	var fast := h.length() if air else 0.0
	var found := []
	for q: Array in _touchables(start, goal, air, Vector3(h.x, velocity.y, h.z)):
		var d: Vector3 = q[0] - start
		var reach := d * Vector3(1, 0, 1)
		var gone := reach.length()
		var n: Vector3 = q[1]
		if d.length() < 3.5 or d.length() > 45.0 or q[0].distance_to(goal) < 6.0: continue
		if air and d.y > 0.5: continue
		if reach.dot(flat) < gone * 0.3 and gone > 1.5: continue
		if fast > 8.0 and reach.dot(h) < gone * fast * 0.5: continue
		if n.y < 0.5 and n.dot(((goal - q[0]) * Vector3(1, 0, 1)).normalized()) < 0.0: continue
		var bend := (d.normalized()).angle_to((Vector3(h.x, minf(velocity.y, 0.0), h.z)).normalized()) if fast > 8.0 else 0.0
		found.append([d.length() * 0.04 + bend * 0.8 + (0.5 if q[3] else 0.0), q])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in mini(found.size(), 12):
		var q: Array = found[i][1]
		if _open(start, q[0]) and _throw(goal, false, q[0]): return [q]
	return []


## One leg of a zigzag: head first"""),
("	if u < 1.0: return\n	if _via: _touch_down(); return\n","	if _arc > 0.0: velocity = _path[0].bezier_derivative(_path[1], _path[2], _path[3], u) / _path_len # what the pose follows\n	if u < 1.0: return\n	if _via: _touch_down(); return\n"),
('rig.set_state("hop" if _via.is_empty() else "swoop", 0.05)','rig.set_state("leap" if _arc > 0.0 and _path_len - _t > 0.26 else "hop" if _via.is_empty() else "swoop", 0.05 if _arc <= 0.0 else 0.10)'),
])
ed('loose.gd',[
("				if angle > float(s.bend) and angle < 3.1: dir = rest.slerp(dir, float(s.bend) / angle).normalized()\n","				var most := 2.6 if c.tail and i == 0 else float(s.bend) # a tail hangs freely from its knot\n				if angle > most and angle < 3.1: dir = rest.slerp(dir, most / angle).normalized()\n"),
])
ed('chaintest.gd',[
("		if not is_same(p._perch, seen):\n","		if p._perch[0].distance_to(seen[0]) > 3.0:\n"),
("## Running and jumping at house walls all over town",
"""## Looks straight at things from all over: does that mark them, and does E then fly there in one jump when it can?
func aiming() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var spots: Array = main.world.perches_near(Vector3(-250, 0, 0), 240.0) + main.world.perches_near(Vector3(0, 0, -20), 110.0)
	var began := Time.get_ticks_msec()
	var seen := [0, 0, 0]; var got := [0, 0, 0]; var surf := 0; var none := 0; var arcs := 0; var kicked := 0; var lost := 0; var flown := 0; var wrong := 0; var longest := 0.0; var tap := 0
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
		main.cam.yaw = atan2(-d.x, -d.z); main.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.10, -1.2, 0.74); main.cam.snap(); main.cam._still = 0.0
		for i in 12: await get_tree().process_frame
		var c: Vector3 = main.cam.cam.global_position
		d = q[0] + Vector3.UP * (0.6 if q[1] != 1 else -1.0) - c
		main.cam.yaw = atan2(-d.x, -d.z); main.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.10, -1.2, 0.74); main.cam._still = 0.0
		for i in 6: await get_tree().process_frame
		await ticks(8)
		c = main.cam.cam.global_position
		var sight := p._ray(p.global_position + Vector3.UP * 1.5, q[0] + Vector3.UP * 0.9)
		if not sight.is_empty() and sight.position.distance_to(q[0]) > 2.0: continue
		if q[3] < 0: continue
		seen[q[1]] += 1
		if p.target.is_empty(): none += 1; continue
		if p.target[0].distance_to(q[0]) < 3.6: got[q[1]] += 1
		surf += int(is_same(p.target, p._aimed))
		# E from here
		p.lit = true; p._touch_t = 0.0
		var to: Vector3 = p.target[0]; var k0 := p.kicks
		await press("launch")
		if p.state != Player.S.HOP: lost += 1; continue
		flown += 1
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


## Running and jumping at house walls all over town"""),
])

ed('chaintest.gd',[
('		if args.has("--off"): await hop_offs(g); done(); return\n','		if args.has("--off"): await hop_offs(g); done(); return\n		if args.has("--aiming"): await aiming(); done(); return\n'),
("		if p.state != Player.S.HOP:\n			refused","		if bounce and p.state == Player.S.HOP: styles[0 if p._arc > 0.0 else 1 if p._route.is_empty() else 2] += 1\n		if p.state != Player.S.HOP:\n			refused"),
("	var meadow := false #","	var styles := [0, 0, 0]\n	var meadow := false #"),
('	print("   kicked off something %d times" % (p.kicks - kicks0))\n','	print("   E flights: %d straight arcs, %d one tap, %d zigzags; row " % styles)\n'),
])
