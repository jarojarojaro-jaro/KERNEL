# Stan prac Kernela (2026-11-29 ok. 23:50)

## W toku
- Gemini 4 Neon high, runda 4 (unit `gem-inkling-r4`, `~/praca/gem-inkling`): tańsze okno weryfikacji Mai —
  `IK2_GEM4_VATT8` (uwaga okna 6–8 jednym przebiegiem) i `IK2_GEM4_COLS` (gęste iloczyny okna). Po „KONIEC RUNDY”:
  `zbuduj.sh inkling`, kopia binarki do `~/k134/bin-gem4`, pomiar jak `~/k134/gem3/gem3.sh` (bench P=2048 części +
  verify(1..8), smoke okien, wall ABBA vs prod bin-gem2). Bramka: md5 T=0 = prod, okna bit w bit, wall ≥ +3%.

## Produkcja (29.11)
- :8080 = llama-swap v277 (5 modeli), ACTIVE=swap; rollback w `wiki/stos/llama-swap-8080.md`.
- Maya: bin-gem2, kontekst 696 969, `IK2_DRAFT_CTX=65536`; backupy `~/k134/maya-atomic.prev-*.json`.

## Wyniki dnia: wiki/log.md 29.11 (K-245..K-262, deck, Gemini r1–r3, lekcja ngram-mod).
