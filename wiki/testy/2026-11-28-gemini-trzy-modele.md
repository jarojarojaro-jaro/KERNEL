---
typ: test
tags: [testy, gemini, xtx, qwen, bonsai, inkling, maya, mmvq, q2_0]
aktualizacja: 2026-11-28
zrodlo: ~/qwen-opt/gemq/res/summary.txt, ~/qwen-opt/gemb/res/summary.txt, ~/k134/gemi/summary.txt (jaroserverai); kod ~/praca/gem-{qwen,bonsai,inkling}/src (Jarva), RACE.md
status: aktualne
---
# 2026-11-28: trzy sesje Gemini 4 Neon High na trzech modelach (Qwen, Bonsai, Inkling), pomiar na XTX

**Bonsai 2.5 dostał bezstratne +14,6%: przełącznik `GGML_HIP_Q2_MULTI=1` (MMVQ Q2_0 dla 2–8 kolumn weryfikacji MTP) daje wall 146,4 → 167,9 t/s przy T=0 i 147,8 → 169,8 przy T=0,7, md5 T=0 identyczne, KLD = produkcja; wdrożone w topce `bonsai.sh`. Qwen: żaden przełącznik nie przeszedł (spadki −3…−7% albo inne md5). Inkling: `IK2_GEM_EXP` +3,3% przy T=0, ale T=0,7 niestabilne — do sprawdzenia.**

Warunki: XTX gfx1100, ROCm 10.0, wall = 4 prompty × 300 tok. ABBA, md5 T=0 vs produkcja, test-backend-ops, KLD llama-perplexity. Gemini pisał kod w kopii źródeł (zasada: przełącznik domyślnie wyłączony), Kernel z podagentami budował, poprawiał błędy (Bonsai: pragma `fp contract(off)` na całe pliki zmieniała kernele przy wyłączonych przełącznikach; Qwen: GDN_CHUNK psuł stan przy w=496, błąd szablonu STREAM_R) i mierzył.

## Bonsai 2.5 27B Uncensored (topka-k157 → `~/llama-topka-gemb`, gem-bonsai 07cb3d8)
| ramię | wall T=0 | wall T=0,7 | md5 T=0 | kopia mvs |
|---|---|---|---|---|
| produkcja | 146,4 | 147,8 | ref | 448,5 |
| **Q2_MULTI** | **167,9 (+14,6%)** | **169,8 (+14,8%)** | = | – |
| Q2_STREAM | 156,1 (+6,6%) | 157,9 | = | – |
| STREAM+MULTI | 156,1 | 158,4 | = | 453,8 |
| wszystkie 6 | 155,6 | 158,8 | ≠ (pl, tech: `FA_D256_KQ4`) | 448,7 |
- Mikrobench MUL_MAT q2_0: n=4 −17…−20%, n=8 −28…−30% czasu; n=1 i n≥9 bez zmian. STREAM nadpisuje MULTI (dlatego STREAM+MULTI = STREAM).
- Prefill bez zysku (`Q2_MMQ_OPT`/`CFG`: 249k 478 vs 481 t/s). `FA_D256_KQ4` −1 GB VRAM, ale KLD 0,00065 i inne md5.
- Kontekst: serwer startuje przy 640k (23,5 GB), lecz model ma natywne 262 144 pozycji, więc topka zostaje przy 262 144.

## Qwen3.8-27B Uncensored (k047 → gem-qwen 250465e)
- Kontrola (build Gemini bez przełączników) = produkcja (md5 =); różnica wall P 120,1 vs G 125,2 to rozrzut biegów produkcji (P: 117,7–132,7 kod).
- `MMVQ_STREAM_R` −1,5% vs kontrola, `KVQ_FAST` −3…−8%, `FA_D256_KQ4` inne md5 (KLD 0,0084 przy podłodze 0,0090, −1 GB VRAM), `GDN_CHUNK` prefill 925 → 846 t/s i inne md5. **Odrzucone wszystkie.**

## Inkling 2 Mini (Maya bin-k207p → bin-gemi 125d92a)
- Testy kerneli 432 ok; okna weryfikacji dokładne we wszystkich ramionach; `IK2_GEM_FA64` zmienia odpowiedź od tokenu 36 (odrzucone).
- Wall T=0: produkcja 151,9 → `EXP` 157,0 (+3,3%), wszystkie 159,6 (+5,0%); T=0,7: 148,9 → 152,0 (+2,0%) / 151,1; md5 T=0 = produkcja, ale T=0,7 tech różny nawet między biegami tego samego ramienia (do zbadania przed wdrożeniem).
- Kopia: `SFX` −13% (454,6 → 395,0) — odrzucone. Prefill (`RMOE64`) i VRAM: wyniki gemi2 w toku.

## Na później
- Inkling `IK2_GEM_EXP`: powtórzyć T=0,7 z ustalonym ziarnem; jeśli deterministyczne, wdrożyć (+2–3%).

## Test u nas
Zrobione (gemq, gemb, gemi). Bonsai wdrożony w topce; smoke startu w kolejce.

## Powiązane
- [[bonsai-2-5-uncensored]]
- [[TOPKI]]
- [[lekcja-fma-kontrakcja-bitowa-zgodnosc]]
