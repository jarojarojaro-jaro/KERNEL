#!/usr/bin/env python3
"""K-274 exactness gate for prefill switches: the same long documents (32K/64K/128K tokens of corpus.txt) + a fixed
question, T=0, 96 tokens, thinking off, each on a fresh prefix (salt line first) -> md5 of the answer per length."""
import hashlib, json, sys, time, urllib.request
port = sys.argv[1]
txt = open("/home/jaro/qwen-opt/fa-d256/corpus.txt", encoding="utf-8").read()
while len(txt) < 420000: txt += "\n\n" + txt
for n_chars, name in ((96000, "32K"), (192000, "64K"), (390000, "128K")):
    b = {"messages": [{"role": "user", "content": f"[{name}]\n" + txt[:n_chars] + "\n\nWypisz pięć najważniejszych liczb z powyższego tekstu i krótko wyjaśnij każdą."}],
         "max_tokens": 96, "temperature": 0, "stream": False, "chat_template_kwargs": {"enable_thinking": False}}
    r = urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", data=json.dumps(b).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time(); d = json.load(urllib.request.urlopen(r, timeout=900)); dt = time.time() - t0
    c = d["choices"][0]["message"]; out = (c.get("reasoning_content") or "") + (c.get("content") or "")
    t = d.get("timings") or {}
    print(json.dumps({"len": name, "prompt_n": t.get("prompt_n"), "prefill_tps": round(t.get("prompt_per_second", 0), 1),
                      "wall_s": round(dt, 2), "md5": hashlib.md5(out.encode()).hexdigest()[:8], "text": out[:70]}, ensure_ascii=False), flush=True)
