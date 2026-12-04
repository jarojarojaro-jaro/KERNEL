#!/usr/bin/env bash
# why do HIP graphs not cover the step? one short MTP2 generation with GGML_CUDA_GRAPH_DEBUG=1 -v, count the reasons
Q=$HOME/models/qwen4; BIN=$HOME/wt/gem-qwen4/build-hip/bin; PORT=18796; L=/tmp/k274-gdbg.log
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib GGML_CUDA_GRAPH_DEBUG=1
taskset -c 2-5 $BIN/llama-server -m $Q/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf --ple $Q/Qwen4-35B-A3B-engram-Q8_0.gguf_file -ot per_layer_token_embd=CPU \
  -ngl 999 -fa on -ctk q4_0 -ctv q4_0 -c 32768 -np 1 --jinja --no-webui -v --spec-type draft-mtp --spec-draft-n-max 2 --host 127.0.0.1 --port $PORT > $L 2>&1 & S=$!
trap "kill -TERM $S; sleep 4; kill -9 $S 2>/dev/null" EXIT
for _ in $(seq 300); do curl -sf -m2 127.0.0.1:$PORT/health >/dev/null && break; sleep 1; done
curl -s 127.0.0.1:$PORT/v1/chat/completions -H "Content-Type: application/json" -d "{\"messages\":[{\"role\":\"user\",\"content\":\"Napisz funkcje sortujaca w C.\"}],\"max_tokens\":64,\"temperature\":0,\"chat_template_kwargs\":{\"enable_thinking\":false}}" > /dev/null
grep -iE "graph" $L | grep -viE "graphs reused|graph reallocs|graph_reserve" | sed -E "s/^[0-9.]+ [A-Z] //; s/[0-9]+/N/g" | sort | uniq -c | sort -rn | head -25
grep -ciE "n_splits|splits" $L; grep -iE "graph splits|n_splits" $L | head -5
