import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
# only a touch gives the bounce back
("	_double = true; _air_dash = true; _coyote = 0.13","	_double = true; _air_dash = true; _air_step = true; _coyote = 0.13"),
("	_path_len = maxf(_path_len, _marks[16] / 90.0) # a long bend takes its time\n	_reset_air()\n","	_path_len = maxf(_path_len, _marks[16] / 90.0) # a long bend takes its time\n"),
("	_via = []\n	_reset_air()\n	_go(S.HOP)\n","	_via = []\n	_flip = 0.0\n	_go(S.HOP)\n"),
("	if u < 1.0: return\n	if _via: _touch_down(); return\n","	if u < 1.0: return\n	_reset_air() # he touches something: the one bounce in the air is his again\n	if _via: _touch_down(); return\n"),
("	var fresh := _throw(b, false)\n	return fresh + [air] if fresh else []\n","	if air and not _air_step: return [] # one bounce, then he has to touch something\n	var fresh := _throw(b, false)\n	return fresh + [air] if fresh else []\n"),
("	if through and free.is_empty(): free = _throw(_perch[0], false, global_position, 1.0, true) + [air] # it was marked, so he goes\n","""	if through and free.is_empty(): # it was marked, so he goes
		var by := air and not _air_step # nothing left to push off: on with the arc he is in, bent as much as it takes
		free = _throw(_perch[0], by, global_position, 1.0, true)
		if free: free.append(air and not by)
"""),
("		springs += 1\n		sound.play(\"flip\", 1.0, -4.0)\n","		springs += 1; _air_step = false; _double = false\n		sound.play(\"flip\", 1.0, -4.0)\n"),
("	_go(S.AIR); _leaping = true; _air_step = false\n","	_go(S.AIR); _leaping = true; _air_step = false; _double = false\n"),
("			_double = false; _buffer = 0.0; _flip = 0.46; _leaping = false\n","			_double = false; _air_step = false; _buffer = 0.0; _flip = 0.46; _leaping = false\n"),
])
ed('chaintest.gd',[
('		if args.has("--forward"): await forward_only(); done(); return\n','		if args.has("--forward"): await forward_only(); done(); return\n		if args.has("--mash"): await mash(g); done(); return\n'),
("func flow_check(label: String) -> void:\n","""## Hammers E (and Space) all the time: one bounce in the air at most, and never flying.
func mash(g: Callable) -> void:
	for place: Array in [["forest", g.call(-190, 40), PI * 0.5], ["town", Vector3(14, 22, 70), 0.0], ["meadow", g.call(-332, -184), 0.0], ["lake", Vector3(60, 30, 260), 0.0]]:
		for space in 2:
			var at: Vector3 = place[1]; at.y = maxf(at.y, main.world.height(at.x, at.z)) + 14.0
			keys([]); p.place(at, place[2]); main.cam.yaw = place[2]; main.cam.pitch = 0.25; main.cam.snap()
			p._reset_air(); p.lit = true; p.h = Vector3(-sin(place[2]), 0, -cos(place[2])) * 26.0; p.velocity = p.h + Vector3.UP * 20.0; p._leaping = true
			var last := p.springs; var row := 0; var most := 0; var air := 0; var longest := 0; var touched := 0; var dbl := p._double
			for i in 900:
				if i % 8 == 0: Input.action_press("jump" if space and i % 16 == 0 else "launch")
				if i % 8 == 4: Input.action_release("launch"); Input.action_release("jump")
				await ticks(1)
				if p.state in [Player.S.AIR, Player.S.HOP, Player.S.DASH]: air += 1
				else:
					touched += int(air > 0); air = 0; row = 0; dbl = true
				row += p.springs - last; last = p.springs
				if dbl and p._flip > 0.4 and p.state == Player.S.AIR: row += 1; dbl = false
				most = maxi(most, row); longest = maxi(longest, air)
			Input.action_release("launch"); Input.action_release("jump")
			check("mashing E%s, %s" % [" and Space" if space else "", place[0]], most <= 1 and longest < 420, "at most %d bounces before a touch, longest in the air %.1f s, touched something %d times" % [most, longest / 120.0, touched])


func flow_check(label: String) -> void:
"""),
])
