#!/usr/bin/env python3
"""RV-TAP v0.1 reference simulator (cycle-based, independent of any implementation).

Participants are abstract protection checkers (CPU-side or DMA-side), described only by
parameters: verdict latency, delay to apply a switch command, whether they answer, whether
they must stall their checks while switching (IOPMP-like). A coordinator runs one RV-TAP
transaction: PREPARE, VALIDATE, RESERVE, COMMIT, COMPLETE (or ABORT), in one of three
modes (see spec/RV-TAP-v0.1.md, section 5):
  sync  : one epoch line, every participant switches old -> new at the same cycle
  inter : old -> intersection (acknowledged), drain, intersection -> new (acknowledged)
  naive : old -> new sent to every participant, each applies it after its own delay
The simulator checks at every cycle the properties of the TLA+ model (tla/RVTAP.tla):
exclusivity of the decisions, exclusivity including accesses in flight, the access left
untouched by the change, and it measures t_c, t_d and the latency of an unrelated domain.
Nothing here models IOMPT-RT; the numbers are those of the parameters given.
"""
import argparse, csv, random, sys
from dataclasses import dataclass, field

X_A1, Y_A1, X_A2, Z_A3 = ("X", "a1"), ("Y", "a1"), ("X", "a2"), ("Z", "a3")
POL = {
    "old":   {X_A1, X_A2, Z_A3},
    "new":   {Y_A1, X_A2, Z_A3},
    "urg":   {X_A2, Z_A3},
}
POL["inter"] = POL["old"] & POL["new"]


@dataclass
class Participant:
    name: str
    verdict_lat: int = 2          # request -> verdict
    switch_delay: int = 1         # switch command -> applied
    responsive: bool = True       # answers PREPARE/VALIDATE/RESERVE and acknowledges switches
    stall: bool = False           # must stall its checks while a switch is pending (IOPMP-like)
    cfg: str = "old"
    pending: tuple = None         # (target policy, cycle at which it applies)
    queue: list = field(default_factory=list)   # (decision cycle, access, issue cycle)
    protected: bool = False       # candidate region protected (TOCTOU scenario)


@dataclass
class Result:
    mode: str
    seed: int
    outcome: str = ""
    t_c: int = -1                 # COMMIT issued -> last participant on the new policy
    t_d: int = -1                 # COMMIT issued -> COMPLETE returns
    excl_decision: int = 0        # cycles where X and Y could both access a1
    excl_inflight: int = 0        # cycles where one could access a1 while the other had an access in flight
    untouched_denied: int = 0     # decisions denying X on a2 (outside the change)
    z_lat_max: int = 0            # unrelated domain Z: request -> verdict
    z_lat_base: int = 0
    toctou: str = ""              # candidate scenario: "ok", "stale" or ""


