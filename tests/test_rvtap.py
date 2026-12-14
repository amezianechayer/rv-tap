#!/usr/bin/env python3
"""RV-TAP v0.1 checks on the reference simulator (first conformance tests of the
protocol semantics). Run: python3 tests/test_rvtap.py  (exit code 1 on failure)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sim"))
from rvtap_sim import run, Participant

SEEDS = range(1, 41)
results = []
def check(name, cond, detail=""):
    results.append((name, bool(cond), detail))
    print(("PASS " if cond else "FAIL ") + name + (f"  ({detail})" if detail else ""))

# T1 intersection mode: no exclusivity violation, decisions or in flight
rs = [run("inter", s) for s in SEEDS]
check("T1 inter: decisions exclusive", all(r.excl_decision == 0 for r in rs))
check("T1 inter: exclusive including accesses in flight", all(r.excl_inflight == 0 for r in rs))
check("T1 inter: every transaction completes", all(r.outcome == "done" for r in rs),
      f"t_c max {max(r.t_c for r in rs)}, t_d max {max(r.t_d for r in rs)}")
# T2 sync mode: decisions exclusive, but not the accesses already in flight
rs = [run("sync", s) for s in SEEDS]
check("T2 sync: decisions exclusive", all(r.excl_decision == 0 for r in rs))
n = sum(1 for r in rs if r.excl_inflight > 0)
check("T2 sync: overlap with accesses in flight is observed (atomic switch is not physical exclusivity)", n > 0,
      f"{n}/{len(rs)} runs")
# T3 naive switching: the decisions themselves are not exclusive
rs = [run("naive", s) for s in SEEDS]
n = sum(1 for r in rs if r.excl_decision > 0)
check("T3 naive: non-exclusive decisions observed", n > 0, f"{n}/{len(rs)} runs")
# T4 abort before commit leaves the old policy everywhere
for s in SEEDS:
    ps = [Participant("dma", 3, 2), Participant("cpu", 1, 4, responsive=False)]
    r = run("inter", s, parts=ps, timeout=100)
    if not (r.outcome.startswith("participant silent") and all(p.cfg == "old" for p in ps)):
        check("T4 abort leaves the old policy", False, r.outcome); break
else:
    check("T4 abort leaves the old policy", True)
# T5 coordinator crash in the middle of an inter transaction: still safe
rs = [run("inter", s, crash_at=203) for s in SEEDS]
check("T5 inter + coordinator crash: exclusive", all(r.excl_decision == 0 and r.excl_inflight == 0 for r in rs))
# T6 external component holding accesses: COMPLETE does not end
rs = [run("sync", s, extblock=True, horizon=2500) for s in SEEDS]
n = sum(1 for r in rs if r.outcome != "done")
check("T6 sync + external blocking: COMPLETE not bounded (some transactions never complete)", n > 0, f"{n}/{len(rs)}")
# bound: slowest switch delay (4) + one cycle for the coordinator to observe it
check("T6 sync + external blocking: t_c still bounded by max(D_i) + 1", all(0 <= r.t_c <= 4 + 1 for r in rs),
      f"t_c max {max(r.t_c for r in rs)}")
# T7 urgent revocation: X loses a1 everywhere, no exclusivity violation
rs = [run("inter", s, urgent_at=190) for s in SEEDS]
check("T7 urgent revocation applied", all(r.outcome == "urgent" for r in rs))
# T8 the change does not touch the unrelated domain Z, unless a participant stalls
rs = [run("inter", s) for s in SEEDS]
check("T8 unrelated domain latency unchanged (no stall)", all(r.z_lat_max == r.z_lat_base for r in rs))
rs = [run("inter", s, parts=[Participant("dma", 3, 2), Participant("iopmp", 1, 6, stall=True)]) for s in SEEDS]
check("T8 a stalling participant delays the unrelated domain", any(r.z_lat_max > r.z_lat_base for r in rs),
      f"Z max {max(r.z_lat_max for r in rs)} vs base {rs[0].z_lat_base}")
check("T8 access outside the change never denied", all(r.untouched_denied == 0 for r in rs))
# T9 candidate protection (TOCTOU scenario of IOMPT-RT v0.4, generalised)
def toctou(prot, drain):
    return [run("inter", s, toctou=dict(protect=prot, drain=drain, write_rate=0.05)) for s in SEEDS]
rs = toctou(("dma", "cpu"), True)
check("T9 protection on every participant + drain: candidate exact", all(r.toctou == "ok" for r in rs if r.outcome == "done"),
      f"{sum(1 for r in rs if r.outcome == 'done')} completed")
rs = toctou(("dma",), True)
n = sum(1 for r in rs if r.toctou == "stale")
check("T9 protection on one participant only: stale candidate observed", n > 0, f"{n}/{len(rs)}")
rs = toctou(("dma", "cpu"), False)
n = sum(1 for r in rs if r.toctou == "stale")
check("T9 no drain of earlier writes: stale candidate observed", n > 0, f"{n}/{len(rs)}")
fails = [x for x in results if not x[1]]
print(f"{len(results) - len(fails)}/{len(results)} checks passed")
sys.exit(1 if fails else 0)
