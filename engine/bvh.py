import numpy as np
def load(path):
    L=open(path).read().split('\n'); names=[];par=[];off=[];ch=[];st=[];i=0;end=False
    while not L[i].startswith('MOTION'):
        t=L[i].split()
        if t:
            if t[0] in('ROOT','JOINT'): names.append(t[1]);par.append(st[-1] if st else -1);cur=len(names)-1;end=False
            elif t[0]=='End': end=True;cur=-9
            elif t[0]=='{': st.append(cur)
            elif t[0]=='}': st.pop();end=False
            elif t[0]=='OFFSET' and not end: off.append([float(x) for x in t[1:]])
            elif t[0]=='CHANNELS': ch.append(t[2:])
        i+=1
    n=int(L[i+1].split()[1]); D=np.array([np.fromstring(x,sep=' ') for x in L[i+3:i+3+n]])
    R=np.zeros((n,len(names),3,3)); P=np.zeros((n,len(names),3)); off=np.array(off); k=0
    for j,c in enumerate(ch):
        M=np.tile(np.eye(3),(n,1,1)); p=np.tile(off[j],(n,1))
        for q in c:
            v=D[:,k];k+=1
            if q.endswith('position'): p[:,'XYZ'.index(q[0])]=v
            else:
                a=np.radians(v);co,s=np.cos(a),np.sin(a);r=np.tile(np.eye(3),(n,1,1));x,y={'X':(1,2),'Y':(2,0),'Z':(0,1)}[q[0]]
                r[:,x,x]=co;r[:,y,y]=co;r[:,x,y]=-s;r[:,y,x]=s;M=M@r
        if par[j]<0: R[:,j]=M;P[:,j]=p
        else: R[:,j]=R[:,par[j]]@M; P[:,j]=P[:,par[j]]+np.einsum('nij,nj->ni',R[:,par[j]],p)
    return names,par,off,R,P
