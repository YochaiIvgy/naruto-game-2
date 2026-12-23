import sys,shutil
R=sys.argv[1]; shutil.copy('afterstand.gd',R+'/afterstand.gd')
p=R+'/main.gd'; s=open(p,'rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n'); o='	elif args.has("--clothfilm"):\n'; assert s.count(o)==1
s=s.replace(o,'	elif args.has("--afterstand"):\n		var t: Node = load("res://scripts/afterstand.gd").new(); t.main = self; add_child(t)\n'+o); open(p,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
