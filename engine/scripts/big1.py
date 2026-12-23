import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("const LEAP := 44.0 ","const LEAP := 48.0 "),
("const LEAP_UP := 30.0\n","const LEAP_UP := 43.0\n"),
("quick up, quick down: the same height as a slow leap, in less time","high, but quick up and quick down, never floating"),
("const LEAP_RANGE := 68.0 ","const LEAP_RANGE := 92.0 "),
("14.0, 26.0, 36.0)","14.0, 38.0, 50.0)"),
("-56.0 if _leaping","-64.0 if _leaping"),
("time > (2.2 if sure else 1.9)","time > (3.0 if sure else 2.7)"),
("want = absf(gone - _comes_down(to.y)) / 42.0","want = absf(gone - _comes_down(to.y)) / 55.0"),
("	if _launch_buf > 0.0: _use_launch()\n","""	if _launch_buf > 0.0:
		_use_launch()
		if _launch_buf > 0.0 and target.is_empty() and _seek_t <= 0.0 and lit and state == S.AIR: # that mark had just gone: take the next one in the same breath
			_seek(0.0)
			if target: _use_launch()
"""),
("	_seek(dt)\n	if _holding","	var began := Time.get_ticks_usec()\n	_seek(dt)\n	seek_us = Time.get_ticks_usec() - began\n	if _holding"),
("var _held := 0.0\n","var _held := 0.0\nvar seek_us := 0                 # what looking for spots cost this tick\n"),
("		if line.dot(ray) < 0.0 or line.length_squared() > far * 1.4: continue\n","		var away := line.length_squared()\n		if away > far * 1.4 or line.dot(ray) < 0.0: continue\n		if away > 3000.0 and q.size() > 5 and posmod(int(q[0].x) + int(q[0].z), 3) and not is_same(q, target): continue # far edges: one in three is plenty\n"),
])
ed('edges.gd',[
("	for x in range(-3, 4):\n		for z in range(-3, 4):\n			var k := c","	for x in range(-4, 5):\n		for z in range(-4, 5):\n			var k := c"),
("d < best and d < 66.0","d < best and d < 88.0"),
(".normalized() * 24.0 +",".normalized() * 34.0 +"),
])
ed('chaintest.gd',[
("g.call(-470, 40), 5)","g.call(-470, 40), 2)"),("Vector3(40, 3, -125), 4) #","Vector3(40, 3, -125), 2) #"),
("g.call(-420, 260), 5)","g.call(-420, 260), 2)"),("g.call(-430, -190), 4)","g.call(-430, -190), 2)"),
("g.call(360, 300), 3)","g.call(360, 300), 2)"),("Vector3(-90, 3, -120), 4)","Vector3(-90, 3, -120), 2)"),
("p.h.length() > 22.0 and p.h.length() < 32.0 and p.velocity.y > 18.0","absf(p.h.length() - Player.LEAP) < 6.0 and p.velocity.y > 30.0"),
("fastest < 85.0","fastest < 95.0"),
("	if p.state == Player.S.AIR and p._leaping and p._t > 0.3:\n","	if p._leaping: seek_n += 1; seek_sum += p.seek_us; seek_top = maxi(seek_top, p.seek_us)\n	if p.state == Player.S.AIR and p._leaping and p._t > 0.3:\n"),
("var fastest := 0.0\n","var fastest := 0.0\nvar seek_n := 0\nvar seek_sum := 0\nvar seek_top := 0\n"),
("	check(label + \", smooth\"","	print(\"   looking for spots in a leap: %.2f ms a tick, %.1f at worst\" % [seek_sum / 1000.0 / maxi(seek_n, 1), seek_top / 1000.0])\n	check(label + \", smooth\""),
])
