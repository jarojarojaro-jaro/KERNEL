#!/usr/bin/env python3
"""REACTOR API - the reactor's numbers as JSON for the side panel of the Kernel chat (panel Jarvo).

GET /json on 127.0.0.1 (default port 18797): one snapshot (GPU, CPU, I/O, LLM, processes) plus
~2 minutes of history for the graphs. Same read-only sensors as reactor.py (sensors.Sampler).

Sampling runs only while someone reads: 4 Hz for IDLE_AFTER s after the last request, then the
thread sleeps (about 0 CPU with no viewer). The running llama-swap model comes from GET /running
on :8080 every 2 s (100-300 ms timeout, silent on error). Pure standard library.
"""
import argparse
import http.client
import json
import os
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from sensors import Sampler  # noqa: E402

DT = 0.25                 # sampling period while a viewer is there
IDLE_AFTER = 15.0         # s without a request -> sampling stops
HIST_N = 120              # points per graph in the answer (2 Hz history -> last 60 s)
SWAP_EVERY = 2.0          # s between GET /running on the llama-swap port


def r1(v, n=1):
    return None if v is None else round(float(v), n)


class Reactor:
    def __init__(self, swap_port):
        self.s = None
        self.lock = threading.Lock()
        self.cv = threading.Condition(self.lock)
        self.last_req = 0.0
        self.snap = b'{"ok": false, "why": "starting"}'
        self.swap_port = swap_port
        self.swap = []
        self.swap_t = 0.0
        threading.Thread(target=self._run, daemon=True).start()

    def want(self):
        with self.cv:
            first = time.monotonic() - self.last_req > IDLE_AFTER
            self.last_req = time.monotonic()
            self.cv.notify()
        return first

    def _swap(self):
        now = time.monotonic()
        if now - self.swap_t < SWAP_EVERY:
            return
        self.swap_t = now
        try:
            c = http.client.HTTPConnection("127.0.0.1", self.swap_port, timeout=0.3)
            c.request("GET", "/running")
            r = c.getresponse()
            d = json.loads(r.read()) if r.status == 200 else {}
            c.close()
            self.swap = [{"id": m.get("model"), "name": m.get("name"), "state": m.get("state")}
                         for m in d.get("running") or []]
        except (OSError, ValueError, http.client.HTTPException):
            self.swap = []

    def _run(self):
        while True:
            with self.cv:
                while time.monotonic() - self.last_req > IDLE_AFTER:
                    self.cv.wait()
            if self.s is None:
                # no llama log on purpose: log.real stays None, so /slots of the running
                # llama-server (llama-swap child) is polled whenever one runs
                self.s = Sampler("/nonexistent/reactor-api.log", slots=True)
            t0 = time.monotonic()
            self.s.sample()
            self._swap()
            body = json.dumps(self._build(), separators=(",", ":")).encode()
            with self.lock:
                self.snap = body
            time.sleep(max(0.0, DT - (time.monotonic() - t0)))

    def _build(self):
        s = self.s
        g, c, io, log, p = s.gpu, s.cpu, s.io, s.log, s.procs
        h = {k: [r1(v) for v in list(s.h[k].d)[-HIST_N:]]
             for k in ("gpu", "power", "tj", "vram", "cpu", "tok", "pp", "mbusy")}
        llama = p.llama
        return {
            "ok": True, "t": round(time.time(), 2), "host": os.uname().nodename,
            "gpu": {"ok": g.ok, "name": getattr(g, "name", "GPU"), "gfx": g.gfx, "link": g.link,
                    "busy": g.busy, "mbusy": g.mbusy, "vram_used": g.vram_used,
                    "vram_total": g.vram_total, "t_edge": r1(g.t_edge), "t_junc": r1(g.t_junc),
                    "t_mem": r1(g.t_mem), "crit": g.crit_junc, "power": r1(g.power),
                    "cap": r1(g.cap), "fan": g.fan, "fan_max": g.fan_max, "sclk": r1(g.sclk, 0),
                    "mclk": r1(g.mclk, 0), "sclk_max": g.sclk_max, "mclk_max": g.mclk_max},
            "cpu": {"model": c.model, "n": c.n, "total": r1(c.total), "threads": [r1(x, 0) for x in c.threads],
                    "temp": r1(c.temp), "nvme": r1(c.nvme_temp), "freq": r1(c.freq_avg, 0),
                    "freq_max": r1(c.freq_max, 0), "load": c.load, "mem_total": c.mem_total,
                    "mem_used": c.mem_used, "swap_total": c.swap_total, "swap_used": c.swap_used,
                    "uptime": int(c.uptime)},
            "io": {"rd": r1(io.rd, 0), "wr": r1(io.wr, 0), "rx": r1(io.rx, 0), "tx": r1(io.tx, 0)},
            "llm": {"swap": self.swap, "server": bool(llama), "model": (llama[1] if llama else None),
                    "phase": log.phase, "tok": r1(log.live_rate()), "pp": r1(log.live_prefill()),
                    "prefill_n": log.prefill_n, "prefill_progress": r1(log.prefill_progress, 3),
                    "eta": r1(log.eta_left()), "n_gen": log.n_generated(),
                    "last_prompt": r1(log.last_prompt), "last_prompt_n": log.last_prompt_n,
                    "last_eval": r1(log.last_eval), "tok_peak": r1(s.h["tok"].peak())},
            "gpu_procs": [[v, pid, comm] for v, pid, comm in p.gpu[:5]],
            "top": [[r1(cpu), rss, pid, comm] for cpu, rss, pid, comm in p.top[:6]],
            "h": h,
        }


def main():
    ap = argparse.ArgumentParser(description="REACTOR API: reactor numbers as JSON")
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=18797)
    ap.add_argument("--swap-port", type=int, default=8080)
    a = ap.parse_args()
    rx = Reactor(a.swap_port)

    class H(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path.split("?")[0] != "/json":
                self.send_error(404)
                return
            if rx.want():
                time.sleep(0.6)          # first sample after idle: CPU %/rates need two readings
            with rx.lock:
                body = rx.snap
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    srv = ThreadingHTTPServer((a.host, a.port), H)
    srv.daemon_threads = True
    srv.serve_forever()


if __name__ == "__main__":
    main()
