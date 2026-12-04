#!/usr/bin/env bash
# Topka: Qwen4-35B-A3B UD-IQ4_XS (Unsloth) on XTX — K-274 (2026-12-04). Engine ~/wt/qwen4-topka (upstream llama.cpp b12973
# + Gemini switches R1+R2, tree ~/wt/qwen4-topka = gem-qwen4 27f0008; all bit-exact: md5 T=0 = upstream). n-gram (PLE/engram) table Q8_0 in RAM (--ple, 21.8 GB),
# MTP n=2, full context with MTP 294912 (KV q4_0). wall 4x300: 108.3 T=0 / 108.2 T=0.7 (ABBA vs 102.8/102.2 without switches);
# fill 292147 tok.: peak VRAM 24518 MiB. Env PORT/HOST/CTX override.
export LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
export LLAMA_QWEN4_PLE_HOST_GATHER=1 GGML_HIP_FUSE_HC_POST=1 GGML_HIP_FA_VEC_MASK_SKIP=1 GGML_HIP_Q8_1_CACHE=1 GGML_HIP_FUSE_QWEN4_OPS=1 GGML_HIP_ASYNC_HOST_INPUT=1
Q=$HOME/models/qwen4
exec $HOME/wt/qwen4-topka/build-hip/bin/llama-server -m $Q/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf \
  --ple $Q/Qwen4-35B-A3B-engram-Q8_0.gguf_file -ot per_layer_token_embd=CPU -ngl 999 -fa on -ctk q4_0 -ctv q4_0 \
  -c ${CTX:-294912} -np 1 --jinja --spec-type draft-mtp --spec-draft-n-max 2 --host ${HOST:-127.0.0.1} --port ${PORT:-18796}
