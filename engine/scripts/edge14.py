import sys
f=sys.argv[1]+'/player.gd'; s=open(f,newline='',encoding='utf8').read()
for a,n in [("if state == S.AIR else 5.0 #","if state == S.AIR else 2.8 #"),("d < (3.0 if held else near)","d < (2.6 if held else near)")]:
    assert s.count(a)==1,a; s=s.replace(a,n)
open(f,'w',newline='',encoding='utf8').write(s)
