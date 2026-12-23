import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("		S.VAULT: pass\n		_:\n","		S.VAULT: _launch_buf = maxf(_launch_buf, 0.05) # over the edge first, then go\n		_:\n"),
("if locked or state in [S.VAULT, S.SWIM] or (_through","if locked or state == S.SWIM or (_through"),
("	if _hop_buf > 0.0 and target and not (state == S.PERCH and","	if state == S.VAULT and _hop_buf > 0.0: _hop_buf = maxf(_hop_buf, 0.05)\n	if _hop_buf > 0.0 and target and not (state == S.PERCH and"),
("_touch_t = 0.0 if state in [S.AIR, S.DASH,","_touch_t = 0.0 if state in [S.AIR, S.DASH, S.VAULT,"),
])
ed('camera_rig.gd',[
("	var room := _dist * fr[0]\n","	var room := _dist * fr[0]\n	if player.state == Player.S.VAULT: room = maxf(room, minf(_hit, _dist)) # an eave passing by must not shove the view into his back\n"),
])
ed('chaintest.gd',[
("turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys([\"fwd\"]); await ticks(90)\n		await press()\n		var zip","turn_to(Vector3(40, 3, -125), 1.0); main.cam.pitch = -0.1; keys([\"fwd\"]); await ticks(90); p.lit = false; p.chain = 0\n		await press()\n		var zip"),
("turn_to(Vector3(40, 3, -125), 1.0); await ticks(90)\n	var had","turn_to(Vector3(40, 3, -125), 1.0); await ticks(90); p.lit = false; p.chain = 0\n	var had"),
("				await ticks(8 if row < 4 else 5)\n","				if row >= 4: print(\"   row %d frame %d: %s at %s, over him %s, under him %s\" % [row, f, Player.S.keys()[p.state], p.global_position, p._ray(p.global_position + Vector3.UP, p.global_position + Vector3.UP * 12.0).get(\"position\", \"open\"), p._ray(p.global_position + Vector3.UP, p.global_position - Vector3.UP * 12.0).get(\"position\", \"open\")])\n				await ticks(8 if row < 4 else 5)\n"),
])
