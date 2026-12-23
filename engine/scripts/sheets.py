import cv2, sys, numpy as np
src, out, start, end, n, cols, w = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6]), int(sys.argv[7])
cap = cv2.VideoCapture(src)
fps = cap.get(cv2.CAP_PROP_FPS); dur = cap.get(cv2.CAP_PROP_FRAME_COUNT) / fps
print(f"{dur:.1f}s {fps:.1f}fps {int(cap.get(3))}x{int(cap.get(4))}")
if end <= 0: end = dur - 0.5
tiles = []
for i in range(n):
    t = start + (end - start) * i / max(1, n - 1)
    cap.set(cv2.CAP_PROP_POS_MSEC, t * 1000)
    ok, f = cap.read()
    if not ok: continue
    f = cv2.resize(f, (w, int(w * f.shape[0] / f.shape[1])))
    cv2.putText(f, f"{t:.1f}s", (6, 20), 0, 0.6, (0, 0, 0), 4); cv2.putText(f, f"{t:.1f}s", (6, 20), 0, 0.6, (255, 255, 255), 1)
    tiles.append(f)
while len(tiles) % cols: tiles.append(np.zeros_like(tiles[0]))
cv2.imwrite(out, np.vstack([np.hstack(tiles[i:i + cols]) for i in range(0, len(tiles), cols)]), [1, 82])
