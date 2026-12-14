#!/usr/bin/env python3
"""RVTAP_series.tla and RVTAP_prep2.tla -> ../results/series_results.csv, ../results/prep2_results.csv"""
import subprocess, re, csv, os
JAR = os.environ.get("TLA2TOOLS", "tla2tools.jar")
HERE = os.path.dirname(os.path.abspath(__file__)); RES = os.path.join(HERE, "..", "results")
def tlc(mod, name, consts, inv):
    cfg = "INIT Init\nNEXT Next\nCONSTANTS\n" + "".join(f"  {k} = {v}\n" for k, v in consts.items()) + \
          f"INVARIANT {inv}\nCHECK_DEADLOCK FALSE\n"
    f = os.path.join(HERE, "cfg", f"{name}_{inv}.cfg"); open(f, "w").write(cfg)
    out = subprocess.run(["java", "-cp", JAR, "tlc2.TLC", "-workers", "4", "-metadir", f"/tmp/tlcstates/{name}_{inv}",
                          "-config", f, mod + ".tla"], cwd=HERE, capture_output=True, text=True, timeout=3000).stdout
    open(os.path.join(RES, "tlc", f"{name}_{inv}.log"), "w").write(out)
    ds = re.findall(r"([\d,]+) distinct states found", out)
    r = "OK" if "No error has been found" in out else ("VIOLATED" if "is violated" in out else "ERROR")
    return r, (ds[-1] if ds else "?")
w = csv.writer(open(os.path.join(RES, "series_results.csv"), "w"))
w.writerow(["MODE", "INVAL", "property", "result", "distinct_states"])
for mode, inval in (("inter", "TRUE"), ("inter", "FALSE"), ("naive", "TRUE")) if os.environ.get("SERIES", "1") == "1" else ():
    for inv in ("Union", "AInterOld", "AInterNew", "NeverDone"):
        r, ds = tlc("RVTAP_series", f"ser_{mode}_inval{inval}", {"MODE": f'"{mode}"', "INVAL": inval, "MaxId": 3}, inv)
        w.writerow([mode, inval, inv, r, ds]); print("series", mode, inval, inv, r, ds, flush=True)
w = csv.writer(open(os.path.join(RES, "prep2_results.csv"), "w"))
w.writerow(["case", "PATHS", "PROT", "DRAIN", "DRAINPT", "POSTED", "COHERENT", "FLUSH", "CANDW", "property", "result", "distinct_states"])
B = dict(PATHS='{"hart", "dma1"}', PROT='{"cpu", "chk1"}', DRAIN="TRUE", DRAINPT='"visible"', POSTED="FALSE",
         COHERENT="TRUE", FLUSH="FALSE", CANDW='"after"', MaxId=3)
CASES = [("candidate_written_before_v01", dict(CANDW='"before"')),
         ("candidate_before_checked", dict(CANDW='"check"')),
         ("reference_v02", {}),
         ("second_bridge_unprotected", dict(PATHS='{"hart", "dma1", "dma2"}')),
         ("second_bridge_protected", dict(PATHS='{"hart", "dma1", "dma2"}', PROT='{"cpu", "chk1", "chk2"}')),
         ("unguarded_path", dict(PATHS='{"hart", "dma1", "raw"}')),
         ("no_drain", dict(DRAIN="FALSE")),
         ("posted_drain_on_ack", dict(POSTED="TRUE", DRAINPT='"acked"')),
         ("posted_drain_on_visibility", dict(POSTED="TRUE", DRAINPT='"visible"')),
         ("noncoherent_noflush", dict(COHERENT="FALSE")),
         ("noncoherent_flush", dict(COHERENT="FALSE", FLUSH="TRUE")),
         ("noncoherent_flush_posted_ack", dict(COHERENT="FALSE", FLUSH="TRUE", POSTED="TRUE", DRAINPT='"acked"'))]
for name, d in CASES:
    c = dict(B); c.update(d)
    for inv in ("Integrity", "Stable", "NeverDone"):
        r, ds = tlc("RVTAP_prep2", "p2_" + name, c, inv)
        w.writerow([name, c["PATHS"], c["PROT"], c["DRAIN"], c["DRAINPT"], c["POSTED"], c["COHERENT"], c["FLUSH"], c["CANDW"], inv, r, ds])
        print("prep2", name, inv, r, ds, flush=True)
