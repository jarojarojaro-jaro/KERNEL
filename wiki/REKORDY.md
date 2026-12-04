---
typ: meta
tags: [meta, rekordy, wyniki]
aktualizacja: 2026-11-14
zrodlo: ~/KERNEL/product/BENCHMARKI-PRZED-PO-2026-10-19.md:1-131; ~/KERNEL/qwen-opt/STATUS-NEXT.md:5-13; ~/KERNEL/qwen-opt/NOTES.md:322,331,339,354,368,375,397; ~/qwen-opt/spec_sweep.jsonl (wiersze podane w tabelach); ~/KERNEL/product/research/16b-lookup-tail.md; ~/KERNEL/product/research/16f-xtx-szybkie.md; ~/KERNEL/product/research/16j-magnitude-vulkan-xtx.md; ~/KERNEL/product/research/16d-magnitude-vs-nasz.md; ~/KERNEL/product/research/16c-kvq-cuda.md; ~/KERNEL/product/research/16e-kwanty-kld.md; ~/KERNEL/product/research/14-nemotron-3090.md; ~/KERNEL/product/BENCHMARKI-NVIDIA-2026-10-16.md; ~/KERNEL/product/research/20-build-topka.md:15-17,61-68,82-84; ~/qwen-opt/topka/logs/copy_bench.jsonl; ~/KERNEL/product/WYNIKI-XTX-2026-10-19.md:44-86; ~/KERNEL/product/research/24p-sprzezone-t1.md:31-32; ~/KERNEL/product/research/27-3090-final.md:20-33,59-68,168; ~/qwen-opt/queue/logs/hg-sweep1.log:2,5; ~/qwen-opt/queue/logs/hg-mvs.log:2,5; ~/KERNEL/product/research/29-4060ti.md:56-81; ~/KERNEL/product/PODSUMOWANIE-NOC-2026-10-20.md:10; ~/KERNEL/product/PODSUMOWANIE-NOC-2026-10-20.md:44-47; ~/KERNEL/product/research/{31-*,37,38,43,45}*.md; ~/qwen-opt/cloud/results/nv67c-summary.txt
status: aktualne
---
# Rekordy: najlepsze zmierzone wyniki

**Najlepsza zmierzona liczba dla każdej pary (karta, model, obciążenie, metryka), z datą, warunkami, źródłem `plik:wiersz` i informacją, czy działa w produkcji (`~/llama-opt`, `amd-opt` @ `f61994f58`, 70 łatek, PM4 włączone).**

Zasada (decyzja użytkownika 2026-10-19): **każdy nowy najlepszy wynik trafia tu od razu** – liczba, data, warunki (skrypt, T, kontekst, flagi, build/commit), źródło i status produkcji ([[KONWENCJE]]). Pełne porównanie przed → po: [[benchmarki-przed-po-2026-10-19]].

Legenda „prod.”: **tak** = ten build i flagi to dziś `run-llm.sh`; **nie** = gałąź/flaga poza produkcją; **był** = zmierzone na produkcji, ale warunki już nieodtwarzalne. Uwaga: raport 17 zaleca `GGML_HIP_PM4=0` – wtedy obowiązują liczby „bez PM4” (Qwen MTP 103.7, Uncensored 109.9, LFM 259.3 t/s, `NOTES.md:375`); decyzja otwarta ([[otwarte-decyzje-techniczne]]).

Skrypty: **spec_sweep** = serwer, 6 promptów PL/EN × 3 seedy (1–3), T=1, 400 tok., świeży serwer, mediana; **long_ctx_bench** = serwer, MTP n=4, T=0, 256 tok.; **llama-bench** = `-fa 1 -p 4096 -n 128 -r 2`, KV jak w `run-llm.sh`; **xbench** = workload MagnitudeVs (sweep, copy 64k, code-edit 4 pliki, TTFT); **copy_bench** = zestawy `copy`/`mvs`/`long` ([[zestaw-copy-mvs]]).

## RX 7900 XTX – Qwen3.8-27B UD-Q4_K_XL (ROCm, KV q4_0, MTP n=4 + słownik 64k, głowica IQ4_XS)

| obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| spec_sweep, mediana | **109.0 t/s**, 27.74 ms/krok | 2026-10-15 | `run-llm.sh qwen` (ctx 204800), label `final-qwen` | `STATUS-NEXT.md:10`; `spec_sweep.jsonl:189` | tak |
| spec_sweep per prompt | pl-proza 99.8, pl-tech 118.6, **pl-kod 125.3**, en-chat 87.8, en-tech 108.1, en-code 110.0 t/s | 2026-10-15 | j.w. | `spec_sweep.jsonl:189` | tak |
| spec_sweep, run 4 bit-exact (porównanie) | prod 107.7 / 107.6, nowe drzewo 109.0, bitexact 108.3 t/s | 2026-10-17 | `365af3e5e`, ABBA | `12-bit-exact-spekulacja.md:325` | nie (bitexact) |
| spec_sweep, wariant poza produkcją | DRAFT_N=6: 111.0 (pl-kod 124.7); DRAFT_N=5: 111.7 | 2026-10-13/14 | przed PM4, inne n | `spec_sweep.jsonl:113,86` | nie |
| decode MTP, prompt 1.7k (T=0) | 130.2 t/s | 2026-10-14 | long_ctx_bench, przed PM4, KV draftu q4_0 | `NOTES.md:331` | był (zastąpione 2026-11-14, wiersz niżej) |
| decode MTP, prompt 1.7k (T=0, 256 tok., restore slotu) | **133.9 t/s** (świeży prefill 130.4); bez PM4 125.2 / 122.6 (PM4 +6.4%) | 2026-11-14 | topka-q70 produkcyjna (`run-topka.sh uncensored`, eco 2200), `k001.py` na porcie testowym | [[2026-11-14-k001-wyciek-stanu-restore]]; `qwen-opt/k001/res/xtxbench.log` | tak |
| decode MTP 6.6k / 29.5k / 94k | 118.5 / 105.2 / **100.6 t/s** | 2026-10-14 | j.w. | `NOTES.md:331` | był |
| decode MTP, prompt 27 327 tok. | 113.2 t/s (nowe drzewo), prod 111.85 | 2026-10-17 | `365af3e5e`, T=0, 256 tok. | `12-bit-exact-spekulacja.md:326` | prod 111.85 tak |
| prefill fill 255k (final mode, serwer) | **493.4 t/s** (516.8 s; baseline 466.3 t/s) | 2026-11-09 | `run-topka.sh uncensored`, Uncensored Q4_K_M, ctx 262144, KV q4_0, eco 2200, `GGML_HIP_FA_D256_VAR=83` (`~/wt/fa-d256` 32292cc0a), md5 = | `~/qwen-opt/fa-d256/res/fill.txt`; [[2026-11-08-fa-d256-prefill]] | tak od 2026-11-09 (topka-q70: 492.5 t/s, 517.7 s; [[2026-11-09-wdrozenie-topka-q70]]) |
| code-edit (`mvs`), T=0 | **400.9 t/s** (14.0–14.4 tok/krok) | 2026-10-18 | copy_bench, `LLAMA_SPEC_LOOKUP=3 W=16`, `lookup-tail` @ `586f1d596` | `16b-lookup-tail.md:13-17,102` | nie |
| code-edit (`mvs`), T=0, PM4 wył. | 396.9 t/s (391.1–405.8) | 2026-10-19 | build `topka` @ `22e2b0f55`, `run-topka.sh qwen` (W16 + `CACHE_SHARE_MIN`, `GGML_HIP_PM4=0`), 1 przebieg | `20-build-topka.md:16,65` | nie (topka) |
| code-edit (`mvs`), T=1 | 375.8 t/s | 2026-10-18 | j.w. | `16b-lookup-tail.md:103` | nie |
| code-edit bez lookupu | 170.0 t/s (xbench), 166.2 (`mvs`) | 2026-10-18 | MTP4, ctx 67584 / produkcja | `16j-magnitude-vulkan-xtx.md:46`; `16b:13` | tak |
| copy 64k (xbench) | 141.2 t/s | 2026-10-18 | MTP4, ctx 67584 | `16j-magnitude-vulkan-xtx.md:45` | tak |
| copy (zestaw `copy`), T=0 | 355.0 t/s | 2026-10-19 | W16, seria po naprawie wentylatorów | `16b-lookup-tail.md:104` | nie |
| edycja ~30k (`long`), T=0 | 373.5 t/s | 2026-10-19 | W16 | `16b-lookup-tail.md:106` | nie |
| tg128 bez spekulacji | **43.2 t/s** (później ABBA: 43.25 / 43.11 bisekcja, 43.17 / 42.91 run 4) | 2026-10-15 | llama-bench | `STATUS-NEXT.md:10`; `12-bit-exact-spekulacja.md:305,323` | tak |
| prefill pp4096 | **1123.2 t/s** (A/B łatki 0070); pomiar finalny 1115 | 2026-10-15 | llama-bench | `NOTES.md:397`; `STATUS-NEXT.md:10` | tak |
| prefill serwera 1.7k / 6.6k / 29.5k / 94k | 818 / **985** / 945 / 766 t/s | 2026-10-14 | long_ctx_bench | `NOTES.md:331` | był |
| TTFT 94k | **123 s** | 2026-10-14 | long_ctx_bench | `NOTES.md:322` | był |
| prefill ~16k (xbench) | 988 t/s | 2026-10-18 | ctx 67584 | `16j-magnitude-vulkan-xtx.md:48` | tak |
| start nowej sesji agenta po obcym zapytaniu | **1612 ms** (z 8019) | 2026-10-18 | `LLAMA_SERVER_CACHE_SHARE_MIN=1024`, `quickwins` @ `50c3a2f2a` | `16f-xtx-szybkie.md:168-169` | nie |
| wznowienie sesji 53k z SSD | 2.51 s (zamiast ~61.5 s prefillu) | 2026-10-18 | slot save/restore | `16f-xtx-szybkie.md:199` | nie (mechanizm upstream, bez wrappera) |

