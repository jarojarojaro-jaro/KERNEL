#!/usr/bin/env bash
# K-271: llama-swap `cmdStop` for a llama-server model - park its slot 0 (the last conversation's KV, MTP draft and GDN
# state) on disk, then stop the server's process group as llama-swap would (SIGTERM, SIGKILL after 50 s).
# usage (config.yaml): cmdStop: /home/jaro/qwen-opt/tools/slot-park.sh ${PORT} ${PID} <name>
# The file goes to ~/qwen-opt/slots/<name>.bin with <name>.meta (engine binary, model, ctx, time, tokens); slot-resume.sh
# loads it only when the meta matches the next start.  Only conversations of at least MIN_TOK tokens are parked.
set -u
PORT=$1; PID=$2; NAME=$3; D=$HOME/qwen-opt/slots; MIN_TOK=${SLOT_PARK_MIN:-4096}
mkdir -p "$D"
stop() { kill -TERM -- "-$PID" 2>/dev/null || kill -TERM "$PID" 2>/dev/null
         for _ in $(seq 50); do kill -0 "$PID" 2>/dev/null || exit 0; sleep 1; done
         kill -KILL -- "-$PID" 2>/dev/null; kill -KILL "$PID" 2>/dev/null; exit 0; }
n=$(curl -s -m 3 "127.0.0.1:$PORT/slots" | python3 -c "import json,sys
try:
    v = [s.get('n_past', s.get('n_tokens')) for s in json.load(sys.stdin)]
    v = [x for x in v if isinstance(x, int)]
    print(max(v) if v else -1)   # (-1: this build's /slots does not say the slot's length)
except Exception: print(-1)")
srv=$(pgrep -P "$PID" -f llama-server | head -1); [ -z "$srv" ] && srv=$(pgrep -f "llama-server.*--port $PORT( |$)" | head -1)
exe=$(readlink -f /proc/$srv/exe 2>/dev/null)
args=$(tr '\0' ' ' < /proc/$srv/cmdline 2>/dev/null)
model=$(echo "$args" | grep -oE -- '(-m|--model) [^ ]+' | head -1 | cut -d' ' -f2)
ctx=$(echo "$args" | grep -oE -- '(-c|--ctx-size) [0-9]+' | head -1 | cut -d' ' -f2)
# n -1: this build's /slots does not say the slot's length; park anyway (the save reports n_saved)
if [ "$n" -ge 0 ] && [ "$n" -lt "$MIN_TOK" ]; then echo "slot-park $NAME: $n tokens, not parked"; stop; fi
t0=$(date +%s.%N)
r=$(curl -s -m 120 -X POST "127.0.0.1:$PORT/slots/0?action=save" -H 'Content-Type: application/json' \
    -d "{\"filename\":\"$NAME.bin.tmp\"}")
saved=$(echo "$r" | python3 -c "import json,sys
try: print(json.load(sys.stdin).get('n_saved', 0))
except Exception: print(0)")
if [ "${saved:-0}" -ge "$MIN_TOK" ] && [ -s "$D/$NAME.bin.tmp" ]; then
  sync -f "$D/$NAME.bin.tmp" 2>/dev/null
  mv -f "$D/$NAME.bin.tmp" "$D/$NAME.bin"
  printf '{"exe": "%s", "exe_mtime": %s, "model": "%s", "ctx": "%s", "time": %s, "n_saved": %s}\n' "$exe" \
    "$(stat -c %Y "$exe" 2>/dev/null || echo 0)" "$model" "$ctx" "$(date +%s)" "$saved" > "$D/$NAME.meta"
  echo "slot-park $NAME: $saved tokens in $(echo "$(date +%s.%N) - $t0" | bc) s"
else
  rm -f "$D/$NAME.bin.tmp"; echo "slot-park $NAME: nothing parked ($r)"
fi
stop
