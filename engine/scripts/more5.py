import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
for o,n in [
("	_measure()\n	_reset_air()\n	_go(S.HOP)\n	var flat := (b - a)","	_measure()\n	_path_len = maxf(_path_len, _marks[16] / 95.0) # a long bend takes its time\n	_reset_air()\n	_go(S.HOP)\n	var flat := (b - a)"),
("	_measure()\n	_via = []","	_measure()\n	if _arc <= 0.0: _path_len = maxf(_path_len, _marks[16] / 78.0)\n	_via = []"),
]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
