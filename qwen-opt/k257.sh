#!/usr/bin/env bash
# K-257: speedbench e95a638 on production Maya (topki/xtx/inkling.sh = maya-atomic.json, bin-gem4) on :18796.
# usage: k257.sh full|longctx
set -uo pipefail
D=$HOME/qwen-opt/k257; PORT=18796; cd $D/speedbench
( cd ~; env GGML_HIP_PM4=0 PORT=$PORT HOST=127.0.0.1 taskset -c 2-5 $HOME/qwen-opt/topki/xtx/inkling.sh ) > $D/srv-$1.log 2>&1 9>&- & SRV=$!
stop() { kill -TERM $SRV 2>/dev/null; sleep 5; pkill -9 -f "serve/server.py --engine maya.*--port $PORT" 2>/dev/null
         fuser -k -KILL $PORT/tcp >/dev/null 2>&1; wait 2>/dev/null; }
trap stop EXIT; trap 'exit 1' TERM INT
for _ in $(seq 300); do curl -sf -m2 127.0.0.1:$PORT/health >/dev/null && break; kill -0 $SRV 2>/dev/null || break; sleep 1; done
curl -sf -m2 127.0.0.1:$PORT/health >/dev/null || { echo LOAD FAIL; tail -5 $D/srv-$1.log; exit 1; }
case $1 in
  full) taskset -c 2-5 timeout 780 python3 -m speedbench run --url http://127.0.0.1:$PORT --label maya-prod --mode full \
          --quality-guard --out $D/maya-full.json 2>&1 | tail -30 ;;
  longctx) taskset -c 2-5 timeout 820 python3 -m speedbench longctx --url http://127.0.0.1:$PORT --out $D/maya-longctx.json 2>&1 | tail -30 ;;
esac
