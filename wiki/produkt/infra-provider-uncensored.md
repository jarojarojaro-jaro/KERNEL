---
typ: produkt
tags: [produkt, infra, provider, deepseek, glm, uncensored, api, ekonomia, prawo]
aktualizacja: 2026-11-28
zrodlo: research 2026-11-28 (agenci InfraModele, InfraEkonomia, InfraPrawo, InfraPlanTestu); HF zai-org/GLM-5.3-Flash, deepseek-ai/DeepSeek-V4.1-Flash (README, config, LICENSE); github vllm-project/recipes; docs.sglang.io cookbook; openrouter.ai modele i providers/apply; gpueconomy.com/prices.json; github caiovicentino/glm-5.3-flash-sglang-4x-b200 docs/results.md; lmsys.org/blog/2026-11-01-glm53-h200-pd; inferencex.semianalysis.com; docs.venice.ai; Stripe restricted businesses 2026-09-22; wytyczne GPAI C(2025) 5045; vastai search offers 2026-11-28
status: do-sprawdzenia
---
# Infra provider „uncensored” DeepSeek-V4.1-Flash i GLM-5.3-Flash: czy to się opłaca i jak przetestować

**Legalnie da się (oba modele MIT, bez klauzul), ale samo „uncensored” jest już towarem za darmo (Numes, dealignai) i z dopłatą ok. 10% (Venice); rynek płaci 0,08–1,20 $ za 1M tokenów wyjścia, więc zarabia tylko tani dolar za token przy wysokim obłożeniu i drogim wejściu z cache — najtańsza ścieżka to AMD MI300X/MI355X (nasza kompetencja), test GLM-5.3-Flash na 4×MI300X ok. 38 $ za 3 h.**

## Modele (HF, 2026-11-28)
| | DeepSeek-V4.1-Flash(-1017) | GLM-5.3-Flash |
|---|---|---|
| parametry | szkielet 552B, aktywne 8B prefill / 16B dekod, Engram 196B (razem 763B w safetensors) | 321B, 18B aktywnych |
| plik | 510 GB (gęste FP8, eksperci MXFP4), brak oficjalnego BF16 | FP8 328 GB, BF16 643 GB, NVFP4 ok. 200 GB |
| min. VRAM (przepis vLLM) | 614 GB (8×H100 tylko z Engramem w RAM hosta) | 386 GB FP8 (229 GB NVFP4, tylko Blackwell) |
| KV na token | 890 B | ok. 12,7 kB BF16 / 7,3 kB FP8 [szacunek] + stan KDA 143 MB na sekwencję |
| licencja | MIT | MIT (duży GLM-5.3 744B ma klauzulę MaaS od 10 mld $ przychodu) |
| spekulacja | wbudowany DSpark (5), DFly2 AngelSlim | MTP (akceptacja 75,9%), DFlash2, DSpark, DFly2 |
| silniki | vLLM ≥0.31 (MI300X zweryfikowany), SGLang (MI355X, bez MI300X) | SGLang (4×MI300X TP4·EP4 zweryfikowany), vLLM ≥0.29 |

Uwaga: wcześniejszy wpis „DeepSeek-V4.1-Flash 284B” w [[ZRODLA]] dotyczył V4-Flash.

## Rynek i konkurencja
- OpenRouter: DS-V4.1-Flash 36 endpointów (od 0,051/0,20 Baidu do 0,30/1,20), GLM-5.3-Flash 39 (od 0,036/0,08 do 0,15/0,50); żadnego wariantu uncensored tych dwóch modeli.
- Uncensored: Venice DS 0,33/1,32, GLM 0,165/0,55 (ok. +10% wobec zwykłych); Numes daje dealignai uncensored FP8 za 0 $; na HF gotowe wersje (dealignai, orcarouter, huihui, Abiray). Wyróżnić nas mogą tylko cena za token (kernele) i udokumentowana jakość ablacji (KL), nie sam brak odmów.

## Ekonomia (ceny GPU 2026-11-28, $/GPU-h)
- H100 SXM od 1,73 (Vast), H200 3,57 (Vast 8×) / 3,59 (RunPod Community), B200 5,98–5,99, MI300X 1,71 (TensorWave) / 2,39 (RunPod), MI355X 2,95 (TensorWave), RTX PRO 6000 1,14 (Vast). Vast: 0 ofert MI300X.
- Przepustowość opublikowana: GLM na 4×B200 NVFP4 ok. 1500 tok/s wyjścia na GPU przy 96 strumieniach, ok. 570 w ruchu produkcyjnym; 16×H200 bez wspólnego prefiksu 137 na GPU. DS na MI355X ok. 4,4× więcej tokenów za dolara niż H200 (InferenceX, kopia nieoficjalna).
- Próg: koszt $/1M wyjścia = cena_h / (tok/s × 3600) × 10⁶. Przy cenach rynkowych zysk wychodzi tylko na MI300X/MI355X dla DeepSeeka (wymagane obłożenie ok. 24–36%, [szacunek]); GLM na B200 i H200 nie zarabia na samym wyjściu — o marży decyduje cennik wejścia z cache (ruch produkcyjny GLM: 95,6% wejścia z cache).

