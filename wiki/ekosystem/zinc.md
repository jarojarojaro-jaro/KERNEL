---
typ: ekosystem
tags: [ekosystem, zinc, inkling, amd, rdna4, dspark, konkurencja]
aktualizacja: 2026-11-29
zrodlo: github zolotukhin/zinc @71feb12 (2026-11-28); blog zolotukhin.ai 2026-11-26 + benchmark-results.json
status: aktualne
---
# ZINC (zolotukhin): silnik w Zig dla Inklinga 2 Mini na RDNA4

**Przeliczony na GB/s pasma, ZINC jest wolniejszy od Mai. Dekod bez draftera: 0,098–0,105 t/s na GB/s, Maya 0,136, czyli ok. 1,35× na naszą korzyść. Prefill jest 4,5–8× słabszy, dekod przy długim kontekście ok. 2× słabszy. Ich 142 t/s z DSpark wynika z akceptacji 96% na zadaniu bliskim kopii, nie z silnika.**

## Liczby (autor, Inkling 2 Mini Q4_0, 1 slot)
| metryka | 9070 XT (640 GB/s) | R9700 | Maya na XTX (960 GB/s) |
|---|---|---|---|
| dekod bez draftera | 59,7–62,4 t/s | 63,8–66,9 | 131 (2k) |
| DSpark | 80,8–140,4 (akceptacja 64/97 … 128/133) | 80,8–144,5 | wall T=0 152,0 |
| prefill | 580–750 t/s przy 53–336 tok.; 246 przy 62k | j.w. | 3300 przy 2k, 2083 przy 128k |
| maks. kontekst | – | 401 408 na 32 GB (KV f16) | 425 984 na 24 GB (KV q4, z drafterem) |

## Techniki i czy je mamy
- **Aktywacje Q8 dla Q4_0** (sudot4 / WMMA iu8): stratne względem f32. Odrzucone.
- **Grupowanie tras ekspertów w prefillu** (kafle po 16): mamy, i to lepiej (kafle 32).
- **Odtwarzanie grafu:** u nich tylko n=1 bez draftera, a ich „+20%” zmierzono z grafem wyłączonym. My mamy graf także dla okna weryfikacji.
- **DSpark: snapshot splotu dla każdej wizyty pętli, KV cofany pozycją:** mamy (K-158, K-185).
- **Adaptacyjna głębia** (start 2, przy ≥85% akceptacji 3, potem 7; przy ≤55% stały sufit 3): nasz SpecCtl wycenia koszt, więc jest lepszy. Wziąć można tylko „sufit po porażce”: K-247.
- **Stałe okno 5 zamiast 7:** +6% na jednym prompcie (92,0 → 97,5). Test w K-247.
- **Pierścień SWA** (1024+63 wiersze): mamy.

## Czy ruszy na XTX
Nie bez zmian.
- WMMA iu8 kompiluje się tylko w wariancie gfx12, bez osłon (`inkling.cu:380`), więc na gfx1100 kompilacja najpewniej się wyłoży [przypuszczam].
- Typy wag to tylko f32/f16/bf16/Q4_0/Q8_0/Q4_K/Q5_K/Q6_K, więc nasze AD-Q4_K (Q5_0) i IQ3_S odpadają.
- Pomiar na XTX wymaga ich Q4_0 (14,9 GB, zgoda JARO) i łatki. Dla produkcji zysk 0, więc nie kolejkuję.

## Na później
- Jeśli ZINC doda gfx1100 i Q5_0, odpalić ich `tools/performance_suite.mjs` jako niezależny punkt odniesienia.

## Test u nas
K-247 (okno 5 vs 7 i sufit po porażce w SpecCtl Mai).

## Powiązane
- [[linki-2026-11-29]]
- [[maya-ik2-inkling]]
- [[KOLEJKA-TESTOW]]
