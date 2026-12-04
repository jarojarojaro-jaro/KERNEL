#!/usr/bin/env python3
"""REACTOR API - the reactor's numbers as JSON for the side panel of the Kernel chat (panel Jarvo).

GET /json on 127.0.0.1 (default port 18797): one snapshot (GPU, CPU, I/O, LLM, processes) plus
~2 minutes of history for the graphs. Same read-only sensors as reactor.py (sensors.Sampler).

Sampling runs only while someone reads: 4 Hz for IDLE_AFTER s after the last request, then the
thread sleeps (about 0 CPU with no viewer). The running llama-swap model comes from GET /running
on :8080 every 2 s (100-300 ms timeout, silent on error). Pure standard library.

LLM figures follow the model llama-swap runs (its proxy port):
- llama-server: its own --log-file (prefill t/s, progress, ETA, last prompt / eval lines) and GET /slots
  (decode t/s), the same parser as reactor.py (sensors.LlamaLog);
- Maya (Inkling): GET /metrics of its server.py ("live": reading/generating, prompt_read/total, tok_s,
  tok_s_mean, prefill_tok_s_mean; "requests": the last request's prefill and decode t/s).
"""
import argparse
import glob
import http.client
import json
import os
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from sensors import LlamaLog, Sampler  # noqa: E402

NO_LOG = "/nonexistent/reactor-api.log"


def _get_json(port, path, timeout):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=timeout)
    try:
        c.request("GET", path)
        r = c.getresponse()
        body = r.read()
        return json.loads(body) if r.status == 200 else None
    finally:
        c.close()


def _llama_on_port(port):
    """(pid, --log-file) of the llama-server listening on `port` (from its command line), or None."""
    for d in glob.glob("/proc/[0-9]*"):
        try:
            with open(d + "/comm", "rb") as f:
                if f.read().strip() != b"llama-server":
                    continue
            with open(d + "/cmdline", "rb") as f:
                a = f.read().decode("utf-8", "replace").split("\0")
        except OSError:
            continue
        def arg(o):
            return a[a.index(o) + 1] if o in a and a.index(o) + 1 < len(a) else None
        if arg("--port") == str(port):
            return int(d.rsplit("/", 1)[1]), arg("--log-file")
    return None


class MayaLog:
    """The LlamaLog interface (what Sampler.sample and Reactor._build read) over Maya's GET /metrics."""
    def __init__(self):
        self.port = None
        self.real = "maya"        # (not None: Sampler polls no /slots for it)
        self.active = False
        self.m = None
        self.t = 0.0

    def poll(self):
        if self.port is None:
            self.m = None
            return
        try:
            self.m = _get_json(self.port, "/metrics", 0.4)
        except (OSError, ValueError, http.client.HTTPException):
            self.m = None
        live = (self.m or {}).get("live") or {}
        self.active = live.get("state") in ("reading", "generating")

    def from_slots(self, snap):
        pass

    def _live(self):
        return (self.m or {}).get("live") or {}

    def _last(self):
        r = (self.m or {}).get("requests") or []
        return r[-1] if r else {}

    @property
    def phase(self):
        st = self._live().get("state")
        return "prefill" if st == "reading" else "decode" if st == "generating" else "idle"

    def live_rate(self):
        return (self._live().get("tok_s") or 0.0) if self.phase == "decode" else 0.0

    def live_prefill(self):
        return (self._live().get("prefill_tok_s_mean") or 0.0) if self.phase == "prefill" else 0.0

    def tok_mean(self):
        return self._live().get("tok_s_mean") if self.phase == "decode" else None

    @property
    def prefill_n(self):
        return self._live().get("prompt_read") if self.phase == "prefill" else None

    @property
    def prefill_progress(self):
        lv = self._live()
        if self.phase != "prefill" or not lv.get("prompt_total") or lv.get("prompt_read") is None:
            return None
        return lv["prompt_read"] / lv["prompt_total"]

    def eta_left(self):
        lv = self._live()
        pp = self.live_prefill()
        if self.phase != "prefill" or not pp or lv.get("prompt_total") is None or lv.get("prompt_read") is None:
            return None
        return max(0.0, (lv["prompt_total"] - lv["prompt_read"]) / pp)

    def n_generated(self):
        return self._live().get("generated") if self.phase == "decode" else None

    @property
    def last_prompt(self):
        return self._last().get("prefill_tok_s")

    @property
    def last_prompt_n(self):
        return self._last().get("prompt_tokens")

    @property
    def last_cached(self):
        """Prompt tokens of the last request the conversation cache already held (Maya's `reused`)."""
        return self._last().get("reused")

    @property
    def last_eval(self):
        return self._last().get("decode_tok_s")

    @property
    def last_prompt_est(self):
        return False


