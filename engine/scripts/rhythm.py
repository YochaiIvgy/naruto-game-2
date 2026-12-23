def load(p):
    raw=open(p,'rb').read().decode(); return raw.replace('\r\n','\n'), '\r\n' in raw
def save(p,s,crlf): open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode())
def rep(s,reps,p):
    for a,b in reps:
        assert s.count(a)==1,(p,a[:70],s.count(a)); s=s.replace(a,b)
    return s
p='scripts/player.gd'; s,c=load(p)
s=rep(s,[
("const Q_SPEED := 34.0            # the opening jump is slower, so the landing can be read and timed\nconst EARLY := 0.12              # E counts from this long before the landing\nconst LATE := 0.16               # until this long after it\n",
 "const Q_SPEED := 50.0            # the opening jump, a touch slower than the links of a chain\nconst LATE := 0.18               # E counts from the moment he leaves until this long after the landing\n"),
("var note := \"\"\nvar note_t := 9.0\n","var _old_target := []            # what was marked just before, for presses that land right on a switch\nvar _clear_t := 9.0              # time since the marked spot was last in clear view\n"),
("	note_t += dt\n","	_clear_t += dt\n"),
("			if _path_len - _t <= EARLY: _timed()\n			else: _miss(\"EARLY\")\n","			_timed()\n"),
("_miss(\"LATE\"); _small_hop()","_miss(); _small_hop()"),
("	note = \"TIMED\"; note_t = 0.0\n",""),
("func _miss(why: String) -> void:","func _miss() -> void:"),
("	note = why; note_t = 0.0\n",""),
("clampf(d / Q_SPEED, 0.34, 0.80)","clampf(d / Q_SPEED, 0.16, 0.55)"),
("			if target and lit: _start_hop(true)\n			elif not (_leaping and _t < 0.25): _dash_buf = 0.14; _launch_buf = 0.0\n",
 "			if target and lit: _start_hop(true)\n			elif lit and _launch_buf > 0.02: return # a spot may come into reach within this press\n			else: _dash_buf = 0.14; _launch_buf = 0.0\n"),
("	_perch = target\n	target = []\n","	_perch = _pick()\n	target = []; _old_target = []\n"),
],p)
i=s.index("	var from := cam.cam.global_position\n	var limits"); k=s.index("func _can_hop(")
s=s[:i]+'''	var eye := global_position + Vector3.UP
	var best := []
	for q: Array in world.perches_near(eye, HOP_RANGE + 6.0):
		var v := _score(q)
		if v < 9.0: best.append([v, q])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(best.size(), 7):
		var q: Array = best[i][1]
		var same := is_same(q, target)
		if _can_hop(q, eye):
			_clear_t = 0.0
			if not same:
				_old_target = target
				target = q; target_t = 0.0
			return
		if same and _clear_t < 0.25: return # a branch passing in front does not lose it
	if target and _clear_t < 0.25: return
	target = []


## How good a spot is right now, lower is better, 9 if out of reach. The marked spot gets extra
## slack on every limit, so it stays put unless the player clearly looks at another one.
func _score(q: Array) -> float:
	if q[3] < 0 or is_same(q, _perch): return 9.0
	var held := is_same(q, target)
	var limits := strict and state in [S.AIR, S.GLIDE, S.DASH]
	var d: float = global_position.distance_to(q[0] - Vector3.UP)
	if d < (3.0 if held else 5.0) or d > (AIR_RANGE if limits else HOP_RANGE) + (6.0 if held else 0.0): return 9.0
	if limits and q[0].y > global_position.y + AIR_RISE + (1.6 if held else 0.0): return 9.0
	var look := -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, -0.08 if limits else 0.10)
	var ang := look.angle_to(q[0] + Vector3.UP * 0.6 - cam.cam.global_position)
	if ang > HOP_CONE + (0.25 if held else 0.0): return 9.0
	return ang / HOP_CONE + absf(d - 21.0) / 45.0 - (0.35 if held else 0.0)


## The spot a press means: if the mark moved a split second ago, the player was reacting to the old one.
func _pick() -> Array:
	if target_t < 0.12 and _old_target and _score(_old_target) < 9.0 and _can_hop(_old_target, global_position + Vector3.UP): return _old_target
	return target


'''+s[k:]
save(p,s,c)

