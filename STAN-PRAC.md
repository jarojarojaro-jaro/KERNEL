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

## 2026-12-04 03:12: STOP wszystkich testów (JARO: premiera Qwen 4)
- Zatrzymane: kolejka (run-jobs), K-269b (Inkling 1M z migawkami: `~/k134/bin-k269b` zbudowany, `exact` przerwany po zimnym pomiarze 66,3 s / md5 246703e7, `longctx` nie ruszył), Gemini `gem-ink1m-r2` (naprawa illegal memory access w `IK2_INK1_WIN`; plik STOP w `~/praca/gem-ink1m`).
- Czat :8080 przywrócony (qwen3.8-27b ready). Pliki slotów usunięte (`~/qwen-opt/slots`).
- Gotowe i wdrożone dziś: K-269 (migawki Mai, `maya-atomic.json` → bin-k269 + `IK2_SNAP_EVERY=4096`).
- Gotowe, niewdrożone: K-271 (slot-park/slot-resume w llama-swap: powrót do rozmowy 58k po zmianie modelu 79,9 → 8,5 s, md5 identyczne) — wdrożyć w config.yaml po decyzji.
- Do dokończenia: K-269b (Inkling 1M), gem-ink1m r2 → pomiar K-267/K-268, K-272 (pasmo kroku Inklinga), K-273 (Ora, czeka na zgodę na pobranie), REACTOR pole tokenów z cache dla llama-server.

## 2026-12-04 07:15: Qwen4-35B-A3B (K-274) — stan do wznowienia
- jaroserverai NIE odpowiada od ok. 06:40 (ssh timeout); nie wiadomo, czy pobieranie tabeli n-gramów Q8_0 skończyło się przed wyłączeniem. JARO 04:26: „jak skończysz pobierać zrób testy optymalizacji z Gemini 4 Neon medium i wyłącz serwer”.
- Na jaroserverai (`~/models/qwen4`): wagi `Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf` pobrane, sha256 OK (513d029c…); tabela `Qwen4-35B-A3B-engram-Q8_0.gguf_file` (pobierz2.sh, curl -C - wznawialny; sprawdzenie `sha-engram.sh`); `mmproj-F16.gguf` po tabeli; DFlash2 GGUF `Qwen4-35B-A3B-DFlash2-BF16.gguf` gotowy (obejście konwertera `conv_dfl2.py`).
- Silnik: `~/wt/llama-b12973/build-hip/bin` (upstream b12973, HIP, `LD_LIBRARY_PATH=/opt/rocm/core-10.0/lib`); test-backend-ops 14 operacji zgodne.
- Kolejka gotowa, NIE uruchomiona: `~/qwen-opt/k274/r1.jobs` (sha, fit, base, mtp1–3, prof-base, prof-mtp2, dfl2-7, dfl2-3, sb, fill250k) → `kol pusc ~/qwen-opt/k274/r1.jobs`. Skrypty `~/qwen-opt/k274/k274.sh`, `prof.sh`, srv.sh z akcją `sb`.
- Gemini runda 1 (gemini-4-neon-medium) skończona 04:40: 5 przełączników w `~/praca/gem-qwen4/src` (gałąź gem-qwen4: LLAMA_QWEN4_PLE_HOST_GATHER, GGML_HIP_FUSE_HC_POST, GGML_HIP_FA_VEC_MASK_SKIP, GGML_HIP_FA_QUANT_VEC_MAX_N, GGML_HIP_FA_WMMA_SPARSE), NIESKOMPILOWANE: `zbuduj.sh qwen4` czeka na plik `~/praca/gem-qwen4/BUILD_OK` (tworzę po kolejce r1). Opis w `RACE.md`.
- Po włączeniu jaroserverai: (1) dokończ pobieranie jeśli trzeba (`nohup ~/models/qwen4/pobierz2.sh`), (2) `kol pusc r1.jobs --czekaj`, (3) PROFIL.md + POMIAR.md do gem-qwen4, `touch BUILD_OK`, `zbuduj.sh qwen4`, (4) ramiona przełączników Gemini, (5) wyniki do wiki/TOPKI, (6) wyłączenie jaroserverai (JARO 04:26).

## 2026-12-04 16:45: K-274 zakończone na prośbę JARO, jaroserverai wyłączony
- Topka Qwen4: `~/qwen-opt/topki/xtx/qwen4.sh` → `~/wt/qwen4-topka` (gem-qwen4 27f0008), 108,4 / 108,1 t/s, md5 = upstream.
- Do wznowienia: `rm ~/praca/gem-qwen4/STOP`, runda 5 (prompt.md gotowy: pragmy fp contract do ciał funkcji), potem A/B fuzji rundy 4 (`~/qwen-opt/k274/gem5.jobs`, baza = md5 25e49f).
- Nie wdrożone (czeka na JARO): K-271 (slot Qwena na dysk), Qwen4 zamiast Qwen3.8 na :8080.
