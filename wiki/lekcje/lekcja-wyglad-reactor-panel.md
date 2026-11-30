---
typ: lekcja
tags: [lekcje, produkt, ui]
aktualizacja: 2026-11-30
zrodlo: rozmowa panel 2026-11-30 01:11–01:14; JARVO e1ecfe66, 61ec65e9 i następny commit
status: aktualne
---
# Lekcja: wygląd widżetu w panelu = styl panelu plus kolor, który niesie informację

**Pierwsza wersja kolumny REACTOR (neon, róż, poświata, kręcący się pierścień) JARO odrzucił („pedalsko”), druga (czarno-biała, kolor tylko dla ostrzeżeń) też („zbyt emo”); dobra jest trzecia: baza panelu (mono, ostre krawędzie, tokeny motywu) i stonowana skala barw, która zmienia się z prędkością i obciążeniem.**

- Reguła: kolor ma znaczyć liczbę (szybciej, goręcej, mocniej), nie dekorować; w spoczynku spokojnie, w pracy żywo.
- Reguła: przed pokazaniem robię zrzut stanu „pracuje” (podmiana danych tylko w karcie testowej), bo spoczynek nie pokazuje kolorów.
- Reguła: kolumna obok rozmowy bez przewijania, sprawdzone zrzutem przy 1000 i 760 px wysokości.
- Reguła (30.11 01:16): wtyczkę Jarvo buduję z `git archive HEAD` w katalogu tymczasowym, nie z drzewa roboczego `~/dev/JARVO`: w trakcie mojego builda inny agent zaczął tam zmianę „kompresja” i jego niedokończone pliki weszły do wdrożonej wtyczki; poprawione przebudową z HEAD w tej samej turze, zanim panel się zrestartował.

## Powiązane
- [[narzedzia/reactor-monitor]]