p='scripts/hud.gd'; s,c=load(p)
i=s.index("## The marker on the next landing spot"); k=s.index("func _paint() -> void:")
s=s[:i]+'''## A small marker on the next landing spot. It turns green while E counts.
func _paint_chain(c: Control) -> void:
	var cam := player.cam.cam
	var font := ThemeDB.fallback_font
	var spot := Vector3.INF
	var key := "E" if player.lit else "Q"
	var col := Color("ffc25a")
	if player.target: spot = player.target[0]
	elif player.state in [Player.S.HOP, Player.S.PERCH] and not player._through:
		spot = player._path[3]
		key = "E"
		var ready := not player.missed and (player.state == Player.S.HOP or player._t <= Player.LATE)
		if ready: col = Color("8fe39a")
		elif player.state == Player.S.PERCH: col = Color(1, 1, 1, 0.35)
	if spot != Vector3.INF and not cam.is_position_behind(spot + Vector3.UP * 0.7):
		var s := cam.unproject_position(spot + Vector3.UP * 0.7)
		var hex := PackedVector2Array()
		for i in 7: hex.append(s + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * 17.0)
		c.draw_colored_polygon(hex.slice(0, 6), Color(0.08, 0.05, 0.09, 0.5))
		c.draw_polyline(hex, col, 2.5, true)
		c.draw_string(font, s + Vector2(-20, 6), key, HORIZONTAL_ALIGNMENT_CENTER, 40, 17, col)
	if player.chain > 1:
		var vs := c.get_viewport_rect().size
		c.draw_string_outline(font, Vector2(64, 92), "chain x%d" % player.chain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color("1c1420"))
		c.draw_string(font, Vector2(64, 92), "chain x%d" % player.chain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffc25a"))


'''+s[k:]
s=s.replace("		var vs := c.get_viewport_rect().size\n		c.draw_string_outline(font, Vector2(64","		c.draw_string_outline(font, Vector2(64")
s=rep(s,[("Q  jump to the marked spot, E  as he lands to launch, then E in the air to keep chaining","Q then E  jump to the marked spot and launch, then E in the air to keep chaining")],p)
save(p,s,c)

p='scripts/chaintest.gd'; s,c=load(p)
s=rep(s,[
("		await press(\"launch\" if bounce else \"hop\")\n		if p.state != Player.S.HOP: continue\n",
"""		var seen := p.target
		await ticks(12) # a tenth of a second to react, like a person
		presses += 1
		await press("launch" if bounce else "hop")
		if p.state != Player.S.HOP:
			refused += 1; continue
		if not is_same(p._perch, seen): swapped += 1
"""),
("			await opening(0.05)\n","			await press(\"launch\") # one-two\n"),
("			await ticks(int(p._path_len * 70)); await snap()\n","			await ticks(6); await snap()\n"),
("	var links := 0;","	var presses := 0; var refused := 0; var swapped := 0; var links := 0;"),
("in the air: up %.1f m, turn %.0f deg, bad %d\"","presses %d, refused %d, went elsewhere %d, bad %d\""),
("rise, turn, bad])","presses, refused, swapped, bad])"),
('["E 0.25 s early", 0.25, false], ["E 0.10 s early", 0.10, true]','["Q then E right away", 9.0, true], ["E 0.10 s early", 0.10, true]'),
("		var note := p.note\n",""),
('"%s, lit %s, %s, %.0f m/s" % [note, p.lit,','"lit %s, %s, %.0f m/s" % [p.lit,'),
],p)
save(p,s,c); print("edited")
