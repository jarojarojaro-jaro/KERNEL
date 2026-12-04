#!/usr/bin/env bash
# K-274 profile: rocprofv3 kernel trace of llama-server (Qwen4, upstream b12973) decoding one 300-token answer.
#   prof.sh LABEL [spec args...]   -> ~/qwen-opt/k274/prof-LABEL.txt (ms/step and launches/step by kernel)
set -uo pipefail
L=$1; shift; Q=$HOME/models/qwen4; BIN=${BIN_PROF:-$HOME/wt/llama-b12973/build-hip/bin}; out=/tmp/k274prof-$L; rm -rf $out; PORT=18796
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib
taskset -c 2-5 /opt/rocm/core-10.0/bin/rocprofv3 --kernel-trace --output-format csv -d $out -o run -- $BIN/llama-server --port $PORT --host 127.0.0.1 \
  -m $Q/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf --ple $Q/Qwen4-35B-A3B-engram-Q8_0.gguf_file -ot per_layer_token_embd=CPU \
  -ngl 999 -fa on -ctk q4_0 -ctv q4_0 -c 32768 -np 1 --jinja --no-webui "$@" > $out.log 2>&1 & SRV=$!
trap 'kill -TERM $SRV 2>/dev/null; sleep 5; kill -9 $SRV 2>/dev/null; pkill -9 -f -- "--port $PORT( |$)" 2>/dev/null' EXIT
for _ in $(seq 400); do curl -sf -m2 127.0.0.1:$PORT/health >/dev/null && break; kill -0 $SRV 2>/dev/null || break; sleep 1; done
curl -s 127.0.0.1:$PORT/v1/chat/completions -H 'Content-Type: application/json' -d '{"messages":[{"role":"user","content":"Napisz w Pythonie klasę LRUCache z metodami get i put (O(1)), z type hintami, docstringami i testami w pytest."}],"max_tokens":300,"temperature":0,"chat_template_kwargs":{"enable_thinking":false}}' > $out.json
kill -TERM $SRV; for _ in $(seq 60); do kill -0 $SRV 2>/dev/null || break; sleep 1; done; sleep 2
python3 - "$out" "$L" <<'P' | tee $HOME/qwen-opt/k274/prof-$L.txt
import csv, glob, json, sys, collections
out, label = sys.argv[1], sys.argv[2]
t = json.load(open(out + '.json'))['timings']
steps = t['predicted_n'] - t.get('draft_n_accepted', 0)
rows = list(csv.DictReader(open(glob.glob(out + '/**/*kernel_trace.csv', recursive=True)[0])))
rows.sort(key=lambda r: int(r['Start_Timestamp']))
# decode only: kernels after the end of the longest gap-free prefill burst = last 'predicted_ms' window
end = int(rows[-1]['End_Timestamp']); start = end - int(t['predicted_ms'] * 1e6)
c = collections.Counter(); n = collections.Counter(); busy = 0
for r in rows:
    s, e = int(r['Start_Timestamp']), int(r['End_Timestamp'])
    if s < start: continue
    k = r['Kernel_Name'].split('(')[0][:90]; c[k] += e - s; n[k] += 1; busy += e - s
print(f"# {label}: tokens {t['predicted_n']} steps {steps} t/s {t['predicted_per_second']:.1f} ms/step {t['predicted_ms']/steps:.3f} "
      f"GPU busy {busy/1e6/steps:.3f} ms/step ({100*busy/1e6/t['predicted_ms']:.0f}% of wall) accepted {t.get('draft_n_accepted',0)}/{t.get('draft_n',0)}")
for k, v in c.most_common(30):
    print(f"{v/1e6/steps:.4f} ms/step\t{n[k]/steps:.1f} launches/step\t{k}")
print(f"total launches/step {sum(n.values())/steps:.1f}")
P