## RX 7900 XTX – Qwen3.8-27B Uncensored Q4_K_M

| obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| spec_sweep, mediana | **115.5 t/s**, 26.68 ms/krok | 2026-10-15 | `run-llm.sh uncensored`, label `final-uncensored` | `STATUS-NEXT.md:11`; `spec_sweep.jsonl:190` | tak |
| spec_sweep per prompt | pl-proza 100.9, pl-tech 123.6, pl-kod 128.3, en-chat 94.4, en-tech 119.4, en-code 111.5 | 2026-10-15 | j.w. | `spec_sweep.jsonl:190` | tak |
| code-edit (`mvs`), T=0 | **414.8 t/s** (406.1–421.1), 14.03–14.42 tok/krok | 2026-10-19 | build `topka` @ `22e2b0f55`, `run-topka.sh uncensored`, PM4 wył., 1 przebieg | `20-build-topka.md:67,83`; `copy_bench.jsonl` (`fast-unc-topka`) | nie (topka) |
| tg128 / pp4096 | 44.0 / 1109 t/s | 2026-10-15 | llama-bench | `STATUS-NEXT.md:11` | tak |
| prefill serwera 6.6k / 29.5k / 94k | 956 / 941 / 762 t/s | 2026-10-14 | long_ctx_bench | `NOTES.md:322` | był |

## RX 7900 XTX – LFM2.5-24B-A2B (ROCm, KV q8_0, ctx 131072)

| obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| spec_sweep (`lfm none`), Q5_K_M | **293.8 t/s** (r4); finalny pomiar 293.7, 3.41 ms/token | 2026-10-14 / 15 | `run-llm.sh lfm` | `spec_sweep.jsonl:172,191`; `STATUS-NEXT.md:12` | tak |
| tg128 / llama-bench przy 0 | 294.8 t/s (głębokość 0); finalny tg128 289.7 | 2026-10-14 / 15 | llama-bench | `NOTES.md:375`; `STATUS-NEXT.md:12` | tak |
| tg przy 98k | **213.0 t/s** | 2026-10-14 | llama-bench, KV q8_0 | `NOTES.md:375` | tak |
| prefill pp4096 | **7148 t/s** (`-b/-ub 2048`); produkcja (ub 512) 6175 | 2026-10-18 | llama-bench `-r 3` | `16f-xtx-szybkie.md:12,59`; `STATUS-NEXT.md:12` | 7148 nie, 6175 tak |
| prefill pp16384 | 6680 t/s (ub 2048) | 2026-10-18 | j.w. | `16f-xtx-szybkie.md:59` | nie |
| TTFT 2k / 8k / 32k | 331 / 1251 / 5690 ms (ub 2048); produkcja 366 / 1473 / 6676 ms | 2026-10-18 | serwer, świeże prompty | `16f-xtx-szybkie.md:67-69` | nie / tak |
| xbench Q4_K_M: sweep / copy 64k / code-edit | 323.0 / 247.3 / 312.0 t/s | 2026-10-18 | ten sam plik co Magnitude (Q4_K_M) | `16j-magnitude-vulkan-xtx.md:59-61` | flagi tak, plik Q4_K_M nie |
| prefill 64k (xbench) | 14.6 s; ~16k 6026 t/s | 2026-10-18 | j.w. | `16j-magnitude-vulkan-xtx.md:63-64` | j.w. |
| start sesji agenta po obcym zapytaniu | 166 ms (`LFM2_MSG_SPANS=1`), 230 ms (`CACHE_SHARE_MIN`) | 2026-10-18 | `quickwins` | `16f-xtx-szybkie.md:169-170` | nie |

**LFM2.5 Uncensored AD-Q5_K_M:** spec_sweep **267.3 t/s**, 3.74 ms/token (2026-10-15, `STATUS-NEXT.md:13`, prod. tak); tg128 / pp4096 264.3 / 6291 (tamże); llama-bench tg128 z `GGML_HIP_MOE_GU_BLOCK` 268.27 t/s (2026-10-18, `16g-lfm-moe-pasmo.md:88`, prod. nie).

## NVIDIA (chmura; fork z profilem karty)

| karta / model | obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|---|
| 3090 / Qwen 27B Q4_K_XL | spec_sweep | **78.0 t/s** (A0 38.9) | 2026-10-16 | kampania NVIDIA, `cuda-3090-opt` | `BENCHMARKI-PRZED-PO:96` (`NV:28-36`) | gałąź CUDA |
| 3090 / Qwen | code-edit / copy 64k (xbench) | 121.1 / **94.0 t/s** (fork + DFlash2); MTP 105.2 / 69.3 | 2026-10-16 | ABBA | `16d-magnitude-vs-nasz.md:66-67` | nie (DFlash2) |
| 3090 / Qwen | MTP przez serwer @59k | **89.75 t/s** (kvq) | 2026-10-16 | `kvq-cuda` @ `f08dc78bb` | `16c-kvq-cuda.md:120` | nie |
| 3090 / Qwen | tg64 @64k | 39.14 t/s (kvq); z wyjątkiem n=1 (`678473a27`) 27.40 | 2026-10-16 / 18 | llama-bench, KV q4_0 | `16c-kvq-cuda.md:9,212` | nie |
| 3090 / Qwen | prefill 64k (xbench) | 888 t/s; TTFT 2k 1.68 s | 2026-10-16 | `cuda-3090-opt` | `16d-magnitude-vs-nasz.md:68` | gałąź CUDA |
| 3090 / LFM Q5_K_M | spec_sweep | **263.9 t/s** | 2026-10-16 | kampania NVIDIA | `BENCHMARKI-PRZED-PO:97` | gałąź CUDA |
| 3090 / LFM Q4_K_M | xbench sweep / code-edit; pp 2k / 16k | **291.6** / 280.4 t/s; **7907 / 7995** t/s | 2026-10-16 | `cuda-3090-opt`, `-b/-ub 2048` | `16d-magnitude-vs-nasz.md:70,72-73` | gałąź CUDA |
| 3090 / LFM | tg64 @64k | 208.12 t/s (kvq) | 2026-10-16 | `kvq-cuda` | `16c-kvq-cuda.md:9` | nie |
| 3090 / Nemotron 3.5 Bolt 74B-A9B IQ2_XXS | spec_sweep (DFlash) | **141.1 t/s** (A0 87.2); tg128 96.7 | 2026-10-16 | `nemotron-3090` | `14-nemotron-3090.md:77-83` | gałąź |
| 3090 / Nemotron | tg przy 0 / 32k / 64k (bez spekulacji) | tuned q8_0 91.4 / 79.9 / 69.4 t/s; przy 64k lepszy upstream z KV f16: 82.5 | 2026-10-16 | KV q8_0 vs f16 | `14-nemotron-3090.md:95-97` | gałąź |
| 5060 Ti / Qwen 27B Q3_K_XL | spec_sweep | **58.0 t/s** (xbench sweep, 16d); kampania 51.66 | 2026-10-16 | `cuda-v070-5060ti` @ `0488cba76` | `16d-magnitude-vs-nasz.md:74`; `BENCHMARKI-PRZED-PO:98` | gałąź CUDA |
| 5060 Ti / Qwen Q3_K_XL | code-edit / copy (xbench) | 98.2 / 52.0 t/s | 2026-10-16 | j.w. | `16d-magnitude-vs-nasz.md:74` | gałąź CUDA |
| 5060 Ti / Qwen Q3_K_XL | tg64 @64k | 25.69 t/s (kvq, KV q8_0) | 2026-10-16 | `kvq-cuda`, sm_120 | `16c-kvq-cuda.md:11` | nie |
| 5060 Ti / LFM Q4_K_M | spec_sweep | **207.86 t/s**; xbench (ctx 32k) 205.1 | 2026-10-16 | kampania / 16d | `BENCHMARKI-PRZED-PO:99`; `16d:75` | gałąź CUDA |
| 5060 Ti / LFM QAD-Q4_0 | serwer | **226.8 t/s** | 2026-10-16 | md5 = upstream | `BENCHMARKI-PRZED-PO:100` | gałąź CUDA |
| 5060 Ti / LFM Q4_K_M | pp4096 | **6587 t/s** (`-ub 2048`) | 2026-10-16 | llama-bench | `BENCHMARKI-PRZED-PO:99` | gałąź CUDA |
| 5060 Ti / LFM | tg64 @64k | 155.77 t/s (kvq) | 2026-10-16 | `kvq-cuda` | `16c-kvq-cuda.md:11` | nie |
| 5060 Ti / Qwen3.5-9B | sweep / code-edit / copy 64k | 121.0 / 239.0 / 128.1 t/s; prefill 64k 2343 t/s | 2026-10-16 | 1 runda | `16d-magnitude-vs-nasz.md:110-114` | gałąź CUDA |
| 3060 / Saluki 27B IQ2 | spec_sweep / z MTP Kujiry | 23.4 / **33.1 t/s** (170 W) | 2026-10-16 / 18 | kampania / E1 host B | `BENCHMARKI-PRZED-PO:101`; `16e-kwanty-kld.md:247` | gałąź CUDA |
| 3060 / Bonsai 27B | serwer | **44.9 t/s** (Prism PTQ1_0); nasz Q2_0 35.5 | 2026-10-18 / 16 | fork Prism / nasz | `16e-kwanty-kld.md:249`; `BENCHMARKI-PRZED-PO:102` | nie (Prism) / gałąź |
| 3060 / Swift IQ3_XXS-mtp (W3) | MTP n=2 | 25.15 t/s (host 120 W) | 2026-10-18 | E1 host A | `16e-kwanty-kld.md:239` | nie |

