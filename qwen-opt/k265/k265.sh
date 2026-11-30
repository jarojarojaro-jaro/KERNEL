#!/usr/bin/env bash
# K-265: Nib v0.4.1 vs Maya, Inkling 2 Mini GSQ-RCO IQ3_S (the topka 1M file), prefill on XTX.
#   k265.sh build              CPU only: ~/wt/nib-041 at v0.4.1, cmake gfx1100, flock /tmp/kbuild.lock, nice 19, cores 6-15
#   k265.sh nibbench SP        GPU: nib bench -p 1024 -d 0,32768,65536,131072 --ubatch 1024 --kv-type q4_0 --sparse-pages SP
#   k265.sh nibfill N SP       GPU: nib serve -c 262848 (q4_0 KV) + fill_chat.py to N tokens (exact when SP=0)
#   k265.sh mayafill N         GPU: production inkling-1m.sh (Maya bin-k203p) + the same fill_chat.py
# SP=0: dense, exact global attention at every depth (our rule); SP=224: Nib's default, Quest sparse prefill past 64K.
set -uo pipefail
D=$HOME/qwen-opt/k265; mkdir -p $D/logs; PORT=18796
M=$(python3 -c "import json;a=json.load(open('$HOME/k134/maya-iq3s-1m.json'))['args'];print(a[a.index('--model')+1])")
NIB=$HOME/wt/nib-041/build/nib
case $1 in
build)
  cd ~/wt/nib-unc && git fetch -q https://github.com/Chromadera/nib v0.4.1 && { [ -d ~/wt/nib-041 ] || git worktree add -q ~/wt/nib-041 FETCH_HEAD; }
  cd ~/wt/nib-041 && git log --oneline -1 | cat
  flock -w 3600 /tmp/kbuild.lock nice -n 19 taskset -c 6-15 bash -c \
    'cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DGPU_TARGETS=gfx1100 -DAMDGPU_TARGETS=gfx1100 > /tmp/k265-cmake.log 2>&1 && cmake --build build -j6 > /tmp/k265-build.log 2>&1'
  echo BUILD_RC=$?; tail -3 /tmp/k265-build.log ;;
nibbench)
  cd $(dirname $M) && GGML_HIP_PM4=0 HIP_VISIBLE_DEVICES=0 taskset -c 2-5 timeout 800 $NIB bench -m $M -p 1024 -n 32 \
    -d 0,32768,65536,131072 --ubatch 1024 --kv-type q4_0 --sparse-pages $2 2>&1 | tee $D/logs/nibbench-sp$2.log | tail -12 ;;
nibfill)
  ~/qwen-opt/k236/srv.sh nib-iq3s-sp$3-$2 $PORT fill:$2 -- env GGML_HIP_PM4=0 HIP_VISIBLE_DEVICES=0 $NIB serve -m $M \
    --host 127.0.0.1 --port $PORT --slots 1 -c 262848 --kv-type q4_0 --ubatch 1024 --sparse-pages $3 --no-vision ;;
mayafill)
  ~/qwen-opt/k236/srv.sh maya-iq3s-$2 $PORT fill:$2 -- env GGML_HIP_PM4=0 PORT=$PORT HOST=127.0.0.1 $HOME/qwen-opt/topki/xtx/inkling-1m.sh ;;
esac
