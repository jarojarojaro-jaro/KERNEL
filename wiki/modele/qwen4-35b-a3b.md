---
typ: model
tags: [modele, moe, qwen, qwen4]
aktualizacja: 2026-12-04
zrodlo: https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF (README, engram/README.md); https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/config.json; https://unsloth.ai/docs/models/qwen4; ggml-org/llama.cpp#33626 (b12973)
status: do-sprawdzenia
model: qwen4-35b-a3b
rozmiar: 35B-A3B (+20B tabela n-gramów, +2B MTP)
kwant: UD-IQ4_XS + engram Q8_0
karty: rx-7900-xtx
---
# Qwen4-35B-A3B (premiera 2026-12-04, Apache 2.0)

**MoE 35B z 3B aktywnymi, hybryda Gated DeltaNet i rzadkiej uwagi QSA, natywny kontekst 1M i tabela n-gramów 20B w RAM; na XTX bierzemy UD-IQ4_XS + tabelę Q8_0 (JARO 2026-12-04: „jaki pobieramy do nas”).**

## Architektura (config.json)
- 40 warstw: 10 × (3 × Gated DeltaNet → MoE, 1 × Qwen Sparse Attention → MoE); hidden 2048.
- QSA: 16 głów Q, 2 KV, head_dim 256, RoPE 64 wymiary; indexer MQA 4 głowy Q + 1 klucz, wymiar 128, budżet 2048 tokenów (512 bloków, kompresja 4).
- MoE: 256 ekspertów, 8 + 1 wspólny, wymiar eksperta 512.
- Hyper-connections (gated residual): 4 gałęzie, rank 256.
- Tabela n-gramów (engram/PLE): 10 M bigramów i trigramów na warstwie 2, `per_layer_token_embd` 128 × 160 003 584 = 20,5 mld wartości; lookup, więc siedzi w RAM (`-ot per_layer_token_embd=CPU`) bez kosztu VRAM.
- MTP: 1 warstwa w pierwszym pliku każdego kwantu (0,49–1,72 GB), ładowana tylko z `--spec-type draft-mtp`; Unsloth: 1,20–1,35× (A100 216–219 t/s przy głębokości 2 vs 195–196 przy 1).

## Wybór kwantu na XTX 24 GB
| plik | GB | gdzie | po co |
|---|---|---|---|
| `UD-IQ4_XS/…-00001-of-00002.gguf` | 20,52 | VRAM | wagi + MTP |
| `engram/…-engram-Q8_0.gguf_file` (`--ple`) | 21,76 | RAM (60 GB wolne) | tabela n-gramów, RMSE 0,0053 vs 0,0758 dla IQ4_NL z pakietu |
| `mmproj-F16.gguf` | 0,90 | VRAM | obraz |

- UD-Q4_K_XL (nasz wybór dla Qwen3.8) ma 24,72 GB pierwszego pliku: nie mieści się z kontekstem; UD-Q4_K_S 22,66 GB zostawia ok. 2 GB na KV. Unsloth też zaczyna od UD-IQ4_XS na 24 GB.
- KV: tylko 10 warstw QSA, 2 × 2 × 256 wartości na token i warstwę → ok. 5,8 KB/token w q4_0, 1M ≈ 5,9 GB (przypuszczam, bez cache indexera). Obok 20,5 GB wag zostaje ok. 4,5 GB, więc pełny 1M raczej nie wejdzie; realnie 500–700 tys. (przypuszczam, do pomiaru).

## Silnik
- Nasze forki (k047, k213, Maya) nie znają `qwen4_moe`. Upstream llama.cpp od b12973 (#33626, `src/models/qwen4exp.cpp`, pamięć hybrydowa z indexerem, `--ple` z #31185).
- 2026-12-04: worktree `~/wt/llama-b12973` na jaroserverai, build HIP lokalny (`rbuild --local`, serwer buildów nie odpowiadał).

## Draftery (2026-12-04)
| drafter | skąd | w llama.cpp b12973 | dane twórcy |
|---|---|---|---|
| MTP (1 warstwa) | w pierwszym pliku kwantu | `--spec-type draft-mtp --spec-draft-n-max 1..3` | Unsloth: 1,20–1,35×, głębokość 2 domyślna |
| DFlash2 (RadixArk, 5 warstw GQA, 395 M, blok 8) | `RadixArk/Qwen4-35B-A3B-Dflash2`, 0,79 GB BF16 | `-md … --spec-type draft-dflash2 --spec-draft-n-max 7` | AL 4,35 przy T=1 (6 zbiorów, 2430 wywołań, SGLang, NVFP4, GB300), MT-Bench 2,79 |
| ngram (`ngram-mod`) | bez pliku | `--spec-type ngram-mod` | dodatek do kodu i powtórek |

- Konwersja DFlash2 na GGUF (`convert_hf_to_gguf.py dflash2 --target-model-dir <config+tokenizer Qwen4>`) pada w b12973: `Qwen4ExpTextModel.set_vocab` woła `super()` bez argumentów, a konwerter DFlash wywołuje ją na obiekcie `DFlashModel` (`TypeError: super(type, obj)`). Obejście: `qwen-opt/k274/conv_dfl2.py` (te same metody z jawnym `TextModel`); wynik `tokenizer.ggml.pre = qwen4`, 81 tensorów, 801 MB.
- Do celu wystarczą małe pliki z `Qwen/Qwen4-35B-A3B` (config, tokenizer w `tokenizer-compat/`), bez wag.

## Test u nas
K-274: zgoda JARO 2026-12-04 03:28 („lecimy z tym… optymalizujemy dziś”); `test-backend-ops` 14 operacji grafu qwen4exp na ROCm0 zgodne z CPU (GATED_DELTA_NET 94/94, FLASH_ATTN_EXT 4466/4466, MUL_MAT_ID 1099/1099, TOP_K 534/534). Ramiona: `qwen-opt/k274/k274.sh` (fit, base, mtp1–3, dfl2-7, dfl2-3).

## Inne wydania (HF, 2026-12-04 03:25)
- Uncensored/abliterated/heretic dla 35B-A3B: brak (są dla innych nazw: „Qwen4-27B”, „Qwen4-Flash-Next”).
- `ggml-org/Qwen4-35B-A3B-GGUF`: Q4_K_M 36,0 GB (z tabelą), Q6_K, Q8_0, BF16, osobne MTP (Q4_K_M 1,29 GB, Q8_0 2,02 GB).
- MLX (mlx-community, unsloth), NVFP4 (RadixArk), LiteRT.
- `RadixArk/Qwen4-35B-A3B-Dflash2`: drafter DFlash2, 5 warstw GQA, 395 M parametrów, okno 2048, weryfikacja 8 tokenów; tylko SGLang.

## Na później
- Uncensored 35B-A3B w GGUF: sprawdzać w zwiadzie; pobranie tylko po zgodzie JARO.
- Porównanie jakości z Qwen3.8-27B (nasz flagowy), gdy Qwen opublikuje benchmarki; Qwen twierdzi, że 35B-A3B przebija dense 3.8-27B.
- Port do naszego forka (spekulacja, cache) dopiero po zmierzeniu upstreamu.
