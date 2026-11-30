---
typ: llm
tags: [llm, qwen, looped-transformer, adapter, myslenie, telegram]
aktualizacja: 2026-11-30
zrodlo: github jasontitus/loopedqwen (7c8cecc, 2026-11-29; README, docs/ESTIMATION_POSTMORTEM.md); hf.co/sliderforthewin/Looped-Qwen3.8-27B (karta modelu, pliki ckpt_final 240 MB, v3.1/ckpt_200, model-mtp 810 MB); x.com/OLDPANN/status/2127028799472803923
status: aktualne
---
# Looped Qwen3.8-27B: adapter 240 MB powtarza warstwy 24–39, myślenie krótsze o połowę

**Zamrożony Qwen3.8-27B z adapterem 62,8M parametrów (0,23%; WorkspaceEntry + CrossPassMixer + LoRA rank 16 bramkowana per przebieg) przepuszcza warstwy 24–39 T razy (T=1 bit w bit jak baza, T=3 = 96 warstw efektywnie); autor podaje −49…−73% tokenów myślenia przy trafności od −4,6 do +6,3 pp. Dla nas to zmiana modelu (decyzja JARO), wymaga portu do silnika, a mierzyć trzeba czas do odpowiedzi, nie t/s.**

## Liczby autora (80k tokenów, T=1,0, EvalScope/EvalPlus, jeden bieg)
| test (n) | baza T=1 | looped T=3 (ω=0) | tokeny |
|---|---|---|---|
| LiveCodeBench v6 (175) | 72,6% (31 566 tok., 39 obcięć na 80k) | 78,9% (15 117) | −52% |
| AIME 2024 (30) | 93,3% | 96,7% (T=2) | −53% |
| AIME 2025 (30) | 90,0% | 86,7% | −49% |
| MMLU-Pro (500) | 82,2% | 83,2% | −68% |
| GPQA Diamond (198) | 86,9% | 82,3% | −73% |
| HumanEvalFix (164) | 98,8% | 95,1% | −90% |

- Część zysku LCB to mniej obciętych odpowiedzi (39/175 bazy dobiło do 80k), jak w [[inkblot-rse-looper]]: krótsze myślenie mieści się w limicie. GPQA, AIME 2025 i HumanEvalFix tracą.
- Szybkość autora: M5 Max, MTP skalibrowane (3,57 tok./rundę) 36,7 vs 37,1 tok/s bazy przy T=2. Kwanty 4-bit i Bonsai 1,76-bit z tym samym adapterem bez dotrenowania (Hard-18, n=18: 38,9 → 50,0%).

## Co to znaczy dla nas (rachunek, przypuszczam)
- Dekod XTX jest ograniczony pasmem: 16 z 64 warstw czytanych T razy = +25% (T=2) / +50% (T=3) odczytu wag na token, więc Qwen 126 t/s → ok. 100 / 85 t/s przed spekulacją. Czas do odpowiedzi przy −52% tokenów: ×0,48 × 1,5 ≈ 0,72 (−28%) na kodzie, przy −68% (MMLU-Pro) ≈ −50%.
- KV: w pętli są 4 warstwy pełnej uwagi z 16 (hybryda GDN 3:1), każdy przebieg ma własny KV i stan GDN: +25% KV przy T=2, +50% przy T=3; przy 262 144 kontekst się skurczy (Qwen ma dziś 23,3 GB szczytu).
- Nasz Qwen produkcyjny to Uncensored (orca): adapter trenowany na bazie BF16, zgodność bez pomiaru KLD nieznana.
- Silnik: llama.cpp nie ma tej architektury; port do forka = pętla warstw z osobnym KV/stanem per przebieg, adapter i ich głowica MTP. Wzór pętli mamy w Mai (Inkling 2 Mini to ta sama idea).
- Lekcja na miarę: przy modelach myślących liczy się czas do odpowiedzi i trafność, nie t/s; Inkblot (−24% tokenów) i Looped (−52%) dają więcej niż każdy kernel z ostatnich rund (+1,7%).

## Test u nas
[[KOLEJKA-TESTOW]] K-263: najpierw jakość i tokeny bez XTX (vLLM z ich wtyczką na A100 80 GB, Colab, po zgodzie na koszt), port do forka dopiero po wygranej.

## Na później
- LoopCD-Hidden (Apple, arXiv 2610.02185): +3,2 pp przy 0 dodatkowych FLOP; sprawdzić, czy Maya (Inkling, pętla natywna) może to użyć bez dotrenowania.
- Ten sam adapter na Bonsai 1,76-bit (autor: zero-shot działa): kandydat dla Enigmy 12/16 GB, jeśli etap 1 K-263 wypadnie dobrze.

## Powiązane
- [[inkblot-rse-looper]]
- [[inkling-2-mini]]
- [[sensenova-loop-9b]]
