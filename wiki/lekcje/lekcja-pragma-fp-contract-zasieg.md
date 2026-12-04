---
typ: lekcja
tags: [lekcje, hip, clang, determinizm, gemini]
aktualizacja: 2026-12-04
zrodlo: ~/praca/gem-qwen4/POMIAR.md („Runda 4: BŁĄD”); gem-qwen4 62defb7 vs 27f0008; [[2026-12-04-k274-qwen4-xtx]]
status: aktualne
---
# `#pragma clang fp contract(off)` przed funkcją działa do końca pliku, a w nagłówku — wszędzie

**Runda 4 Gemini (Qwen4) dodała `#pragma clang fp contract(off)` na poziomie pliku w `ggml-cuda/common.cuh` (2×) oraz w dsv4-hc.cu, norm.cu i unary.cu; build bez żadnych zmiennych dał md5 T=0 `9c823c…` zamiast upstreamowego `25e49f…`, a wszystkie ramiona A/B rundy 4 trzeba było odrzucić, bo baza się przesunęła.**

- **Co:** pragma miała objąć jedną funkcję pomocniczą (kwantyzacja Q8_1 w fuzji), a wyłączyła kontrakcję FMA we wszystkich kernelach każdego pliku `.cu`, który dołącza `common.cuh` (mmvq, fattn, norm…), także na ścieżce domyślnej.
- **Dlaczego:** w clang `#pragma clang fp contract` poza instrukcją złożoną obowiązuje od miejsca wystąpienia do końca jednostki kompilacji; `test-backend-ops` tego nie łapie (porównuje z CPU z tolerancją), łapie dopiero md5 T=0 bez przełączników.
- **Reguła:** w każdej rundzie, która dotyka nagłówków albo dodaje pragmy, pierwsze ramię pomiaru to build **bez zmiennych** z md5 = upstream; pragma tylko jako pierwsza linia ciała funkcji (albo jawne `__fmul_rn`/`__fadd_rn`). W prompcie Gemini (`gem-common/wspolne.md`) zalecenie „we wspólnych helperach `#pragma clang fp contract(off)`” trzeba doprecyzować: wewnątrz funkcji.
