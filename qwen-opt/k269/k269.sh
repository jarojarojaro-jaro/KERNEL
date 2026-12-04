#!/usr/bin/env bash
# K-269: Maya prompt snapshots inside a long read (IK2_SNAP_EVERY) on production Maya (maya-atomic.json, exe bin-k269).
#   k269.sh longctx [EVERY]   speedbench longctx 8K..128K (cold and "cached": same document, another question)
#   k269.sh exact [EVERY]     64K document: (1) fresh server, doc+q2 -> md5_cold; (2) restart, doc+q1 then doc+q2 ->
#                             md5_snap, TTFT of the second; EVERY=0 = the same binary with snapshots off (control)
set -uo pipefail
D=$HOME/qwen-opt/k269; PORT=18796; EVERY=${2:-4096}; mkdir -p $D
BASE=${BASE:-$HOME/k134/maya-atomic.json}; EXE=${EXE:-$HOME/k134/bin-k269/maya-ik2}; TAG=${TAG:-}; TOPKA=${TOPKA:-inkling.sh}
CFG=$D/cfg$TAG-$EVERY.json
python3 - "$CFG" "$EVERY" "$BASE" "$EXE" <<'PY'
import json, sys
c = json.load(open(sys.argv[3]))
c["exe"] = sys.argv[4]
c["env"]["IK2_SNAP_EVERY"] = sys.argv[2]
c["log"] = sys.argv[1].replace(".json", ".log")
json.dump(c, open(sys.argv[1], "w"), indent=1)
PY
up() { ( cd ~; env GGML_HIP_PM4=0 MAYA_CFG=$CFG PORT=$PORT HOST=127.0.0.1 taskset -c 2-5 $HOME/qwen-opt/topki/xtx/$TOPKA ) > $D/srv-$1.log 2>&1 9>&- &
       SRV=$!; for _ in $(seq 300); do curl -sf -m2 127.0.0.1:$PORT/health >/dev/null && return 0; kill -0 $SRV 2>/dev/null || break; sleep 1; done
       echo "LOAD FAIL"; tail -5 $D/srv-$1.log; return 1; }
down() { [ -n "${SRV:-}" ] && kill -TERM $SRV 2>/dev/null; sleep 4; pkill -9 -f "serve/server.py --engine maya.*--port $PORT" 2>/dev/null
         pkill -9 -f "$EXE" 2>/dev/null; fuser -k -KILL $PORT/tcp >/dev/null 2>&1
         for _ in $(seq 30); do fuser $PORT/tcp >/dev/null 2>&1 || break; sleep 1; done; wait 2>/dev/null; SRV=; }
trap down EXIT; trap 'exit 1' TERM INT
q() { python3 - "$PORT" "$1" "$2" <<'PY'
import hashlib, json, sys, time, urllib.request
port, tag, qn = sys.argv[1], sys.argv[2], sys.argv[3]
txt = open("/home/jaro/qwen-opt/fa-d256/corpus.txt", encoding="utf-8").read()[:170000]
qq = {"1": "Podsumuj powyższy tekst w trzech zdaniach po polsku.", "2": "Wymień pięć liczb, które pojawiają się w tekście powyżej."}[qn]
b = {"messages": [{"role": "user", "content": txt + "\n\n" + qq}], "max_tokens": 64, "temperature": 0, "stream": False,
     "chat_template_kwargs": {"enable_thinking": False}}
r = urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", data=json.dumps(b).encode(), headers={"Content-Type": "application/json"})
t0 = time.time(); d = json.load(urllib.request.urlopen(r, timeout=900)); dt = time.time() - t0
c = d["choices"][0]["message"]; out = (c.get("reasoning_content") or "") + (c.get("content") or "")
u = d.get("usage") or {}
print(json.dumps({"tag": tag, "q": qn, "prompt_tokens": u.get("prompt_tokens"), "cached": (u.get("prompt_tokens_details") or {}).get("cached_tokens"),
                  "wall_s": round(dt, 2), "md5": hashlib.md5(out.encode()).hexdigest()[:8], "text": out[:80]}, ensure_ascii=False), flush=True)
PY
}
case $1 in
longctx)
  up longctx$TAG-$EVERY || exit 1
  cd $HOME/qwen-opt/k257/speedbench && taskset -c 2-5 timeout 820 python3 -m speedbench longctx --url http://127.0.0.1:$PORT \
     --out $D/maya-longctx$TAG-$EVERY.json 2>&1 | tail -10 ;;
exact)
  up exact1$TAG-$EVERY || exit 1; q cold 2; down
  up exact2$TAG-$EVERY || exit 1; q first 1; q second 2; grep -h "K-269" $D/srv-exact2$TAG-$EVERY.log $D/cfg-$EVERY.log 2>/dev/null | head -2 ;;
esac
