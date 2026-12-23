import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('fx.gd',[
('	ember(p + a * randf_range(0.07, 0.15) + up * 0.02, up * randf_range(0.35, 0.9) + a * 0.15, randf_range(0.022, 0.042), randf_range(0.30, 0.55), CHAKRA)\n	if pulse: ring(p + up * 0.03, 0.42,',
 '	for i in 2: ember(p + a.rotated(up, i * 2.4) * randf_range(0.06, 0.16) + up * 0.06, up * randf_range(0.35, 1.0) + a * 0.15, randf_range(0.026, 0.052), randf_range(0.30, 0.55), CHAKRA)\n	if pulse: ring(p + up * 0.07, 0.42,'),
])
