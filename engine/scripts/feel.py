import sys
root=sys.argv[1]
def edit(name, reps):
    p=f"{root}/scripts/{name}"
    raw=open(p,'rb').read().decode('utf-8'); crlf='\r\n' in raw
    s=raw.replace('\r\n','\n')
    for a,b in reps:
        n=s.count(a)
        if n!=1: raise SystemExit(f"{name}: {n} matches for {a[:70]!r}")
        s=s.replace(a,b)
    open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8'))
    print('ok',name)
edit('player.gd',[
("const HOP_SPEED := 46.0","const HOP_SPEED := 56.0"),
("const LOAD := 0.085 ","const LOAD := 0.07 "),
("const LEAP := 23.5","const LEAP := 27.0"),
("mini(chain, 5)), 0.17, 0.62)","mini(chain, 5)), 0.14, 0.50)"),
("minf(d / _path_len, 30.0)","minf(d / _path_len, 34.0)"),
# only bend a launch when something is really in the way, so he goes where the player looks
("		var free := 11.0\n","		var free := 5.0\n"),
(".normalized() * 11.0)",".normalized() * 5.0)"),
("		if free > 10.9: return c\n","		if free > 4.9: return c\n"),
("		if free > room + 1.0:","		if free > room + 0.5:"),
])
edit('camera_rig.gd',[
# close behind him in the chain, and the view opens wider with speed
("+ (1.3 if player._leaping or player.state in [Player.S.HOP, Player.S.PERCH] else 0.0)","+ (0.5 if player._leaping or player.state in [Player.S.HOP, Player.S.PERCH] else 0.0)"),
("60.0 + 13.0 * fast + 10.0 * _kick","60.0 + 13.0 * fast + (5.0 if player._leaping or player.state == Player.S.HOP else 0.0) + 10.0 * _kick"),
])
edit('fx.gd',[
("smoothstep(1.2, 4.5, cam.distance_to(p))","smoothstep(0.5, 1.6, cam.distance_to(p))"),
])
edit('chaintest.gd',[
('	keys(["fwd"]); p.place(g.call(-190, 40), 0); turn_to(g.call(-470, 40), 1.0); await ticks(70)\n	var had','	keys(["fwd"]); p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); await ticks(90)\n	var had'),
("main.cam.pitch = 0.6; await ticks(30)","main.cam.pitch = 0.7; await ticks(70)"),
("	p.place(g.call(-190, 40), 0); turn_to(g.call(-470, 40), 1.0); main.cam.pitch = -0.1; await ticks(70)\n","	p.place(Vector3(14, 3.4, 84), 0); turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; await ticks(90)\n"),
])
