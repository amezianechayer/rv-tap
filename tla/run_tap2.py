#!/usr/bin/env python3
"""RVTAP2.tla: every configuration x every property -> ../results/tap2_results.csv
Safety properties are invariants; Ends is checked under LSpec (fair landing, fair coordinator)."""
import subprocess, re, csv, os, sys
JAR = os.environ.get("TLA2TOOLS", "tla2tools.jar")
HERE = os.path.dirname(os.path.abspath(__file__)); RES = os.path.join(HERE, "..", "results")
MAXID = int(os.environ.get("MAXID", "3"))
BASE = dict(MODE="inter", CONFLICT="FALSE", NOLOCK="FALSE", URGENT="FALSE", BUGGY_URG="FALSE",
            FAIL="none", CRASH="FALSE", RECOVER="FALSE")
CONFIGS = [
    ("inter_disjoint", {}),
    ("inter_conflict", dict(CONFLICT="TRUE")),
    ("inter_conflict_nolock", dict(CONFLICT="TRUE", NOLOCK="TRUE")),
    ("inter_urgent", dict(CONFLICT="TRUE", URGENT="TRUE")),
    ("inter_urgent_buggy", dict(CONFLICT="TRUE", URGENT="TRUE", BUGGY_URG="TRUE")),
    ("inter_fail_frozen", dict(FAIL="frozen")),
    ("inter_fail_closed", dict(FAIL="closed")),
    ("inter_urgent_fail_frozen", dict(URGENT="TRUE", FAIL="frozen")),
    ("inter_urgent_fail_closed", dict(URGENT="TRUE", FAIL="closed")),
    ("inter_crash_norecover", dict(CRASH="TRUE")),
    ("inter_crash_recover", dict(CRASH="TRUE", RECOVER="TRUE")),
    ("inter_all", dict(CONFLICT="TRUE", URGENT="TRUE", FAIL="closed", CRASH="TRUE", RECOVER="TRUE")),
    ("sync_disjoint", dict(MODE="sync")),
    ("sync_fail_frozen", dict(MODE="sync", FAIL="frozen")),
    ("naive_disjoint", dict(MODE="naive")),
]
INV = ["AInterOld", "AInterNew", "Order", "Drain", "V01Window", "UrgentHolds", "ExclDecision",
       "ExclInFlight", "AbortClean", "Untouched"]
only = sys.argv[1:]
OUT = os.path.join(RES, "tap2_results.csv")
new = not os.path.exists(OUT) or not only
w = csv.writer(open(OUT, "w" if new else "a"))
if new: w.writerow(["config", "property", "result", "distinct_states", "max_ids"])
PROPS = os.environ.get("PROPS")
def tlc(name, consts, kind, prop):
    spec = "SPECIFICATION LSpec\n" if kind == "PROPERTY" else "INIT Init\nNEXT Next\n"
    cfg = spec + 'CONSTANTS\n  Ctrl = {"c1", "c2"}\n' + "".join(f"  {k} = {v}\n" for k, v in consts.items()) \
          + f"  MaxId = {MAXID}\n{kind} {prop}\nCHECK_DEADLOCK FALSE\n"
    f = os.path.join(HERE, "cfg", f"t2_{name}_{prop}.cfg"); open(f, "w").write(cfg)
    out = subprocess.run(["java", "-XX:+UseParallelGC", "-Xmx6g", "-cp", JAR, "tlc2.TLC", "-workers", "4",
                          "-metadir", f"/tmp/tlcstates/t2_{name}_{prop}", "-config", f, "RVTAP2.tla"],
                         cwd=HERE, capture_output=True, text=True, timeout=5400).stdout
    open(os.path.join(RES, "tlc", f"t2_{name}_{prop}.log"), "w").write(out)
    ds = re.findall(r"([\d,]+) distinct states found", out)
    if "No error has been found" in out: res = "OK"
    elif re.search(r"is violated|was violated|Temporal properties were violated", out): res = "VIOLATED"
    else: res = "ERROR"
    return res, (ds[-1] if ds else "?")
for name, delta in CONFIGS:
    if only and name not in only: continue
    c = dict(BASE); c.update(delta)
    consts = {k: (f'"{v}"' if k in ("MODE", "FAIL") else v) for k, v in c.items()}
    for p in (PROPS.split(",") if PROPS else INV + ["Ends"]):
        r, ds = tlc(name, consts, "PROPERTY" if p == "Ends" else "INVARIANT", p)
        w.writerow([name, p, r, ds, MAXID]); print(name, p, r, ds, flush=True)
