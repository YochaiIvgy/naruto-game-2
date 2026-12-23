import sys,re
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def sub(s,o,n,c=1):
    assert s.count(o)==c,(s.count(o),o[:90]); return s.replace(o,n)
def cut(s,a,b): 
    assert s.count(a)==1,(s.count(a),a); i=s.index(a); j=s.index(b,i+1); return s[:i]+s[j:]
# ---------------- player
s,cr=rd('player.gd')
s=sub(s,"VAULT, GLIDE, WATER","VAULT, WATER")
s=sub(s,'''	if Input.is_action_pressed("jump") and velocity.y < -1.5 and _t > 0.28 and not locked:
		_go(S.GLIDE); sound.play("open"); return
''','')
s=sub(s,"		S.GLIDE: _glide(dt)\n","")
s=sub(s,'		S.GLIDE: rig.set_state("glide", 0.14)\n',"")
s=cut(s,"func _glide(dt: float)","func _over_water()")
s=s.replace("S.DASH, S.GLIDE, S.HOP","S.DASH, S.HOP").replace("S.AIR, S.GLIDE","S.AIR")
assert "GLIDE" not in s
s=sub(s,"var _land_at := Vector3.ZERO","var _route: Array = []            # the touches after that one\nvar _stood := []                 # the last spot he held on: he can push off it again right after a jump\nvar _marks := PackedFloat32Array() # distance along the flight at even steps, so he never surges on a curve\nvar _land_at := Vector3.ZERO")
s=sub(s,"const DIVE := 58.0\n","const DIVE := 58.0\nconst LANE_SPEED := 13.0         # slower than this he has no momentum worth bending\nconst TOUCHES := 3               # most surfaces he kicks off on one zip\n")
s=sub(s,"	_next = []; _next_e = false; _via = []\n","	_next = []; _next_e = false; _via = []; _route = []\n")
s=sub(s,"_via = _find_touch(_perch[0])\n","_plan_route(_perch[0])\n")
s=sub(s,"	if h.length() < 4.0: return flat.length() < LANE - to.y * LANE_OPEN # no speed: only roughly below him","	if h.length() < LANE_SPEED: return flat.length() < LANE - to.y * LANE_OPEN # no speed: only roughly below him")
i=s.index("## The closest surface he can shoot down to"); j=s.index("## First half of a zigzag")
s=s[:i]+'''## Every touch between here and the goal. The first gives him something to push off, the others only join in
## when there really is a wall, trunk, roof or treetop beside the way, on the other side from the last one.
func _plan_route(goal: Vector3) -> void:
	_via = _find_touch(goal)
	if _via.is_empty(): return
	var start := global_position
	var side := 0.0
	var from: Vector3 = _via[0]
	var axis := ((goal - start) * Vector3(1, 0, 1)).normalized()
	var across := axis.cross(Vector3.UP)
	side = signf((from - start).dot(across)) if absf((from - start).dot(across)) > 2.0 else 0.0
	while _route.size() < TOUCHES - 1:
		var stop := _side_touch(from, goal, side)
		if stop.is_empty(): return
		_route.append(stop)
		side = signf((stop[0] - from).dot((goal - from).cross(Vector3.UP)))
		from = stop[0]


## Something to touch on the way from one point to the goal, off to one side of the straight line.
func _side_touch(from: Vector3, goal: Vector3, last_side: float) -> Array:
	var line := goal - from
	var whole := line.length()
	if whole < 13.0: return []
	var across := (line * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
	if across.length() < 0.5: return []
	var found: Array = []
	for f: float in [0.36, 0.50, 0.64]:
		var mid := from.lerp(goal, f) + Vector3.UP * 1.2
		for k: float in ([-last_side] if last_side != 0.0 else [1.0, -1.0]):
			for dip: float in [0.0, -0.35, -0.8]:
				var d := (across * k + Vector3.UP * dip).normalized()
				var hit := _ray(mid, mid + d * 8.0)
				if not hit.is_empty(): found.append(_stand(hit.position, hit.normal, d))
	for q: Array in world.perches_near(from.lerp(goal, 0.5), 8.0): # treetops are soft, no ray finds them
		if q[1] == World.P.TRUNK or q[3] < 0 or is_same(q, _perch): continue
		var off: float = (q[0] - from).dot(across)
		if absf(off) < 8.0 and (last_side == 0.0 or signf(off) != last_side) and _can_hop(q, from + Vector3.UP): found.append([q[0], Vector3.UP, false])
	var best := []
	var least := 9.0
	for q: Array in found:
		if q.is_empty(): continue
		var at: Vector3 = q[0]
		var a := from.distance_to(at); var b := at.distance_to(goal)
		var aside := absf((at - from).dot(across))
		if a < 5.0 or b < 5.0 or aside < 1.8 or at.y > maxf(from.y, goal.y) + 2.5: continue
		var longer := (a + b) / whole
		if longer > 1.22 or not _open(from, at) or not _open(at, goal): continue
		var cost := longer - minf(aside, 5.0) * 0.03 - (0.08 if q[1].y < 0.5 else 0.0)
		if cost < least: least = cost; best = q
	return best


## Where his feet go on a surface: [position, normal, water], or nothing if he cannot stand on it.
func _stand(p: Vector3, n: Vector3, d: Vector3, wet := false) -> Array:
	if n.dot(d) > 0.0: n = -n
	if n.y < -0.2: return []
	if n.y < 0.5: # a wall: sideways on it
		n = Vector3(n.x, 0, n.z).normalized()
		return [p + n * 0.42 - Vector3.UP * 0.5, n, false]
	if not wet and not _ray(p + Vector3.UP * 0.1, p + Vector3.UP * 1.6).is_empty(): return []
	return [p, Vector3.UP, wet]


func _open(a: Vector3, b: Vector3) -> bool:
	var end := b + Vector3.UP * 0.9
	var block := _ray(a + Vector3.UP * 0.9, end)
	return block.is_empty() or end.distance_to(block.position) < 1.5


## The closest thing he can shoot down to that has a free way on to the goal.
func _find_touch(goal: Vector3) -> Array:
	var from := global_position + Vector3.UP * 0.8
	var fast := h.length() > 4.0
	var way := h.normalized() if fast else ((goal - from) * Vector3(1, 0, 1)).normalized()
	var found: Array = []
	var rays: Array[Vector3] = [Vector3.DOWN]
	for i in 12:
		var side := way.rotated(Vector3.UP, TAU * i / 12.0)
		for slope: float in ([0.35, 0.65, 0.95, 1.25] if i in [0, 1, 2, 10, 11] else [0.65, 0.95, 1.25]): rays.append(side * cos(slope) - Vector3.UP * sin(slope))
	if fast: # a wall he is flying at counts too
		for a: float in [0.0, 0.2, -0.2, 0.38, -0.38]:
			for slope: float in [0.05, 0.30]: rays.append(way.rotated(Vector3.UP, a) * cos(slope) - Vector3.UP * sin(slope))
	for d in rays:
		var hit := _ray(from, from + d * 90.0)
		if d.y < -0.05 and (hit.is_empty() or hit.position.y < 0.0): # the river counts as ground for a moment
			var w := from - d * (from.y / d.y)
			if world.height(w.x, w.z) < -0.3: found.append(_stand(w, Vector3.UP, d, true)); continue
		if not hit.is_empty(): found.append(_stand(hit.position, hit.normal, d))
	for q: Array in world.perches_near(global_position, 14.0):
		if q[1] != World.P.CROWN or q[3] < 0 or is_same(q, _perch): continue
		var d: Vector3 = q[0] - global_position
		if d.y < -0.5 and d.length() < 14.0 and -d.y > (d * Vector3(1, 0, 1)).length() * 0.36 and _can_hop(q, from): found.append([q[0], Vector3.UP, false])
	if _stood and _t < 0.8 and global_position.distance_to(_stood[0]) < 5.0 and global_position.y > _stood[0].y - 0.3: found.append([_stood[0], _stood[1], false, true])
	var best := []
	var least := 1e9
	for q: Array in found:
		if q.is_empty(): continue
		var at: Vector3 = q[0]
		var n: Vector3 = q[1]
		var on := (goal - at) * Vector3(1, 0, 1)
		if n.y < 0.5 and on.length() > 1.0 and n.dot(on.normalized()) < 0.02: continue # it would push him the wrong way
		var d := at - global_position
		var flat := d * Vector3(1, 0, 1)
		var cost := d.length() + 0.15 * at.distance_to(goal)
		if n.y < 0.5: cost -= 9.0 # walls and trunks make the better zigzag
		if q.size() > 3: cost -= 14.0 # still right above the spot he jumped off
		if fast and flat.length() > 0.5: cost += 0.12 * h.length() * way.angle_to(flat.normalized())
		if not _open(at + n * 0.2, goal): cost += 60.0
		if cost < least: least = cost; best = q
	return best


'''+s[j:]
s=sub(s,"## First half of a zigzag: head first down to the surface.","## One leg of a zigzag: head first to the next surface.")
s=sub(s,"	_path = [a, a + v * _path_len * 0.33, b.lerp(a, 0.25) + _via[1] * minf(d * 0.08, 1.2), b]\n","	_path = [a, a + v * _path_len * 0.33, b.lerp(a, 0.25) + _via[1] * minf(d * 0.08, 1.2), b]\n	_measure()\n")
s=sub(s,"(0.7 if air else 1.8)), b]\n","(0.7 if air else 1.8)), b]\n	_measure()\n")
s=sub(s,"## The flight that ends on the marked spot.",'''## Measures the curve, so distance along it can follow the clock.
func _measure() -> void:
	_marks.resize(17)
	var was: Vector3 = _path[0]
	var sum := 0.0
	for i in 17:
		var q: Vector3 = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], i / 16.0)
		sum += q.distance_to(was); was = q
		_marks[i] = sum


func _along(u: float) -> Vector3:
	var want := u * _marks[16]
	var i := 1
	while i < 16 and _marks[i] < want: i += 1
	var f := (i - 1 + clampf((want - _marks[i - 1]) / maxf(_marks[i] - _marks[i - 1], 0.0001), 0.0, 1.0)) / 16.0
	return _path[0].bezier_interpolate(_path[1], _path[2], _path[3], f)


## The flight that ends on the marked spot.''')
s=sub(s,"	global_position = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], lerpf(u, u * u, 0.4))\n	if u < 1.0: return\n	if _via","	global_position = _along(lerpf(u, u * u, 0.4))\n	if u < 1.0: return\n	if _via")
s=sub(s,"	velocity = h\n	_fly(false)\n	cam.kick(0.8)\n","	velocity = h\n	if _route:\n		_via = _route.pop_front()\n		_dive_to(_via[0])\n	else: _fly(false)\n	cam.kick(0.8)\n")
s=sub(s,"	var to: Vector3 = (_perch[0] - global_position) * Vector3(1, 0, 1)\n	if to.length() > 0.5","	var to: Vector3 = ((_route[0][0] if _route else _perch[0]) - global_position) * Vector3(1, 0, 1)\n	if to.length() > 0.5")
s=sub(s,"	var up := _n if _perch[1] == World.P.TRUNK else Vector3.UP\n","	var up := _n if _perch[1] == World.P.TRUNK else Vector3.UP\n	_stood = [global_position, up]\n")
s=sub(s,"	_n = Vector3.ZERO\n","	_n = Vector3.ZERO\n") if s.count("	_n = Vector3.ZERO\n")==1 else s
wr('player.gd',s,cr)
# ---------------- glider out of the rig, camera, help and streaks
s,cr=rd('rig.gd')
s=sub(s,"# townsfolk: no glider or loose cloth","# townsfolk: no loose cloth")
s=sub(s,"var kite: Node3D\n","")
i=s.index("	# paper wing for gliding\n"); j=s.index("	# cloth: two torn jacket"); s=s[:i]+"	if extra: return\n"+s[j:]
i=s.index('		"glide":\n'); j=s.index('		"skid":\n'); s=s[:i]+s[j:]
s=sub(s,'["move", "glide", "skid"]','["move", "skid"]'); s=sub(s,'(0.17 if state != "glide" else 0.22)','0.17')
i=s.index('	kite.visible = state == "glide"'); j=s.index("	if not extra: _simulate_cloth"); s=s[:i]+s[j:]
s=sub(s,'			p = _cycle(1.8)\n','			p = _cycle(2.0)\n')
i=s.index('			var hn := "R" if side > 0 else "L" # inside hand skims'); j=s.index('		"cling":'); s=s[:i]+s[j:]
wr('rig.gd',s,cr)
s,cr=rd('hero.gd')
i=s.index("	var red := Color"); j=s.index("	if imported: return\n	_cloth"); s=s[:i]+'	var red := Color("a83a26")\n'+s[j:]
s=sub(s,'		"idle", "move":\n			if _land > 0.0 and speed < 3.0','		"climb", "wallrun": return "run1" # the normal run, leaned onto the wall\n		"idle", "move":\n			if _land > 0.0 and speed < 3.0')
s=sub(s,'	_model.position.y = -lift\n','''	_lean(dt, -lift)


## Tips the whole body onto the wall, so the run itself stays the same one.
func _lean(dt: float, up: float) -> void:
	var goal := Quaternion.IDENTITY
	if state == "wallrun": goal = Quaternion(Vector3.BACK, deg_to_rad(34.0 * side))
	elif state == "climb": goal = Quaternion(Vector3.RIGHT, deg_to_rad(62.0))
	_tip = _tip.slerp(goal, 1.0 - exp(-dt * 20.0))
	var hip := Vector3.UP * HIP_Y
	_model.quaternion = _tip * Quaternion(Vector3.UP, PI)
	_model.position = hip + _tip * (Vector3(0, up, -0.034) - hip) + Vector3(0, 0, 0.24) * _tip.x
''')
s=sub(s,"			_model.position.y = 0.0\n","			_tip = Quaternion.IDENTITY\n			_model.quaternion = Quaternion(Vector3.UP, PI)\n			_model.position = Vector3(0, 0, -0.034)\n")
s=sub(s,'var _last_clip := ""\n','var _last_clip := ""\nvar _tip := Quaternion.IDENTITY\n')
wr('hero.gd',s,cr)
s,cr=rd('camera_rig.gd'); s=sub(s," + (1.6 if player.state == Player.S.GLIDE else 0.0)",""); wr('camera_rig.gd',s,cr)
s,cr=rd('main.gd')
s=sub(s,"	_make_updrafts()\n	respawn","	respawn"); s=cut(s,"func _make_updrafts()","func _lighting()")
i=s.index("	_up_t -= dt\n"); j=s.index("func _unhandled_input"); s=s[:i].rstrip('\n')+"\n\n\n"+s[j:]
s=sub(s,"var _up_t := 0.0\n","")
wr('main.gd',s,cr)
# ---------------- sound
s,cr=rd('sound.gd')
s=sub(s,"var music_on := true\n",'''var music_on := true: set = _set_music
var sound_on := true: set = _set_sound
var _music: AudioStreamPlayer      # the strings have their own player, so they can stop at once
const PREFS := "user://sound.json"


func _set_music(on: bool) -> void:
	music_on = on
	if _music and not on: _music.stop()
	_keep()


func _set_sound(on: bool) -> void:
	sound_on = on
	AudioServer.set_bus_mute(0, not on)
	_keep()


func _keep() -> void:
	if OS.get_cmdline_user_args().is_empty(): FileAccess.open(PREFS, FileAccess.WRITE).store_string(JSON.stringify({"music": music_on, "sound": sound_on}))
''')
s=sub(s,"	_wind.play()\n",'''	_wind.play()
	_music = AudioStreamPlayer.new()
	add_child(_music)
	var f := FileAccess.open(PREFS, FileAccess.READ)
	if f and OS.get_cmdline_user_args().is_empty():
		var got: Variant = JSON.parse_string(f.get_as_text())
		if got is Dictionary:
			var m: bool = got.get("music", true); var a: bool = got.get("sound", true)
			music_on = m; sound_on = a
''')
s=sub(s,'		play("pluck", pow(2.0, scale[randi() % scale.size()] / 12.0), -11.0)\n','''		_music.stream = _s["pluck"]
		_music.pitch_scale = pow(2.0, scale[randi() % scale.size()] / 12.0)
		_music.volume_db = -17.0
		_music.play()
''')
wr('sound.gd',s,cr)
s,cr=rd('player.gd')
s=sub(s,'	if k > 0: sound.play("chime"','	if k > 0 and sound.music_on: sound.play("chime"')
s=sub(s,'		sound.play("chime", 1.0 + flow','		if sound.music_on: sound.play("chime", 1.0 + flow')
wr('player.gd',s,cr)
s,cr=rd('hud.gd')
s=sub(s,"again in the air for a flip, hold to glide","again in the air for a flip")
s=sub(s,'	add.call("Music on / off", func() -> void: player.sound.music_on = not player.sound.music_on)\n','''	for q: Array in [["Music", "music_on"], ["All sound", "sound_on"]]:
		var b := Button.new()
		b.custom_minimum_size.y = 44
		var name_it := func() -> void: b.text = q[0] + ":  " + ("on" if player.sound.get(q[1]) else "off")
		name_it.call()
		b.pressed.connect(func() -> void:
			player.sound.set(q[1], not player.sound.get(q[1]))
			name_it.call())
		box.add_child(b)
''')
wr('hud.gd',s,cr)
# ---------------- tests
s,cr=rd('autotest.gd')
s=sub(s,'	await snap("glide")\n	check("glide", p.state == Player.S.GLIDE, "fall %.1f m/s, forward %.1f" % [p.velocity.y, p.h.length()])\n','	check("holding jump just falls", p.state in [Player.S.AIR, Player.S.GROUND, Player.S.ROLL] and (p.velocity.y < -14.0 or p.state != Player.S.AIR), "fall %.1f m/s" % p.velocity.y)\n')
i=s.index("func _ready() -> void:\n")+len("func _ready() -> void:\n")
s=s[:i]+'''	if OS.get_cmdline_user_args().has("--moves"):
		var snd: Sound = main.sound
		snd._music_t = -1.0; snd.update(0.01, 0.0); await get_tree().process_frame
		var played := snd._music.playing
		snd.music_on = false; snd._music_t = -1.0; snd.update(0.01, 0.0)
		var quiet := not snd._music.playing
		snd.sound_on = false; var muted := AudioServer.is_bus_mute(0)
		snd.sound_on = true; snd.music_on = true
		check("music and sound switches", played and quiet and muted and not AudioServer.is_bus_mute(0), "played %s, silent after %s, all muted %s" % [played, quiet, muted])
'''+s[i:]
wr('autotest.gd',s,cr)
s,cr=rd('chaintest.gd')
s=sub(s,'''		if args.has("--town"): await zigzags''','''		if args.has("--town"): await hop_offs(g)
		if args.has("--town"): await zigzags''')
