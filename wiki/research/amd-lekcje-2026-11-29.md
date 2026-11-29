---
typ: research
tags: [research, amd, rdna3, gfx1100, inkling, maya, qwen, metody, uwaga, kernele]
aktualizacja: 2026-11-29
zrodlo: Ciru jcbtc/Inkling-2-Mini-CIRU-Halo-Agent-gfx1151 v1.7.0 (README, ops/hip_moe_decode.hip, hip_attn_decode.hip, hip_glue_decode.hip); stew675/llama-cpp-rdna-boosts r382 (patches/README.md:3760-3800, archive/docs/patch-notes-history.md:6140-6180); zolotukhin/zinc @71feb12; REKORDY.md:278 (K-200), KOLEJKA-TESTOW K-158b, K-164, fa-d256
status: aktualne
---
# Co z roboty AMD (Ciru, rdna-boosts, ZINC) da się odtworzyć u nas: tok myślenia, liczby, plan

**Najważniejsza lekcja dotyczy uwagi przy długim kontekście. Ciru mierzy osiągane GB/s każdego kernela i doprowadza uwagę dekodu przy 128K do ok. 90% szczytu pasma karty (227,7 GB/s na Strix Halo). U nas każdy token kontekstu kosztuje ok. 21 ns na krok dekodu, czyli ok. 440 GB/s, 46% pasma XTX. Gdyby uwaga doszła do 80% pasma: +9% przy 90k, ok. +27% przy 384k [przypuszczam]. Druga lekcja to metoda rdna-boosts: liczyć launche na token i zwijać je w fuzje, bitowo zgodnie. Na gfx1100 samo zwinięcie zapisu KV q4_0 dało im +12% tg.**

## Tok myślenia autorów (co robią inaczej niż my)
- **Ciru:**
  - Każdy kernel ma podany osiągnięty GB/s względem szczytu: MoE 220–225 GB/s (92–94%), uwaga 128K 227,7 GB/s, głowa z argmaxem 248 GB/s. Optymalizuje to, co jest daleko od sufitu.
  - Każda fuzja przechodzi parytet bit w bit (router top-8 dla M = 1, 8, 16, 40, 64).
  - Każda jednostka ma wyłącznik i fallback. Sprawdzane jest 0 spillów VGPR.
  - Każde wydanie ma sparowane bramki live (stara i nowa wersja na tej samej maszynie).
- **rdna-boosts:**
  - Census launchy na token przy wyłączonych grafach (726 → 510 na Qwen3-30B-A3B). Fuzja to zwinięcie kernela małego opu do sąsiada, dowiedzione bitowo: kwantyzator q4_0 z jednej fali daje to samo co referencja sekwencyjna.
  - Klasyfikacja czystości per blok: bit w bit albo KLD.
  - Po błędzie, który uciekł (chunked GDN przy n_seqs>1 dawał KLD 0,62), wprowadzili obowiązkową, zautomatyzowaną bramkę KLD prefillu z n_seq=4. Testy jednej sekwencji błędu nie widziały.
- **ZINC:**
  - Uczciwe porównanie: ta sama karta, ten sam GGUF, mediana z 3 biegów po rozgrzewce, llama.cpp z tagu wydania, akceptacja draftów podana przy każdym wyniku spekulacji.
  - Silnik jest słabszy od Mai na GB/s, ale metodę porównania warto przejąć.
- **Wniosek dla nas:**
  - Mierzymy czasy w ms (IK2_PROF, księga K-158b), ale nie mamy tabeli „bajty / czas / % pasma” per kernel ani censusu launchy per token dla Mai i Qwena.
  - Bez tego nie wiemy, który kernel stoi daleko od sufitu. To jest pierwszy krok do odtworzenia ich podejścia: K-258 i K-259.

## Liczby u nas (z rekordów)
- **Maya, dekod (K-200, REKORDY:278):**
  - 2k 131,1 t/s = 7,63 ms; 32k 123,8 = 8,08 ms; 90k 105,6 = 9,47 ms.
  - Przy 384k: dalszy dekod 63,3 t/s = 15,80 ms (K-202, 27.11).