## Nowe rekordy 2026-10-19/20 (raporty 24m–27, WYNIKI-XTX)

Zweryfikowane w źródłach 2026-10-20. Uwaga: strona produktu pokazuje 114.8 / 419.7 t/s z harnessu bench-final (`spec_sweep.py`/`copy_bench.py`), a 114.6 / 433.0 pochodzą z `hg_ab.sh` – inne skrypty, liczb nie mieszamy ani nie porównujemy wprost. „topka” = `~/llama-topka` @ `f2217bac7` przez `run-topka.sh` (MTP n=4 + słownik 64k, lookup W16, PM4 WA=2 + GUARD, `HSA_USE_SVM=0`, `LLAMA_GPU_VERIFY=1`), od 2026-10-19 serwer użytkownika na :8080 → prod. **tak**.

| karta / model | obciążenie / metryka | rekord (poprzedni) | data | warunki | źródło | prod. |
|---|---|---|---|---|---|---|
| XTX / Qwen 27B Q4_K_XL | spec_sweep T=1 (6 × 3 seedy) | **114.8 t/s** [114.8 / 114.9], 27.65 ms/krok (109.0) | 2026-10-19 | topka, ABBA vs upstream `4c3c5810f` | `WYNIKI-XTX-2026-10-19.md:44-45` | tak |
| XTX / Qwen | spec_sweep T=1, przełączniki host-gap | **117.9 t/s**, 27.40 ms/krok (ramię A 113.8, 28.56) | 2026-10-20 | `host-gap` @ `49bc932a8`: `YIELD_FAST=2`, `PM4_MIN_DISPATCH=16`, `PM4_LAZY_EXEC=1`; 1 przebieg na ramię | `~/qwen-opt/queue/logs/hg-sweep1.log:2,5` | nie (gałąź) |
| XTX / Qwen | spec_sweep T=1, sprzężone próbkowanie | **111.4 t/s** pula 96 żądań, 3.111 tok/krok (off 107.6) | 2026-10-20 | `coupled-topka`, `LLAMA_SPEC_COUPLED=1`, 16 seedów ABBA | `24p-sprzezone-t1.md:31-32` | nie (zalecone) |
| XTX / Qwen | code-edit `mvs` T=0 | **419.9 t/s** [419.7 / 420.1] (400.9) | 2026-10-19 | topka | `WYNIKI-XTX-2026-10-19.md:46` | tak |
| XTX / Qwen | code-edit `mvs` T=0, host-gap | **430.8 t/s** mediana (A 414.4) | 2026-10-20 | j.w. host-gap, 1 przebieg | `~/qwen-opt/queue/logs/hg-mvs.log:2,5` | nie (gałąź) |
| XTX / Qwen | long_ctx_bench 1.7k, T=0 | **136.5 t/s** (130.2) | 2026-10-19 | binarka topki, `LLAMA_SPEC_LOOKUP=0` (sam MTP n=4) | `WYNIKI-XTX-2026-10-19.md:82` | nie (topka z W16: 123.7) |
| XTX / Qwen | long_ctx_bench 6.6k / 29.5k / 94k / 199k | **121.6 / 109.4 / 105.6 / 74.5 t/s** (118.5 / 105.2 / 100.6 / –) | 2026-10-19 | topka W16 | `WYNIKI-XTX-2026-10-19.md:83-86` | tak |
| XTX / Qwen Uncensored Q4_K_M | code-edit `mvs` T=0 | **434.9 t/s** (414.8) | 2026-10-19 | topka | `WYNIKI-XTX-2026-10-19.md:68` | tak |
| 3090 / Qwen 27B Q4_K_XL | spec_sweep T=1 | **93.3 t/s**, 32.36 ms/krok (78.0) | 2026-10-19 | `cuda-topka2` `2a261101b`, lookup W16 + share + GPU verify, ctx 204800, 335 W, ABBA | `27-3090-final.md:20,59` | nie (chmura) |
| 3090 / Qwen | code-edit `mvs` / copy T=0 | **348.9 / 343.8 t/s** (121.1 / 94.0) | 2026-10-19 | j.w. | `27-3090-final.md:22,65,68` | nie |
| 3090 / Qwen Uncensored | spec_sweep T=1 / mvs | **75.3 / 319.5 t/s** | 2026-10-19 | j.w., 300 W | `27-3090-final.md:27-29` | nie |
| XTX / Qwen | spec_sweep T=1 przez `hg_ab.sh` (6 promptów × seedy 1–3), topka `9056cea22` (coupled + host-gap) | **114.6 t/s** (bez host-gap 113.0) | 2026-10-20 | coupled=1 w obu ramionach, ABBA; od 13:45 to zainstalowana `~/llama-topka` | `PODSUMOWANIE-NOC-2026-10-20.md:10` (`~/qwen-opt/hostgap/logs-next/SUMMARY-sweep.txt`) | tak |
| XTX / Qwen | code-edit `mvs` T=0 przez `hg_ab.sh`, topka `9056cea22` + przełączniki host-gap | **433.0 t/s** (bez host-gap 420.2; lazy.py 436.2, ngram-cache.h 433.1, pad.cu 419.5, sampling.h 443.0) | 2026-10-20 | coupled=1 w obu ramionach, ABBA, md5 tekstu identyczne | `PODSUMOWANIE-NOC-2026-10-20.md:47`; `ab_summary.py ~/qwen-opt/hostgap/logs-next --prefix hg-mvs` | tak |
| 4060 Ti 16 GB / Qwen 27B UD-Q3_K_XL | spec_sweep T=1 / mvs T=0 | **35.4 / 170.9 t/s** (U0 18.6 / 18.5) | 2026-10-20 | `cuda-topka2` `2a261101b`, lookup W16 + share + GPU verify, ctx 32768, KV q8_0, 100 W, PCIe gen3 x8, ABBA | `29-4060ti.md:56,59` | nie (chmura) |
| 4060 Ti / Qwen Q3_K_XL | decode po 16k T=0 / T=1 | **40.1 / 35.8 t/s** | 2026-10-20 | j.w. | `29-4060ti.md:62` | nie |
| 4060 Ti / LFM2.5 QAD-Q4_0 | spec_sweep T=1 | **149.4 t/s** (U0 114.4); tg128 155.1 | 2026-10-20 | j.w., GPU verify | `29-4060ti.md:77,81` | nie |
| 3060 / Saluki 27B IQ2-mix + MTP Kujiry | spec_sweep T=1 | **38.2 t/s** (33.1) | 2026-10-20 | topka MTP n=2 + lookup + GPU verify, 170 W | `27-3090-final.md:33,168` | nie |

## Nowe rekordy 2026-10-20/21 (raporty 31, 37, 38, 43, 45)

Zweryfikowane w źródłach 2026-10-21. E0 to nowa metryka (definicja w [[metryka-prozy-e0]]), nie porównywać ze starą „pl-prozą” z myśleniem.

