import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("(LEAP + 0.95 * k + 10.7 * big)","(LEAP + 0.95 * k) # a held E leans back: all of it goes into height, so he gets to look around"),
("(up + 16.7 * big)","(up + 20.0 * big)"),
("time > (1.9 if sure else 1.6)","time > (2.4 if sure else 2.1)"),
("	return LEAP_RANGE if (_leaping","	return LEAP_RANGE + clampf((global_position.y - _left_y) * 0.5, 0.0, 12.0) if (_leaping"),
("	_reset_air()\n	_double = false # the push","	_left_y = global_position.y\n	_reset_air()\n	_double = false # the push"),
("var _hop_v := ","var _left_y := 0.0               # how high the spot was he launched from: the higher above it, the further he sees\nvar _hop_v := "),
])
ed('chaintest.gd',[
("	var tall: Array = []; var far: Array = []\n","	var tall: Array = []; var far: Array = []; var sees: Array = []\n"),
("var high := 0.0; var t := 1; var quick := 0.0\n","var high := 0.0; var t := 1; var up_n := 0; var up_ok := 0\n"),
("			await ticks(1); high = maxf(high, p.global_position.y - a.y)\n","			await ticks(1); high = maxf(high, p.global_position.y - a.y)\n			if p._leaping: up_n += 1; up_ok += int(not p.target.is_empty())\n"),
("		tall.append(","		sees.append(100 * up_ok / maxi(up_n, 1)); tall.append("),
("s: %s m high, %s m far\" % [tall, far])","s: %s m high, %s m far, a next spot marked %s %% of the way\" % [tall, far, sees])"),
])
ed('edges.gd',[
("		if _line < SIDE - 3: _gather(_line); _line += 1; return\n","		if _line < SIDE - 3:\n			for r in 2:\n				if _line < SIDE - 3: _gather(_line); _line += 1\n			return\n"),
("	for n in 6: # settle","	for n in 8: # settle"),
])
ed('chaintest.gd',[
("		if p.state != Player.S.HOP:\n			if p.lit: dead += 1;","		var wait := 0\n		while p.lit and p.state == Player.S.AIR and wait < 40: wait += 1; await ticks(1) # the press is remembered for a moment\n		if wait: slow_e += 1; longest_e = maxi(longest_e, wait)\n		if p.state != Player.S.HOP:\n			if p.lit: dead += 1;"),
("	var dead := 0; var missed := 0\n","	var dead := 0; var missed := 0; var slow_e := 0; var longest_e := 0\n"),
("missed the mark %d times\" % [dead, missed])","missed the mark %d times, answered late %d times, %.2f s at most\" % [dead, missed, slow_e, longest_e / 120.0])"),
])
