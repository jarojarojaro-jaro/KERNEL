---
typ: ekosystem
tags: [ekosystem, konkurencja, rtx-5090, qwen3-8-27b]
aktualizacja: 2026-11-05
zrodlo: ~/KERNEL/product/research/63a-silniki-lokalne.md:18-23,40-47,247-284; https://x.com/yasakani_dev/status/2117521489885090271 ; https://x.com/yasakani_dev/status/2117529802844610956
status: do-sprawdzenia
---
# YASAKANI: „1220 t/s” Qwen3.8-27B na RTX 5090

**Własny silnik i format (fast 11.7 GB) na 5090 stock; 1220 t/s na JSONL i 1241 na edycji pliku to ~11–12 tokenów na krok weryfikacji na tekście powtarzającym strukturę, nie nowy algorytm (2026-11-03, bez kodu).**

- Normalizacja na XTX (pasmo ×0.536, bajty 11.7/16.83): edycja ~462 vs nasze `mvs` 433.8 (parytet); thinking T=1 mediana 381 → ~142 vs nasze 114.8.
- Autor sam poprawił prozę 424 → 303 (pętla greedy zawyżała).
- Format 12.4 GB przy KLD 0.021 to klasa trellis; zmiana kwantu wag jest dla nas wykluczona ([[2026-11-05-tylko-bezstratne]]).
- Do zrobienia: watch konta i repo po publikacji; ich zestaw zadań (fixture NInfer) uruchomić na XTX jako wspólny punkt.

## v0.4.0 (2026-11-28, tag 758d77c, kod `src/` na Apache-2.0)
- Drzewo ω (gałęzie przy łańcuchu draftu, weryfikacja w jednym przejściu): bench 12 promptów 355,5 → 382,9 tok/s (+7,7%), proza +10–14%, dowód +0,8%; złoty A/B 6 × 320 tok.: +3,5%, 0 różnic. Bezstratne dla greedy z konstrukcji (zatwierdzane tylko tokeny = argmax).
- Niezmienność szerokości: 13 szerokości 2–64 vs 16, 2206 pozycji, 0 różnic argmax — uwaga ze stałymi kafelkami 32 kluczy i stałą kolejnością sum, KV INT8 ze skalą na wiersz (u nas KV q4_0).
- Kopia: przejścia 32/48/64 wierszy (koszt 64 = 2,3× 16 na 5090) plus reguły edycji z 1–2 zmiennymi slotami; edycja 1850–2008 tok/s.
- Dla nas: szerokie okna kopii (W64) w lookupie topki Qwena → K-241; drzewo ω na MTP odłożone (wymaga weryfikacji drzewa i maski przodków na gfx1100; K-198 −3,3% dotyczył T>0).

## Powiązane
- [[ninfer]]
- [[zestaw-copy-mvs]]
- [[lekcja-benchmark-kopia]]
- [[raport-63-synteza]]
