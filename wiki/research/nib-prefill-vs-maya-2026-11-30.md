---
typ: research
tags: [research, prefill, inkling, nib, maya, rdna3, quest, sparse-attention]
aktualizacja: 2026-11-30
zrodlo: github.com/Chromadera/nib v0.4.1 67290a3 (include/sparse_global.h:52-71, src/engine.cpp:1722-1763, src/kernels_moe_iq.hip:1124-1372, commity 1e0119f a63ca29 6bf4997 06f0287); wiki/REKORDY.md:227-234; wiki/KOLEJKA-TESTOW.md K-217; wiki/TOPKI.md:28-31
status: aktualne
---
# Prefill Inklinga: Nib vs Maya. „4×” przy 131k to w połowie rzadka uwaga Quest, prawdziwa luka to eksperci IQ3_S w Mai

**Nib powyżej 64k kontekstu liczy w prefillu uwagę globalną tylko po 224 wybranych stronach po 64 tokeny (14 336 tokenów, Quest), więc jego 3 812 t/s przy 131k i 3 492 przy 261k nie są dokładne i nie przejdą naszej reguły bezstratności; dokładny jest Nib tylko do 64k (5 206 t/s przy d=0). Prawdziwa luka jest w Mai: ten sam plik IQ3_S czyta prompt 128k z 921 t/s, a AD-Q4_K w tej samej Mai 2 083 t/s, więc winne są kernele ekspertów IQ3_S w prefillu, a Nib ma dla nich gotowy wzór (kafel WMMA FP16 z dekwantem raz na kafel).**

## Co robi Nib (kod v0.4.1)
- `SPARSE_DENSE_PREFILL_LIMIT = 65536` (`include/sparse_global.h:70`): do 64k prefill liczy pełną uwagę (`launch_fa_relbias`), dalej `launch_sparse_global_select_pages_prefill` + `launch_fa_sparse_global_prefill` z `max(--sparse-pages, 224)` stronami (`engine.cpp:1726-1763`). Komentarz autora: „keep prefill exact-dense up to 64K … never bake sparse-prefill selection errors into downstream KV”. Ich testy zgodności porównują Nib z Nibem (opt vs base), nie z dokładną uwagą.
- `--sparse-pages 0` wyłącza Quest całkiem (ścieżka gęsta, dokładna na każdej głębokości): to ramię mierzymy jako jedyne uczciwe.
- Eksperci IQ w prefillu: `TileGemmMoeIqF16` (`kernels_moe_iq.hip:1124`), kafle TM=32/64/128 z dekwantem IQ do FP16 wyciągniętym przed pętlę (raz na kafel, nie na wiersz), WMMA `f32_16x16x16_f16` (akumulacja FP32), potokowane; `ubatch 1024` daje TM=128 i split-K FA dla M>512. Na IQ3_S +45,5% przy d=0 względem ubatch 512 (liczby autora).

## Liczby (XTX, różne źródła; porównywalne tylko oznaczone)
| silnik / plik | d=0 albo 2k | 64k | 128k–131k | dokładne? |
|---|---|---|---|---|
| Nib IQ3_S, ub 1024 (autor) | 5 206 (pp1024 @0) | – | 3 812 (pp1024 @131k) | do 64k tak, dalej Quest |
| Nib NVFP4-Mixed (nasz K-236) | – | – | fill 255k: ok. 2 700 średnio | do 64k tak, dalej Quest |
| Maya AD-Q4_K (produkcja) | prefill 2k: 3 314–3 445 | – | fill 128k: 2 083 | tak |
| Maya IQ3_S 1M (topka) | brak pomiaru | – | fill 128k: 921 | tak |

Pp1024 przy głębokości d i średnia z wypełnienia 0 → N to różne miary: wypełnienie 128k ma średnią głębokość 64k.

## Sufit (rachunek, przypuszczam)
- Macierze: 2 × 5,4B parametrów efektywnie aktywnych = 10,8 GFLOP na token. Nib przy d=0: 5 206 t/s × 10,8 = 56 TFLOPS, ok. 46% szczytu WMMA FP16 XTX (122,8).
- Dokładna uwaga globalna przy głębokości d: 8 wizyt × 24 głowy × 128 × 4 × d ≈ 0,1 MFLOP × d; przy wypełnieniu 0 → 128k średnio 6,4 GFLOP na token, razem z SWA i macierzami ok. 17,7 GFLOP. Przy 50 TFLOPS: sufit ok. 2 800 t/s dla dokładnego wypełnienia 128k. Maya AD-Q4_K ma 2 083 (74% sufitu), Maya IQ3_S 921 (33%).
- Wniosek: dla IQ3_S zostało ×2–3 bezstratnie (kernele ekspertów), dla AD-Q4_K najwyżej ok. +35%.

## Test u nas
K-265 przepisany: (1) `nib bench -p 1024 -d 0,32k,64k,131k` z `--sparse-pages 0` (dokładnie) i 224 (jak autor), (2) wypełnienie 128k przez czat: Nib dokładny vs Maya IQ3_S, ten sam plik i KV q4. Skrypt gotowy: `~/praca/k265/k265.sh`, kolejka `k265.jobs`. Jeśli Nib dokładny ≥ 1,5× Mai: port `TileGemmMoeIqF16` (dekwant raz na kafel, WMMA) do prefillu ekspertów IQ3_S w Mai, bramka KLD na poziomie szumu.

## Pomiar 2026-12-01 (K-265)
Nib dokładny (`--sparse-pages 0`) pp1024 przy 0 / 32k / 64k / 131k: 4 831 / 3 661 / 3 055 / 2 299 t/s; z Quest 224 przy 131k: 3 419 (autor podawał 3 812 przy KV q8). Wypełnienie 133k przez czat: Nib dokładny 2 846 t/s, Maya 905 t/s (×3,14), ten sam plik IQ3_S i KV q4. Rachunek sufitu (2 800 t/s) się potwierdził: Nib jest przy suficie, Maya na 1/3. Port: K-267.

## Na później
- Quest w prefillu jako opcja tylko po zgodzie JARO (zmienia KV, więc i odpowiedzi): nasza reguła to pełna, dokładna uwaga.

## Powiązane
- [[nib-chromadera]]
- [[zwiad-2026-11-30]]
- [[maya-ik2-inkling]]
