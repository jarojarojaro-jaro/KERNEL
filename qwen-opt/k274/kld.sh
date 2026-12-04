#!/usr/bin/env bash
# K-274 KLD gate for a switch that changes bits: llama-perplexity, one 16384-token chunk of corpus.txt (sparse FA needs >= 4096 KV cells),
#   kld.sh base            -> saves base logits (switches off)       kld.sh arm "ENV=1 ..." TAG -> KLD vs base
set -uo pipefail
Q=$HOME/models/qwen4; BIN=$HOME/wt/gem-qwen4/build-hip/bin; D=$HOME/qwen-opt/k274/kld; mkdir -p $D
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib
[ -f $D/corpus.txt ] || head -c 150000 $HOME/qwen-opt/fa-d256/corpus.txt > $D/corpus.txt
P=(taskset -c 2-5 $BIN/llama-perplexity -m $Q/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf --ple $Q/Qwen4-35B-A3B-engram-Q8_0.gguf_file
   -ot per_layer_token_embd=CPU -ngl 999 -fa on -ctk q4_0 -ctv q4_0 -c 16384 -b 2048 --chunks 1 -f $D/corpus.txt)
case $1 in
base) "${P[@]}" --kl-divergence-base $D/base.kld 2>&1 | grep -E "Final estimate|PPL|\[1\]" | tail -3 ;;
arm)  env $2 "${P[@]}" --kl-divergence-base $D/base.kld --kl-divergence 2>&1 | grep -E "Mean    KLD|Maximum KLD|99.9%   KLD|Same top|RMS Δp|Mean PPL\(Q\)" | sed "s/^/[$3] /" ;;
esac
