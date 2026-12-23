import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	_go(S.HOP)\n	h = _hop_dir * minf(d / _path_len, 34.0)\n	velocity = h\n","	_go(S.HOP)\n	if _arc > 0.0 and _through and air: _t = get_physics_process_delta_time() # not even one tick of standing still\n	h = _hop_dir * minf(d / _path_len, 34.0)\n	velocity = h\n"),
("+ 0.5 * ang if not is_same","+ 0.8 * ang if not is_same"),
("want * (0.55 if _leaping else 0.50) - (0.16 if held","want * (0.55 if _leaping else 0.30) - (0.12 if held"),
])
ed('chaintest.gd',[
("	_calm = _calm + 1 if fly else 0\n","	_calm = _calm + 1 if fly and not (p.state == Player.S.AIR and p._t < _last_t and not p._leaping) else 0 # the test put him somewhere else\n	_last_t = p._t\n"),
("var _calm := 0\n","var _calm := 0\nvar _last_t := 0.0\n"),
])
