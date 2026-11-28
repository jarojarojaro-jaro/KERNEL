---
typ: llm
tags: [llm, inkling, rl, rlvr, gspo, edycja-wag, rsi, myslenie]
aktualizacja: 2026-11-29
zrodlo: github eelbaz/Recursive-Self-Improving-Loopers (765453d; results/general_skills.json, gspo_results.json, fpsolve_results.json; issues #1, #3, #4, #5); hf.co/Ex0bit/Inkblot-2-mini (nagłówki safetensors, odczyty zakresowe); x.com/Ex0byt/status/2126127328921034777
status: aktualne
---
# Inkblot-2-mini („Local RSI”): RL skraca myślenie Inklinga, nie poprawia rozumowania

**Zysk +20,3 pp w matematyce to głównie odpowiedzi, które zmieściły się w limicie 2048 tokenów: ukończone 57,8 → 79,7%, a trafność ukończonych 86,5 → 86,3% (bez zmian), średnio −24% tokenów; to RLVR (GSPO + DAPO, nagroda za poprawną odpowiedź `\boxed{}` ze złotą odpowiedzią) na 327 tensorach gęstych (0,501B parametrów), eksperci nietknięci — nie samodoskonalenie bez etykiet.**

## Liczby (pliki autorów)
| DeepScaleR R3, n=64, limit 2048, zachłannie | ukończone | trafność ukończonych | śr. tokenów | wynik |
|---|---|---|---|---|
| baza | 57,81% | 86,49% | 1305,8 | 50,0% |
| Inkblot | 79,69% | 86,27% | 989,7 | 68,75% |
- Przedziały Wilsona 95%: baza [38,1; 61,9], Inkblot [56,6; 78,8]; LiveCodeBench v6 11 → 13/32 (p≈0,40, szum); MMLU, ARC, HellaSwag, WinoGrande w szumie.
- „10 minut” = sam krok aktualizacji 4 generacji (139,6–143,1 s każda), bez rolloutów i bramek; sprzęt nie podany (domyślnie 6 GPU).
- Sprzeczności: przyjęta generacja obniżyła wynik (118 → 114), 5 generacji zamiast 4, eksporter z repo zapisuje klucze, których w pliku nie ma; zmienionych tensorów 321/326/327 zależnie od źródła; zysków nikt niezależnie nie odtworzył (issue #3 potwierdza tylko efekt warstwy 17).

## Mechanizm
- Krok 1 FP-Solve: zamknięta regresja grzbietowa na 168 macierzach (bramki pętli, `o_proj`, routery) — naprawia wymuszony 4. przebieg, przy 3 przebiegach 50,0 → 50,0%.
- Krok 2 GSPO: 96 zadań × 6 próbek, nagroda +1 poprawna, −0,5 powtórzenia, −0,25 ucięcie; lr 2e-5, limit zmiany 5% normy na generację. Kara za ucięcie przy 1536 tokenach uczy krótszego myślenia.
- Plik: 327 tensorów różni się od bazy (0,04–2,8% względnie), nagłówki safetensors identyczne; w naszym AD-Q4_K odpowiedniki to Q8_0/F32, więc łatka GGUF jest prawie wierna (z ponownym rzutem ablacji na `attn_output`).

## Dla nas
- Wartość: ok. 24% mniej tokenów myślenia przy tej samej trafności = szybsza odpowiedź (jak Astra-Stop w [[trening-llm-mapa]]). Pytanie: czy przy naszym limicie 32 768 zostaje oszczędność bez straty trafności.
- Nie ruszać liczby przebiegów pętli (4 przebiegi: +19% obliczeń, zysk w szumie).
- Lekcja: wynik matematyczny przy niskim limicie tokenów mierzy głównie, czy model zdąży skończyć — zawsze raportować ukończone i trafność ukończonych.

## Na później
- Tor B: własna pętla RL na naszych danych (PL, narzędzia, kod): rollouty przez Mayę na XTX, aktualizacja 0,5B parametrów na Colab A100 (ok. 9–13 jednostek), łatka GGUF i bramka na XTX.

## Test u nas
K-242 (A1: łatka Inkblot na AD-Q4_K, matematyka przy 2048 i 32 768, odmowy, KLD, wall; ok. 2 h XTX, 1,06 GB odczytów).

## Powiązane
- [[trening-llm-mapa]]
- [[edycja-wag-a-z]]
- [[inkling-2-mini]]
