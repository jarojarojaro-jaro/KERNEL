import csv, glob, json, sys, collections
out = "/tmp/k274api"; t = json.load(open(out + ".json"))["timings"]; steps = t["predicted_n"] - t.get("draft_n_accepted", 0)
kr = list(csv.DictReader(open(glob.glob(out + "/**/*kernel_trace.csv", recursive=True)[0])))
end = max(int(r["End_Timestamp"]) for r in kr); start = end - int(t["predicted_ms"] * 1e6)
busy = sum(int(r["End_Timestamp"]) - int(r["Start_Timestamp"]) for r in kr if int(r["Start_Timestamp"]) >= start)
api = list(csv.DictReader(open(glob.glob(out + "/**/*hip_api_trace.csv", recursive=True)[0])))
by = collections.Counter(); n = collections.Counter(); tid = collections.Counter()
for r in api:
    s, e = int(r["Start_Timestamp"]), int(r["End_Timestamp"])
    if s < start or s > end: continue
    by[r["Function"]] += e - s; n[r["Function"]] += 1; tid[r.get("Thread_Id", "?")] += e - s
print("# MTP2 BEST under hip-trace: %.1f t/s, step %.2f ms, GPU busy %.2f ms/step, accepted %s/%s" % (t["predicted_per_second"], t["predicted_ms"]/steps, busy/1e6/steps, t.get("draft_n_accepted"), t.get("draft_n")))
print("# HIP API time per step: %.2f ms; threads: %s" % (sum(by.values())/1e6/steps, [(k, round(v/1e6/steps, 2)) for k, v in tid.most_common(4)]))
for f, v in by.most_common(22):
    print("%8.3f ms/step %8.1f calls/step  %s" % (v/1e6/steps, n[f]/steps, f))
# gaps: GPU idle intervals in decode window, longest ones, and which API call was running at that moment on the main thread
ks = sorted((int(r["Start_Timestamp"]), int(r["End_Timestamp"])) for r in kr if int(r["Start_Timestamp"]) >= start)
gaps = []; cur = ks[0][1]
for s, e in ks[1:]:
    if s > cur: gaps.append((s - cur, cur, s))
    cur = max(cur, e)
gaps.sort(reverse=True); tot = sum(g[0] for g in gaps)
print("# GPU idle total %.2f ms/step in %d gaps; gaps > 0.2 ms: %.2f ms/step (%d)" % (tot/1e6/steps, len(gaps), sum(g[0] for g in gaps if g[0] > 2e5)/1e6/steps, sum(1 for g in gaps if g[0] > 2e5)))
apis = sorted((int(r["Start_Timestamp"]), int(r["End_Timestamp"]), r["Function"]) for r in api if int(r["Start_Timestamp"]) >= start)
import bisect
starts = [a[0] for a in apis]
cause = collections.Counter()
for g, a, b in gaps:
    if g < 2e5: continue
    i = bisect.bisect_right(starts, b) - 1
    # the API call that ended last before the gap ended = what the host did just before re-feeding the GPU
    while i >= 0 and apis[i][1] > b: i -= 1
    cause[apis[i][2] if i >= 0 else "?"] += g
print("# API call just before the GPU resumed (big gaps), ms/step:")
for f, v in cause.most_common(8): print("%8.3f  %s" % (v/1e6/steps, f))
