import re
def load(p):
    raw=open(p,'rb').read().decode(); return raw.replace('\r\n','\n'), '\r\n' in raw
def save(p,s,c): open(p,'wb').write((s.replace('\n','\r\n') if c else s).encode())
def rep(s,reps,p):
    for a,b in reps:
        assert s.count(a)==1,(p,a[:70],s.count(a)); s=s.replace(a,b)
    return s
p='scripts/player.gd'; s,c=load(p)
s=rep(s,[
("# Chain jump: Q jumps to the marked spot. E timed to the landing gives the big launch and lights the chain;\n# mistimed, it is only a small hop. While the chain is lit, E in the air touches the next marked spot and\n# launches straight off it. Anywhere else E is a dash.\n",
 "# Chain jump: Q zips to the marked spot and holds there. E, on the way or any time on the spot, launches off it.\n# From then on E in the air touches the next marked spot and launches straight off that. Anywhere else E is a dash.\n"),
("const LATE := 0.18               # E counts from the moment he leaves until this long after the landing\n",
 "const FLOW := 0.35               # launching within this time of the landing keeps building the chain's speed\n"),
("const STUCK := 0.30              # pause after a mistimed E\n",""),
("var missed := false\n",""),
("			if _through or missed: return\n			_timed()\n","			_go_on()\n"),
("			if _through: return\n			if not missed and _t <= LATE: _timed()\n			elif not missed: _miss(); _small_hop()\n			elif _t > STUCK: _small_hop()\n","			_go_on()\n"),
("	missed = false\n	var air","	var air"),
("target_t < 0.12 and _old_target","target_t < 0.20 and _old_target"),
],p)
i=s.index("func _timed() -> void:"); k=s.index("func _start_hop(through")
s=s[:i]+'''func _go_on() -> void:
	if _through: return
	if state == S.PERCH and _t > FLOW: chain = 0
	_through = true; lit = true


'''+s[k:]
save(p,s,c)
p='scripts/hud.gd'; s,c=load(p)
s=rep(s,[
("## A small marker on the next landing spot. It turns green while E counts.","## A small marker on the next landing spot. It turns green when E will launch him off it."),
("		var ready := not player.missed and (player.state == Player.S.HOP or player._t <= Player.LATE)\n		if ready: col = Color(\"8fe39a\")\n		elif player.state == Player.S.PERCH: col = Color(1, 1, 1, 0.35)\n","		col = Color(\"8fe39a\")\n"),
],p); save(p,s,c)
p='scripts/chaintest.gd'; s,c=load(p)
i=s.index("	# timing: ["); k=s.index("	keys([\"fwd\"]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); await ticks(90)\n	var had")
s=s[:i]+'''	if not p.strict: return
	# E launches whenever it is pressed: [name, seconds before the landing]
	for q: Array in [["Q then E right away", 9.0], ["E on the landing", 0.01], ["E 0.3 s after", -0.30], ["E 2 s after", -2.0]]:
		keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys(["fwd"]); await ticks(90)
		await press()
		var zip := p._path_len
		await opening(q[1])
		var n := 0
		while p.state in [Player.S.HOP, Player.S.PERCH] and n < 100: n += 1; await ticks(1)
		check(q[0], p.lit and p._leaping and p.chain == 1, "zip %.2f s, %s, %.0f m/s" % [zip, Player.S.keys()[p.state], p.h.length()])
	keys([]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); keys(["fwd"]); await ticks(90)
	await press()
	while p.state == Player.S.HOP: await ticks(1)
	var at := p.global_position
	await ticks(200)
	check("Q alone zips and stays", p.state == Player.S.PERCH and p.global_position.distance_to(at) < 0.05, "")
'''+s[k:]
save(p,s,c); print("edited")
