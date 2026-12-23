import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('vary.gd',[('		_plant[n] = Vector3(side * clampf(p.x * side, 0.07, 0.17), 0.0, clampf(p.z, -0.40, 0.36))\n','''		_plant[n] = Vector3(side * clampf(p.x * side, 0.07, 0.17), 0.0, clampf(p.z, -0.40, 0.36))
	var first := minf(_plant["R"].z, _plant["L"].z) # never on his knees: the front foot is always ahead of him
	for n: String in ["R", "L"]: _plant[n].z = minf(_plant[n].z + minf(0.0, -0.22 - first), 0.30)
''')])
ed('main.gd',[('	elif args.has("--legfilm"):\n','	elif args.has("--legcheck"):\n		var t: Node = load("res://scripts/legcheck.gd").new(); t.main = self; add_child(t)\n	elif args.has("--legfilm"):\n')])