DT = 0.25                 # sampling period while a viewer is there
IDLE_AFTER = 15.0         # s without a request -> sampling stops
HIST_N = 120              # points per graph in the answer (2 Hz history -> last 60 s)
SWAP_EVERY = 2.0          # s between GET /running on the llama-swap port (and the backend's process scan)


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
        self.backend = None       # "llama-server" | "maya" | None (no model on the swap port)
        self.llog = None          # (sensors.LlamaLog of the swap's llama-server: its --log-file)
        self.mlog = MayaLog()
        self.dec = None           # (decode mean, llama-server: [t0, n0, mean] of the running answer)
        self.dec_last = None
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
            proxy = next((m.get("proxy") for m in d.get("running") or [] if m.get("state") == "ready"), None)
        except (OSError, ValueError, http.client.HTTPException):
            self.swap, proxy = [], None
        port = None
        if proxy:
            try:
                port = int(proxy.rsplit(":", 1)[1].split("/")[0])
            except (IndexError, ValueError):
                port = None
        ll = _llama_on_port(port) if port else None
        self.llog.path = (ll[1] or NO_LOG) if ll else NO_LOG
        self.mlog.port = port if port and not ll else None
        self.backend = "llama-server" if ll else "maya" if port else None
        self.s.log = self.mlog if self.backend == "maya" else self.llog

    def _decode_mean(self, log):
        """t/s of the running answer since its first decoded token (llama-server: from n_gen; Maya: its own)."""
        if isinstance(log, MayaLog):
            m = log.tok_mean()
            if m:
                self.dec_last = m
            return m
        n, now = log.n_generated(), time.monotonic()
        if log.phase != "decode" or n is None:
            if self.dec and self.dec[2]:
                self.dec_last = self.dec[2]
            self.dec = None
            return None
        if self.dec is None or n < self.dec[1]:
            self.dec = [now, n, None]
        elif now - self.dec[0] >= 0.5:
            self.dec[2] = (n - self.dec[1]) / (now - self.dec[0])
        return self.dec[2]

    def _run(self):
        while True:
            with self.cv:
                while time.monotonic() - self.last_req > IDLE_AFTER:
                    self.cv.wait()
            if self.s is None:
                self.s = Sampler(NO_LOG, slots=True)
                self.llog = self.s.log
            t0 = time.monotonic()
            self._swap()
            self.s.sample()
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
        tok_mean = self._decode_mean(log)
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
            "llm": {"swap": self.swap, "backend": self.backend, "server": self.backend is not None,
                    "model": (llama[1] if llama and self.backend == "llama-server" else None),
                    "phase": log.phase, "tok": r1(log.live_rate()), "pp": r1(log.live_prefill()),
                    "tok_mean": r1(tok_mean), "tok_mean_last": r1(self.dec_last),
                    "prefill_n": log.prefill_n, "prefill_progress": r1(log.prefill_progress, 3),
                    "eta": r1(log.eta_left()), "n_gen": log.n_generated(),
                    "last_prompt": r1(log.last_prompt), "last_prompt_n": log.last_prompt_n,
                    "last_prompt_est": bool(log.last_prompt_est),
                    "last_cached": getattr(log, "last_cached", None),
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
