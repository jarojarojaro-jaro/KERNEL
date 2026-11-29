# Stan prac Kernela (2026-11-29 ok. 16:45, przed limitem konta)

JARO 29.11 14:58: „tak, rób testy - wszystkie co można zrobić na 7900 XTX”. Kolejka idzie sama na jaroserverai.

## Na GPU (kolejka, `kol stan`)
- `~/k134/k248.jobs` — DFlash2 na produkcji Mai (bin-k248, wt-k248 2e347add); wynik `cat ~/k134/k248/summary.txt` (arms prod/k248/df2/df2pol). Bramka: k248 = prod bitowo, pl ≥ −2%.
- `~/k134/gem2b.jobs` — kandydat do wdrożenia Mai „pg” = bin-gem2 + `IK2_GEM_EXP_LDS=2 IK2_GEM_VOPT=1 IK2_GEM_RMOE64=1 IK2_GEM_VRAM=1 IK2_GEM2_LG_FUSE=1 IK2_GEM2_DET_SAMPLE=1`: fit (max kontekst z drafterem → `~/k134/gem2/max-vram`), wall ABBA prod/pg, deep (igła na ~98% max). Wyniki `~/k134/gem2/{fit.txt,wall.txt,res.jsonl}`.
  - Jeśli PASS (md5 T=0 = prod, igła 5/5, pl ≥ −2%): wdrożyć w `~/k134/maya-atomic.json` (exe bin-gem2, env jw., `--max-context` = max-vram), backup `maya-atomic.prev-k207.json`, restart przez kolejkę, TOPKI/REKORDY.

## Podagent (ginie z procesem)
- K243Finish: port few-row WMMA MMQ (upstream #32224) do `~/wt/k243` (stan: niezacommitowane zmiany + `/tmp/k243k` na Jarvie). Jeśli nie zostawił `~/k134/k243.jobs`, dokończyć: gate `test-backend-ops -o MUL_MAT`, llama-bench `-d 2048 -p 1..64 -ub 64` K243=0/1, KLD `-ub 16`. Cel: tanie okna 17–64 tokenów (dziś 16 tok. 34 ms, 24 tok. 71 ms, 64 tok. 107 ms).

## Gemini 4 Neon high
- `~/praca/gem-inkling`, runda 3 (unit `gem-inkling-r3`): CERT_HEAD (`IK2_GEM3_CERT_HEAD`) i uwaga długiego kontekstu (`IK2_GEM3_ATTN_LONG`). Po KONIEC RUNDY: RACE.md „DO POMIARU (runda 3)”, build bin przez zbuduj.sh, pomiar jak gem2.sh.

## Wyniki dziś (zapisane w wiki 665b9e1 + ten commit)
- K-245, K-256 zamknięte (kod); K-259 census; K-258 split ≤1% (odrzucone); K-250 bf16 +2,3% (poniżej progu); K-260 ngram-mod −20% T=0,7, 0 przy T=0; deck: E vs upstream D0 ×3,3 wall, ×11,3 copy; vs strojony T=0,7 ×1,35, T=0 ×0,58.
- Gemini r2: g1 +3,4%/+2,5% (pl −0,7%), Q8P −6%, ROUTE −7%, FUSE_MICRO pl −3,6%, DET_SAMPLE determinizm T=0,7 OK.

## Raport dla JARO po wznowieniu
k248, gem2b (wdrożenie Mai), K-243, Gemini r3; hash commita.
