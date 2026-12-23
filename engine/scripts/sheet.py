import cv2,numpy as np,sys
o=sys.argv[1]; c=int(sys.argv[2]); t=[]
for n in sys.argv[3:]:
    im=cv2.resize(cv2.imread(f'test_shots/{n}.jpg'),(1000,562),interpolation=cv2.INTER_AREA); cv2.putText(im,n,(12,34),0,1,(255,255,255),3); t.append(im)
while len(t)%c: t.append(np.zeros_like(t[0]))
cv2.imwrite(o,np.vstack([np.hstack(t[i:i+c]) for i in range(0,len(t),c)]),[1,86])
