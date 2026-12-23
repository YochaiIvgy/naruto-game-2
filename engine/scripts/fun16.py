import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,'rb').read().decode()
o="over < 70: over += 1; await ticks(1) # over the edge first\n"; assert s.count(o)==1
s=s.replace(o,o+"		if over: await ticks(2)\n"); open(f,'wb').write(s.encode())
