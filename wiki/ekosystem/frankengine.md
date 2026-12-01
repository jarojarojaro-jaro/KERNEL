---
typ: ekosystem
tags: [ekosystem, frankengine, inkling, nvidia, blackwell, dflash2, cert-head, spekulacja]
aktualizacja: 2026-11-29
zrodlo: github alexintosh/Frankengine @7230a25 (2026-11-29): docs/BENCHMARKS.md, RTX5090_AGENT_RUNBOOK.md, reports/arch06a_dflash2_drafter.md, kernels/head/cert_head.cu; HF incoai/Inkling-2-Mini-DFlash2
status: aktualne
---
# Frankengine: silnik CUDA dla Inklinga 2 Mini na Blackwellu

**Silnik tylko na Blackwell (sm_100a/120a/121a). Tryb bitowo dokładny PICO12+CERT_HEAD daje 385 t/s c1 na RTX PRO 6000 i 77,1 na GB10, tryb FP8 410 / 89 t/s. Większość przewagi to FP4/FP8 i batch, czego na gfx1100 nie ma. Bez straty do Mai przenoszą się: certyfikowana głowica (K-246), szerokość okna przez DP (K-247) i drafter DFlash2 (K-248).**

## Mechanizmy
| mechanizm | liczba | bez straty | na gfx1100 | u nas |
|---|---|---|---|---|
| CERT_HEAD | tania głowica-proxy plus ograniczenie Cauchy'ego-Schwarza ‖w−p‖·‖x‖ per wiersz; wiersze bez szans na wygraną pomijane, reszta liczona dokładnie; −2,3…2,5 ms/krok na GB10 | tak, argmax bit w bit, tylko T=0 | tak | brak → K-246 |
| DpWidthPolicy (EXP-049) | szerokość okna weryfikacji wybierana DP, GB10 97,0 → 99,9 (+3%), kod +9,5% | tak | tak | SpecCtl częściowo → K-247 |
| DFlash2 (incoai, 5 warstw, okno 2048) | akceptacja 3,9–5,0 vs DSpark 2,95–3,66 (H200, T=1); GB10 Chat +32%; DSpark wygrywa przy 2K i 32K; draft 3,2–3,8 ms vs 1,4 ms | tak | port HIP | brak → K-248 |
| odrzucanie bez bufora logitów | +7,4% solo przy T=0,8 względem ich nieścisłej wersji | tak | – | mamy dokładne odrzucanie (K-158s); u nas T=0,7 149,2 vs T=0 152,0, więc zostaje ≤2% |
| AngelSpec D-cut | przydział wierszy weryfikacji w batchu (θ=0,15), c24 +30,8% | tak | przy c1 to zwykły próg ∏p | mamy |
| chunk prefillu 2048 → 8192 | +18,8% przy 8K, +1,3% przy 128K | tak | tak | mały zysk dla nas |
| drzewo 16 węzłów na drobnych ekspertach | nieopłacalne: unikalnych ekspertów 30,6 → 45,3 (DEAD-01) | – | – | potwierdza nasz łańcuch |
| PICO12, FP8, NVFP4 | – | PICO12 tak, ale tylko BF16 | nie | nie dotyczy |

- **Błąd Gumbela (EXP-032):** `float(16777215)+0.5f == 2^24` daje u=1, a z tego klucz +inf, co psuło 1,19% tokenów przy T>0.
- **Maya bazowa (1.1.73) losuje na CPU** przez `std::mt19937_64` i `uniform_real_distribution<double>` (`src/ik2/ik2_main.cu:3126-3131`, `3250`), czyli przedział [0, z). Tego błędu w bazie nie ma. Losowanie draftów K-158s w naszej gałęzi trzeba przejrzeć w kodzie: K-245.

## spark-bench (knapcio)
- W 10 min GPU mieści się speedbench (73 prompty × 256), igły 128K i 240K oraz guard 30 pytań.
- c8/c24 nie dotyczy, bo Maya ma 1 slot.
- Jakości nie porównamy, bo AD-Q4_K ma ablację.
- Prędkość normalizujemy na GB/s: GB10 ma 231 GB/s, XTX ok. 960.

## Na później
- Prefill w FP8 (18 743 t/s przy 128K) czeka na kartę z FP8, czyli RDNA4 albo NVIDIA.

## Test u nas
K-245 (audyt losowania), K-246 (CERT_HEAD), K-247 (szerokość okna), K-248 (DFlash2), K-257 (spark-bench lite).

## Nasz pomiar speedbench (K-257, 2026-12-01)
Produkcyjna Maya na XTX (Inkling AD-Q4_K, myślenie wł.): mediana 120,4 t/s na 73 promptach, guard 30/30; prefill 128K 2 189 t/s; dekod przy 128K 97,2 t/s. Ponowne zapytanie o ten sam dokument z innym pytaniem nie trafiło w cache (K-269).

## Powiązane
- [[linki-2026-11-29]]
- [[maya-ik2-inkling]]
- [[KOLEJKA-TESTOW]]
