import sys,shutil
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
shutil.copy('scripts/../cloth.gd',R+'/cloth.gd'); shutil.copy('scripts/../clothmat.gdshader',R+'/../shaders/cloth.gdshader')
ed('loose.gd',[
('const TAILS :=','const FABRIC := ["wear", "sleeve", "hem"]\nconst TAILS :='),
('const HAIR := {"pull": 0.050, "bend": 0.38, "air": 0.62, "flutter": 0.20,','const HAIR := {"pull": 0.034, "bend": 0.62, "air": 0.80, "flutter": 0.34,'),
('const TAIL :=','## The jacket hem, the cuffs of the sleeves and of the trousers: his model has bones for them that no move ever used.\nconst CLOTH := {"pull": 0.030, "bend": 0.62, "air": 1.25, "flutter": 0.60, "fall": 1.0, "slow": 8.0, "lag": 0.55}\nconst TAIL :='),
('	return "hair" if "hair" in n else ""\n','	for t: String in FABRIC: if t in n: return "cloth"\n	return "hair" if "hair" in n else ""\n'),
('		elif _head >= 0: #','''		elif kind == "cloth": # a cuff points down the limb
			var low := skel.get_bone_children(skel.get_bone_parent(i)); var way := Vector3.DOWN
			if "sleeve" in skel.get_bone_name(i).to_lower(): way = Vector3(signf(last.origin.x) * 0.72, -0.69, 0)
			tip = last.basis.inverse() * (way * 0.10 / maxf(skel.global_basis.get_scale().y, 0.0001))
		elif _head >= 0: #'''),
('"tail": kind == "tail", "set": TAIL if kind == "tail" else HAIR,','"tail": kind == "tail", "out": _outward(i) if kind == "cloth" else Vector3.ZERO, "set": TAIL if kind == "tail" else CLOTH if kind == "cloth" else HAIR,'),
('## Before the body is posed:','''## Away from the body, for a flap of the jacket: it never swings into him.
func _outward(i: int) -> Vector3:
	if not "wear" in skel.get_bone_name(i).to_lower(): return Vector3.ZERO
	var at := skel.get_bone_global_rest(i).origin * Vector3(1, 0, 1)
	return (skel.get_bone_global_rest(skel.get_bone_parent(i)).basis.orthonormalized().inverse() * at).normalized()


## Before the body is posed:'''),
('				var dir: Vector3 = (to - p[i]).normalized()\n				var angle','''				var dir: Vector3 = (to - p[i]).normalized()
				if c.out != Vector3.ZERO:
					var away: Vector3 = turn * (c.out as Vector3); var into := (dir - rest).dot(away) + 0.05
					if into < 0.0: dir = (dir - away * into).normalized()
				var angle'''),
])
s=open(R+'/loose.gd',encoding='utf8').read(); s=s.replace('			var low := skel.get_bone_children(skel.get_bone_parent(i)); var way := Vector3.DOWN\n','			var way := Vector3.DOWN\n'); open(R+'/loose.gd','w',encoding='utf8',newline='\n').write(s)
ed('hero.gd',[
('var loose: Loose\n','var loose: Loose\nconst Cloth := preload("res://scripts/cloth.gd")\nvar cloth: Cloth\n'),
('	vary = Vary.new(self)\n','	vary = Vary.new(self)\n	if code == "2nrt": cloth = Cloth.new(self)\n'),
])
s=open(R+'/hero.gd','rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n'); a='	loose.step(dt)\n'; assert s.count(a)==1; s=s.replace(a,a+'	if cloth: cloth.step(dt, loose._speed, skel)\n'); open(R+'/hero.gd','wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
shutil.copy('scripts/../clothfilm.gd',R+'/clothfilm.gd')
ed('main.gd',[('	elif args.has("--standfilm"):\n','	elif args.has("--clothfilm"):\n		var t: Node = load("res://scripts/clothfilm.gd").new(); t.main = self; add_child(t)\n	elif args.has("--standfilm"):\n')])
s=open(R+'/standfilm.gd','rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n')
i=s.index('for k in 2: if now[k].y - p.shown.y < 0.125:'); j=s.index('\n',i); print('slide line:',s[i:j])
line=s.rfind('\n',0,i)+1; ind=s[line:i]
s=s[:line]+ind+'for k in 2: if now[k].y - p.shown.y < 0.125 and (now[k] - was[k]).length() / dt > 0.4: print("slip t %.2f foot %d high %.3f speed %.2f calm %.2f" % [t, k, now[k].y - p.shown.y, (now[k] - was[k]).length() / dt, rig.calm])\n'+s[line:]
open(R+'/standfilm.gd','wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
