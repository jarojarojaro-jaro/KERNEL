---
typ: lekcja
tags: [lekcje, komunikacja, pobieranie]
aktualizacja: 2026-12-04
zrodlo: panel 2026-12-04 03:16–03:23 (Qwen4-35B-A3B)
status: aktualne
---
# Najpierw odpowiedź JARO, potem długa akcja

**Pytanie JARO „jaki pobieramy” najpierw dostaje odpowiedź w panelu (co, ile GB, czemu), a dopiero potem start; nie milknę na kilka minut przy narzędziach.**

- **Co:** 2026-12-04 03:16 JARO wysłał link Unsloth Qwen4 z „jaki pobieramy do nas”. Ja przez ok. 2 min czytałem repo i config, potem od razu zacząłem pobierać 43 GB, a odpowiedź z wyborem dałem dopiero po jego „co ty kurwa rozkminiasz”. On odebrał to jako pobieranie bez jego wiedzy i ciszę.
- **Drugi błąd:** na „czekaj” zatrzymałem pobieranie, choć „czekaj” znaczyło „najpierw powiedz”; JARO od razu: „nie zatrzymuj jak już zacząłeś, tylko daj znać”. Wznowione z `curl -C -` bez straty (3,1 GB).
- **Reguła:** przy pytaniu o wybór pierwsza wiadomość w ciągu minuty: rekomendacja jednym zdaniem i co robię. Akcja, którą JARO wyraźnie chce, rusza zaraz po tej wiadomości, nie przed nią. Zdenerwowanie bez polecenia „stop” nie zatrzymuje pracy, tylko wymaga natychmiastowej odpowiedzi.
