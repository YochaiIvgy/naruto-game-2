import sys
R=sys.argv[1]
b=open(R+'/main.gd','rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
o='	elif args.has("--strips"):\n'
assert s.count(o)==1
s=s.replace(o,'	elif args.has("--varyfilm"):\n		var t: Node = load("res://scripts/varyfilm.gd").new()\n		t.main = self\n		add_child(t)\n'+o)
open(R+'/main.gd','wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