| karta / model | obciążenie / metryka | rekord (poprzedni) | data | warunki | źródło | prod. |
|---|---|---|---|---|---|---|
| XTX / Qwen UD-Q4_K_XL | **proza E0** T=1, 8 promptów × 8 seedów, thinking off (definicja metryki) | **78.93 t/s** [75.69, 82.21], 2.158 tok/krok, 27.34 ms/krok | 2026-10-20 | topka 9056cea22 + host-gap, MTP n=4 + lookup W16, coupled, GPU verify, PM4 WA=2 GUARD | `37-proza-100.md:13,38` | tak |
| XTX / Qwen | code-edit `mvs` T=0, zainstalowana topka **f9b84bcfa** (etap 3) | **433.8 t/s** (P 9056cea22 433.8–434.6, w szumie) | 2026-10-21 | safe-special + ckpt-vram=2 + safe-io + CHAT_NATIVE + MTP_REQUANT_CACHE; md5 c4708318/6f14e814/894e56e4 on == off | `43-integracja-2026-10-20.md:24,47` | tak |
| XTX / Qwen | start serwera → listening/ready | **6.55 s** (38.5 s; integracja 39.8 → 6.5 s) | 2026-10-21 | `LLAMA_MTP_REQUANT_CACHE`, ciepły cache | `45-opoznienia.md:19,106-107`; `43-integracja-2026-10-20.md:48` | tak |
| XTX / Qwen | TTFT tury agenta S2-turn2, prompt_ms | **197 ms** (687/579) | 2026-10-20 | `LLAMA_CKPT_VRAM=2` (pinned); =1: 160 ms | `38-checkpointy-vram.md:16` | tak |
| XTX / Qwen | TTFT świeżego promptu 2k, wall | **2160 ms** (2941/2617, −22%) | 2026-10-20 | `LLAMA_CKPT_VRAM=2` | `38-checkpointy-vram.md:12` | tak |
| XTX / Qwen ↔ LFM | przełączenie LFM → Qwen | **6.9 s** (38.9 s) | 2026-10-21 | cache MTP | `45-opoznienia.md:113` | tak |
| RTX 3080 10 GB / Qwen UD-IQ2_XXS + MTP graft | czat T=1 / mvs | **74.5 / 271.8 t/s** (U0 45.7 / 45.2) | 2026-10-20 | T' = cuda-topka2 + COUPLED + draft n 2, c 32768 KV q4_0 | `31-3060-3080.md:9` | nie (chmura) |
| RTX 3060 12 GB / Qwen UD-Q2_K_XL | czat T=1 / mvs | **38.6 / 153.1 t/s** (U0 20.6 / 20.3) | 2026-10-20 | T', draft n 3, c 36864 | `31-3060-3080.md:10` | nie |
| RTX 3090 / Qwen UD-Q6_K_M | czat T=1 / mvs | **73.2 / 300.5 t/s** (U0 33.9 / 33.7) | 2026-10-20 | T, c 32768 KV q4_0 | `31-3090.md:11-13` | nie |
| RTX 4060 Ti / Qwen UD-IQ4_XS | czat T=1 / mvs | **50.8 / 188.6 t/s** (U1 38.5 / 58.7) | 2026-10-20 | T', c 32768 KV q4_0 | `31-4060ti.md:12-14` | nie |
| RTX 4070 Ti 12 GB / Qwen UD-Q2_K_XL | czat T=1 / mvs | **93.3 / 295.0 t/s** (U0 40.8 / 40.3); T' +6.81% czat | 2026-10-20 | T, c 36864 KV q4_0 | `31-4070ti.md:11-14` | nie |
| RTX 5060 Ti / Qwen UD-IQ4_XS | czat T=1 / mvs | **62.6 / 244.2 t/s** (U0 26.7 / 26.5) | 2026-10-20 | T, c 32768 KV q4_0 | `31-5060ti.md:10-11` | nie |

## Nowe rekordy 2026-11-05 (q63)

Zasobów (VRAM) tabela nie ma jako kategorii, więc −1.0 GiB VRAM topka-q63 przy ctx 204800 (23360 → 22319 MB) jest tylko w [[2026-11-05-q63-topka]].

| karta / model | obciążenie / metryka | rekord (poprzedni) | data | warunki | źródło | prod. |
|---|---|---|---|---|---|---|
| XTX / Qwen UD-Q4_K_XL | spec_sweep T=1 (6 × 3 seedy), mediana | **120.58 t/s** (117.9); ramiona P f9b84bcfa 120.51/120.58, Q q63 120.54/120.57 (w szumie, zysk nie z q63) | 2026-11-05 | `run-topka.sh` qwen, ctx 204800, ub 512, ABBA deploy | `~/qwen-opt/q63/logs-dep/spec_sweep.jsonl:1-4` | tak (q63 = 120.57) |

## Nowe rekordy 2026-11-09 (topka-q70, prefill/agent)

| karta / model | obciążenie / metryka | rekord (poprzedni) | data | warunki | źródło | prod. |
|---|---|---|---|---|---|---|
| XTX / Qwen Uncensored Q4_K_M | tura agenta przy głębokości 76–112k (2 wątki naprzemiennie, `switch.py`, 14 tur), mediana wall | **12 029 ms** (13 413; −1 384 ms, −10.3%); suma 187.9 → 168.5 s, prefill na turę 526.7 → 550.7 t/s | 2026-11-09 | final mode eco 2200, ctx 262144, KV q4_0, MTP n4, topka-q70 (cachesave + FA D256 VAR 83), md5 ea3bda5b = | `~/qwen-opt/cachesave/summarize.py` (grupa Q); [[2026-11-09-wdrozenie-topka-q70]] | tak |

## FINAL MODE 2026-11-06: eco 2200 MHz + pełny kontekst 262 144 (tryb docelowy)

Decyzja użytkownika 2026-11-06: tryb eco jest trybem docelowym; od teraz rekordy produkcji mierzone w final mode (eco 2200, [[2026-11-06-profil-eco-2200]]). Wiersze stock wyżej zostają jako historia. Notatka: [[2026-11-06-final-mode]].

| karta / model | obciążenie / metryka | final mode (stock 204 800 przed) | data | warunki | źródło | prod. |
|---|---|---|---|---|---|---|
| XTX / Qwen Uncensored Q4_K_M | kontekst | **262 144** (204 800, +28%) | 2026-11-06 | eco 2200, KV q4_0, ub 512, topka-q63; fill 254 977 tok. bez OOM, szczyt 23 367 MiB | `~/qwen-opt/queue/logs/ctx-262144.log` | tak (czat :8080) |
| XTX / Qwen Uncensored Q4_K_M | spec_sweep T=1 (6 × 3 seedy), ms/krok | **26,91 ms** (26,32; +2,2%), mediana 118,3 t/s | 2026-11-06 | eco 2200, ctx 262 144 | `~/qwen-opt/thermal/final-unc.csv`, wynik w notatce | tak |
| XTX / Qwen Uncensored Q4_K_M | greedy 256 tok. | **106,4 t/s** (108,4; −1,8%), md5 0221afd9 identyczne | 2026-11-06 | j.w. | j.w. | tak |
| XTX / Qwen Uncensored Q4_K_M | waty przy pracy / hotspot | **241 W / 63,5 °C** (280 W / 67,9 °C; −13,9% / −4,4 °C) | 2026-11-06 | j.w., wiersze > 150 W | `~/qwen-opt/thermal/final-unc.csv` | tak |
| XTX / Qwen Uncensored Q4_K_M | 255k w kontekście: prefill / decode | **465,1 / 78,7 t/s** (pierwszy pomiar) | 2026-11-06 | j.w. | `~/qwen-opt/queue/logs/ctx-262144.log` | tak |
| XTX / Qwen Uncensored Q4_K_M | prawdziwa sesja agentowa (omp), decode ważony tokenami | **120,8 t/s** całość (143 zadania, 125 658 tok.); 0–32k 127,2 · 32–64k 121,6 · 64–96k 116,6 · 96–128k 123,1 · 128–160k 95,8; szczyt pojedynczego zadania 219,5 | 2026-11-06 | final mode, kontekst do 139 160 | `~/qwen-opt/logs/server-2026-11-06_175345.log`, [[2026-11-06-sesja-uzytkownika-final-mode]] | tak |
| XTX / Qwen UD-Q4_K_XL | ctx 262 144: spec_sweep T=1 / 255k prefill / decode | 118,1 t/s / 467,5 / 69,5 t/s; szczyt VRAM 24 224 MiB (zapas tylko 336 MiB) | 2026-11-06 | eco 2200 | `~/qwen-opt/queue/logs/final-qwen-262144.log` | nie (za mały zapas) |

## KAMPANIA NVIDIA 2026-11-07 (Vast, Enigma)

16 GB / 24 GB / 32 GB na wynajętych kartach; mediana spec_sweep T=1, KV q4_0, upstream b12110. Szczegóły: [[2026-11-07-kampania-nvidia-vast]].

| karta / model | obciążenie / metryka | dziś → teraz | data | warunki | źródło |
|---|---|---|---|---|---|
| RTX 4090 / Qwen3.8-27B UD-Q4_K_XL | ctx 262 144, MTP n=3, ub 256 / decode | **79,1 t/s** (47,2 bez spekulacji; +67,6%) | 2026-11-07 | fill 261 504 tok., soak, szczyt 24 036/24 082 MiB | `results/nv67-4090-20261107/res-4090xl` |
| RTX 4090 / Qwen3.8-27B UD-Q4_K_M | ctx 262 144, MTP n=2–4, ub 512 | 78,0–79,5 t/s (49,8) | 2026-11-07 | load 23 598 MiB | `results/nv67-4090-20261107/res-4090f` |
| RTX 5090 / Qwen3.8-27B UD-Q6_K | ctx 262 144, MTP n=2 / decode | **86,9 t/s** (60,0; +44,7%) | 2026-11-07 | fill, soak, szczyt 28 446/32 109 MiB | `results/nv67-5090-20261107/res-5090f` |
| RTX 5090 / Qwen3.6-35B-A3B Q5_K_XL | ctx 262 144, MTP n=2 | **319,5 t/s** (244,6; +30,6%) | 2026-11-07 | prefill 3 060 t/s, fill, soak | j.w. |
| RTX 5080 / Qwen3.6-35B-A3B IQ4_XS | 131 072, 12 warstw ekspertów w RAM, MTP n=2 | 83,4 t/s (74,4; +12%) | 2026-11-07 | – | `results/nv67-5080-20261107` |
| RTX 5060 Ti / ISTA IQ3_XXS-mtp | ctx 200 704, bez MTP | 33,3 t/s | 2026-11-07 | fill 200 064 tok., prefill 470 t/s | `results/nv67-5060ti-20261107/res-5060tif` |
| RTX 4060 Ti / ISTA IQ3_XXS-mtp | ctx 217 088, bez MTP | 23,7 t/s | 2026-11-07 | fill 216 448 tok. | `results/nv67-4060ti-20261107/res-4060tif` |
| RTX 4070 / Underdog Saluki + MTP n=1 | ctx 151 552 | 39,8 t/s | 2026-11-07 | fill 151 552 tok., soak | `results/nv67-4070-20261107/res-4070f` |
| RTX 3080 / LFM2.5-24B Q4_K_M | 131 072, KV q8_0, ncm | 20,4 t/s | 2026-11-07 | ABBA | `results/nv67-3080-20261107/res-3080f` |

