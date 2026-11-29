---
typ: ekosystem
tags: [ekosystem, llama.cpp, rdna, amd, hip, moe, flash-attention, expert-cache]
aktualizacja: 2026-11-29
zrodlo: github stew675/llama-cpp-rdna-boosts (r381, fork point 919794500 = 2026-11-20)
status: aktualne
---
# stew675/llama-cpp-rdna-boosts: 19 łatek RDNA dla llama.cpp

**Zbiór 19 łatek (18 oficjalnych + tymczasowa 0300) na świeży upstream (2026-11-20), cel: gfx1100 (RDNA3), gfx1150/51 (RDNA3.5), gfx1200/01 (RDNA4), RDNA2 jako best-effort.**

## Co daje
- **MoE expert cache** z VRAM arena + host pool (bounded pinned) — dla modeli większych niż VRAM
- **Movable-boundary slab** — jedna alokacja VRAM dzielona dynamicznie między compute buffer i arena
- **BF16 KV cache** + WMMA flash-attention
- **Fused MoE decode**, k-quant VDR boosts, chunked GDN prefill
- **MTP decode** (spekulacja)
- **Hybrid all-reduce** dla multi-GPU
- **qwen4exp support** (Qwen3.8-Flash-Next)
- **TQ1_0/TQ2_0** (ternary) weights na GPU (block 17)
- Server prompt admission tuning

## Wyniki (COMMUNITY-CONFIG.md)
| model | karta | kontekst | prefill | decode |
|---|---|---|---|---|
| Qwen3.6-35B-A3B Q8_0 (37.8 GB) | R9700 32 GB, `-ncmoe 20` | 128k q8_0 | 884 t/s | 57.1 t/s |
| Qwen3.8-Flash-Next IQ4_NL (100 GB) | R9700, `-ncmoe 48` | 8k | 1018 t/s | 40.3 t/s |

## Bloki (najważniejsze)
| blok | co robi |
|---|---|
| 05 | WMMA flash-attention, BF16 KV, RDNA2 caps usunięte |
| 06 | Movable-boundary slab (compute + arena) |
| 10 | FA RDNA, fused MoE, k-quant decode, GDN chunked prefill, expert cache |
| 11 | qwen4exp HC mixer (Q8_0, +7.1% decode) |
| 12 | Multi-GPU all-reduce, scheduler staging |
| 17 | TQ1_0/TQ2_0 ternary weights na GPU |

## Dla nas
- **Mamy pełny VRAM** (XTX 24 GB) → expert offload (`-ncmoe`) nas nie dotyczy
- **Jedną kartę** → multi-GPU all-reduce nas nie dotyczy
- **BF16 KV, WMMA FA** — warto porównać z naszymi kernelami (K-244)
- **K-quant decode, fused MoE** — porównanie z naszą serią amd-opt (70 commitów na starszym forku e60eff95f)
- **TQ ternary** — dla BitNet, nie dla Inklinga ani Qwena
- **Fork point świeższy** (2026-11-20 vs nasz 2026-10-09) — trzeba sprawdzić, co upstream dodał

## Porównanie z naszą serią amd-opt
| | rdna-boosts | amd-opt |
|---|---|---|
| fork point | 919794500 (2026-11-20) | e60eff95f (2026-10-09) |
| łatki | 19 bloków | 70 commitów |
| cel | MoE offload, multi-GPU, RDNA4 | decode speed, RDNA3 |
| modele | qwen4exp, qwen35moe | Qwen, Inkling, Bonsai |

## Na później
- K-244: porównanie WMMA FA i k-quant decode rdna-boosts vs amd-opt na XTX (10 min)

## Test u nas
K-244: build rdna-boosts na XTX, pomiar Qwena i Inklinga vs nasza produkcja (około 15 min).
