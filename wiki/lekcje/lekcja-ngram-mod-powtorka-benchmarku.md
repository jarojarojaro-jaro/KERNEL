---
typ: lekcja
tags: [lekcje, pomiary, spekulacja, ngram, deck, benchmark]
aktualizacja: 2026-11-29
zrodlo: ~/qwen-opt/deck/res/summary-4.txt (ud TB 210,9 t/s T=0), ~/k134/k261/up-cb-wall.txt i ~/qwen-opt/queue/logs/k261b.log (ten sam przepis osobno: 92,4 t/s)
status: aktualne
---
# Lekcja: ngram-mod pamięta poprzednie odpowiedzi serwera, więc ten sam prompt drugi raz zawyża wall

**W talii (deck-4) upstream FH7+B (DFlash2 n7 + ngram-mod n_max 48) dał wall T=0 210,9 t/s, 1,73× więcej niż nasza topka. Ten sam przepis uruchomiony od zera, z wall jako pierwszym obciążeniem, daje 92,4 t/s, czyli nasze 122,0 jest 1,32× szybsze. Przyczyna: przebieg md5 wygenerował przy T=0 te same 4 odpowiedzi tuż przed wall. Tablica n-gramów ngram-mod żyje między zapytaniami, więc w wall model „przepisywał” własny tekst z poprzedniego biegu: średnia długość draftu 10,5 zamiast 1,4–5.**

## Reguła
- Każde ramię ze spekulacją, która uczy się na wyjściu serwera (ngram-mod, ngram-cache, suffix cache, `LLAMA_SPEC_SUFFIX`), mierzymy na świeżym serwerze albo z promptami, których ten serwer jeszcze nie widział.
- Przy porównaniu silników: kolejność obciążeń md5 → wall faworyzuje silniki z pamięcią między zapytaniami. Wall ma iść pierwszy albo na osobnym starcie.
- Wynik zbyt dobry, żeby był prawdziwy (×2,2 z samego n-gramu na nowym tekście), sprawdzamy od razu na jednym prompcie, zanim trafi do raportu.

## Skutki
- K-260 (ngram-mod u nas) zmierzony poprawnie (osobne starty); jego zerowy wynik był prawdziwy.
- Mnożnik talii przy T=0 wobec najlepszego upstreamu to 122,0 / 92,4 = **1,32×** na korzyść Enigmy, nie 0,58×.

## Powiązane
- [[2026-11-29-k258-split-gx]]
- [[KOLEJKA-TESTOW]]
