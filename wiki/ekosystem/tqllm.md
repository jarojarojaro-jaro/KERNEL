---
typ: ekosystem
tags: [ekosystem, spekulacja, cuda, determinizm]
aktualizacja: 2026-11-14
zrodlo: ~/KERNEL/product/research/15b-spekulacja-frontier.md:22-26,125-148; ~/KERNEL/product/research/15c-nowe-silniki.md:23-27,68-80,166-186,362; ~/KERNEL/product/research/15f-agentowa-nauka.md:58-63; ~/KERNEL/product/research/32f-ninfer-tqllm-dflash2.md:14-22; ~/KERNEL/product/research/60c-quant-and-3090-engines.md:138-160; ~/KERNEL/product/research/66e-anatomia-serwowania-tqllm.md:28-57,117-164
status: do-sprawdzenia
---
# tqLLM (turbo-tan): silnik CUDA dla Qwen3.8

**Własny silnik C++/CUDA tylko dla Qwen3.5/3.8 na NVIDIA (sm_86/89/120/121) z kwantem TQ3_4S, DFlash2 i dokładną spekulacją greedy; rekord 273.1 t/s na 3090 w LocalMaxxing przy T=0 z prywatnego buildu, a per bajt plain decode ma parytet z nami.**

Repo `turbo-tan/tqllm` @ `23af3c9`, ~57 tys. linii, 15★.
- **LocalMaxxing 3090:** 273.1 t/s reasoning-v1 i 199.5 code-v1 („submitted, approved”), T=0, 320 tokenów, mal 6.15 / 4.56, 22.5 ms/krok przy 13.9 GB/krok; zmierzone prywatnym commitem `8c12e1a`. Na streszczeniach WikiText 131–155 t/s. Plain 55.5 t/s = 77% pasma (my 71–78%). `[do-sprawdzenia]`: brak niezależnych reprodukcji.
- **Exactness:** każdy blok wielkości weryfikacji, łącznie z dekodowaniem N=1, idzie przez te same kernele; punkt podziału atencji zależy tylko od pozycji (`tq_split_point`); matvec testowany `memcmp` przy 1..16 kolumnach. Naprawione dopiero 2026-10-13 (`7d7382b`); błąd wychodził tylko przy niektórych `ubatch` (`-ub 4096`). Dotyczy greedy i 1 slotu.
- **TQ3_4S:** blok 32 wag = 4 skale E3M5 + 3-bitowe kody, wagi w bazie WHT32; KLD TQ_S 0.055, TQ_XS 0.079 vs BF16 (HF YTan2000), TQ3_4S-v2 bez KLD.
- Inne: DFlash2 blok 8 + drzewo z 8 węzłów; MoE per-expert w pinned RAM (`--moe-host-mb`); prefill int8 IMMA na Ampere (pp 2,258 t/s przy 2K vs nasze 1,378–1,410).
- Bramka „near-tie”: pierwszy rozjazd greedy akceptowany, gdy wybrany token jest drugim w FP32 przy marginesie ≤ 0.1 logita (`tests/golden_check.py:1-25`) – kandydat na bramkę fork vs upstream.
- „Agenci zastępują samych siebie”: `[NIEZWERYFIKOWANE]` (repo: 80 commitów, 3 autorów).

## Aktualizacja 2026-10-21
- Rekord 3090 273.1 t/s nieporównywalny (T=0, reasoning-v1, TQ3_4S z KLD gorszym niż UD-Q4_K_XL); luka ×2.2 rozłożona w [[raport-32f-ninfer-tqllm]].

## Aktualizacja 2026-10-24 (1.2.0–1.2.3, `c2163c2`)
- Kod otwarty (Apache-2.0), tylko CUDA i MLX, bez ROCm. Flash-Next na 3090 (eksperci w RAM, banki slotów ekspertów w VRAM, MTP do 5 z progiem 0.9): 77.1 vs 47.2 t/s (Strata) po 128K, czat 96–103 t/s. Wymaga ≥ 64 GB RAM, pomiary na 128 GB. MTP na Qwen3.6-35B-A3B: 178–183 → 246–330 t/s. W 1.2.3 osadzenie per warstwa czytane wierszami z dysku kosztowało 15% dekodu ([[raport-60c-quant-3090]]).

## Aktualizacja 2026-11-07 (1.4.4, `9a9e7e5`, R66e)
- `--exact on` domyślnie: aktywacje i KV w FP16/BF16, prefill GEMM FP16 zamiast int8/FP8, „greedy output is the same from build to build”. Przybliżenia tylko jawnie, z `WARN`.
- Metal: bitowo dokładna atencja drzewa i łańcucha (reguła T(x), wspólny „bulk” kluczy dla wierszy weryfikacji) → wzór dla [[kv-raz-na-weryfikacje]].
- `StreamWriter` O(n) z wyrocznią O(n²) ([[strumien-on-wyrocznia]]).
- Cache ekspertów: przy cyklicznym dostępie warstw LRU zawsze wyrzucał bank potrzebny za chwilę; polityka „najświeższy inny bank” podniosła trafienia 0.5% → 77% (3090, 128K: 5 → 27.7 t/s). Lekcja dla każdego cache'u cyklicznego.
- GB10: `cudaMemGetInfo` liczy page cache jako zajęty; `MemAvailable` mieści 262K (dotyczy planera Enigmy na pamięci zunifikowanej).
- 5090 Flash-Next bez ich grafów per warstwa: czat 128 → 154 t/s (na 3090 grafy −3%). Rejestr 55 flag env.
- Stratne: TurboQuant TQ3/TQ4, KV tq3/turbo/tcq, ANE w prefillu.

- **Delta v1.5.0–v1.6.0 (2026-11-10…13, zwiad 2026-11-14):** dokładne próbkowanie spekulacyjne MTP przy T>0 (3090, T=0,7: 50 → 104–117 t/s); QSA (stratne, KLD 0,05–0,26); int8 prefill IQ4_XS (KLD 0,0079 → 0,0103) ([[zwiad-2026-11-14]]).

## Aktualizacja 2026-11-30 (1.9.0–1.9.1)
Próg pewności łańcucha draftu 0,9 → 0,75 (+9% dekodu przy 32k na 2×3090, ten sam tekst), polityka draftu pamięta pomiary między żądaniami, `--np` pauzuje najdłuższą odpowiedź zamiast ją urywać. Dla nas: K-266 ([[zwiad-2026-11-30]]).

## Powiązane
- [[hyperqwen]]
- [[magnitude]]
- [[raport-15c-nowe-silniki]]
- [[batch-invariant]]
- [[lekcja-benchmark-kopia]]
