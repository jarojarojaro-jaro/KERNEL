#!/usr/bin/env bash
# K-271: llama-swap test instance (127.0.0.1:18797, production config + slot-park/slot-resume on qwen3.8-27b):
# a 58k-token conversation on Qwen, a short request to inkling-2-mini (Qwen is unloaded: parked to disk), then the
# same document with another question on Qwen (resumed): TTFT and cached tokens of each step.  ARM=off: production
# config unchanged (the control: the third step reads the whole document again).
set -uo pipefail
ARM=${1:-on}; D=$HOME/qwen-opt/k271; PORT=18798; mkdir -p $D
CFG=$D/config-$ARM.yaml
python3 - "$CFG" "$ARM" <<'PY'
import sys
cfg, arm = sys.argv[1], sys.argv[2]
s = open("/home/jaro/qwen-opt/swap/config.yaml").read()
a = "    cmd: env PORT=${PORT} HOST=127.0.0.1 ${topki}/qwen-uncensored.sh\n"
assert a in s, "qwen cmd line not found"
if arm == "on":
    s = s.replace(a, "    cmd: env PORT=${PORT} HOST=127.0.0.1 /home/jaro/qwen-opt/tools/slot-resume.sh qwen3.8-27b ${topki}/qwen-uncensored.sh\n"
                     "    cmdStop: /home/jaro/qwen-opt/tools/slot-park.sh ${PORT} ${PID} qwen3.8-27b\n", 1)
s = s.replace("startPort: 18810", "startPort: 18830", 1)
open(cfg, "w").write(s)
PY
taskset -c 2-5 $HOME/qwen-opt/swap/llama-swap -config $CFG -listen 127.0.0.1:$PORT > $D/swap-$ARM.log 2>&1 9>&- &
SW=$!
stop() { kill -TERM $SW 2>/dev/null; for _ in $(seq 70); do kill -0 $SW 2>/dev/null || break; sleep 1; done; kill -9 $SW 2>/dev/null
         pkill -9 -f "llama-server.*--port 188[3-4][0-9]" 2>/dev/null; pkill -9 -f "serve/server.py --engine maya.*--port 188[3-4][0-9]" 2>/dev/null; wait 2>/dev/null; }
trap stop EXIT; trap 'exit 1' TERM INT
for _ in $(seq 60); do curl -sf -m2 127.0.0.1:$PORT/v1/models >/dev/null && break; sleep 1; done
python3 - $PORT $ARM <<'PY' | tee -a $D/res.txt
import hashlib, json, sys, time, urllib.request
port, arm = sys.argv[1], sys.argv[2]
doc = open("/home/jaro/qwen-opt/fa-d256/corpus.txt", encoding="utf-8").read()[:160000]
def ask(model, content, mx=48):
    b = {"model": model, "messages": [{"role": "user", "content": content}], "max_tokens": mx, "temperature": 0,
         "stream": True, "stream_options": {"include_usage": True}, "chat_template_kwargs": {"enable_thinking": False}}
    r = urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", data=json.dumps(b).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time(); ttft = None; txt = []; tim = {}
    with urllib.request.urlopen(r, timeout=1800) as f:
        for line in f:
            line = line.decode().strip()
            if not line.startswith("data:") or line.endswith("[DONE]"): continue
            d = json.loads(line[5:])
            if d.get("timings"): tim = d["timings"]
            for c in d.get("choices") or []:
                p = (c.get("delta") or {}).get("content") or (c.get("delta") or {}).get("reasoning_content") or ""
                if p:
                    ttft = ttft or time.time() - t0; txt.append(p)
    return {"ttft_s": round(ttft or 0, 2), "wall_s": round(time.time() - t0, 2), "cache_n": tim.get("cache_n"),
            "prompt_n": tim.get("prompt_n"), "md5": hashlib.md5("".join(txt).encode()).hexdigest()[:8]}
q1 = "\n\nPodsumuj powyższy tekst w trzech zdaniach po polsku."
q2 = "\n\nWymień pięć liczb, które pojawiają się w tekście powyżej."
print(json.dumps({"arm": arm, "step": "1 qwen doc+q1 (cold, incl. load)", **ask("qwen3.8-27b", doc + q1)}), flush=True)
print(json.dumps({"arm": arm, "step": "2 inkling short (Qwen unloaded)", **ask("inkling-2-mini", "Napisz jedno zdanie o morzu.", 32)}), flush=True)
print(json.dumps({"arm": arm, "step": "3 qwen doc+q2 (back, incl. load)", **ask("qwen3.8-27b", doc + q2)}), flush=True)
PY
grep -hE "slot-park|slot-resume" $D/swap-$ARM.log | tail -4
ls -la $HOME/qwen-opt/slots/ 2>/dev/null | tail -3
