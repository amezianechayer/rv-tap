#!/usr/bin/env python3
"""RVTAP_time.tla: smallest BZ such that ZOK holds, per configuration -> ../results/time_results.csv
'>MAX' means no bound <= MAX exists in the explored instance."""
import subprocess, re, csv, os
JAR = os.environ.get("TLA2TOOLS", "tla2tools.jar")
HERE = os.path.dirname(os.path.abspath(__file__)); RES = os.path.join(HERE, "..", "results")
MAXB = 24
def holds(c, bz):
    cfg = "INIT Init\nNEXT Tick\nCONSTANTS\n" + "".join(f"  {k} = {v}\n" for k, v in c.items()) + \
          f"  BZ = {bz}\nINVARIANT ZOK\nCHECK_DEADLOCK FALSE\n"
    name = "tm_" + "_".join(f"{k}{v}" for k, v in c.items()).replace('"', "") + f"_B{bz}"
    f = os.path.join(HERE, "cfg", name + ".cfg"); open(f, "w").write(cfg)
    out = subprocess.run(["java", "-cp", JAR, "tlc2.TLC", "-workers", "2", "-metadir", f"/tmp/tlcstates/{name}",
                          "-config", f, "RVTAP_time.tla"], cwd=HERE, capture_output=True, text=True, timeout=1200).stdout
    if "No error has been found" in out: return True, re.findall(r"([\d,]+) distinct states found", out)[-1]
    if "is violated" in out: return False, None
    open(os.path.join(RES, "tlc", name + ".log"), "w").write(out); raise SystemExit("TLC error " + name)
def minimal(c):
    lo, hi = 0, MAXB
    ok, ds = holds(c, hi)
    if not ok: return f">{MAXB}", "-"
    best = (hi, ds)
    while lo < hi:
        mid = (lo + hi) // 2
        ok, d = holds(c, mid)
        if ok: hi = mid; best = (mid, d)
        else: lo = mid + 1
    return str(best[0]), best[1]
ROWS = []
for nt in (0, 1, 2):
    for susp in ("none", "scope", "global"):
        for arb, split in (("zfirst", "FALSE"), ("rr", "FALSE"), ("txfirst", "FALSE"), ("rr", "TRUE")):
            if nt == 0 and (susp != "none" or arb != "rr" or split != "FALSE"): continue
            for rep in ("FALSE", "TRUE"):
                if nt == 0 and rep == "TRUE": continue
                ROWS.append(dict(NT=nt, K=3, D=4, W=4, SUSP=f'"{susp}"', ARB=f'"{arb}"', SPLIT=split, REPEAT=rep))
w = csv.writer(open(os.path.join(RES, "time_results.csv"), "w"))
w.writerow(["NT", "K", "D", "W", "SUSP", "ARB", "SPLIT", "REPEAT", "min_BZ", "distinct_states_at_min"])
for c in ROWS:
    b, ds = minimal(c)
    row = [c["NT"], c["K"], c["D"], c["W"], c["SUSP"].strip('"'), c["ARB"].strip('"'), c["SPLIT"], c["REPEAT"], b, ds]
    w.writerow(row); print(*row, flush=True)
