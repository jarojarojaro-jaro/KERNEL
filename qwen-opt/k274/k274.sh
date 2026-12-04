#!/usr/bin/env bash
# K-274: Qwen4-35B-A3B on the XTX with upstream llama.cpp b12973 (UD-IQ4_XS on the card, n-gram table Q8_0 in RAM).
#   k274.sh ops                      test-backend-ops of the ops the qwen4exp graph uses (ROCm0 vs CPU)
#   (env BIN=<build bin dir> TAG=<log tag> picks another engine, e.g. the Gemini branch ~/wt/gem-qwen4/build-hip/bin)
#   k274.sh arm LABEL CTX ACTIONS    server arm through k236/srv.sh (load, VRAM peak, wall/fill:N); LABEL picks spec:
#                                    base | mtp1 | mtp2 | mtp3 | dfl2-N (DFlash2 draft, N tokens) ; ACTIONS e.g. wall,fill:250000
# Test port 18796, cores 2-5; never :8080. Upstream build: no PM4 path, GGML_HIP_PM4 does not apply.
set -uo pipefail
Q=$HOME/models/qwen4; BIN=${BIN:-$HOME/wt/llama-b12973/build-hip/bin}; TAG=${TAG:-}
W=$Q/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf; T=$Q/Qwen4-35B-A3B-engram-Q8_0.gguf_file; DF=$Q/Qwen4-35B-A3B-DFlash2-BF16.gguf
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
mode=$1; shift
case $mode in
ops)
    for op in GATED_DELTA_NET SSM_CONV FLASH_ATTN_EXT MUL_MAT_ID GET_ROWS SET_ROWS TOP_K ARGSORT SOFT_MAX RMS_NORM FILL CLAMP SIGMOID CUMSUM; do
        r=$(timeout 300 $BIN/test-backend-ops -b ROCm0 -o $op 2>&1 | grep -E "tests passed|FAIL|not supported" | sort | uniq -c | head -4 | tr "\n" " ")
        echo "$op: $r"
    done ;;
fit)
    # largest context that loads (KV q4_0): writes it to cmax for the arms (CTX=auto)
    for C in ${FIT_LIST:-1048576 917504 786432 655360 524288 393216 262144}; do
        o=$($0 arm base $C "" 2>&1); echo "$o" | tail -3   # (no grep -q in a pipe: pipefail + SIGPIPE made every try "fail")
        if [[ $o == *": loaded,"* ]]; then echo $C > $HOME/qwen-opt/k274/cmax; echo "FIT $C"; exit 0; fi
    done; echo "FIT none"; exit 1 ;;
arm)
    L=$1; CTX=$2; ACT=$3
    if [ "$CTX" = auto ]; then
        # largest context that loads WITH this arm's drafter: from cmax (no-spec fit) down in 32k steps
        C=$(cat $HOME/qwen-opt/k274/cmax)
        while [ $C -ge 131072 ]; do
            o=$(env -u FIT_LIST $0 arm $L $C "$ACT" 2>&1); echo "$o"
            [[ $o == *"LOAD FAIL"* || $o == *"Aborted"* || $o == *"out of memory"* ]] || exit 0   # (OOM after load = too big too)
            C=$((C - 32768))
        done; exit 1
    fi
    spec=()
    case $L in
        base*) ;;
        mtp*) spec=(--spec-type draft-mtp --spec-draft-n-max ${L#mtp}) ;;
        dfl2-*) spec=(-md $DF --spec-type draft-dflash2 --spec-draft-n-max ${L#dfl2-}) ;;
    esac
    exec $HOME/qwen-opt/k236/srv.sh k274$TAG-$L-$CTX 18796 "$ACT" -- taskset -c 2-5 $BIN/llama-server -m $W --ple $T \
        -ot per_layer_token_embd=CPU -ngl 999 -fa on -ctk q4_0 -ctv q4_0 -c $CTX -np 1 --jinja ${UB:+-ub $UB} \
        --host 127.0.0.1 --port 18796 "${spec[@]}" ;;
esac
