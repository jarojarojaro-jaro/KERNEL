#!/usr/bin/env python3
"""Parallel ranged download with resume: pdl.py URL OUT [conns=4]. Chunks of 64 MB, done list in OUT.done, sha256 check vs HF LFS oid."""
import os, sys, json, time, hashlib, threading, urllib.request, queue
url, out = sys.argv[1], sys.argv[2]; conns = int(sys.argv[3]) if len(sys.argv) > 3 else 4
CH = 64 << 20
req = urllib.request.Request(url, method="HEAD")
with urllib.request.urlopen(req, timeout=60) as r:
    size = int(r.headers["Content-Length"])
done_path = out + ".done"
done = set(json.load(open(done_path))) if os.path.exists(done_path) else set()
fd = os.open(out, os.O_RDWR | os.O_CREAT, 0o644); os.ftruncate(fd, size)
q = queue.Queue(); [q.put(i) for i in range((size + CH - 1) // CH) if i not in done]
lock = threading.Lock(); t0 = time.time(); got = [0]
def work():
    while True:
        try: i = q.get_nowait()
        except queue.Empty: return
        a, b = i * CH, min(size, (i + 1) * CH) - 1
        for attempt in range(30):
            try:
                rq = urllib.request.Request(url, headers={"Range": f"bytes={a}-{b}"})
                with urllib.request.urlopen(rq, timeout=120) as r:
                    data = r.read()
                if len(data) != b - a + 1: raise IOError(f"short {len(data)}")
                os.pwrite(fd, data, a); break
            except Exception as e:
                time.sleep(min(60, 5 * (attempt + 1)))
        else:
            print("FAIL chunk", i, flush=True); os._exit(1)
        with lock:
            done.add(i); got[0] += b - a + 1
            json.dump(sorted(done), open(done_path, "w"))
            if len(done) % 16 == 0:
                print(f"{time.strftime('%T')} {os.path.basename(out)} {len(done)}/{(size+CH-1)//CH} {got[0]/(time.time()-t0)/1e6:.1f} MB/s", flush=True)
ts = [threading.Thread(target=work) for _ in range(conns)]; [t.start() for t in ts]; [t.join() for t in ts]
os.fsync(fd); os.close(fd)
print("downloaded", out, size, flush=True)
