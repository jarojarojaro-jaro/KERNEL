---
typ: ekosystem
tags: [ekosystem, ciru, amd, strix-halo, rocmfpx, iu4, inkling, dflash2, kwantyzacja]
aktualizacja: 2026-11-29
zrodlo: HF jcbtc (39 repo, API 2026-11-29), GitHub ciru-ai (repo 7900XTX-Strix @883f639), llm.ciru.ai/research/inkling-2-mini-blackwell, ciru-ai/benchmarks benchmark-data.json
status: aktualne
---
# Ciru.ai (HF jcbtc): wydania AMD (Strix Halo, 7900 XTX) i Blackwell

**Wszystkie formaty Ciru to rekwantyzacje ze stratą: IU4/C1 (KL 0,050 vs BF16), ROCmFP4/6/FPX, W4A4 Kairic. Do produkcji nie bierzemy żadnego. Bezstratnie da się przenieść: pasmo uwagi przy długim kontekście (ok. 90% szczytu, K-258), drafter DFlash2 dla Inklinga (+32,6% przy T=0 na Strix; u nas już K-164, retest K-248), fuzje GDN i norm z łatek Bonsai (+9,4% TG, identyczny wynik, K-252) i dokładny trik W4A8 z dwoma `wmma_iu4` (K-255).**

## Repo
| repo | format, silnik | karta | liczby autora | nowe dla nas |
|---|---|---|---|---|
| Qwen3.8-Flash-CIRU-7900XTX-Strix | IU4 + eksperci Q4_1, fork llama.cpp | XTX + Strix przez OCuLink | 256K: TG 8,03 → 23,74, PP 429,7 | dokładny iu4 split (`e3-qr05.cu:435-449`); łatka h121 dla wejść MTP (K-256). Na jednej XTX nie działa |
| Inkling-2-Mini Halo-Agent gfx1151 (+ Unbound-v3) | NVFP4/MXFP8, vLLM ROCm + 299 kerneli HIP | Strix 8060S | DFlash2 B=1 T=0 60,07 → 79,65, T=1 81,1; 128K dekod 41,0 | **DFlash2** (akceptacja 2,88 → 4,0 przy K=7). Resztę mamy w Mai (WMMA attention, K-185) |
| Qwen3.8-Flash STRIX-IU4 / Hybrid / Orca | C1 4,52 bpw | 8060S | prefill v6.1 +19,3% | przyczyny nie przeczytano |
| Qwen3.8-27B IU4 Kairic Edge/Signal | W4A4 | 8060S | prefill +56% | natywny weryfikator A4 zmienił token greedy i został wycofany (lekcja) |
| ActiveFPX-PromptForge | Q8/Q6 + kopie W8 (21 GB) | 8060S | – | brak VRAM |
| chadrock ROCmFP4/FP6/FPX (9 repo) | 4,3–7,6 bpw | 8060S, Vulkan | 35B 143 t/s na powtarzanym prompcie | nie (odrzucone wcześniej) |
| Ternary-Bonsai-27B-AMD | Q2_0 + 30 łatek | 8060S | dispatch 2156 → 1660, TG +9,4%, wynik bajt w bajt | **łatki GDN** (PR #23940, #25793, ROCm PR #52) |
| GLM5.3, Ling, Gemma4, MiniCPM i reszta | int4, vLLM | Strix, TP2 przez USB4 | wysoka współbieżność | nie |

## „5× szybciej niż Strata” (Blackwell)
- Porównanie stawia Ciru przy C64 obok Straty przy C32.
- Pojedynczy strumień przy T=0: 406,8 vs 330,8 t/s, czyli **1,23×** (`benchmark-data.json:212-216`).
- Obie strony używają stratnych wag i KV (KL 0,013).

## Na później
- Gdy będziemy mieć Strix Halo albo serwer APU: profile Ciru i jego łatka ROCr na bezczynność (zużycie CPU).

## Test u nas
K-248 (DFlash2), K-252 (fuzje GDN z Bonsai), K-255 (iu4 split), K-256 (wejścia MTP h121).

## Powiązane
- [[linki-2026-11-29]]
- [[maya-ik2-inkling]]
- [[KOLEJKA-TESTOW]]
