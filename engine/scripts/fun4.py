import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('fx.gd',[
('em.shader = load("res://shaders/fx.gdshader")\n','em.shader = load("res://shaders/fx.gdshader")\n	pm.render_priority = 2; em.render_priority = 2 # after the water, or it paints over every splash\n'),
])
ed('player.gd',[
("const DIVE := 58.0\n","const DIVE := 64.0\n"),
("const LONG := 19.0               # a jump longer than this","const LONG := 14.0               # a jump longer than this"),
("const TOUCHES := 3 ","const TOUCHES := 4 "),
("	if not (air and _just_below(_perch[0])): _plan_route(_perch[0], air)\n","	_plan_route(_perch[0], air)\n"),
("	if air:\n		var first := _find_touch(goal)","	var falls := air and _just_below(goal) # he can come down on it by himself, touches only make it better\n	if air and not falls:\n		var first := _find_touch(goal)"),
("	while stops.size() < TOUCHES:\n		var stop := _side_touch(from, goal, side)\n		if stop.is_empty(): break\n",
"	while stops.size() < (TOUCHES if start.distance_to(goal) > 28.0 else TOUCHES - 1):\n		var stop := _side_touch(from, goal, side)\n		if stop.is_empty(): break\n		if falls and stops.is_empty() and stop[0].y > start.y - 1.0: break # nothing to push off yet\n"),
("	if whole < 13.0: return []\n","	if whole < 9.0: return []\n"),
("mid + d * 8.0)","mid + d * 9.0)"),
("if a < 5.0 or b < 5.0 or aside < 1.8 or","if a < 3.5 or b < 3.5 or aside < 1.6 or"),
("(1.22 if whole < LONG else 1.38)","1.38"),
("minf(aside, 5.0) * 0.03","minf(aside, 6.0) * 0.045"),
])
ed('chaintest.gd',[
("	var many := [0, 0, 0]\n","	var many := [0, 0, 0, 0]\n"),
("touches 1/2/3:","touches 1/2/3/4:"),
('					if -to.y < 1.4','					none += 1\n					if -to.y < 1.4') if False else ("## Jumps, looks somewhere at an angle","## Jumps, looks somewhere at an angle"),
('target %s" % [s, deg, speed, Player.S.keys()[p.state], p.target])','target %s old %s age %.2f clear %.2f buf %.2f score %.2f" % [s, deg, speed, Player.S.keys()[p.state], p.target, p._old_target, p.target_t, p._clear_t, p._hop_buf, p._score(p._old_target, true) if p._old_target else -1.0])'),
])
