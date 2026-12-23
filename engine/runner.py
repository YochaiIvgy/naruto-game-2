# runner.py <seconds> <exe> <args...>: runs the game and reports how it really ended.
import subprocess, sys, time
t=time.time(); p=subprocess.Popen(sys.argv[2:],stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
import threading
late=[]
def stop():
    late.append(1); subprocess.run(["taskkill","/T","/F","/PID",str(p.pid)],capture_output=True) if sys.platform=="win32" else p.kill()
k=threading.Timer(float(sys.argv[1]),stop); k.start()
for l in p.stdout:
    sys.stdout.buffer.write(l); sys.stdout.buffer.flush()
c=p.wait(); k.cancel()
if late: print("ENDED BADLY, ran out of time after %.0f s"%(time.time()-t))
elif c: print("ENDED BADLY, exit code 0x%08X after %.1f s"%(c&0xffffffff,time.time()-t))
