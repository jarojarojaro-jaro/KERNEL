---
typ: lekcja
tags: [lekcje, rdna3, hip-graph, profil, xtx]
aktualizacja: 2026-12-04
zrodlo: ~/qwen-opt/k274/apiprof.txt (rocprofv3 --hip-runtime-trace --kernel-trace, Qwen4-35B-A3B MTP2, 2026-12-04); [[2026-12-04-k274-qwen4-xtx]]
status: aktualne
---
# „GPU stoi połowę kroku” przy grafach HIP to odstępy między kernelami, nie host

**Qwen4-35B-A3B MTP2 na XTX: GPU zajęte 13,8 z 26,6 ms kroku, a z 12,75 ms przestoju 10,2 ms to ok. 2 800 przerw po ok. 4,5 µs między kernelami w grafie HIP; host czekał (hipStreamSynchronize 20 ms/krok), więc trzy rundy „mniej hosta” (async wejścia, wiele grafów, sampler na GPU, overlap MTP) dały razem tylko +1%.**

- **Co:** z profilu samych kerneli wniosek „połowa kroku to host” był za szybki; runda 2 i 3 Gemini celowały w host i chybiły.
- **Dlaczego:** sam `--kernel-trace` pokazuje tylko czas kerneli; dopiero ślad HIP API z rozkładem przerw (ile, jak długie, co host robił tuż przed wznowieniem) odróżnia czekanie na hosta od odstępu dispatchu.
- **Reguła:** przy „GPU zajęte < 70%” najpierw `rocprofv3 --hip-runtime-trace --kernel-trace` i histogram przerw (`qwen-opt/k274/apian.py`); wiele krótkich przerw = liczba kerneli (fuzje), mało długich = host/synchronizacja.
