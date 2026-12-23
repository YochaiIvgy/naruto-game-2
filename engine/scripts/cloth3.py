import sys,shutil
R=sys.argv[1]; shutil.copy('clothmat.gdshader',R+'/../shaders/cloth.gdshader')
p=R+'/poses.gd'; s=open(p,encoding='utf8').read()
for o,n in [('* 0.990 # legs','* 0.9985 # legs'),('* 0.993\n','* 0.9995\n'),('0.003 * log(1.0 + exp(clampf(over / 0.003','0.001 * log(1.0 + exp(clampf(over / 0.001')]:
    assert s.count(o)==1,o; s=s.replace(o,n)
s=s.replace('(a + b) * 0.998)','(a + b) * 0.9995)')
open(p,'w',encoding='utf8',newline='\n').write(s)
