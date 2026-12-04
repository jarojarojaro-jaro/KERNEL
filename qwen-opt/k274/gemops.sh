#!/usr/bin/env bash
# test-backend-ops of the ops touched by Gemini round 1 (gem-qwen4), each switch on, ROCm0 vs CPU
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib; T=$HOME/wt/gem-qwen4/build-hip/bin/test-backend-ops
for e in "" GGML_HIP_FA_VEC_MASK_SKIP=1 "GGML_HIP_FA_QUANT_VEC_MAX_N=8 GGML_HIP_FA_VEC_MASK_SKIP=1" GGML_HIP_FA_WMMA_SPARSE=1 GGML_HIP_FUSE_HC_POST=1; do
  for op in FLASH_ATTN_EXT DSV4_HC_POST SIGMOID SCALE; do
    r=$(env $e timeout 400 $T -b ROCm0 -o $op 2>&1 | grep -E "tests passed|FAIL|Backend ROCm0: OK|not supported" | grep -v "not supported" | sort | uniq -c | head -3 | tr "\n" " ")
    echo "[$e] $op: $r"
  done
done
