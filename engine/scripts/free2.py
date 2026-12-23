import sys
f=sys.argv[1]+'/edges.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
for o,n in [
("		if _row == SIDE: _gather()\n		return\n","""		if _row == SIDE: _line = 2
		return
	if _line >= 0: # a little every tick, so it is never felt
		if _line < SIDE - 3: _gather(_line); _line += 1; return
		_able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]) # corners last, they are taken first
		_line = -1; return
"""),
("func _gather() -> void:\n	var from := Vector2(_now) * CELL\n	for j in range(2, SIDE - 3):\n","func _gather(j: int) -> void:\n	var from := Vector2(_now) * CELL\n	if true:\n"),
("	_able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]) # corners last, they are taken first\n\n\nfunc _under","\n\nfunc _under"),
("	for n in 9: # settle","	for n in 6: # settle"),
("func step(p: Vector3, look","var _line := -1\nfunc step(p: Vector3, look"),
]:
    assert s.count(o)==1,(s.count(o),o[:80]); s=s.replace(o,n)
s=s.replace("	if true:\n		for i in range(2, SIDE - 3):","	for only in 1:\n		for i in range(2, SIDE - 3):")
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