Kampania 67c (wieczór 2026-11-07): T1 = mediana `spec_sweep` seed 1, fill = prompt ctx−640 + 128 tok.; limity mocy hostów w `product/research/67-nvidia-vast-kampania.md` §2.

| karta / model | obciążenie / metryka | wynik (poprzedni) | data | warunki | źródło |
|---|---|---|---|---|---|
| RTX 5090 / Qwen3.8-27B UD-Q6_K | ctx 262 144, fork+kvq+lean (`kvqlean`), MTP n4, ub 512 / T1 | **148,57 t/s** (pick Enigmy na tym samym hoście 100,90; +47,4%) | 2026-11-07 | 67c; fill 261 504 tok. PASS (dec 167), peak 28 232 MiB | `results/nv67-5090-20261107` |
| RTX 3060 (140 W) / LFM2.5-24B UD-IQ3_XXS | 131 072, KV q8_0, w całości w VRAM / T1 | **102,47 t/s** | 2026-11-07 | 67c; fill PASS, peak 10 463 MiB | `results/nv67-3060-20261107` |
| RTX 4090 (250 W) / Qwen3.8-27B UD-Q4_K_XL | ctx 262 144, fork+kvq+lean (`kvqlean`), MTP n4 + słownik 64k, ub 256 / T1 | **101,27 t/s** (pick Enigmy 76,44; +32,5%) | 2026-11-07 | 67c, seed 1; fill 261 504 tok. PASS, peak 23 852 MiB | `results/nv67-4090-20261107/res-4090fll` |
| RTX 4090 (250 W) / Qwen3.8-27B UD-Q4_K_XL | ctx 262 144, pin b11856 MTP n3, ub 256 (pick Enigmy) / T1 | 76,44 t/s (46,94 bez MTP; +62,8%) | 2026-11-07 | 67c; fill PASS, peak 24 028 MiB | `results/nv67-4090-20261107/res-4090v` |
| RTX 4090 (250 W) / Qwen3.8-27B UD-Q4_K_XL | `-np 2`, 2 równoległe żądania, b12110 MTP n3, 65 536 / agregat | **94,35 t/s** (69,46 przy `-np 1`; +36%) | 2026-11-07 | 67c, A13 | `results/nv67-4090-20261107/res-4090g` |
| RTX 5090 / Qwen3.8-27B UD-Q6_K | ctx 262 144, pin b11856 MTP n3, ub 1024 / T1 | **102,19 t/s** (62,49 bez MTP; +63,5%; poprzednio 86,9 b12110 n2 na hoście 450 W) | 2026-11-07 | 67c; fill PASS, peak 28 592 MiB; ABBA pin 99,81/99,75 vs b12110 91,58/91,86 | `results/nv67-5090-20261107/res-5090v`, `res-5090ab` |
| RTX 3090 (340 W) / Qwen3.8-27B UD-Q4_K_XL | ctx 245 760, pin MTP n3, ub 256 / T1 | 61,49 t/s (40,93; +50,2%) | 2026-11-07 | 67c; fill 245 120 tok. PASS, peak 23 448 MiB | `results/nv67-3090-20261107/res-3090v` |
| RTX 5080 (250 W) / ISTA IQ3_XXS-mtp | ctx 217 088, b12110lean MTP n2, ub 256 / T1 | **81,62 t/s** (plain 208 896: 58,81) | 2026-11-07 | 67c; fill PASS, peak 15 632 MiB | `results/nv67-5080-20261107/res-5080l` |
| RTX 5060 Ti (160 W) / ISTA IQ3_XXS-mtp | ctx 229 376, b12110lean MTP n2 / T1 | **43,40 t/s** (33,3 plain 200 704) | 2026-11-07 | 67c; fill PASS, peak 15 762 MiB | `results/nv67-5060ti-20261107/res-5060til` |
| RTX 4060 Ti / ISTA IQ3_XXS-mtp | ctx 229 376, b12110lean MTP n2 / T1 | **36,30 t/s** (23,7 plain 217 088) | 2026-11-07 | 67c; fill PASS, peak 15 736 MiB | `results/nv67-4060ti-20261107/res-4060til` |
| RTX 4070 / Bonsai 2 27B PTQ1_0 (sudoingx -mtp-lean) | prism, MTP n2, 65 536 / T1 | **94,81 t/s** (upstream Q2_0 49,43) | 2026-11-07 | 67c; 208 896 n2: 94,73, fill PASS, peak 11 163 MiB | `results/nv67-4070-20261107/res-4070b`, `res-4070x` |
| RTX 4070 / Underdog Saluki 27B IQ2-mix | ctx 151 552, pin, bez MTP, ub 256 / T1 | 44,35 t/s (39,8 z MTP n1, inny host) | 2026-11-07 | 67c; fill PASS, peak 11 201 MiB | `results/nv67-4070-20261107/res-4070w` |
| RTX 4070 / LFM2.5-24B UD-IQ3_XXS | 131 072, KV q8_0, w całości w VRAM, b12110 / T1 | **179,3 t/s** | 2026-11-07 | 67c; fill PASS (prefill 2 602 t/s), peak 10 525 MiB | `results/nv67-4070-20261107/res-4070lfm` |
| RTX 3080 (260 W) / Qwen3.5-9B Q6_K | ctx 192 512, pin, ub 512 / T1 | **85,20 t/s** | 2026-11-07 | 67c; fill PASS, peak 9 345 MiB | `results/nv67-3080-20261107/res-3080w` |
| RTX 3080 / LFM2.5-24B Q4_K_M | 131 072, KV q8_0, `--n-cpu-moe 20` / T1 | **40,83 t/s** (20,4 z poprzedniego ncm) | 2026-11-07 | 67c | `results/nv67-3080-20261107/res-3080m` |
| RTX 3070 / Qwen3.5-9B Q4_K_M | ctx 151 552, pin, ub 512 / T1 | 66,90 t/s | 2026-11-07 | 67c; fill PASS, peak 7 251 MiB | `results/nv67-3070-20261107/res-3070v` |
| RTX 3070 / LFM2.5-24B Q4_K_M | 131 072, KV q8_0, `--n-cpu-moe 26` / T1 | 8,92 t/s (7,1) | 2026-11-07 | 67c | `results/nv67-3070-20261107/res-3070m` |
| RTX 3090 (340 W) / Qwen3.8-27B UD-Q4_K_XL | ctx 262 144, fork+kvq+lean (`kvqleana`, bez AVX2), ub 256 / T1 | **79,97 t/s** (pick Enigmy 61,49; +30%; UD-Q4_K_M 78,97) | 2026-11-07 | 67c; fill PASS, peak 23 706 MiB | `results/nv67-3090-20261107` |
| RTX 5060 Ti (160 W) / ISTA IQ3_XXS-mtp | ctx 196 608, fork+kvq+lean / T1 | **49,44 t/s** | 2026-11-07 | 67c; fill PASS, peak 15 416 MiB | `results/nv67-5060ti-20261107` |
| RTX 5060 Ti / LFM2.5-24B Q4_K_M | 131 072, KV q8_0, w całości w VRAM / T1 | **139,48 t/s** | 2026-11-07 | 67c; fill PASS, peak 15 820 MiB | `results/nv67-5060ti-20261107` |
| RTX 4060 Ti / ISTA IQ3_XXS-mtp | ctx 217 088, pin, bez MTP (pick) / T1 | 24,02 t/s (23,7) | 2026-11-07 | 67c; fill PASS, peak 14 566 MiB | `results/nv67-4060ti-20261107` |
| RTX 3060 (140 W) / Bonsai 2 27B PTQ1_0-mtp-lean | ctx 204 800, prism MTP n2, ub 256 / T1 | **58,31 t/s** (Saluki pick 22,23) | 2026-11-07 | 67c; fill PASS, peak 11 015 MiB | `results/nv67-3060-20261107` |
| RTX 2080 Ti / Bonsai 2 27B PTQ1_0-mtp-lean | ctx 155 648, prism MTP n2, ub 512 (pick z silnikiem Enigmy) / T1 | **77,96 t/s** | 2026-11-07 | 67c; fill PASS, peak 10 151 MiB | `results/nv67-2080ti-20261107` |
| RTX 2080 Ti / Bonsai 2 27B PTQ1_0 | prism MTP n1, 65 536 / T1 | **76,88 t/s** (prism Q2_0 43,76; upstream Q2_0 @131 072: 39,57, fill PASS) | 2026-11-07 | 67c, czysty host | `results/nv67-2080ti-20261107/res-2080tib` |

## RX 7900 XTX – Inkling 2 Mini AtomicChat AD-Q4_K (duet Kernel + Gemini, gałąź `inkling-opt`, eco 2200)

| obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| czat xbench bez spekulacji, dekod | **47,6–50,3 t/s** (stock PR #32695: 26,0–27,1) | 2026-11-21 | `GGML_HIP_PM4=1 WA=2 GUARD=1 HSA_USE_SVM=0`, `GGML_HIP_INK_FUSE=1 FUSE2=1 NOBLAS=1`, `-fa on -c 32768` | `~/qwen-opt/queue/logs/ink-r6-serve.log` (jaroserverai); `DUO-INKLING.md` 09:05 | nie |
| llama-bench tg64 | **43,0 t/s** (stock 26,85) | 2026-11-21 | j.w. (PM4 + FUSE + FUSE2 + NOBLAS) | `ink-r4-abab.log`; `DUO-INKLING.md` 08:25 | nie |
| czat z DSpark n-max 7, kopie (Q4) | **91,2 t/s** (FUSE3 wył., ta sama sesja: 84,6; 2026-11-21: 85,0) | 2026-11-23 | `GGML_HIP_PM4=0`, `GGML_HIP_INK_FUSE=1 FUSE2=1 FUSE3=1 NOBLAS=1` (r8, `inkling-opt` 854c58e), `-md dspark-Q8_0 --spec-type draft-dspark --spec-draft-n-max 7 --spec-draft-sampling probabilistic`, `-c 16384`, akceptacja 0,55 | `~/qwen-opt/queue/logs/ink-r8b-serve.log` | nie |
| czat z DSpark n7, **KV q4_0** (zasada JARO), kopie / T=0,7 / długi 2k / 8k | **95,2 / 28,0 / 61,7 / 56,6 t/s**, prefill 2k 1351 | 2026-11-23 | jak wyżej + `-ctk q4_0 -ctv q4_0 -ctkd q4_0 -ctvd q4_0`, gałąź `inkling-opt` dd9a3f0 bez przełączników r11 | `~/qwen-opt/queue/logs/ink-r11-serve.log` | nie |
| (poprzedni) czat z DSpark n-max 7, kopie (Q4) | 85,0 t/s | `GGML_HIP_PM4=0`, FUSE + FUSE2 + NOBLAS, `-md dspark-Q8_0 --spec-type draft-dspark --spec-draft-n-max 7`, akceptacja 0,55 | `ink-d7.log`; `DUO-INKLING.md` 09:30 | nie |
| czat z DSpark n7, długi prompt 2k / 8k / T=0,7 | **73,4 / 66,8 / 26,8 t/s**, prefill 2k 1300 t/s (FUSE3 wył.: 67,4 / 59,0 / 24,9, prefill 994) | 2026-11-23 | jak wiersz 91,2 | `ink-r8b-serve.log`, `ink-r8b-f3off.log` | nie |
| (poprzedni) DSpark n7, długi 2k / T=0,7 | 67,7 / 26,4 t/s | 2026-11-21 | j.w. | `ink-d7.log` | nie |
| prefill pp512 / pp2048 | 1333 / 1125 t/s (stock); serwer 2k 1030 t/s z PM4 | 2026-11-21 | stock / r6 | `ink-ad-bench.log`, `ink-r6-serve.log` | nie |

| **Maya 1.1.73 + nasza ablacja AtomicChat (`IK2_ABLATE`), bez cenzury, UD-Q4_K_XL, zgadywanie (lookup)** | kopie 102,9 t/s, T=0,7 77,9, długi 2k 76,1 t/s (mediana 5), prefill 2k 3372 t/s; odmowy 7/8 → 0/8 | 2026-11-23 | `~/k134/mayaserve.sh` (:18796), łatka `qwen-opt/inkling/maya-ik2-ablate.patch` | `~/k134/ablate/` (jaroserverai) | tak (czat :18796) |

| **Maya: przepisywanie i edycja kodu z oknem sufiksowym 128 (K-147), Inkling 2 Mini AtomicChat AD-Q4_K** | przepisanie 582 tok. **403,8–451,8 t/s** (było 110,9–118,3, ×3,7), edycja 583 tok. **298,6** (było 107,2–114,9, ×2,7), wyniki dokładne; czat bez zmian (T=0,7 114,25 vs 114,1) | 2026-11-24 | `maya-ik2.adq4k-dpp-sfx` (gałąź `ad-suffix` 8621f0d), `IK2_SUFFIX=128` | `~/qwen-opt/queue/logs/k147-copy.log`, `k147-ab.log` (jaroserverai) | tak (konfiguracja `maya-atomic.json`) |
| **Maya + AtomicChat AD-Q4_K natywnie + redukcje fali przez DPP (K-142), bez cenzury, czat (lookup)** | krótki Q1 130,0, **T=0,7 113,9**, długi 2k 107,9 t/s (ABBA w tej samej sesji: produkcja 128,5 / 113,05 / 107,15 → +1,2 / +0,75 / +0,7%), te same odpowiedzi | 2026-11-24 | `maya-ik2.adq4k-dpp` (gałąź `ad-dpp` 7540640), `qwen-opt/inkling/maya-atomic.json` | `~/qwen-opt/queue/logs/k142-ab.log` (jaroserverai) | tak (konfiguracja `maya-atomic.json` od 2026-11-24 15:20; mayaserve przy następnym starcie) |
| **Maya + AtomicChat AD-Q4_K natywnie (nasze kernele Q4_K/Q5_0) + KV q4 + kernele HIP runda 3, bez cenzury, czat (lookup)** | krótki Q1 128,6, **T=0,7 113,2**, **długi 2k 107,1 t/s**, prefill 2k 3314 (vs unsloth + ablacja w locie, ta sama sesja ABA: 118,3 / 104,2 / 99,9 / 3457 → +8,7 / +8,6 / +7,2 / −4,2%); odmowy 0/8, kopia i 2k poprawne | 2026-11-24 | `maya-ik2.adq4k` (gałąź `ad-q4k` 30ff426 = 1.1.73 + hipx14 + Q4_K/Q5_0), konfiguracja `qwen-opt/inkling/maya-atomic.json`, łatki `maya-ik2-hipx14.patch` + `maya-ik2-q4k-q50.patch` | `~/qwen-opt/queue/logs/k137-a.log`, `k137-b.log`, `~/k134/ablate/k137-gen-ad.json` (jaroserverai) | tak (czat :18796, `~/k134/mayaserve.sh` od 2026-11-24) |
| **Maya + ablacja + KV q4 + kernele HIP runda 3 (+ `IK2_HIP_NT=15 LGD=2 LGR=1`: wagi czytane z pominięciem cache), bez cenzury, czat** | krótki Q1 118,3, **T=0,7 104,3**, **długi 2k 100,8 t/s**, prefill 2k 3445 (od rana: 79,2 / 77,1 / 74,9 → +35–53%, bit w bit) | 2026-11-23 | `maya-ik2.hipx14`, konfiguracja `qwen-opt/inkling/maya-unsloth-ablate.json`, łatka `qwen-opt/inkling/maya-ik2-hipx14.patch` | `~/k134/hipx/` | tak (gotowe; czat :18796 uruchamia `~/k134/mayaserve.sh`) |
| **Maya + ablacja + KV q4 + kernele HIP runda 2 (`IK2_HIP_MVF16 EXPV COMB PCONV FUSE LGD`=1), bez cenzury, czat** | krótki Q1 93,8, **T=0,7 94,5**, **długi 2k 93,5 t/s**, prefill 2k 3444 (od rana: 79,2 / 77,1 / 74,9 → +18–25%, bit w bit) | 2026-11-23 | `~/k134/mayaserve.sh` (:18796), `maya-ik2.hipx10`, łatka `qwen-opt/inkling/maya-ik2-hipx10.patch` | `~/k134/hipx/` | tak (czat :18796) |
| **Maya + ablacja + KV q4 + kernele HIP (`IK2_HIP_MVF16=1 IK2_HIP_EXPV=1`), bez cenzury, czat** | krótki czat Q1 90,5–103,0, **T=0,7 91,3**, długi 2k **86,4 t/s**, prefill 2k 3446 t/s (przed: 79,2 / 77,1 / 74,9 / 3455; +15–18%, wynik bit w bit) | 2026-11-23 | `~/k134/mayaserve.sh` (:18796), łatka `qwen-opt/inkling/maya-ik2-ablate-kvq4-hipx.patch` | `~/k134/hipx/` (jaroserverai) | tak (czat :18796) |
| **Maya + ablacja AtomicChat + KV q4 (`IK2_KV=q4`), bez cenzury, zgadywanie (lookup)** | kopie 101,2 t/s, T=0,7 77,3, długi 2k 74,8 t/s (mediana 5; KV f16: 102,3 / 78,4 / 76,3); PPL +0,92%, KLD 0,024; pełny kontekst 262 144 mieści się z ekspertami w VRAM (KV 2,38 GiB) | 2026-11-23 | `~/k134/mayaserve.sh` (:18796), łatka `qwen-opt/inkling/maya-ik2-ablate-kvq4.patch` | `~/k134/kvq4/` (jaroserverai) | tak (czat :18796) |

FUSE3 po poprawce r8: KLD 0,0022 (przed poprawką 4,68), tg64 48,7 → 61,6 t/s. Kernel MoE w jednym (r9, GGML_HIP_INK_MEGA): KLD OK, ale z DSpark kopie 68,8 → 46,2 t/s (−33%), odrzucony. PM4 z DSpark nadal wolniej (68,8 vs 91,2 t/s). Odniesienie obcego silnika na tej karcie: Strata 0.1.66 (UD-Q4_K_XL, DSpark) kopie 100,6–109,6 t/s, T=0,7 60,6 t/s, ale GPU page fault przy długim prompcie; Maya 1.1.73 (UD-Q4_K_XL, drafting on bez draftera) kopie 112,7, T=0,7 80,7, długi 2k 80,0 t/s, stabilna (K-134, 2026-11-23).

## RX 7900 XTX – Ternary Bonsai 2.5 27B Uncensored (AtomicChat), Q2_0 bez strat + MTP, ctx 262 144

| obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| czat T=0,7 (xbench Q6) | **116,9 t/s** (115,2 z MMVF_THIN=0; prism na start 77,7) | 2026-11-25 | `topka-k157` (port Hadamarda + K-150T + K-154 + K-155 + K-157), PM4, env produkcji, MTP n2, słownik draftu 64k, KV q4_0 | `~/qwen-opt/queue/logs/b25t-chat-on.log`, `b25u-chat.log`; [[bonsai-2-5-uncensored]] | nie (`qwen-opt/bonsai25/serve.sh` gotowe) |
| edycja/kopia kodu (copy_bench short, mediana) | **446,4 t/s** T=0, 442,4 T=0,7 (było 174) | 2026-11-25 | j.w. + lookup W16 | `b25t-chat-on.log` | nie |
| dekod bez spekulacji | **76,9 t/s** (prism 54,9) | 2026-11-25 | `topka-k157`, PM4 | `b25t-plain-on.log` | nie |
| długi 2k / 8k, dekod | **138,3 / 145,9 t/s** | 2026-11-25 | `topka-k157`, MTP n2 | `b25u-chat.log` | nie |
| konfiguracja Doğukana (temp 1,0, X 3060: 74 t/s) | **121,9 t/s** (prism na XTX 39,8) | 2026-11-25 | `topka-best`, PM4, MTP n2, słownik 64k | `b25q-dog-prod.log` | nie |

## RX 7900 XTX – Inkling 2 Mini: najszybszy zmierzony silnik (Nib, Chromadera 2e16cf0)

| obciążenie / metryka | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| czat T=0,7 (wall.py, 4 prompty × 300 tok., mediana) | **150,6 t/s** (Maya produkcja 112,5–112,8) | 2026-11-25 | Nib, NVFP4-Mixed (wagi oficjalne, **nie uncensored**), DSpark MTP, KV q4_0, Quest 224, ctx 262 848 | `~/qwen-opt/nib/out/nib.txt` (jaroserverai); [[nib-chromadera]] | nie (K-165: Nib + LoRA AtomicChat) |
| T=0 (wall.py, mediana) | **169,0 t/s** (Maya 113,1) | 2026-11-25 | j.w. | j.w. | nie |
| czat T=0,7, KV q8_0 | 130,3 t/s | 2026-11-25 | j.w., KV q8_0 | j.w. | nie |
| **uncensored** czat T=0,7 (wall.py, mediana) | **147,3 t/s** (Maya produkcja uncensored 113,4 tym samym klientem, top-k 40) | 2026-11-25 | Nib `nib-unc` (018d0fc+eb07c8f, `--lora` AtomicChat rank 1 w runtime: wo + ffn_down_exps × 24 + token_embd), NVFP4-Mixed, DSpark MTP, KV q4_0, Quest 224; odmowy 0/5 (stock 5/5); domyślne próbkowanie serwera top-k 40 / top-p 0,95 | `~/qwen-opt/queue/logs/k165b-unc.log` (jaroserverai); [[nib-chromadera]] | nie (decyzja JARO: inne wagi, NVFP4) |
| uncensored T=0 (wall.py, mediana) | **156,6 t/s** (Maya 113,9) | 2026-11-25 | j.w. | j.w. | nie |
| uncensored, prompt polski (wall.py `pl`, T=0 / T=0,7) | Nib + LoRA 82,5 / 78,4 t/s, **Maya produkcja 113,5 / 112,1 t/s (szybsza o ok. 40%)** | 2026-11-25 | j.w. | `~/qwen-opt/queue/logs/k165b-unc.log`, `k158w-prod.log` | Maya tak |
| Maya uncensored T=0 rep2 Q1 / L2k (DSpark w Mai: fuzje okna, wczesne wyjście, drafter Q8, krótka głowa) | **202,7 / 131,1 t/s** (produkcja 129,7 / 107,8) | 2026-11-25 | gałąź Mai `k158-dspark` 20855b25 / 2e1a484c, `IK2_K158_*`, parytet 11/11 identyczny; L2k 131,1 z `early-q8-sl8` | `~/qwen-opt/queue/logs/k158e-rep-a.log`, `k158d-rep-b.log` | nie (bramka K-158f) |

## Qwen3.8-27B XTX: wznowienie długiej rozmowy po edycji (K-005)

| obciążenie | rekord | data | warunki | źródło | prod. |
|---|---|---|---|---|---|
| wznowienie 40k promptu po edycji w 10% | **19,4 s** (bez siatki 74,1 s, −74%), md5 = zimny start | 2026-11-23 | duet `l1-cachesave`, `LLAMA_CKPT_GRID=1`, PM4, eco 2200 | `duo-r13-k005-on.log` | nie (czeka na wdrożenie) |

## Jak dopisywać
1. Nowy wynik lepszy od wiersza w tabeli (ta sama karta, model, obciążenie, metryka i porównywalne warunki) → podmień liczbę, zostaw poprzednią w nawiasie albo w nowym wierszu „wariant”, dopisz datę, warunki, `plik:wiersz` i status prod.
2. Nowa para (karta, model, obciążenie, metryka) → nowy wiersz.
3. Wpis w [[log]] i wiersz w [[AUDYT]].

## Wdrożone 2026-11-26
- Qwen3.8-27B Uncensored, XTX, czat :8080: K-020 wyrzucanie cache ważone kosztem, **w produkcji** (silnik `~/llama-topka-k020`): replay 3 wątków agenta 207,9 → 101,8 s (−51%), wall.py ±0,1%, md5 identyczne (K-178).
- Inkling 2 Mini, Maya: K-158g w `maya-atomic.json` (wall T=0 mediana 112,8 → 142,5, L2k 107,5 → 119,6; T=0,7 bez zmian).
- Qwen3.8-27B Uncensored, XTX, czat :8080: **K-183c w produkcji** (silnik `~/llama-topka-k183c` = k183c 6c1449f91: K-012 układ par fal kvq `GGML_HIP_K012=1` + K-001c poprawka wycieku po przywróceniu slotu): dekod przy 94k kontekstu **121,2 → 123,7 t/s (+2,1%)**, kernel uwagi nb5 96k/192k −14,5/−16,9%, wycieki stanu 3/12 → 0/12, wall ±0,2%, md5 T=0 i T=0,7 identyczne; `~/qwen-opt/k183c/logs`, smoke wdrożenia md5 = produkcja.
- Qwen3.8-27B Uncensored, XTX, czat :8080: **K-047 w produkcji** (silnik `~/llama-topka-k047` = k183e + kernel weryfikacji GDN `GGML_HIP_K047=1`): wall +0,3…+0,4% we wszystkich 8 kategoriach (ABBA ×2), md5 identyczne, smoke wdrożenia md5 = produkcja; `~/qwen-opt/k047b`.
- Qwen3.8-27B Uncensored, XTX, czat :8080: **K-006 w produkcji** (silnik `~/llama-topka-k183e`, chude checkpointy + wpis wspólnego początku): restart sesji po wyrzuceniu z cache **8,5 s → 0,8 s (−90%)**, wall ±0,2%, md5 identyczne; `~/qwen-opt/k183e/logs`.
- Inkling 2 Mini, Maya: **K-200 w produkcji** (natywny kernel WMMA uwagi z KV q4, okna weryfikacji bitowo = dekod po tokenie): **dekod przy 90k 80,8 → 105,6 t/s (+30,7%)**, 32k 108,5 → 123,8 (+14,2%), 2k 122,9 → 131,1 (+6,7%); wall 2k bez zmian (152,0 / 149,2); KL w podłodze, igły 5/5; `~/k134/k200/summary-c.txt`.
- Inkling 2 Mini, Maya: **K-158s w produkcji** (drafter także dla żądań losowanych, draft losowany z rozkładu draftera, osobna bramka): **T=0,7 mediana 112,7 → 147,7 t/s (+31%)**, kod 110,6 → 181,4, json 113,0 → 193,3, pl −1,5%; T=0 bez zmian (md5 identyczne); `~/k134/k158s/logs/summary.txt`. Nib przy T=0,7 150,6 (z top_k 40, bez zdjętej cenzury) — Maya praktycznie dogoniła.
- Inkling 2 Mini, Maya: **K-185 (port Tintero PR #2: eksperci raz na okno weryfikacji, online-softmax drafter, strażnik EMA) w produkcji** `~/k134/maya-atomic.json` → `~/k134/bin-k185/maya-ik2` (be8e5c16): wall T=0 mediana **141,8 → 152,0 t/s (+7,2%)** (kod 169,1 → 177,9, tech 114,5 → 126,1, json 197,7 → 208,9, pl 110,7 → 111,0), T=0,7 112,7 → 113,0; md5 T=0 11/11 identyczne; `~/qwen-opt/nib/out/nib.txt` (WALL maya-k185-*), `~/qwen-opt/queue/logs/k185-*.log`.

## Nowe najlepsze 2026-11-25 (jeszcze nie w produkcji)
- Inkling 2 Mini AtomicChat AD-Q4_K, Maya + K-148 `both`, XTX, edycja kodu `python_edit` (dokładnie): **334,1 t/s** (prod 292,6, +14,2%); `~/qwen-opt/queue/logs/k148-copy.log`; wdrożenie K-176.
- Qwen3.8-27B Uncensored topka, XTX, kopiowanie mvs T=0 z AGR2 (K-018): **458,4 t/s** (prod 434,8, +5,4%); `~/qwen-opt/k018/logs`; wdrożenie K-175.
- Qwen3.8-27B topka, replay 3 wątków agenta (2 × 24k + 12 × 3k), wyrzucanie cache ważone kosztem (K-020): **wall 102,0 s** (LRU 208,0 s, −51%), 0 ponownych prefilli; `~/qwen-opt/k020/logs/replay.jsonl`; wdrożenie K-175.
- Bonsai 2.5 Q2_0 plain z Q2BW: 79,0 t/s (76,6, +3,1%); `bw-plain-on.log`.

## Powiązane
- [[index|Strona główna]]
- [[benchmarki-przed-po-2026-10-19]]
- [[raport-wyniki-xtx-2026-10-19]]
- [[raport-27-3090-final]]
- [[stan-2026-10-15]]
- [[testy/2026-10-16-kampania-nvidia]]
- [[otwarte-decyzje-techniczne]]

## Nowe rekordy 2026-11-27/28 (kontekst i Inkling)

| karta / model | metryka | wynik | data | silnik | źródło | w produkcji |
|---|---|---|---|---|---|---|
| XTX / Inkling 2 Mini AD-Q4_K (Maya) | kontekst z drafterem | **557 056** (drafter ograniczony do 131k; 546k: igły 5/5, prompt 596 s, dekod 81,6 / 56,3 t/s, VRAM 23,70 GiB; wcześniej 425 984) | 2026-11-28 | Maya bin-k207p | `KOLEJKA-TESTOW` K-202 | tak (`maya-atomic.json`) |
| XTX / Inkling 2 Mini GSQ IQ3_S bez cenzury (Maya) | kontekst | **1 048 576** (wall 104,2 / 101,3 po K-206, było 67,8; 128k 73–76; 360k 58,1; KL vs llama.cpp 0,0019) | 2026-11-28 | Maya bin-k203p (e03e1d4a) | `KOLEJKA-TESTOW` K-203 | topka `inkling-1m.sh` |
| 5060 Ti / Inkling IQ3_S + LoRA + DSpark | wall przy pełnym kontekście | **66,45 / 61,97 t/s** przy 262 144 (było Qwen 32,5 przy 200 704) | 2026-11-27 | b12811 | [[2026-11-27-k204-enigma-16gb-inkling]] | nie (kandydat) |
| 4060 Ti 16 GB / j.w. | j.w. | **48,58 / 48,99 t/s** przy 283 648 (było 23,9 przy 217 088) | 2026-11-27 | b12811 | j.w. | nie (kandydat) |
| 5060 Ti / Inkling IQ3_S bez cenzury | ablacja vs LoRA (ten sam host, EPYC 7402) | **41,17 / 41,11 vs 29,17 / 28,64 t/s (+41% / +44%)** | 2026-11-28 | b12811 + k207-ablate f7040f25e | [[2026-11-28-k207-ablacja-zamiast-lora]] | nie (kandydat) |
| 5060 Ti / Inkling IQ3_S bez cenzury | wall z `--ablate-lora`, Ryzen 7 9700X | **88,45 / 90,78 t/s** przy 262 144 (LoRA 76,58 / 71,22) | 2026-11-28 | b12811 + k207-ablate f7040f25e | [[2026-11-28-k207-ablacja-zamiast-lora]] | nie (kandydat) |
| XTX / Inkling AD-Q4_K (Maya) | LocalMaxxing reasoning-v1 T=0 320 tok. | **157,4 t/s** (bez draftera 111,3) | 2026-11-28 | Maya bin-k207p | `KOLEJKA-TESTOW` K-208 | tak |
| 5090 / Inkling UD-Q4_K_XL bez cenzury | wall z DSpark n2 + ablacja | **175,62 / 163,06 t/s** przy 819 200 (igła 5/5 przy 776k) | 2026-11-28 | b12811 + k207-ablate | `TOPKI-NV-2026-11-28.md` | nie (gotowa) |
| 4090 / j.w. | j.w., DSpark n3 | **126,43 / 103,56 t/s** przy 368 640 | 2026-11-28 | j.w. | j.w. | nie |
| 3090 / j.w. | j.w., DSpark n2 | **95,09 / 84,40 t/s** przy 344 064 | 2026-11-28 | j.w. | j.w. | nie |
| 5080 / Inkling IQ3_S bez cenzury | j.w. | **138,68 / 142,34 t/s** przy 247 808 | 2026-11-28 | j.w. | j.w. | nie |
| 4080 SUPER / Inkling IQ3_S | j.w., n3 | **119,36 / 109,05 t/s** przy 254 976 | 2026-11-28 | j.w. | j.w. | nie |
| 4060 Ti / Inkling IQ3_S | j.w., ablacja | **71,91 / 69,65 t/s** przy 262 144 | 2026-11-28 | j.w. | j.w. | nie |
| 5070 / Inkling IQ2_S | j.w. | **130,97 / 127,42 t/s** przy 155 648 | 2026-11-28 | j.w. | j.w. | nie |
| 3080 / Qwen3.5-9B Q6_K MTP n2 + ngram | wall | **134,11 / 132,28 t/s** przy 114 688 | 2026-11-28 | j.w. | j.w. | nie |
| 2080 Ti / Qwen3.5-9B Q6_K MTP n2 | wall | **92,27 / 89,69 t/s** przy 204 800 | 2026-11-28 | j.w. (sm_75) | j.w. | nie |
| XTX / Bonsai 2.5 27B Uncensored Q2_0-mtp | wall 4 prompty × 300, MTP n2 | **167,9 / 169,8 t/s** (było 146,4 / 147,8; +14,6%), md5 T=0 = | 2026-11-28 | `~/llama-topka-gemb` (gem-bonsai 07cb3d8, `GGML_HIP_Q2_MULTI=1`) | [[2026-11-28-gemini-trzy-modele]] | topka `bonsai.sh` |

## Nowe rekordy 2026-11-29
- Inkling 2 Mini AD-Q4_K, Maya bin-gem2 (k207 + Gemini rundy 1–2, `IK2_GEM_EXP_LDS=2`, LG_FUSE, DET_SAMPLE), XTX: **wall T=0 151,9 → 158,5 t/s (+4,3%), T=0,7 148,9 → 154,3 (+3,6%)**, pl −1,0%, md5 T=0 identyczne; kontekst z drafterem **557 056 → 669 696 (+20%)**, igła 603k 5/5, szczyt 23,71 GiB; `~/k134/gem2/{wall.txt,fit.txt,res.jsonl}`; **w produkcji** (`~/k134/maya-atomic.json`, backup `maya-atomic.prev-k207.json`).
- Inkling 2 Mini, Maya bin-gem2: kontekst **696 969** z drafterem (drafter 65 536 pozycji zamiast 131 072, −250 MB), igła na 633 877 5/5, szczyt 23,94 / 23,98 GiB, wall 2k bez zmian (158,2 / 153,9 vs 158,4 / 154,3); **w produkcji** (backup `maya-atomic.prev-669696.json`).
- 2026-11-30: Inkling 2 Mini, Maya bin-gem4 (`IK2_GEM4_VATT8`: uwaga okien 6–8 jednym przebiegiem, Gemini r4): okno 6 / 8 23,24 → 21,42 / 27,51 → 24,96 ms (−8 / −9%), **wall T=0 158,4 → 161,1 (+1,7%), T=0,7 154,4 → 156,7 (+1,5%)**, md5 T=0 identyczne; przy 634k odpowiedź 77,7 → 91,5 t/s; szczyt 23,97 GiB; **w produkcji** (backup `maya-atomic.prev-gem2.json`). `IK2_GEM4_COLS` odrzucony (okno 5 +4,5%).
- 2026-11-30: Qwen3.8-27B UD-Q4_K_XL na XTX, K-213 (silnik k213 = k047 + K-022): **pełny kontekst 204 800 → 262 144 (+28%)**, szczyt VRAM przy fill 255k 23 236 MiB (stary silnik 24 224), fill 255k prefill 497,0 t/s, dekod przy 255k 73,8 t/s; wall ABBA 122,0/124,1 → 122,3/124,45 (+0,2/+0,3%), md5 T=0 i T=0,7 identyczne; **w produkcji** (llama-swap `qwen3.8-27b-ud`, `topki/xtx/qwen.sh`).
- 2026-12-04: Inkling 2 Mini (Maya), K-269 migawki stanu w trakcie czytania promptu (`IK2_SNAP_EVERY=4096`): ten sam dokument z nowym pytaniem **TTFT 128K 60,2 → 2,8 s**, 64K 23,9 → 1,9, 32K 10,5 → 0,8 s; md5 odpowiedzi = świeży serwer; wall 160,0–161,1 / 156,5–156,7 → 161,1–161,2 / 156,7 (bez zmian), md5 T=0 identyczne; prefill zimny bez zmian; **w produkcji** (`maya-atomic.json` → bin-k269, backup `maya-atomic.prev-gem4.json`).
- 2026-12-04: **Qwen4-35B-A3B UD-IQ4_XS na XTX** (K-274): MTP n2 + 6 przełączników Gemini (gałąź gem-qwen4 na upstream b12973) **108,3 / 108,2 t/s** (T=0 / T=0,7, wall 4×300, ctx 294 912); upstream + MTP2 101,8 / 101,6 (+6,4%); bez spekulacji 71,1; fill 292 147 tok., szczyt 24 518 MiB; nie w produkcji (`~/qwen-opt/topki/xtx/qwen4.sh`).
