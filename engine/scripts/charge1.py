import sys
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def ed(f,reps):
    s,cr=rd(f)
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    wr(f,s,cr)
def cut(f,a,b,new):
    s,cr=rd(f); assert s.count(a)==1,(f,a); i=s.index(a); j=s.index(b,i+1); wr(f,s[:i]+new+s[j:],cr)
cut('player.gd',"## E with nothing in sight: one more push","## In the leaping flow: E means","")
cut('player.gd',"## How E gets him there:","## What E can do from here:","")
cut('player.gd',"	if free and free[2]: # a kick off the air\n","	var c := global_position + Vector3.UP * 0.9\n	if not through","")
ed('player.gd',[
("var springs := 0\nvar _air_step := true             # one push off nothing between two touches\n",
"""## Holding E loads the next launch: the longer, the bigger. It only goes off against something he touches.
const HOLD := 0.14               # shorter than this is a tap
const HOLD_FULL := 0.70
var charge := 0.0                # 0 a tap, 1 fully loaded
var _held := 0.0
var _holding := false            # E has been down since a press that has not launched yet
"""),
("_air_dash = true; _air_step = true; _coyote","_air_dash = true; _coyote"),
("_flip = 0.0; _air_step = true\n","_flip = 0.0\n"),
("_double = false; _air_step = false; _buffer","_double = false; _buffer"),
("	_seek(dt)\n	if _launch_buf > 0.0: _use_launch()\n","""	_load_up(dt)
	_seek(dt)
	if _holding and lit and state == S.AIR: _launch_buf = maxf(_launch_buf, 0.03) # held in the air: the first spot that comes into reach
	if _launch_buf > 0.0: _use_launch()
"""),
("	return not _launch_to(q[0], state in [S.AIR, S.HOP, S.DASH]).is_empty()\n","	return not _throw(q[0], state in [S.AIR, S.HOP, S.DASH]).is_empty()\n"),
("	var free := _launch_to(_perch[0], air) if through else []\n","	var free := _throw(_perch[0], air) if through else []\n"),
("""		var by := air and not _air_step # nothing left to push off: on with the arc he is in, bent as much as it takes
		free = _throw(_perch[0], by, global_position, 1.0, true)
		if free: free.append(air and not by)
	if through and free.size() < 3: _perch""","""		free = _throw(_perch[0], air, global_position, 1.0, true) # on with the arc he is in, bent as much as it takes
	if through and free.is_empty(): _perch"""),
("if not air or free[2]: h = free","if not air: h = free"),
("""			elif lit and _launch_buf > 0.20: return # a spot may come into reach within this press
			elif lit and _air_step and _leaping: _step_on_air()
			elif lit: _launch_buf = 0.0
""","""			elif lit: return # nothing to push off up here: the press waits for a spot, as long as it is held
"""),
("			if lit and target: _start_hop(true)\n			else: _dash_buf = 0.14; _launch_buf = 0.0\n","			if lit and target: _start_hop(true)\n			elif _held > HOLD: _launch_buf = 0.0 # was waiting for a spot, not asking for a dash\n			else: _dash_buf = 0.14; _launch_buf = 0.0\n"),
("## What E means right now.","""## How long E has been held since the last launch, and how it shows on him.
func _load_up(dt: float) -> void:
	if locked: _holding = false; charge = 0.0; return
	if Input.is_action_just_pressed("launch"): _holding = true; _held = 0.0; charge = 0.0
	if not _holding: return
	if not Input.is_action_pressed("launch"): _holding = false; return # what is loaded stays until the touch
	if not (lit or _through): _held += dt; return # E is a dash here
	var was := charge
	_held += dt
	charge = clampf((_held - HOLD) / (HOLD_FULL - HOLD), 0.0, 1.0)
	if charge <= 0.0: return
	var c := global_position + Vector3.UP * 0.8
	if randf() < 0.25 + 0.35 * charge:
		var o := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * (0.7 + 0.5 * charge)
		fx.ember(c + o, velocity - o * 4.0, 0.03 + 0.025 * charge, 0.22)
	if charge >= 1.0 and was < 1.0:
		sound.play("chime", 1.5, -14.0)
		fx.ring(c, 1.0, 0.25, Color(1, 0.8, 0.45, 0.9))


## Still loading: he stays down on the spot until E is let go or he is full.
func _loading() -> bool:
	return _holding and charge < 1.0


## What E means right now."""),
("	if _through and _t >= LOAD: _leap(); return\n","	if _through and _t >= LOAD and not _loading(): _leap(); return\n"),
("	_hop_buf = 0.0; _launch_buf = 0.0; _through = false\n	h = d * (LEAP + 0.8 * k)\n	velocity = h + Vector3.UP * up\n	_reset_air()\n","""	_hop_buf = 0.0; _launch_buf = 0.0; _through = false
	var big := charge * charge * (3.0 - 2.0 * charge)
	charge = 0.0; _held = 0.0; _holding = false # one press, one launch
	h = d * (LEAP + 0.8 * k + 9.0 * big)
	velocity = h + Vector3.UP * (up + 14.0 * big)
	_reset_air()
	_double = false # the push came from the spot, there is no second one up in the air
"""),
('	sound.play("leap", 0.95 + 0.04 * k)\n','	sound.play("leap", 0.95 + 0.04 * k - 0.25 * big, 2.0 * big)\n'),
("	cam.kick(0.8 if k == 0 else 0.25) #","	cam.kick(maxf(0.8 if k == 0 else 0.25, 0.9 * big)) #"),
("	fx.ring(c, 1.7 + 0.2 * k, 0.36,","	if big > 0.4: fx.ring(c, 3.4 * big, 0.5, Color(1, 0.9, 0.7, 0.8), Vector3.UP); fx.dust(global_position, 10, 5.0 * big, _ground_col())\n	fx.ring(c, 1.7 + 0.2 * k, 0.36,"),
("		cam.kick(-hard)\n","		cam.kick(-hard)\n	if lit and _holding and charge > 0.0 and state != S.WATER: # came down with E held: the ground will do\n		_perch = [global_position, World.P.TOP, 0.0, -1, Vector3.ZERO]\n		_leap()\n"),
])
s,cr=rd('player.gd')
i=s.index("func _land() -> void:"); j=s.index("\nfunc ",i+5); print(s[i:j])
ed('hud.gd',[
("	if player.chain > 1:\n","""	if player.charge > 0.0: # E held: a ring that closes around the place he will launch from
		var spot: Vector3 = player._land_at if going else player.global_position + Vector3.UP * (0.0 if player.state == Player.S.PERCH else 0.9)
		if not cam.is_position_behind(spot):
			var s := cam.unproject_position(spot + Vector3.UP * 0.12)
			var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
			var full := player.charge >= 1.0
			c.draw_arc(s, 24.0 * k, -PI * 0.5, -PI * 0.5 + TAU * player.charge, 40, Color(0.04, 0.02, 0.07, 0.85), 8.0 * k, true)
			c.draw_arc(s, 24.0 * k, -PI * 0.5, -PI * 0.5 + TAU * player.charge, 40, Color("ffd36b") if full else VIOLET, 4.5 * k, true)
	if player.chain > 1:
"""),
])
ed('chaintest.gd',[
("	if p.springs != _springs: _springs = p.springs; _calm = 0\n",""),
("var _springs := 0\n",""),
("something in reach %d%% of the leap, %d kicks off the air\" % [","something in reach %d%% of the leap\" % ["),
("100 * air_ok / maxi(air_n, 1), p.springs])","100 * air_ok / maxi(air_n, 1)])"),
("missed the mark %d times, %d kicks off the air\" % [dead, missed, p.springs])","missed the mark %d times\" % [dead, missed])"),
])
cut('chaintest.gd',"## Hammers E (and Space) all the time","func flow_check(label: String) -> void:\n","""## Hammers E (and Space) all the time, then holds it all the time: nothing may push him upwards in the air.
func mash(g: Callable) -> void:
	for place: Array in [["forest", g.call(-190, 40), PI * 0.5], ["town", Vector3(14, 22, 70), 0.0], ["meadow", g.call(-332, -184), 0.0], ["lake", Vector3(60, 30, 260), 0.0]]:
		for way in 3:
			var at: Vector3 = place[1]; at.y = maxf(at.y, main.world.height(at.x, at.z)) + 14.0
			keys([]); p.place(at, place[2]); main.cam.yaw = place[2]; main.cam.pitch = 0.25; main.cam.snap()
			p.lit = true; p.h = Vector3(-sin(place[2]), 0, -cos(place[2])) * 26.0; p.velocity = p.h + Vector3.UP * 20.0; p._leaping = true; p._double = false
			var pushes := 0; var flips := 0; var most := 0; var air := 0; var longest := 0; var touched := 0; var was := p.velocity.y; var before := p.state; var leaps := 0
			for i in 720:
				if way == 2:
					if i % 100 == 0: Input.action_press("launch")
					if i % 100 == 96: Input.action_release("launch")
				else:
					if i % 8 == 0: Input.action_press("jump" if way == 1 and i % 16 == 0 else "launch")
					if i % 8 == 4: Input.action_release("launch"); Input.action_release("jump")
				await ticks(1)
				var up: bool = p.state in [Player.S.AIR, Player.S.HOP, Player.S.DASH]
				if up and before in [Player.S.AIR, Player.S.HOP] and p.velocity.y > was + 2.0 and not (p._leaping and p._t < 0.02): # a launch off a landing is no push in the air
					if p._flip > 0.4: flips += 1
					else: pushes += 1; print("   pushed up in the air: ", Player.S.keys()[before], " to ", Player.S.keys()[p.state], " ", was, " to ", p.velocity.y, " at ", p.global_position)
				if p._leaping and p._t < 0.02: leaps += 1; air = 0; flips = 0
				if up: air += 1
				else: touched += int(air > 0); air = 0; flips = 0
				most = maxi(most, flips); longest = maxi(longest, air); was = p.velocity.y; before = p.state
			Input.action_release("launch"); Input.action_release("jump")
			check("%s, %s" % [["mashing E", "mashing E and Space", "holding E"][way], place[0]], pushes == 0 and most <= 1 and longest < 560, "pushed up in the air %d times, longest in the air %.1f s, launched %d times, touched something %d times" % [pushes, longest / 120.0, leaps, touched])
	# how big a launch gets: held 0, 0.35 and 1 second
	var tall: Array = []; var far: Array = []
	for hold: int in [3, 50, 110]:
		var spot: Array = main.world.perches_near(Vector3(14, 9, 40), 40.0).filter(func(q: Array) -> bool: return q[1] == 0 and q[0].y > 9.0)[0]
		keys([]); p.place(spot[0] + Vector3(0, 0.1, 0), 0.0); main.cam.yaw = 0.0; main.cam.pitch = -0.10; main.cam.snap()
		p._perch = spot; p._go(Player.S.PERCH); p._through = false; p.lit = false; p.chain = 0; await ticks(20)
		Input.action_press("launch"); await ticks(hold); Input.action_release("launch")
		var a := p.global_position; var high := 0.0; var t := 0
		while t < 420 and (p.state == Player.S.PERCH or p._leaping): t += 1; await ticks(1); high = maxf(high, p.global_position.y - a.y)
		tall.append(snappedf(high, 0.1)); far.append(snappedf(((p.global_position - a) * Vector3(1, 0, 1)).length(), 1.0))
	check("holding E launches bigger", tall[1] > tall[0] + 2.0 and tall[2] > tall[1] + 2.0, "held 0.03, 0.42 and 0.92 s: %s m high, %s m far" % [tall, far])


""")
