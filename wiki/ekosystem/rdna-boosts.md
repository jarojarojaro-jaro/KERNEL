---
typ: ekosystem
tags: [ekosystem, llama.cpp, rdna, amd, hip, gdn, flash-attention, mtp]
aktualizacja: 2026-11-29
zrodlo: github stew675/llama-cpp-rdna-boosts r382 (fork point 919794500 = upstream 2026-11-20), patches/README.md, archive/docs/patch-notes-history.md, optional/*/README.md
status: aktualne
---
# stew675/llama-cpp-rdna-boosts: 19 łatek RDNA dla llama.cpp

**18 oficjalnych bloków + tymczasowy 0300 + opcjonalne 0100/0101 na upstream z 2026-11-20. Zestaw celuje głównie w RDNA4 (R9700), w MoE z ekspertami w RAM i w kilka kart naraz. Dla jednej XTX z Qwenem w VRAM liczą się 4 mechanizmy, każdy bezstratny albo z KLD w podłodze (K-249..K-253, K-254 dla Mai).**

## Bloki ważne dla XTX (gfx1100)
Oznaczenie R:N to linia N w `patches/README.md`.

| blok | mechanizm | liczba autora | u nas |
|---|---|---|---|
| 08/10 | pasmo weryfikacji MTP: fuzje norm/add/GLU→q8_1, 2 wiersze na blok Q5_K/IQ4_XS dla szerokości 2..8, predykat `RDNA4 \|\| RDNA3_0` | gfx1100, 27B Q4_K_M + MTP: **+3,4%** (R:3872-3874) | częściowo (producenci q8_1); K-249 |
| 03 | chunked GDN prefill (port libr4d, osobny plik gfx11) | gfx1100 27B Q4_K_M: fp32 **+4,3%**, bf16 kolejne +4% przy KLD 5e-5 (patch-notes-history:6147-6175) | brak; K-250 |
| 05 | prefill FA dla głowy 256 z Q w LDS (upstream #31746) | gfx1100 27B: **+6,3% przy 32k, +11,3% przy 82k**, KLD 5e-5 (R:1325-1332) | **mamy od 9.11** (VAR 83, +5,8% przy 128k) |
| 10 | fuzje dekodu: FA_COMBINE_Q8 2,5%, QK_ROTATE z ROPE_QK_PAIR 3,7–5,9%, GDN 27B dense +1,7% (R:4063-4134, 4368-4371) | szacunek łącznie +1,5–4% [przypuszczam] | ATTN_PREP_MT mamy; reszta nieznana; K-252 |
| 00 | GLU in-place w alokatorze | compute buffer 625→475 MiB (R:825-829) | VRAM na kontekst; K-253 |
| 10 (MoE) | 4 wiersze na blok w GEMV ekspertów (`MOE_RPB_WIDE`, gfx1100 30B 24,1→19,2 µs), router + top-k w jednym kernelu (+3,1%), GLU publikuje q8_1 dla down (+2,1%) | bitowo zgodne | pomysł dla Mai; K-254 |

## Bloki, które nas nie dotyczą
- 01, 09, 0100, 0300: kilka GPU albo eksperci w RAM.
- 02: adaptacyjna głębia MTP daje zysk dopiero przy 2–4 slotach. U nas jest już adaptacja wyceniająca koszt (0039).
- 04: KV bf16 to większe KV niż nasze q4.
- 06: MMB zmienia rodzinę kerneli, KLD 0,007.
- 07: Q5_K VDR-4 daje −33…−40% czasu kernela, ale tylko **+0,85% tg**, bo pojedynczy token jest ograniczony pasmem.
- 11: qwen4exp.
- 14: KV strumieniowane do RAM.
- 15: APU.
- 17: TQ ternary.
- 0101: mieszane KV jest wolniejsze od q8/q8.
- 13 (słownik draftu) i 16 (dopuszczanie promptów, ITL 334→79 ms) zostają na serwer wielu klientów.

## Lekcja
- Kernel bf16 chunked GDN autora miał błąd: przy n_seqs>1 nakładały się kroki chunku i sekwencji, co dało KLD 0,62 na gfx1100, a po poprawce 5e-5. Każdy port GDN przechodzi bramkę KLD przy kilku sekwencjach.

## Na później
- Blok 16 (prompt admission, fair share) przy serwerze Enigmy dla wielu klientów.
- Beta: serwer z rozdzielonym prefillem i dekodem (ITL −7…−57%).

## Test u nas
K-249 (pasmo weryfikacji), K-250 (chunked GDN), K-251 okazało się duplikatem (VAR 83 z 9.11), K-252 (fuzje dekodu), K-253 (GLU in-place), K-254 (GEMV ekspertów w Mai). K-244 zastąpione nimi.

## Powiązane
- [[linki-2026-11-29]]
- [[maya-ik2-inkling]]
- [[KOLEJKA-TESTOW]]