s=sub(s,"				var via: Array = p._via.duplicate()\n","				var via: Array = p._via.duplicate()\n				if via: many[p._route.size()] += 1\n				var need := int(not via.is_empty()) + p._route.size()\n")
s=sub(s,"p.kicks - k0 != int(not via.is_empty())","p.kicks - k0 != need")
s=sub(s,"	var slow := 0.0; var total := 0.0; var missed","	var many := [0, 0, 0]\n	var slow := 0.0; var total := 0.0; var missed")
s=sub(s,'no target %d" % [tried','no target %d, touches 1/2/3: %s" % [tried'); s=sub(s,"slow, jerk, missed])","slow, jerk, missed, many])")
s=sub(s,"jerk < 1.6","jerk < 0.85")
s=sub(s,"## Jumps, looks somewhere at an angle","""## Q, then Space off the spot, then Q again: he has to push off something, never be yanked out of the air.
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
				if p._via.is_empty(): bad += 1; print("   yanked: wait %d walk %s from %s to %s" % [wait, walk, p._path[0], p._land_at])
				var was := p.global_position; var t := 0
				while p.state in [Player.S.HOP, Player.S.KICK] and t < 300: t += 1; await ticks(1); step = maxf(step, was.distance_to(p.global_position)); was = p.global_position
				fast_t = minf(fast_t, t / 120.0)
	keys([])
	check("Q, Space, Q pushes off first", bad == 0 and tried > 15 and step < 0.85, "%d tries, yanked %d, biggest step %.2f m, quickest %.2f s" % [tried, bad, step, fast_t])


## Jumps, looks somewhere at an angle""")
wr('chaintest.gd',s,cr)
