#!/usr/bin/env bash
# K-274: where does the host spend the MTP2 step? rocprofv3 --hip-runtime-trace + --kernel-trace, BEST switches, 300 tokens.
set -uo pipefail
Q=$HOME/models/qwen4; BIN=$HOME/wt/gem-qwen4/build-hip/bin; out=/tmp/k274api; rm -rf $out; PORT=18796
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib LLAMA_QWEN4_PLE_HOST_GATHER=1 GGML_HIP_FUSE_HC_POST=1 GGML_HIP_FA_VEC_MASK_SKIP=1 GGML_HIP_Q8_1_CACHE=1 GGML_HIP_FUSE_QWEN4_OPS=1 GGML_HIP_ASYNC_HOST_INPUT=1
taskset -c 2-5 /opt/rocm/core-10.0/bin/rocprofv3 --hip-runtime-trace --kernel-trace --output-format csv -d $out -o run -- $BIN/llama-server --port $PORT --host 127.0.0.1 \
  -m $Q/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf --ple $Q/Qwen4-35B-A3B-engram-Q8_0.gguf_file -ot per_layer_token_embd=CPU \
  -ngl 999 -fa on -ctk q4_0 -ctv q4_0 -c 32768 -np 1 --jinja --no-webui --spec-type draft-mtp --spec-draft-n-max 2 > $out.log 2>&1 & SRV=$!
trap "kill -TERM $SRV 2>/dev/null; sleep 5; kill -9 $SRV 2>/dev/null" EXIT
for _ in $(seq 400); do curl -sf -m2 127.0.0.1:$PORT/health >/dev/null && break; sleep 1; done
curl -s 127.0.0.1:$PORT/v1/chat/completions -H "Content-Type: application/json" -d "{\"messages\":[{\"role\":\"user\",\"content\":\"Napisz w Pythonie klasę LRUCache z metodami get i put (O(1)), z type hintami, docstringami i testami w pytest.\"}],\"max_tokens\":300,\"temperature\":0,\"chat_template_kwargs\":{\"enable_thinking\":false}}" > $out.json
kill -TERM $SRV; for _ in $(seq 60); do kill -0 $SRV 2>/dev/null || break; sleep 1; done; sleep 2
python3 - $out <<"P" | tee ~/qwen-opt/k274/apiprof.txt
import csv, glob, json, sys, collections
out = sys.argv[1]; t = json.load(open(out + ".json"))["timings"]; steps = t["predicted_n"] - t.get("draft_n_accepted", 0)
kr = list(csv.DictReader(open(glob.glob(out + "/**/*kernel_trace.csv", recursive=True)[0])))
end = max(int(r["End_Timestamp"]) for r in kr); start = end - int(t["predicted_ms"] * 1e6)
busy = sum(int(r["End_Timestamp"]) - int(r["Start_Timestamp"]) for r in kr if int(r["Start_Timestamp"]) >= start)
api = list(csv.DictReader(open(glob.glob(out + "/**/*hip_api_trace.csv", recursive=True)[0])))
by = collections.Counter(); n = collections.Counter(); tid_busy = collections.Counter()
for r in api:
    s, e = int(r["Start_Timestamp"]), int(r["End_Timestamp"])
    if s < start or s > end: continue
    by[r["Function"]] += e - s; n[r["Function"]] += 1; tid_busy[r.get("Thread_Id", "?")] += e - s
wall = t["predicted_ms"] / steps
print(f"# MTP2 BEST pod hip-trace: {t[predicted_per_second]:.1f} t/s, krok {wall:.2f} ms, GPU zajete {busy/1e6/steps:.2f} ms/krok, akceptacja {t.get(draft_n_accepted)}/{t.get(draft_n)}")
print(f"# suma czasu w HIP API na krok: {sum(by.values())/1e6/steps:.2f} ms (watki: {dict((k, round(v/1e6/steps,2)) for k,v in tid_busy.most_common(4))})")
for f, v in by.most_common(20):
    print(f"{v/1e6/steps:8.3f} ms/krok  {n[f]/steps:7.1f} wywolan/krok  {f}")
P
