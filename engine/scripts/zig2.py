import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:80]); s=s.replace(o,n)
    open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed(R+'/player.gd',[
("		for slope: float in [0.65, 0.95, 1.25]: rays","		for slope: float in ([0.35, 0.65, 0.95, 1.25] if i in [0, 1, 2, 10, 11] else [0.65, 0.95, 1.25]): rays"),
("cost -= 3.0 # walls make the better zigzag","cost -= 9.0 # walls and trunks make the better zigzag"),
])
ed(R+'/chaintest.gd',[
("				if p.state != Player.S.HOP: ignored += 1; continue\n","				if p.state != Player.S.HOP: ignored += 1; print(\"   ignored: %s %.0f %.0f state %s target %s\" % [s, deg, speed, Player.S.keys()[p.state], p.target]); continue\n"),
("""		await zigzags("zigzag, forest\"""","""		if not args.has("--town"): await zigzags("zigzag, forest\""""),
("""		await zigzags("zigzag, town\"""","""		if args.has("--town"): await zigzags("zigzag, town\""""),
])
s=open(R+'/autotest.gd','rb').read().decode(); cr='\r\n' in s; s=s.replace('\r\n','\n')
i=s.index("	# random play to catch"); j=s.index('	print("RESULT  %d failed')
block=s[i:j]
s=s[:i]+"	if not OS.get_cmdline_user_args().has(\"--moves\"): await random_play(5)\n"+s[j:]
fn='\n\n## Mashes keys to catch getting stuck, falling through or losing control.\nfunc random_play(n: int) -> void:\n	var w: World = main.world\n'+block.replace("	# random play to catch getting stuck, falling through or losing control\n","").replace("seed(5)","seed(n)").replace("stamina %.1f\" % [from, far, Player.S.keys()[p.state], p.stamina]","at %s, wall %s\" % [from, far, Player.S.keys()[p.state], p.global_position, p.is_on_wall()]")
s=s.rstrip('\n')+fn.rstrip('\n')+'\n'
o="func _ready() -> void:\n"; assert s.count(o)==1
s=s.replace(o,o+"	if OS.get_cmdline_user_args().has(\"--random\"):\n		p = main.player\n		await sec(0.5)\n		for n in 3: await random_play(int(Time.get_ticks_usec()) + n)\n		print(\"RESULT  %d failed\" % fails); get_tree().quit(); return\n")
open(R+'/autotest.gd','wb').write((s.replace('\n','\r\n') if cr else s).encode())
