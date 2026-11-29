---
typ: stos
tags: [stos, serwowanie, llama-swap, xtx, jaroserverai, produkcja]
aktualizacja: 2026-11-29
zrodlo: polecenie JARO 2026-11-29 17:31 (przez operatora); ~/qwen-opt/swap/{config.yaml,res/results.jsonl,swap.jobs} na jaroserverai
status: aktualne
---
# Czat :8080 na jaroserverai = llama-swap v277: pięć modeli XTX, jeden w VRAM naraz

**Od 2026-11-29 na 127.0.0.1:8080 działa llama-swap v277 (sha256 tarballa 4491652a…, binarka 1d399af2…; `~/qwen-opt/swap/llama-swap`, konfiguracja `~/qwen-opt/swap/config.yaml`, topka `topki/xtx/swap.sh`, ACTIVE=swap). Modele ładuje na żądanie, a przy starcie wczytuje Qwena. Przełączenie modelu trwa ok. 7 s.**

## Modele (/v1/models) i pomiar przez llama-swap
Warunki: 128 tokenów, T=0, streaming, bez myślenia, prompt-opowiadanie. To nie jest wall.py, więc liczby nie są wprost porównywalne z [[TOPKI]].

| id | topka | ładowanie (cache stron / dysk) | t/s | VRAM |
|---|---|---|---|---|
| qwen3.8-27b (domyślny) | qwen-uncensored.sh | 6,2–6,6 s | 84,5–89,8 | 22,46 GiB |
| inkling-2-mini | inkling.sh (Maya bin-gem2, 696 969) | 6,5 s | 109–111 | 23,78 GiB |
| inkling-2-mini-1m | inkling-1m.sh (IQ3_S) | 7,7 / 28,7 s | 85–88 | 23,67 GiB |
| bonsai-2.5 | bonsai.sh | 4,2 / 21,8 s | 103–126 | 13,87 GiB |
| qwen3.8-27b-ud | qwen.sh | 6,8 / 18,8 s | 81–83 | 21,86 GiB |

- Po wyładowaniu modelu i po zatrzymaniu serwera VRAM wraca do 0,03 GiB.

## Obsługa
- **Start:** `~/qwen-opt/l1tok/chat8080.sh restore`.
- **Stop:** `chat8080.sh stop`.
- **Restart:** `tools/topka-restart.sh`.
- **Wyładowanie modeli:** `curl -X POST 127.0.0.1:8080/api/models/unload`.
- **Rollback:** `echo qwen-uncensored > ~/qwen-opt/topki/xtx/ACTIVE && ~/qwen-opt/tools/topka-restart.sh`.
- **Po restarcie maszyny:** keeper i @reboot startują ACTIVE, czyli swap.
- **Kolejka GPU** zatrzymuje i przywraca swap tak samo jak dawniej pojedynczy serwer.

## Podpięcie na Jarvie
- omp i panel Kernela: dostawca `local-ai` w `~/.omp/agent/models.yml`, tunel `xtx-tunel.service` (127.0.0.1:18080 → jaroserverai 127.0.0.1:8080).
- Czat Jarvo (Hermes) ma własną listę dostawców w `~/.local/share/jarvo`. Kernel jej nie dotyka, podpina ją operator albo Jarvo: OpenAI-compatible `http://127.0.0.1:18080/v1`, bez klucza, nazwa „Local AI”, kontekst jak w tabeli.

## Ryzyka
- llama-swap nie podaje długości kontekstu w `/v1/models`, a omp bez niej zakłada 128k. Dlatego w `~/.omp/agent/models.yml` (dostawca `local-ai`, nazwa od JARO 29.11 18:05; `modelOverrides.<id>.contextWindow`) wpisane są: 262 144 / 204 800 / 696 969 / 1 048 576 / 262 144; `omp models` pokazuje je od 29.11 17:58. omp czyta też `max_model_len` / `context_length` z wpisu listy, ale llama-swap wstawia metadane tylko pod `meta`.
- `/health` llama-swap odpowiada OK także wtedy, gdy model nie jest załadowany. Gotowość modelu sprawdza `/upstream/<id>/health`, a n_ctx `/upstream/<id>/props`.
- Zapytanie o inne id wyrzuca Qwena z VRAM.

## Powiązane
- [[TOPKI]]
- [[lekcja-jak-user-testuje-model]]
