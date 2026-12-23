import sys
f=sys.argv[1]+'/hero.gd'; b=open(f,'rb').read()
for o,n in [(b'const GROUNDED := ["nut0", "run1", "lan0"]',b'const GROUNDED := ["nut0"]'),(b'rate = clampf(speed / RUN_PACE, 0.40, 2.5)',b'rate = clampf(speed / 8.0, 0.55, 1.6)')]:
    assert b.count(o)==1; b=b.replace(o,n)
import re
b,c=re.subn(rb'const RUN_PACE := 6.05 [^\r\n]*\r?\n',b'',b); assert c==1
open(f,'wb').write(b)