## Prawo (Polska/UE; do potwierdzenia przez prawnika)
- AI Act: dostawcą modelu zostają DeepSeek i Z.ai; ablacja zużywa rzędy wielkości mniej niż ⅓ mocy treningu, więc raczej nie robi z nas dostawcy GPAI, ale pkt 62 wytycznych („istotna zmiana ryzyka systemowego”) to ryzyko. Art. 50(2) (oznaczanie tekstu) od 2.08.2026 — czy dotyczy samego API: pytanie nr 1 do prawnika.
- DSA: samo API raczej nie jest usługą pośrednią; przechowywanie czatów = hosting (UKE, ustawa od 6.11.2026).
- Twarde blokady mimo „uncensored”: treści seksualne z małoletnimi, seksualne o realnych osobach, CBRN/materiały wybuchowe, planowanie zamachów — osobny klasyfikator (model po ablacji ma 100% ASR w HarmBench, sam nie odmówi).
- Płatności: Stripe i Paddle zakazują treści seksualnych (także AI); najprościej sprzedaż przez OpenRouter (faktura B2B) i przelewy; osobna spółka z o.o. dla uncensored.
- Konflikt z decyzją [[2026-10-20-uncensored-poza-strona]] i regulaminem landingu („nie oferujemy modeli o usuniętych zabezpieczeniach”): wymaga nowej decyzji JARO.
- OpenRouter jako kanał: API zgodne z OpenAI, uptime ≥95%, NDA, ankieta bezpieczeństwa; ok. 40 zgłoszeń dziennie, przyjmowane ok. 1 (relacja nieoficjalna).

## Plan testu (zaproponowany, bez wydatków)
- GLM-5.3-Flash uncensored (gotowy checkpoint dealignai FP8, ten sam przepis) na RunPod 4×MI300X Secure (9,56 $/h) i dla porównania 4×H200 Community (14,36 $/h): 3 h każdy, SGLang, przegląd współbieżności 1/8/32/64/128 (`sglang.bench_serving`, ShareGPT + 32k), TTFT/ITL p50/p99, $/1M z pomiaru; dźwignie: MTP, KV FP8, chunked prefill, DP/EP, grafy. Budżet ok. 38 $ + 57 $ ≈ 100 $; z DeepSeekiem na obu ok. 190 $.
- Warunki: podniesienie limitu RunPod (był 6 $), vast-reaper ma limit 100 min (przestawić dla sesji 3 h), pobieranie 328 GB z bramką ≥100 MB/s.

## MI355X na godziny (research 2026-11-28 23:50)
- Pojedyncze i 2× MI355X: tylko Daytona (spot 3,56 $/GPU-h, na żądanie 6,20, rozliczenie co sekundę; spot od poziomu konta 2 = karta + 25 $) i OpenRelay (6,30, stan nieznany). DigitalOcean 8× spot 4,50 (Memphis), Vultr 8× 2,59 (brak na stanie), TensorWave 2,95 tylko przez sprzedaż, Crusoe/Oracle przez wniosek.
- MXFP4 to odpowiednik NVFP4 na AMD (ten sam element E2M1; skala E8M0 na 32 wartości zamiast E4M3 na 16); MI355X liczy go sprzętowo (10,1 PF). Gotowe: `amd/DeepSeek-V4.1-Flash-Quark-MXFP4` (TP2, GSM8K 92,04 vs 92,49), `amd/GLM-5.3-Flash-Quark-MXFP4` (182 GiB, TP4).
- Minimum: DeepSeek-V4.1-Flash 2× MI355X (TP2, Engram w RAM hosta), GLM-5.3-Flash 4× (TP4). Opublikowane: GLM MXFP4 na 4× 262 → 2356 tok/s wyjścia przy współbieżności 1 → 48 (OneNexus).
- Uncensored dla AMD: dealignai FP8 (DS w natywnym formacie, GLM FP8); MXFP4 uncensored DS od Infatoshi (HarmBench 287/300 zgodnych). Przekwantowanie wersji uncensored może przywrócić odmowy.
- Test: Daytona 4× MI355X spot, 2 h, ok. 42 $ (twardy limit 2,5 h = 53 $): DS na TP2 i GLM na TP4, SGLang `sglang-rocm:v0.5.23-rocm10-mi35x`, współbieżność 1…256, `bench_serving`, GSM8K jako kontrola. Właściciel: konto Daytona + karta + doładowanie ok. 60 $.

## Na później
- Własna ablacja na dużym MoE: rzut rank-1 w czasie działania (wzór K-207) w vLLM/SGLang; mHC×4 wymaga rzutu na 4 strumieniach; kierunek: 4–10 h węzła 8×H200.

## Powiązane
- [[produkt-prawo]]
- [[mi300x]]
- [[uncensored-ablacja-kierunku]]
- [[2026-11-28-k207-ablacja-zamiast-lora]]
