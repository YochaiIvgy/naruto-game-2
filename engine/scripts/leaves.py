# Paints the leaf atlas used by every tree, bush and vine. Original artwork, made here.
import cv2, numpy as np
rng=np.random.default_rng(7); S=1024; out=np.zeros((S*2,S*2,4),np.float32)
def leaf(im,p,a,l,w,shade,kind):
    n=14; t=np.linspace(0,1,n); prof=np.sin(np.pi*t**(0.75 if kind!='long' else 0.6))*w*(1-0.25*t)
    d=np.array([np.cos(a),np.sin(a)]); s=np.array([-d[1],d[0]]); mid=np.array([p+d*l*x+s*np.sin(x*2.2)*l*0.06 for x in t])
    L=mid+s*prof[:,None]; R=mid-s*prof[:,None]
    for poly,k in((np.vstack([L,mid[::-1]]),1.0),(np.vstack([R,mid[::-1]]),0.84)):
        c=float(np.clip(shade*k,0,1)); cv2.fillPoly(im,[np.int32(poly*8)],(c,c,c,1.0),cv2.LINE_AA,3)
    c=float(min(1,shade*1.16)); cv2.polylines(im,[np.int32(mid*8)],False,(c,c,c,1.0),2,cv2.LINE_AA,3)
def tile(kind):
    im=np.zeros((S,S,4),np.float32); c=np.array([S/2,S/2])
    if kind=='broad':
        for q in range(330):
            r=S*0.40*np.sqrt(rng.random())*(1-0.25*(q/330)); a=rng.random()*6.283; p=c+r*np.array([np.cos(a),np.sin(a)])
            leaf(im,p,a+rng.normal(0,0.7),rng.uniform(70,108),rng.uniform(19,28),0.50+0.45*(q/330)+rng.uniform(-.07,.07),'b')
    elif kind=='needle':
        for tw in range(17):
            a=tw/17*6.283+rng.normal(0,.12); L=S*rng.uniform(.33,.44); d=np.array([np.cos(a),np.sin(a)])
            sh=rng.uniform(.6,.9)
            for i in range(46):
                p=c+d*L*(i/46); sd=1 if i%2 else -1
                leaf(im,p,a+sd*rng.uniform(.45,.8),rng.uniform(44,66)*(1-.4*i/46),4.2,sh+rng.uniform(-.12,.1),'long')
            cv2.line(im,tuple(np.int32(c)),tuple(np.int32(c+d*L)),(.42,.42,.42,1),5,cv2.LINE_AA)
    elif kind=='long':
        for q in range(120):
            r=S*0.30*np.sqrt(rng.random()); a=rng.random()*6.283; p=c+r*np.array([np.cos(a),np.sin(a)])
            leaf(im,p,a+rng.normal(0,.5),rng.uniform(120,180),rng.uniform(11,16),.52+.42*q/120+rng.uniform(-.06,.06),'long')
    else:
        for q in range(44):
            r=S*0.40*np.sqrt(rng.random()); a=rng.random()*6.283; p=c+r*np.array([np.cos(a),np.sin(a)]); sh=.78+.2*rng.random()
            for k in range(5): leaf(im,p,a+k*6.283/5,rng.uniform(30,40),13,sh,'b')
            cv2.circle(im,tuple(np.int32(p)),7,(.62,.62,.62,1),-1,cv2.LINE_AA)
    al=im[...,3]; rgb=im[...,:3]; w=al[...,None]
    fill=np.zeros_like(rgb); ww=np.zeros_like(w)          # bleed colour outwards so edges never go dark
    for k in (9,33,129,401):
        b=cv2.GaussianBlur(rgb*w,(k,k),0); bw=cv2.GaussianBlur(al,(k,k),0)[...,None]; m=(ww<.02); fill=np.where(m,b/np.maximum(bw,1e-4),fill); ww=np.where(m,bw,ww)
    im[...,:3]=np.where(w>.5,rgb,np.clip(fill,0,1)); im[:6]=im[-6:]=0; im[:,:6]=im[:,-6:]=0
    return im
for k,n in enumerate(['broad','needle','long','flower']):
    y,x=k//2,k%2; out[y*S:(y+1)*S,x*S:(x+1)*S]=tile(n)
cv2.imwrite('lanternfall/assets/tex/leaves.png',np.uint8(np.clip(cv2.resize(out,(2048,2048),interpolation=cv2.INTER_AREA),0,1)*255))
o=cv2.resize(out,(1000,1000),interpolation=cv2.INTER_AREA); bg=np.full((1000,1000,3),(.75,.6,.5),np.float32); tint=np.array([.25,.62,.42],np.float32)
cv2.imwrite('test_shots/leaves.jpg',np.uint8(255*np.clip(o[...,:3]*tint*o[...,3:]+bg*(1-o[...,3:]),0,1)))
