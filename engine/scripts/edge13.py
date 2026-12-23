import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,newline='',encoding='utf8').read()
def rep(a,n):
    global s
    if s.count(a)!=1: a=a.replace('\n','\r\n'); n=n.replace('\n','\r\n')
    assert s.count(a)==1,a; s=s.replace(a,n)
rep("			var q: Array = all[rng.randi() % all.size()]\n			var far","			if all.is_empty(): break\n			var q: Array = all.pop_at(rng.randi() % all.size()) # every place once\n			if whole < 14: all.append(q) # too few for that\n			var far")
rep("		var seen := 0; var got := 0; var miss := []\n		for n in 60:","		var seen := 0; var got := 0; var miss := []; var whole := all.size()\n		for n in 60:")
rep("got >= seen * 0.8 and all.size() > old","got >= seen * 0.8 and whole > old")
rep("% [all.size() + old, old, seen","% [whole + old, old, seen")
rep('print("   ignored in "','print("   around: ", (main.world.perches_near(p.global_position, 38.0) + p.edges.near(p.global_position, 38.0)).filter(func(q: Array) -> bool: return p._score(q) < 9.0).map(func(q: Array) -> Array: return [q[0].snapped(Vector3.ONE * 0.1), q[1], q[3], snappedf(p._score(q), 0.01), p._can_hop(q, p.global_position + Vector3.UP)]).slice(0, 14), " look ", p._look(), " normal ", p._stood); print("   ignored in "')
open(f,'w',newline='',encoding='utf8').write(s)
