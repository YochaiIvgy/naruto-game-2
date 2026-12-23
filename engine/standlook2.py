exec(open('engine/standlook.py').read().split("print('head y'")[0])
sheet(P,list(range(120,320,14)),S+'/walkin.png')
# the public domain idle
import json
G='engine/downloads/ual/AnimationLibrary_Godot_Standard'; g=json.load(open(G+'.gltf')); B=open(G+'.bin','rb').read(); C={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}
def rd(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; assert a['componentType']==5126; return np.frombuffer(B,np.float32,a['count']*C[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,C[a['type']]).astype(float)
nd=g['nodes']; pa={c:i for i,n in enumerate(nd) for c in n.get('children',[])}; nm=[n['name'] for n in nd]
def qm(q): x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def clip(name,times):
    a=[a for a in g['animations'] if a['name']==name][0]; tr={}
    for c in a['channels']:
        s=a['samplers'][c['sampler']]; tr[(c['target']['node'],c['target']['path'])]=(rd(s['input'])[:,0],rd(s['output']))
    out=[]
    for t in times:
        W={}
        def w(i):
            if i in W: return W[i]
            n=nd[i]; q=np.array(n.get('rotation',[0,0,0,1.]));p=np.array(n.get('translation',[0,0,0.]));s=np.array(n.get('scale',[1,1,1.]))
            if (i,'rotation') in tr:
                T,V=tr[(i,'rotation')];k=min(np.searchsorted(T,t),len(T)-1);k0=max(k-1,0);u=0 if T[k]==T[k0] else np.clip((t-T[k0])/(T[k]-T[k0]),0,1);b=V[k]*np.sign(V[k]@V[k0]);q=V[k0]*(1-u)+b*u;q/=np.linalg.norm(q)
            if (i,'translation') in tr:
                T,V=tr[(i,'translation')];p=np.array([np.interp(t,T,V[:,m]) for m in range(3)])
            M=np.eye(4);M[:3,:3]=qm(q)*s;M[:3,3]=p
            W[i]=w(pa[i])@M if i in pa else M; return W[i]
        out.append([w(i) for i in range(len(nd))])
    return np.array(out)
if __name__!='x':
    M=clip('Idle_Loop',np.linspace(0,2.5,12)); W=170;H=330
    I=np.full((H*2,W*12,3),245,np.uint8)
    for a in range(12):
        for v,x in enumerate((0,2)):
            for i in range(len(nd)):
                if i in pa and nm[i].startswith('DEF') and nm[pa[i]].startswith('DEF'):
                    A=M[a,pa[i],:3,3];Q=M[a,i,:3,3];sc=170;f=lambda q:(int(a*W+W/2-q[x]*sc*(1 if v==0 else 1)),int(H*(v+1)-10-q[1]*sc)); cv2.line(I,f(A),f(Q),(40,40,220) if nm[i].endswith('R') else (200,90,30) if nm[i].endswith('L') else (40,40,40),3,cv2.LINE_AA)
    cv2.imwrite(S+'/ual.png',I)
    for k in('DEF-hand.R','DEF-hand.L','DEF-hips','DEF-foot.R','DEF-foot.L','DEF-toe.R','DEF-head'): i=nm.index(k); print(k,M[0,i,:3,3].round(3),'moves',np.ptp(M[:,i,:3,3],axis=0).round(3))