- **Nachylenie:**
  - (9,47 − 7,63) / 88k = **20,9 ns na token kontekstu**; od 2k do 384k 21,4 ns, czyli spójnie.
  - KV q4 celu to 9216 B na token. 9216 B / 20,9 ns = **ok. 440 GB/s = 46% z 960 GB/s** [przypuszczam: zakłada, że drafter nie dokłada kosztu liniowego w kontekście].
- **Przy 80% pasma** nachylenie spadłoby do ok. 12 ns na token:
  - 90k: 9,47 → ok. 8,7 ms (+9%);
  - 384k: 15,8 → ok. 12,4 ms (ok. +27%);
  - IQ3_S przy 1M (K-203, 67 t/s) zysk byłby większy [przypuszczam].
- **Token przy 2k:** w księdze K-158b przy P=1024 normy, qkv, wyjście, router i combine to razem ok. 6 ms z ok. 11 ms części, a eksperci ok. 3 ms. Przy pojedynczym tokenie XTX jest więc ograniczony opóźnieniem małych kerneli, nie pasmem. Na Strix Halo (256 GB/s) jest odwrotnie, dlatego tabele Ciru dla B=1 nie przekładają się wprost.

## Co odtwarzamy (kolejność wg możliwego zysku)
1. **K-258:** tabela pasma uwagi dekodu Mai (kernel K-200) przy 2k / 32k / 128k / 384k: bajty, czas, % szczytu. Potem strojenie split-KV według wzoru Ciru.
   - Ich wzór: BN=32, pakowanie zapytań GQA i wierszy okna do 32 w jednym WMMA, bez materializacji, osobny combine.
   - Obecny podział i zajętość CU sprawdzić w kodzie K-200.
2. **K-259:** census launchy na token (Maya i Qwen k047) metodą rdna-boosts, a potem lista fuzji do zrobienia bitowo. Dla Qwena w tym sprawdzenie, czy ATTN_PREP_MT obejmuje to samo co ich fold zapisu KV q4_0 (+12% tg na gfx1100).
3. **K-250:** chunked GDN fp32 z osobnym plikiem gfx11. Nowe względem mainline, gdzie chunk GDN jest wyłączony na gfx1100: +4,3% prefillu Qwena przy KLD 4e-5. Bramka koniecznie przy n_seq=4.
4. **K-248:** DFlash2 jako ponowny test K-164 na dzisiejszej produkcji (K-185, K-158s, K-200 zmniejszyły koszt weryfikacji). To nie jest nowość:
   - 25.11 DFlash2 dał przy T=0 3,73 tok./okno wobec 3,09 dla DSpark, L2k +13,9%, ale polski −4,5%, więc nie wdrożyliśmy.
   - Nasz drafter po K-164c kosztuje 2,54 ms (wagi Q8, shortlista głowy), a Ciru 4,48 ms (W6).

## Poprawki po pierwszym raporcie z 29.11
- **K-251** (prefill FA głowy 256, #31746) jest już zrobione: `GGML_HIP_FA_D256_VAR=83`, +5,8% przy 128k, bitowo zgodne, wdrożone 2026-11-09 ([[2026-11-08-fa-d256-prefill]]). Przeniesione do odrzuconych jako duplikat.
- **DFlash2** nie jest nowy: K-164 z 25.11. Dlatego K-248 to retest, a nie port.
- **K-249** (pasmo weryfikacji): nasze MMVQ przy n=5 już robi 762 GB/s (79% pasma, [[raport-24r-mmvq-pasmo]]). Zysk z fuzji wokół niego zostaje, ale z samego kernela mały.

## Na później
- Kernel MoE Ciru dla M>1 (pary M16 → M32 tego samego eksperta, wagi pre-tiled w układzie operandu B WMMA, prefetch kt+1 w rejestrach, bez LDS dla B) to wzór dla okna weryfikacji i prefillu. Zmienia kolejność sum, więc wymaga bramki KLD, a nie md5. Wrócić po K-258/K-259.

## Test u nas
K-258, K-259, K-250, K-248 w [[KOLEJKA-TESTOW]]; jaroserverai 29.11 był wyłączony, nic nie mierzone.

## Powiązane
- [[ciru-ai]]
- [[rdna-boosts]]
- [[zinc]]
- [[linki-2026-11-29]]
- [[maya-ik2-inkling]]
