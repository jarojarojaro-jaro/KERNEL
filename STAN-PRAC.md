# Stan prac Kernela (2026-11-29 ok. 23:50)

## W toku
- Gemini r4 zmierzona i wdrożona (VATT8) 30.11; COLS odrzucony.
  `IK2_GEM4_VATT8` (uwaga okna 6–8 jednym przebiegiem) i `IK2_GEM4_COLS` (gęste iloczyny okna). Po „KONIEC RUNDY”:
  `zbuduj.sh inkling`, kopia binarki do `~/k134/bin-gem4`, pomiar jak `~/k134/gem3/gem3.sh` (bench P=2048 części +
  verify(1..8), smoke okien, wall ABBA vs prod bin-gem2). Bramka: md5 T=0 = prod, okna bit w bit, wall ≥ +3%.

## Produkcja (29.11)
- :8080 = llama-swap v277 (5 modeli), ACTIVE=swap; rollback w `wiki/stos/llama-swap-8080.md`.
- Maya: bin-gem2, kontekst 696 969, `IK2_DRAFT_CTX=65536`; backupy `~/k134/maya-atomic.prev-*.json`.

## Wyniki dnia: wiki/log.md 29.11 (K-245..K-262, deck, Gemini r1–r3, lekcja ngram-mod).

## 2026-12-02: do zrobienia po włączeniu jaroserverai
- K-270 (cache Qwena: longctx + zapis slotu na dysk) przeszło w kolejce 01.12 ~14:11; wyniki nieodczytane: `~/qwen-opt/queue/logs/k270-{long,disk}.log`, `~/qwen-opt/k270/`.
- K-269: kod `~/praca/k269/src` (gałąź k269, 0a92ea5, `IK2_SNAP_EVERY`), build `~/k134/wt-k269` → `~/k134/bin-k269` (stan nieznany: proces omp padł w trakcie). Test: speedbench longctx na Mai z `IK2_SNAP_EVERY=4096` vs prod, TTFT „cached” i prefill t/s.
- gem-ink1m r1 gotowa (5f9dc3f PFX, 3918756 GEXP, b175775 WIN): `zbuduj.sh ink1m`, test K-267/K-268 jak w RACE.md.
- REACTOR: tokeny z cache z llama-swap `/api/metrics/activity` (sprawdzić format przy działającym :8080).
