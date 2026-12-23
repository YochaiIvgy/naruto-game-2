# Universal Animation Library (Quaternius, CC0): his idle, turned into plain directions for each body part.
import numpy as np
exec(open("engine/standlook2.py").read().split("if __name__!=")[0].split("# the public domain idle")[1])
import json
T=clip('A_TPose',[0.0])[0]; N=50; F=clip('Idle_Loop',np.linspace(0,2.5,N,endpoint=False))
rot=lambda M:(lambda u,s,v:u@v)(*np.linalg.svd(M[:3,:3]))
MAPS={'hips':'DEF-hips','spine':'DEF-spine.001','mid':'DEF-spine.002','chest':'DEF-spine.003','neck':'DEF-neck','head':'DEF-head'}
LIMB={}
for s in 'RL':
    MAPS['clav'+s]='DEF-shoulder.'+s
    for k,(b,to) in {'arm':('upper_arm','forearm'),'fore':('forearm','hand'),'leg':('thigh','shin'),'shin':('shin','foot')}.items(): LIMB[k+s]=('DEF-%s.%s'%(b,s),'DEF-%s.%s'%(to,s))
def between(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def quat(M):
    w=np.sqrt(max(0,1+np.trace(M)))/2
    if w>1e-3: return [(M[2,1]-M[1,2])/4/w,(M[0,2]-M[2,0])/4/w,(M[1,0]-M[0,1])/4/w,w]
    i=np.argmax(np.diag(M));j=(i+1)%3;k=(i+2)%3;q=[0]*4;q[i]=np.sqrt(max(0,1+M[i,i]-M[j,j]-M[k,k]))/2;q[j]=(M[j,i]+M[i,j])/4/q[i];q[k]=(M[k,i]+M[i,k])/4/q[i];q[3]=(M[k,j]-M[j,k])/4/q[i];return q
down=np.array([0,-1,0.]); out=[]; last={}
print('T-pose hips turn',np.round(rot(T[nm.index('DEF-hips')])@rot(T[nm.index('DEF-hips')]).T,2)[0], 'arm dir',(T[nm.index('DEF-forearm.R'),:3,3]-T[nm.index('DEF-upper_arm.R'),:3,3]).round(2))
leg=np.linalg.norm(T[nm.index('DEF-thigh.R'),:3,3]-T[nm.index('DEF-shin.R'),:3,3])+np.linalg.norm(T[nm.index('DEF-shin.R'),:3,3]-T[nm.index('DEF-foot.R'),:3,3])
for f in F:
    d={k:rot(f[nm.index(b)])@rot(T[nm.index(b)]).T for k,b in MAPS.items()}
    for k,(b,to) in LIMB.items():
        fix=between(T[nm.index(to),:3,3]-T[nm.index(b),:3,3],down); d[k]=rot(f[nm.index(b)])@rot(T[nm.index(b)]).T@fix.T
        if k[:-1]=='fore': h='DEF-hand.'+k[-1]; d['hand'+k[-1]]=rot(f[nm.index(h)])@rot(T[nm.index(h)]).T@fix.T
    fr={}
    for s in 'RL':
        a=(f[nm.index('DEF-toe.'+s),:3,3]-f[nm.index('DEF-foot.'+s),:3,3]); t=(T[nm.index('DEF-toe.'+s),:3,3]-T[nm.index('DEF-foot.'+s),:3,3])
        y=np.arctan2(a[0],a[2])-np.arctan2(t[0],t[2]); d['foot'+s]=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]])
    for k,M in d.items():
        q=np.array(quat(M)); q=-q if k in last and q@last[k]<0 else q; last[k]=q; fr[k]=[round(float(x),5) for x in q]
    out.append(fr)
hips=[((f[nm.index('DEF-hips'),:3,3]-F.mean(0)[nm.index('DEF-hips'),:3,3])/leg).round(5).tolist() for f in F]
spot={s:((F.mean(0)[nm.index('DEF-foot.'+s),:3,3]-F.mean(0)[nm.index('DEF-hips'),:3,3])/leg).round(4).tolist() for s in 'RL'}
print('leg',leg,'spots',spot)
json.dump({'from':'Universal Animation Library by Quaternius, CC0 1.0, clip Idle_Loop','length':2.5,'frames':out,'hips':hips,'spot':spot},open('lanternfall/assets/idle.json','w'),separators=(',',':'))
