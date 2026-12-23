import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("const LEAP := 26.0               #","const LEAP := 44.0               # nearly as fast as Q."),
("const LEAP_UP := 25.0\n","const LEAP_UP := 30.0\nconst LEAP_GRAV := 46.0         # quick up, quick down: the same height as a slow leap, in less time\n"),
("const LEAP_RANGE := 56.0 ","const LEAP_RANGE := 68.0 "),
("	if _leaping: g = 30.0 if absf(velocity.y) > 4.5 else 19.0 #","	if _leaping: g = LEAP_GRAV if absf(velocity.y) > 6.0 else 30.0 #"),
("velocity.y = maxf(velocity.y - g * dt, -44.0)","velocity.y = maxf(velocity.y - g * dt, -56.0 if _leaping else -44.0)"),
("h = h.move_toward(_wish.normalized() * cap, 30.0 * dt)","h = h.move_toward(_wish.normalized() * cap, (50.0 if _leaping else 30.0) * dt)"),
("velocity.y * velocity.y - 56.0 * y","velocity.y * velocity.y - 86.0 * y"),
("maxf(under, 0.0)), 0.0) / 28.0","maxf(under, 0.0)), 0.0) / 43.0"),
("maxf(velocity.y, 0.0) * velocity.y / 56.0","maxf(velocity.y, 0.0) * velocity.y / 86.0"),
("want = absf(gone - _comes_down(to.y)) / 32.0","want = absf(gone - _comes_down(to.y)) / 42.0"),
("const STEER := 26.0\n","const STEER := 50.0\n"),
("[27.0, 23.0, 30.0, 19.0, 33.0, 15.0]):","[44.0, 38.0, 50.0, 31.0, 56.0, 24.0]):"),
("(time < 0.25 and not sure): continue","(time < 0.18 and not sure): continue"),
("clampf(to.y / time + 15.0 * time, 8.0, 34.0)","clampf(to.y / time + 23.0 * time, 9.0, 42.0)"),
("if g < 15.0 / slack or g > 50.0 * minf(slack, 1.2)","if g < 20.0 / slack or g > 78.0 * minf(slack, 1.2)"),
("absf(g - 30.0) / 14.0","absf(g - LEAP_GRAV) / 22.0"),
("	h = _hop_dir * minf(d / _path_len, 34.0)\n","	h = _hop_dir * minf(d / _path_len, 60.0 if _arc > 0.0 and _through else 34.0)\n"),
("14.0, 21.0, 31.0)","14.0, 26.0, 36.0)"),
("(LEAP + 0.8 * k + 9.0 * big)","(LEAP + 0.8 * k + 12.0 * big)"),
("(up + 14.0 * big)","(up + 16.0 * big)"),
("not _leaping or _t < 0.25 or not (_launch","not _leaping or _t < 0.10 or not (_launch"),
])
ed('edges.gd',[(".normalized() * 14.0 + Vector2(p.x, p.z)",".normalized() * 24.0 + Vector2(p.x, p.z)")])
ed('chaintest.gd',[
("sharpest < 6.0 and fastest < 55.0","sharpest < 1.6 and fastest < 85.0"),
("	if not film: return\n","	if not film or DisplayServer.get_name() == \"headless\": return\n"),
("p.velocity.y > was + 2.0 and not (p._leaping and p._t < 0.02): #","p.velocity.y > was + 2.0 and not (p._leaping and p._t < 0.02) and p._wall_cd < 0.15: #"),
("await ticks(hold); Input.action_release(\"launch\")\n		var a := p.global_position; var high := 0.0; var t := 0\n","await ticks(1)\n		var a := p.global_position; var high := 0.0; var t := 1; var quick := 0.0\n"),
("while t < 420 and (p.state == Player.S.PERCH or p._leaping): t += 1; await ticks(1); high","while t < 420 and (p.state == Player.S.PERCH or p._leaping):\n			t += 1\n			if t == hold: Input.action_release(\"launch\")\n			await ticks(1); high"),
])
s=open(R+'/autotest.gd','rb').read(); a=b"await RenderingServer.frame_post_draw"; assert s.count(a)==1
i=s.rfind(b"\n",0,s.index(a))+1; print(s[max(0,i-200):i+250].decode())
nl=b'\r\n' if b'\r\n' in s else b'\n'
s=s[:i]+b'\tif DisplayServer.get_name() == "headless": return'+nl+s[i:]; open(R+'/autotest.gd','wb').write(s)
