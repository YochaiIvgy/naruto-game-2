import cv2, sys, numpy as np
src, out = sys.argv[1], sys.argv[2]
cap = cv2.VideoCapture(src); t = []
for s in sys.argv[3:]:
    cap.set(cv2.CAP_PROP_POS_MSEC, float(s) * 1000); ok, f = cap.read()
    if ok: t.append(cv2.resize(f, (960, 534)))
if len(t) % 2: t.append(np.zeros_like(t[0]))
cv2.imwrite(out, np.vstack([np.hstack(t[i:i+2]) for i in range(0, len(t), 2)]), [1, 85])
