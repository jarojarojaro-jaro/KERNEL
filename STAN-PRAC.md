# Stan prac Kernela (2026-11-29 ok. 16:45, przed limitem konta)

JARO 29.11 14:58: „tak, rób testy - wszystkie co można zrobić na 7900 XTX”. Kolejka idzie sama na jaroserverai.

## Na GPU (kolejka, `kol stan`)
- K-248 ZROBIONE: df2 +1,0% T=0, +1,4% T=0,7, json −9,9% → odrzucone.
- gem2b PASS i WDROŻONE 2026-11-29 (bin-gem2, ctx 669 696).
  - Jeśli PASS (md5 T=0 = prod, igła 5/5, pl ≥ −2%): wdrożyć w `~/k134/maya-atomic.json` (exe bin-gem2, env jw., `--max-context` = max-vram), backup `maya-atomic.prev-k207.json`, restart przez kolejkę, TOPKI/REKORDY.

## Podagent (ginie z procesem)
- K-243 odrzucone (−9% tylko przy 24–64 kolumnach, wolniej ≤16).

## Gemini 4 Neon high
- `~/praca/gem-inkling`, runda 3 (unit `gem-inkling-r3`): CERT_HEAD (`IK2_GEM3_CERT_HEAD`) i uwaga długiego kontekstu (`IK2_GEM3_ATTN_LONG`). Po KONIEC RUNDY: RACE.md „DO POMIARU (runda 3)”, build bin przez zbuduj.sh, pomiar jak gem2.sh.

## Wyniki dziś (zapisane w wiki 665b9e1 + ten commit)
- K-245, K-256 zamknięte (kod); K-259 census; K-258 split ≤1% (odrzucone); K-250 bf16 +2,3% (poniżej progu); K-260 ngram-mod −20% T=0,7, 0 przy T=0; deck: E vs upstream D0 ×3,3 wall, ×11,3 copy; vs strojony T=0,7 ×1,35, T=0 ×0,58.
- Gemini r2: g1 +3,4%/+2,5% (pl −0,7%), Q8P −6%, ROUTE −7%, FUSE_MICRO pl −3,6%, DET_SAMPLE determinizm T=0,7 OK.

## Raport dla JARO po wznowieniu
k248, gem2b (wdrożenie Mai), K-243, Gemini r3; hash commita.
