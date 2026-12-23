import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read()
for a,n in [(b"_marks[16] / 95.0)",b"_marks[16] / 90.0)"),(b"_marks[16] / 78.0)",b"_marks[16] / 74.0)")]:
    assert b.count(a)==1,a; b=b.replace(a,n)
open(f,'wb').write(b)
