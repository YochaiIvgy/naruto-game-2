import sys; sys.path.insert(0,'engine')
from bvh import load
import numpy as np,cv2
S=sys.argv[1]
N,par,off,R,P=load('engine/downloads/100style/Neutral_ID.bvh'); print(N); print(off.round(2).tolist())
ix={n:i for i,n in enumerate(N)}
def sheet(P,frames,fn,views=((0,1,1),(2,1,1))):
    W=170;H=330; I=np.full((H*len(views),W*len(frames),3),245,np.uint8)
    for a,f in enumerate(frames):
        p=P[f]-[P[f,0,0],0,P[f,0,2]]; fwd=R0(f)
        q=p@fwd.T
        for v,(x,y,s) in enumerate(views):
            sc=H*0.9/175
            for j in range(len(N)):
                if par[j]<0: continue
                A,B=q[par[j]],q[j]; col=(40,40,220) if N[j].startswith('Right') else (200,90,30) if N[j].startswith('Left') else (40,40,40)
                cv2.line(I,(int(a*W+W/2-A[x]*sc),int(H*(v+1)-10-A[1]*sc)),(int(a*W+W/2-B[x]*sc),int(H*(v+1)-10-B[1]*sc)),col,3,cv2.LINE_AA)
            cv2.putText(I,str(f),(a*W+4,H*v+14),0,.45,(0,0,0),1)
    cv2.imwrite(fn,I)
def R0(f):
    d=P[f,ix['RightHip']]-P[f,ix['LeftHip']]; d[1]=0; d/=np.linalg.norm(d); z=np.cross(d,[0,1,0]); return np.stack([-d,[0,1,0],-z]) if False else np.stack([-d,[0,1,0],np.cross(-d,[0,1,0])])
print('head y',P[800,ix['Head'],1],'toe z rel ankle',(R0(800)@(P[800,ix['RightToe']]-P[800,ix['RightAnkle']])).round(1))
sheet(P,list(range(655,1555,75)),S+'/id.png')
sp=lambda n:np.r_[0,np.linalg.norm(np.diff(P[:,ix[n]],axis=0),axis=1)*60]
print('id ankle speeds cm/s, every 75:',[(f,round(max(sp('RightAnkle')[f:f+75].max(),sp('LeftAnkle')[f:f+75].max()),1)) for f in range(0,2100,75)])
print('hands move',np.ptp(P[655:1555,ix['RightWrist']]-P[655:1555,0],axis=0).round(1),'hips',np.ptp(P[655:1555,0],axis=0).round(1))
N,par,off,R,P=load('engine/downloads/100style/Neutral_TR1.bvh')
v=np.r_[0,np.linalg.norm(np.diff(P[:,0][:,[0,2]],axis=0),axis=1)*60]; v=np.convolve(v,np.ones(15)/15,'same')
seg=[];on=False
for f in range(300,6800):
    if v[f]<9 and not on: on=True;a=f
    if v[f]>=14 and on: on=False;seg.append((a,f,round(v[max(a-60,0):a].max())))
print('stops (start,end,speed before):',seg)
stops=[s for s in seg if s[1]-s[0]>40][:6]
for k,s in enumerate(stops): sheet(P,list(range(s[0]-60,s[0]+72,11)),S+'/stop%d.png'%k)
