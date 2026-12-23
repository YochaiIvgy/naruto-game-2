import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("f < maxf(-d.y, 0.0) * 0.45 * minf(quick / 24.0, 1.0)): continue","f < minf(maxf(-d.y, 0.0) * 0.45 * minf(quick / 24.0, 1.0), 1e9 if turning else (line * Vector3(1, 0, 1)).length() * 0.45)): continue"),
("	var spare := []\n	for slope: float in [0.75,","	var spare := []\n	var span := (goal - global_position) * Vector3(1, 0, 1)\n	for slope: float in [0.75,"),
("0.30, 1.25, 1.40]:","0.30, 1.25, 1.40, 1.50]:"),
("			if n.y < 0.5: continue\n","			if n.y < 0.5: continue\n			var there: Vector3 = (got[0][0] - global_position) * Vector3(1, 0, 1)\n			if way.dot(span) > 0.0 and there.dot(span.normalized()) > span.length() * 0.9: continue # past the goal means coming back\n"),
("	if state in [S.HOP, S.KICK]: return _via[0]","	if state == S.HOP and _arc > 0.0: return global_position\n	if state in [S.HOP, S.KICK]: return _via[0]"),
("			elif _through and target and _via: _redirect(_pick())\n","			elif _through and target and _arc > 0.0: _let_go(); _start_hop(true)\n			elif _through and target and _via: _redirect(_pick())\n"),
("	if state in [S.HOP, S.KICK] and _hop_buf > 0.0:\n","	if state == S.HOP and _arc > 0.0 and _hop_buf > 0.0 and target: _let_go()\n	if state in [S.HOP, S.KICK] and _hop_buf > 0.0:\n"),
("## A new target in the middle of a zigzag:","""## Out of a leap that was heading for a spot, back to plain flying with the speed he really has.
func _let_go() -> void:
	var u := clampf(_t / _path_len, 0.0, 1.0)
	velocity = _path[0].bezier_derivative(_path[1], _path[2], _path[3], u) / _path_len
	h = velocity * Vector3(1, 0, 1)
	_arc = 0.0
	_go(S.AIR)


## A new target in the middle of a zigzag:"""),
])
s=open(R+'/chaintest.gd','rb').read().decode()
for o,n in [("			if p.target and p._via: break\n","			if p.target and (p._via or p._arc > 0.0): break\n"),
 ("		if p.target.is_empty() or p._via.is_empty(): continue\n		tried += 1\n","		if p.target.is_empty() or (p._via.is_empty() and p._arc <= 0.0): continue\n		tried += 1\n"),
 ("	for deg: float in [50.0, -50.0, 80.0, -80.0, 30.0, -30.0]:\n","	for deg: float in [50.0, -50.0, 80.0, -80.0, 30.0, -30.0, 65.0, -65.0]:\n")]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(R+'/chaintest.gd','wb').write(s.encode())
