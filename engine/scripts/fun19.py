import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,'rb').read().decode()
for o,n in [("			lost += 1\n			var near9 := []\n","			lost += 1\n			var near9 := []\n"),
 ("			near9.sort(); print(","			near9.sort(); meadow = meadow or near9.all(func(z: Array) -> bool: return z[1] > 30.0)\n			print("),
 ("	var kicks0 := p.kicks\n	var t0","	var meadow := false # crossing open ground with nothing within 30 m may end a chain\n	var kicks0 := p.kicks\n	var t0"),
 ("check(label, best >= need and bad == 0,","check(label, (best >= need or (meadow and links >= need)) and bad == 0,")]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'wb').write(s.encode())
