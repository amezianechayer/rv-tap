#!/usr/bin/env python3
"""Runs every TLC check of RV-TAP v0.1 and writes results/tla_results.csv.
TLA2TOOLS: path of tla2tools.jar (default tla2tools.jar)."""
import subprocess, re, csv, os
JAR = os.environ.get("TLA2TOOLS", "tla2tools.jar")
HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "..", "results")
INV = ["ExclDecision", "ExclInFlight", "Untouched", "AbortClean", "CompleteDrained"]
def tlc(module, name, consts, inv=None, spec=None, prop=None):
    os.makedirs(os.path.join(HERE, "cfg"), exist_ok=True); os.makedirs(os.path.join(RES, "tlc"), exist_ok=True)
    cfg = (f"SPECIFICATION {spec}\n" if spec else "INIT Init\nNEXT Next\n")
    cfg += "CONSTANTS\n" + "".join(f"  {k} = {v}\n" for k, v in consts.items())
    if inv: cfg += "INVARIANT " + " ".join(inv) + "\n"
    if prop: cfg += f"PROPERTY {prop}\n"
    cfg += "CHECK_DEADLOCK FALSE\n"
    f = os.path.join(HERE, "cfg", name + ".cfg"); open(f, "w").write(cfg)
    out = subprocess.run(["java", "-cp", JAR, "tlc2.TLC", "-workers", "2", "-metadir", f"/tmp/tlcstates/rvtap_{name}",
                          "-config", f, module + ".tla"], cwd=HERE, capture_output=True, text=True, timeout=900).stdout
    open(os.path.join(RES, "tlc", name + ".log"), "w").write(out)
    ds = re.findall(r"([\d,]+) distinct states found", out)
    m = re.search(r"Invariant (\w+) is violated", out)
    if "No error has been found" in out: st = "OK"
    elif m: st = f"VIOLATED {m.group(1)}"
    elif re.search(r"Temporal propert(y \w+ was|ies were) violated", out):
        st = "VIOLATED (lasso)" if "Back to state" in out else "VIOLATED (stuttering)"
    else: st = "ERROR"
    return st, ds[-1] if ds else "?"
rows = []
base = dict(Ctrl='{"cpu", "dma"}', MaxTx=2, CRASH="FALSE", URGENT="FALSE")
for mode in ("sync", "inter", "naive"):
    for crash, urg in (("FALSE", "FALSE"), ("TRUE", "TRUE")):
        c = dict(base, MODE=f'"{mode}"', CRASH=crash, URGENT=urg)
        for inv in INV:                       # one invariant per run: each verdict is separate
            st, ds = tlc("RVTAP", f"{mode}_c{crash[0]}_{inv}", c, inv=[inv])
            rows.append(["RVTAP", mode, f"crash={crash} urgent={urg}", inv, st, ds])
    for spec in ("LSpec", "LSpecBlock"):
        st, ds = tlc("RVTAP", f"{mode}_{spec}_Ends", dict(base, MODE=f'"{mode}"'), spec=spec, prop="Ends")
        rows.append(["RVTAP", mode, spec, "Ends", st, ds])
for prot, drain in (("{}", "TRUE"), ('{"dma"}', "TRUE"), ('{"cpu", "dma"}', "FALSE"), ('{"cpu", "dma"}', "TRUE")):
    c = dict(Ctrl='{"cpu", "dma"}', PROT=prot, DRAIN=drain, Entries="{1, 2}", Vals="{0, 1}", MaxInf=2)
    name = "prep_" + prot.replace('"', "").replace("{", "").replace("}", "").replace(", ", "+").replace(" ", "") + "_drain" + drain[0]
    st, ds = tlc("RVTAP_prep", name or "prep_none", c, inv=["NoTOCTOU"])
    rows.append(["RVTAP_prep", f"PROT={prot}", f"DRAIN={drain}", "NoTOCTOU", st, ds])
w = csv.writer(open(os.path.join(RES, "tla_results.csv"), "w"))
w.writerow(["module", "variant", "options", "property", "result", "distinct_states"])
for r in rows: w.writerow(r); print(*r, flush=True)