def run(mode="inter", seed=1, horizon=4000, parts=None, crash_at=None, urgent_at=None,
        extblock=False, timeout=600, commit_at=200, toctou=None, rate=0.5):
    rnd = random.Random(seed)
    parts = parts or [Participant("dma", 3, 2), Participant("cpu", 1, 4)]
    r = Result(mode, seed)
    r.z_lat_base = max(p.verdict_lat for p in parts)
    inflight = []                 # (access, completion cycle or None if held forever)
    phase, t_issue, crashed, aborted = "idle", None, False, False
    acks_needed = set()
    # candidate scenario (TOCTOU): entries of a candidate configuration in memory
    mem = {e: 0 for e in range(4)}
    snap, read_ptr, pre_writes = {}, 0, []
    cand_writes = []              # writes into the candidate region: (participant, entry, value, land cycle)

    def policy_of(p):
        return POL[p.cfg]

    for t in range(horizon):
        # ---------------- coordinator ----------------
        if crash_at is not None and t == crash_at:
            crashed = True
        if not crashed and not aborted:
            if urgent_at is not None and t == urgent_at and phase in ("idle", "prepared", "validated", "reserved"):
                for p in parts:
                    p.pending = ("urg", t + p.switch_delay)
                phase, aborted = "aborted", True
                r.outcome = "urgent"
            elif phase == "idle" and t == commit_at - 30:
                phase = "prepared"
                if toctou:
                    for p in parts:
                        p.protected = p.name in toctou["protect"]
                    pre_writes = [w for w in cand_writes if w[3] > t]   # authorized before, still in flight
                    phase = "drain_pre" if toctou["drain"] else "reading"
            elif phase == "drain_pre":
                if all(w[3] is not None and w[3] <= t for w in pre_writes):   # a held write never drains
                    phase = "reading"
                elif t - (commit_at - 30) > timeout:
                    phase, aborted, r.outcome = "aborted", True, "drain timeout"
            elif phase == "reading":
                if read_ptr < len(mem):
                    snap[read_ptr] = mem[read_ptr]; read_ptr += 1
                else:
                    phase = "prepared_done"
            elif phase in ("prepared", "prepared_done") and t >= commit_at - 20:
                if not all(p.responsive for p in parts):
                    phase = "wait_validate"
                else:
                    phase = "reserved"
            elif phase == "wait_validate":
                if t - (commit_at - 20) > timeout:
                    phase, aborted, r.outcome = "aborted", True, "participant silent: abort"
            elif phase == "reserved" and t >= commit_at:
                t_issue = t
                if mode == "sync":
                    d = max(p.switch_delay for p in parts)       # one epoch edge, after the slowest
                    for p in parts:
                        p.pending = ("new", t + d)
                    phase = "committing"
                elif mode == "naive":
                    for p in parts:
                        p.pending = ("new", t + p.switch_delay)
                    phase = "committing"
                else:
                    for p in parts:
                        p.pending = ("inter", t + p.switch_delay)
                    phase = "p1"
            elif phase == "p1" and all(p.cfg == "inter" for p in parts):
                phase = "drain"
            elif phase == "drain":
                if not any(a == X_A1 for a, _ in inflight):
                    for p in parts:
                        p.pending = ("new", t + p.switch_delay)
                    phase = "committing"
            elif phase == "committing" and all(p.cfg == "new" for p in parts):
                r.t_c = t - t_issue
                phase = "completing"
            elif phase == "completing":
                if not any(a == X_A1 for a, _ in inflight):
                    r.t_d = t - t_issue
                    phase, r.outcome = "done", "done"
                    if toctou:
                        r.toctou = "ok" if all(snap[e] == mem[e] for e in mem) and not any(
                            w[3] is not None and w[3] > t for w in cand_writes) else "stale"
                        for p in parts:
                            p.protected = False
        # ---------------- participants ----------------
        for p in parts:
            if p.pending and t >= p.pending[1] and (p.responsive or p.pending[0] == "urg"):
                p.cfg = p.pending[0]; p.pending = None
            stalled = p.stall and p.pending is not None
            # new requests (one per cycle at most per participant)
            if rnd.random() < rate:
                a = rnd.choice([X_A1, Y_A1, X_A2, Z_A3])
                p.queue.append((t + p.verdict_lat, a, t))
            # TOCTOU: writes into the candidate region through this participant
            if toctou and rnd.random() < toctou["write_rate"]:
                if not p.protected:
                    e = rnd.randrange(len(mem))
                    land = None if extblock and rnd.random() < 0.1 else t + 1 + rnd.randrange(40)
                    cand_writes.append((p.name, e, rnd.randrange(1, 9), land))
            if not stalled:
                keep = []
                for (td, a, ti) in p.queue:
                    if td <= t:
                        ok = a in policy_of(p)
                        if a == X_A2 and not ok:
                            r.untouched_denied += 1
                        if a == Z_A3:
                            r.z_lat_max = max(r.z_lat_max, t - ti)
                        if ok:
                            hold = extblock and rnd.random() < 0.02
                            inflight.append((a, None if hold else t + 1 + rnd.randrange(12)))
                    else:
                        keep.append((td, a, ti))
                p.queue = keep
        # landings
        inflight = [(a, c) for (a, c) in inflight if c is None or c > t]
        for w in cand_writes:
            if w[3] == t:
                mem[w[1]] = w[2]
        # ---------------- properties ----------------
        perm = lambda acc: any(acc in policy_of(p) for p in parts)
        if perm(X_A1) and perm(Y_A1):
            r.excl_decision += 1
        fx = any(a == X_A1 for a, _ in inflight); fy = any(a == Y_A1 for a, _ in inflight)
        if (fx and perm(Y_A1)) or (fy and perm(X_A1)):
            r.excl_inflight += 1
        if phase == "done" and r.t_d >= 0 and t > t_issue + r.t_d + 50:
            break
    if not r.outcome:
        r.outcome = "crashed" if crashed else ("not complete (" + phase + ")")
    return r


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--seeds", type=int, default=20)
    ap.add_argument("--out", default="results/sim_results.csv")
    a = ap.parse_args()
    scen = {
        "base": dict(),
        "crash_in_commit": dict(crash_at=205),
        "urgent_before_commit": dict(urgent_at=190),
        "external_block": dict(extblock=True, horizon=3000),
        "silent_participant": dict(parts=[Participant("dma", 3, 2), Participant("cpu", 1, 4, responsive=False)]),
        "stall_participant": dict(parts=[Participant("dma", 3, 2), Participant("iopmp", 1, 6, stall=True)]),
    }
    rows = []
    for name, kw in scen.items():
        for mode in ("sync", "inter", "naive"):
            for s in range(1, a.seeds + 1):
                kw2 = dict(kw)
                if "parts" in kw2:
                    kw2["parts"] = [Participant(p.name, p.verdict_lat, p.switch_delay, p.responsive, p.stall)
                                    for p in kw["parts"]]
                r = run(mode, s, **kw2)
                rows.append([name, mode, s, r.outcome, r.t_c, r.t_d, r.excl_decision, r.excl_inflight,
                             r.untouched_denied, r.z_lat_max, r.z_lat_base, ""])
    for prot, drain in ((("dma",), True), (("dma", "cpu"), False), (("dma", "cpu"), True)):
        for s in range(1, a.seeds + 1):
            r = run("inter", s, toctou=dict(protect=prot, drain=drain, write_rate=0.05))
            rows.append([f"toctou protect={'+'.join(prot)} drain={drain}", "inter", s, r.outcome, r.t_c, r.t_d,
                         r.excl_decision, r.excl_inflight, r.untouched_denied, r.z_lat_max, r.z_lat_base, r.toctou])
    with open(a.out, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["scenario", "mode", "seed", "outcome", "t_c", "t_d", "excl_decision_cycles",
                    "excl_inflight_cycles", "untouched_denied", "z_lat_max", "z_lat_base", "toctou"])
        w.writerows(rows)
    # summary per scenario and mode
    from collections import defaultdict
    agg = defaultdict(list)
    for row in rows:
        agg[(row[0], row[1])].append(row)
    print(f"{'scenario':42s} {'mode':6s} {'outcomes':34s} {'t_c max':>7s} {'t_d max':>7s} {'exclD':>6s} {'exclF':>6s} {'Zmax':>5s} toctou")
    for (sc, m), rs in agg.items():
        outs = sorted(set(x[3] for x in rs))
        tc = max(x[4] for x in rs); td = max(x[5] for x in rs)
        ed = sum(1 for x in rs if x[6] > 0); ef = sum(1 for x in rs if x[7] > 0)
        zm = max(x[9] for x in rs); tt = sorted(set(x[11] for x in rs if x[11]))
        print(f"{sc:42s} {m:6s} {','.join(outs)[:34]:34s} {tc:7d} {td:7d} {ed:3d}/{len(rs):<2d} {ef:3d}/{len(rs):<2d} {zm:5d} {','.join(tt)}")


if __name__ == "__main__":
    sys.exit(main())
