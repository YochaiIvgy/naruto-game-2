# reads single files out of a zip on the web, without fetching all of it
import urllib.request,struct,zlib,sys
U=sys.argv[1]; want=sys.argv[2].split(','); out=sys.argv[3]
def rng(a,b):
    r=urllib.request.Request(U,headers={'Range':'bytes=%d-%d'%(a,b)}); x=urllib.request.urlopen(r,timeout=40); assert x.status==206,x.status; return x.read()
size=int(sys.argv[4]); tail=rng(size-65600,size-1); i=tail.rfind(b'PK\5\6'); n,cs,co=struct.unpack('<HII',tail[i+10:i+20])
if co==0xffffffff or n==0xffff:
    j=tail.rfind(b'PK\6\6'); n,_,cs,co=struct.unpack('<QQQQ',tail[j+24:j+56])
cd=rng(co,co+cs-1); p=0; L=[]
while p<len(cd) and cd[p:p+4]==b'PK\1\2':
    m,=struct.unpack('<H',cd[p+10:p+12]); c,u,a,b,d=struct.unpack('<IIHHH',cd[p+20:p+34]); o,=struct.unpack('<I',cd[p+42:p+46]); nm=cd[p+46:p+46+a].decode('utf8','replace'); ex=cd[p+46+a:p+46+a+b]
    q=0
    while q<len(ex):
        t,s=struct.unpack('<HH',ex[q:q+4]); e=ex[q+4:q+4+s]; q+=4+s
        if t==1:
            k=0
            if u==0xffffffff: u,=struct.unpack('<Q',e[k:k+8]); k+=8
            if c==0xffffffff: c,=struct.unpack('<Q',e[k:k+8]); k+=8
            if o==0xffffffff: o,=struct.unpack('<Q',e[k:k+8])
    L.append((nm,m,c,u,o)); p+=46+a+b+d
print(len(L),'files')
for nm,m,c,u,o in L:
    if any(w in nm for w in want):
        print(nm,c,u)
        if out!='-':
            h=rng(o,o+30+600); a,b=struct.unpack('<HH',h[26:30]); s=o+30+a+b; d=rng(s,s+c-1); d=zlib.decompress(d,-15) if m==8 else d; open(out+'/'+nm.split('/')[-1],'wb').write(d)
    elif not nm.lower().endswith('.bvh') and not nm.endswith('/'): print('  other:',nm,u)
