import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("			for dip: float in [0.0, -0.35, -0.8]:","			for dip: float in [0.0, -0.35, -0.8, -1.7]:"),
("mid + d * 9.0)","mid + d * 14.0)"),
("minf(9.5 / whole, 0.5)), 8.0): # treetops","minf(9.5 / whole, 0.5)), 11.0): # treetops"),
("absf(off) < 8.0 and from","absf(off) < 10.0 and from"),
("		if longer > 1.38 or","		if longer > 1.50 or"),
])
ed('chaintest.gd',[
("		if not args.has(\"--town\"): await zigzags","		if args.has(\"--off\"): await hop_offs(g); done(); return\n		if not args.has(\"--town\"): await zigzags"),
("		if args.has(\"--town\"): await zigzags","		if args.has(\"--town\"): await zigzags"),
("	await zips(\"Q to Q, forest\"","	if not OS.get_cmdline_user_args().has(\"--keys\"): return\n	await zips(\"Q to Q, forest\""),
("	await run(\"forest west\"","	if OS.get_cmdline_user_args().has(\"--keys\"): await part_keys(w, g); return\n	await run(\"forest west\"") ,
])
s=open(R+'/chaintest.gd','rb').read().decode()
s=s.replace("	if not OS.get_cmdline_user_args().has(\"--keys\"): return\n	await zips(\"Q to Q, forest\"","\n\nfunc part_keys(w: World, g: Callable) -> void:\n	await zips(\"Q to Q, forest\"")
s=s.replace("		if args.has(\"--town\"): if args","		if args")
import re
s=re.sub(r'		if args\.has\("--off"\): await hop_offs\(g\); done\(\); return\n(?=		if args\.has\("--town"\))','',s)
open(R+'/chaintest.gd','wb').write(s.encode())
