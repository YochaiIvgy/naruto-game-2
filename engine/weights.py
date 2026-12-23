import json,struct,sys,numpy as np,cv2
sys.stdout.reconfigure(encoding='utf8')
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); bin=b[20+n+8:]
T={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def rd(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); t=T[a['componentType']]; c=C[a['type']]; st=v.get('byteStride') or c*np.dtype(t).itemsize
    raw=np.frombuffer(bin,np.uint8,count=st*(a['count']-1)+c*np.dtype(t).itemsize,offset=o)
    return np.stack([np.frombuffer(raw[k*np.dtype(t).itemsize:].tobytes().ljust(st*a['count'],b'\0'),np.uint8).reshape(-1) if False else np.lib.stride_tricks.as_strided(raw[k*np.dtype(t).itemsize:],(a['count'],np.dtype(t).itemsize),(st,1)).copy().view(t)[:,0] for k in range(c)],1)
names=[g['nodes'][j]['name'] for j in g['skins'][0]['joints']]
ibm=rd(g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4)
tot={}
for m in g['meshes']:
    for p in m['primitives']:
        a=p['attributes']; P=rd(a['POSITION']); J=rd(a['JOINTS_0']); W=rd(a['WEIGHTS_0']).astype(float); W/=W.sum(1,keepdims=True)
        c0=rd(a['COLOR_0']); c1=rd(a['COLOR_1'])
        if 'body' in m['name'] or 'asi' in m['name'] or 'udeanml' in m['name'] or 'kami' in m['name']: print(m['name'],g['materials'][p['material']]['name'],'color0',c0.min(0),c0.max(0),'color1',c1.min(0),c1.max(0), len(np.unique(c0,axis=0)))
        for j in np.unique(J):
            w=np.where(J==j,W,0).sum(1); k=w>0.02
            if k.sum() and any(q in names[j] for q in ('wear','sleeve','hem','hair','udean','asian','arm bone','foot bone','calf','thigh','spine','pelvis','forearm','upperarm')): print('  %-22s %-24s n %4d meanw %.2f max %.2f  y %.2f..%.2f'%(m['name'][-10:],names[j],k.sum(),w[k].mean(),w.max(),P[k,1].min(),P[k,1].max()))
for i,im in enumerate(g['images']):
    v=g['bufferViews'][im['bufferView']]; d=np.frombuffer(bin,np.uint8,count=v['byteLength'],offset=v.get('byteOffset',0)); I=cv2.imdecode(d,-1); print(im['name'],I.shape); cv2.imwrite(sys.argv[2]+'/tex%d.png'%i,cv2.resize(I,(1024,1024)))
def par(i): return next((k for k,x in enumerate(g['nodes']) if i in x.get('children',[])),None)
for j,nm in enumerate(names):
    if any(q in nm for q in ('wear','sleeve','hem','udeanml','asianimel')):
        pi=par(g['skins'][0]['joints'][j]); M=np.linalg.inv(ibm[j].T); print(nm,'<-',g['nodes'][pi]['name'],'at',M[:3,3].round(3))
anims=[a['name'] for a in g['animations']]; print(len(anims)); 
for a in g['animations']:
    if a['name'] in ('2nrtrun1','2nrtnut0','2nrtjmp0','2nrtdsh0l'):
        idx={c['target']['node'] for c in a['channels'] if c['target']['path']=='rotation'}
        out=[]
        for c in a['channels']:
            nm=g['nodes'][c['target']['node']]['name']
            if c['target']['path']=='rotation' and any(q in nm for q in ('wear','sleeve','hem')):
                r=rd(a['samplers'][c['sampler']]['output']); out.append((nm.split()[-2]+' '+nm.split()[-1],round(float(np.degrees(2*np.arccos(np.clip(np.abs((r*r[0]).sum(1)),0,1))).max()),1)))
        print(a['name'],out)
