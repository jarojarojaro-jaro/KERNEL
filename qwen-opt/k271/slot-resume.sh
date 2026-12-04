#!/usr/bin/env bash
# K-271: start a llama-server topka with --slot-save-path ~/qwen-opt/slots and, once it is healthy, load the slot that
# slot-park.sh left for <name> - when its meta matches this start (the same engine binary and mtime, model and ctx) and
# it is less than SLOT_RESUME_MAX_H hours old (default 24).  The file is removed after the restore (one use).
# usage (config.yaml): cmd: env PORT=${PORT} HOST=127.0.0.1 /home/jaro/qwen-opt/tools/slot-resume.sh <name> ${topki}/<topka>.sh
set -u
NAME=$1; shift; D=$HOME/qwen-opt/slots; MAXH=${SLOT_RESUME_MAX_H:-24}
mkdir -p "$D"
export EXTRA_ARGS="${EXTRA_ARGS:+$EXTRA_ARGS,}--slot-save-path,$D"
(
  for _ in $(seq 9000); do curl -sf -m 1 "127.0.0.1:$PORT/health" >/dev/null && break; sleep 0.1; done   # (0.1 s: the restore is queued before the request llama-swap forwards after its own health check)
  [ -s "$D/$NAME.bin" ] && [ -s "$D/$NAME.meta" ] || exit 0
  srv=$(pgrep -f "llama-server.*--port $PORT( |$)" | head -1)
  exe=$(readlink -f /proc/$srv/exe 2>/dev/null); args=$(tr '\0' ' ' < /proc/$srv/cmdline 2>/dev/null)
  model=$(echo "$args" | grep -oE -- '(-m|--model) [^ ]+' | head -1 | cut -d' ' -f2)
  ctx=$(echo "$args" | grep -oE -- '(-c|--ctx-size) [0-9]+' | head -1 | cut -d' ' -f2)
  ok=$(python3 - "$D/$NAME.meta" "$exe" "$(stat -c %Y "$exe" 2>/dev/null || echo 0)" "$model" "$ctx" "$MAXH" <<'PY'
import json, sys, time
m = json.load(open(sys.argv[1])); exe, mt, model, ctx, maxh = sys.argv[2:7]
print(int(m["exe"] == exe and str(m["exe_mtime"]) == mt and m["model"] == model and str(m["ctx"]) == ctx
          and time.time() - m["time"] < float(maxh) * 3600))
PY
)
  if [ "$ok" != 1 ]; then echo "slot-resume $NAME: meta does not match this start, not restored" >&2; rm -f "$D/$NAME.bin" "$D/$NAME.meta"; exit 0; fi
  t0=$(date +%s.%N)
  r=$(curl -s -m 300 -X POST "127.0.0.1:$PORT/slots/0?action=restore" -H 'Content-Type: application/json' -d "{\"filename\":\"$NAME.bin\"}")
  echo "slot-resume $NAME: $(echo "$r" | head -c 200) in $(echo "$(date +%s.%N) - $t0" | bc) s" >&2
  rm -f "$D/$NAME.bin" "$D/$NAME.meta"
) &
exec "$@"
