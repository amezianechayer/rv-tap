#!/usr/bin/env python3
"""RV-TAP v0.3 cycle simulator: N participants, several transactions, concurrent urgent revocations,
participant crash and recovery, and two protocols compared on the same traffic:

  inter : intersection then drain (RV-TAP): level 0 (old), 1 (old & new), drain, 2 (new)
  tags  : version tags: the target first refuses accesses tagged with the old version for the
          pairs that lose their right; then every participant switches old -> new on its own; an
          access carries the version its participant used, and is dropped at the target if stale

Every decision and every arrival at the target is checked against the properties of the
specification (section 3): AInterOld, AInterNew, Order (decision level); ExclTarget (no access
under a withdrawn right reaches the target after the resource is given to its new owner);
UrgentHolds (no grant of a pair after its urgent revocation). Metrics (section 7 of the spec):
unavailability of the new pairs, reconfiguration latency, accesses dropped, in-flight tracking,
transactions completed, latency of an independent domain. Nothing here models IOMPT-RT."""
import argparse, csv, random, statistics, sys
from dataclasses import dataclass, field

DOMS = ["X", "Y", "Z"]                 # X loses resources to Y; Z is independent
def resources(nr): return [f"r{i}" for i in range(nr)]

@dataclass
class Txn:
    tid: int
    scope: frozenset                   # resources
    old: frozenset                     # pairs (dom, res) on the scope before
    new: frozenset
    t_req: int
    phase: str = "wait"                # wait, p1, drain, p2, done, abort
    t_commit: int = -1; t2: int = -1; t3: int = -1; t_done: int = -1; t_new_all: int = -1
    acks: dict = field(default_factory=dict)

@dataclass
class Part:
    pid: int
    level: dict = field(default_factory=dict)         # tid -> 0, 1, 2 (inter) or 0, 2 (tags)
    pend: dict = field(default_factory=dict)          # tid -> (target level, cycle applied)
    down: bool = False
    stale: bool = False                               # came back without resynchronizing

class Sim:
    def __init__(s, proto, n=4, nres=6, seed=1, cycles=20000, ntx=30, urgent=0.0, crash=0.0,
                 dominance=True, resync=True, ack_max=6, lat_max=20, stall=False, tagbits=4):
        s.r = random.Random(seed); s.proto, s.n, s.cycles = proto, n, cycles
        s.res = resources(nres); s.dominance, s.resync, s.ack_max, s.lat_max = dominance, resync, ack_max, lat_max
        s.stall, s.urgent_p, s.crash_p, s.tagbits = stall, urgent, crash, tagbits
        s.base = {("X", r) for r in s.res[: nres // 2]} | {("Y", r) for r in s.res[nres // 2:]} | {("Z", "z0")}
        s.parts = [Part(i) for i in range(n)]
        s.txns, s.locks, s.next_tid = [], {}, 0
        s.revoked = set()                              # urgent revocations (pair -> cycle)
        s.rev_t = {}
        s.inflight = []                               # (arrive, pair, tid_versions, granted cycle, participant)
        s.viol = {k: 0 for k in ("AInterOld", "AInterNew", "Order", "ExclTarget", "UrgentHolds")}
        s.m = dict(dropped=0, decisions=0, conservative_refusals=0, z_refused=0, stalled=0, max_inflight=0, done=0, aborted=0)
        s.owner_since = {}                            # resource -> (new owner, cycle) once given
        s.arrivals_by_res = {}
        s.plan = sorted(s.r.randrange(0, cycles - 2000) for _ in range(ntx))

    def committed_order(s):
        """For a resource, policy transitions take effect in commit order."""
        return sorted((t for t in s.txns if t.t_commit >= 0 and t.phase != "abort"),
                      key=lambda t: (t.t_commit, t.tid))

    # ---------------- policy seen by a participant ----------------
    def policy(s, p):
        pol = set(s.base)
        for t in s.committed_order():
            lv = p.level.get(t.tid, 2 if t.phase == "done" else 0)
            pol -= set(t.old)
            pol |= set(t.old) if lv == 0 else (set(t.old) & set(t.new) if lv == 1 else set(t.new))
        pol -= s.revoked
        if not s.dominance:      # faulty variant: a transaction at level 2 grants its new pairs, revoked or not
            for t in s.txns:
                if t.phase in ("p2", "done") and p.level.get(t.tid, 0) == 2: pol |= set(t.new)
        return pol

    # ---------------- transactions ----------------
    def new_txn(s, now):
        k = s.r.choice([1, 1, 2]); scope = frozenset(s.r.sample(s.res, k))
        cur = s.current_owner_pairs(scope)
        new = frozenset((("Y" if d == "X" else "X"), r) for d, r in cur)       # give each resource to the other domain
        s.txns.append(Txn(s.next_tid, scope, frozenset(cur), new, now)); s.next_tid += 1
    def current_owner_pairs(s, scope):
        pol = set(s.base)
        for t in s.committed_order():
            if t.phase == "done": pol -= set(t.old); pol |= set(t.new)
        return {(d, r) for d, r in pol if r in scope}

    def step_coord(s, now):
        # A waiting transaction claims FIFO precedence on its entire scope.
        # Disjoint requests can start together. Resource acquisition is atomic.
        pending_scope = set()
        for t in sorted(s.txns, key=lambda txn: (txn.t_req, txn.tid)):
            if t.phase == "wait":
                if t.t_req > now:
                    continue
                blocked = bool(t.scope & pending_scope) or any(r in s.locks for r in t.scope)
                pending_scope.update(t.scope)
                if not blocked:
                    t.old = frozenset(s.current_owner_pairs(t.scope))
                    t.new = frozenset((("Y" if d == "X" else "X"), r) for d, r in t.old)
                    if s.dominance: t.new = t.new - frozenset(s.revoked)
                    for r in t.scope: s.locks[r] = t.tid
                    t.t_commit = now
                    if s.proto == "tags":
                        t.phase = "p2"                                         # target fence first (same cycle)
                        s.send(t, 2, now)
                    else:
                        t.phase = "p1"; s.send(t, 1, now)
            elif t.phase == "p1":
                live = [p for p in s.parts if not p.down]
                if any(p.down and p.level.get(t.tid, 0) == 0 for p in s.parts):
                    # roll back: a participant failed at level 0 during phase 1 (section 6.3 of v0.2)
                    for p in s.parts: p.level[t.tid] = 0; p.pend.pop(t.tid, None)
                    t.phase = "abort"; s.m["aborted"] += 1; [s.locks.pop(r, None) for r in t.scope]; continue
                if all(p.level.get(t.tid, 0) == 1 for p in live) and all(not p.down for p in s.parts):
                    t.phase = "drain"
            elif t.phase == "drain":
                if not any(pair in (t.old - t.new) for _, pair, *_ in s.inflight):
                    t.phase = "p2"; s.send(t, 2, now)
            elif t.phase == "p2":
                if all(p.level.get(t.tid, 0) == 2 for p in s.parts if not p.down) and all(not p.down for p in s.parts):
                    t.phase = "done"; t.t_done = now; s.m["done"] += 1
                    for r in t.scope: s.locks.pop(r, None)
    def send(s, t, lv, now):
        for p in s.parts:
            if not p.down: p.pend[t.tid] = (lv, now + 1 + s.r.randrange(s.ack_max))

    # ---------------- one cycle ----------------
    def run(s):
        plan = list(s.plan)
        for now in range(s.cycles):
            while plan and plan[0] <= now: plan.pop(0); s.new_txn(now)
            # urgent revocations, possibly several at once
            if s.urgent_p and s.r.random() < s.urgent_p:
                for _ in range(s.r.choice([1, 2, 3])):
                    pair = (s.r.choice(["X", "Y"]), s.r.choice(s.res))
                    s.revoked.add(pair); s.rev_t.setdefault(pair, now)
                    if s.dominance:
                        for t in s.txns:
                            if t.phase not in ("done", "abort"): t.new = t.new - {pair}
            # participant crashes and recoveries
            for p in s.parts:
                if not p.down and s.crash_p and s.r.random() < s.crash_p: p.down = True; p.pend.clear()
                elif p.down and s.r.random() < 0.01:
                    p.down = False
                    if s.resync:   # read the levels the coordinator expects, before serving traffic
                        for t in s.txns:
                            if t.phase in ("p1", "drain"): p.level[t.tid] = 1 if s.proto == "inter" else 0
                            elif t.phase in ("p2", "done"):
                                p.level[t.tid] = 2
                                if t.t3 < 0:
                                    t.t3 = now
                                    for d, r in t.new: s.owner_since[r] = (d, now)
                    p.stale = not s.resync
            by_tid = {t.tid: t for t in s.txns}
            # level changes take effect
            for p in s.parts:
                for tid, (lv, at) in list(p.pend.items()):
                    if at <= now and not p.down:
                        p.level[tid] = lv; del p.pend[tid]
                        t = by_tid[tid]
                        if lv == 2 and t.t3 < 0:
                            t.t3 = now
                            for d, r in t.new: s.owner_since[r] = (d, now)      # the new owner may be granted from t3
            # t2: the last participant leaves level 0 (both protocols, measured on the levels)
            for t in s.txns:
                if t.phase in ("p1", "drain", "p2", "done") and t.t2 < 0 and all(not p.down and p.level.get(t.tid, 0) >= 1 for p in s.parts):
                    t.t2 = now
            # Measure each ordering failure once. Preserve the observed timestamps.
            for t in s.txns:
                if t.t2 == now and 0 <= t.t3 < t.t2:
                    s.viol["Order"] += 1
            s.step_coord(now)
            for t in s.txns:
                if t.phase in ("p2", "done") and t.t_new_all < 0 and all(p.level.get(t.tid, 0) == 2 for p in s.parts):
                    t.t_new_all = now
            # requests and decisions
            for p in s.parts:
                if p.down: continue
                pol = s.policy(p)
                switching = any(tid in p.pend for tid in p.level) or bool(p.pend)
                for dom in DOMS:
                    if s.r.random() > 0.5: continue
                    res = "z0" if dom == "Z" else s.r.choice(s.res)
                    pair = (dom, res)
                    if s.stall and switching and dom != "Z" and res in {r for t in s.txns if t.phase in ("p1", "drain", "p2") for r in t.scope}:
                        s.m["stalled"] += 1; continue
                    s.m["decisions"] += 1
                    granted = pair in pol
                    s.check_decision(p, pair, granted, now)
                    if granted:
                        vers = {t.tid: p.level.get(t.tid, 0) for t in s.txns if t.phase not in ("wait", "abort") and res in t.scope}
                        s.inflight.append((now + 1 + s.r.randrange(s.lat_max), pair, vers, now, p.pid))
            s.m["max_inflight"] = max(s.m["max_inflight"], len(s.inflight))
            # arrivals at the target
            keep = []
            for item in s.inflight:
                arrive, pair, vers, tg, pid = item
                if arrive > now: keep.append(item); continue
                # tags: the target refuses an access tagged with the old version of a pair that lost its
                # right (an access granted before the commit carries the old version too)
                if s.proto == "tags" and any(t.phase in ("p2", "done") and pair[1] in t.scope and pair in (t.old - t.new)
                                             and vers.get(t.tid, 0) == 0 and tg >= t.t_req - s.lat_max for t in s.txns):
                    s.m["dropped"] += 1; continue            # stale tag: the target refuses it
                d, r = pair
                # the resource belongs to another domain since t3 of its latest transaction: an access of
                # the previous owner reaching the target now breaks the exclusivity
                if r in s.owner_since and s.owner_since[r][0] != d and now >= s.owner_since[r][1]:
                    s.viol["ExclTarget"] += 1
            s.inflight = keep
        return s

    def check_decision(s, p, pair, granted, now):
        if granted and pair in s.revoked and s.rev_t[pair] < now: s.viol["UrgentHolds"] += 1
        # the transaction that governs this resource now: the latest committed one on it
        cur = [t for t in s.txns if t.phase not in ("wait", "abort") and pair[1] in t.scope and 0 <= t.t_commit <= now]
        for t in sorted(cur, key=lambda x: (x.t_commit, x.tid))[-1:]:
            if granted:
                if (t.t3 < 0 or now < t.t3) and pair not in t.old and pair not in s.base_or_prev(t): s.viol["AInterOld"] += 1
                if t.t2 >= 0 and now >= t.t2 and pair not in t.new: s.viol["AInterNew"] += 1
            elif pair in (t.old & t.new): pass
            elif pair in t.old and pair not in t.new and (t.t2 < 0 or now < t.t2):
                s.m["conservative_refusals"] += 1        # refused before every participant left P_old
        if pair[0] == "Z" and not granted: s.m["z_refused"] += 1
    def base_or_prev(s, t): return t.old

def summarize(s):
    done = [t for t in s.txns if t.phase == "done"]
    unav = [t.t3 - t.t_commit for t in done if t.t3 >= 0]      # until the new owner can be granted somewhere
    lat = [t.t_done - t.t_commit for t in done]
    return dict(proto=s.proto, n=s.n, done=s.m["done"], aborted=s.m["aborted"],
                unavail_mean=round(statistics.mean(unav), 1) if unav else None, unavail_max=max(unav) if unav else None,
                reconf_mean=round(statistics.mean(lat), 1) if lat else None, reconf_max=max(lat) if lat else None,
                dropped=s.m["dropped"], conservative_refusals=s.m["conservative_refusals"], max_inflight=s.m["max_inflight"],
                z_refused=s.m["z_refused"], stalled=s.m["stalled"],
                **{k: v for k, v in s.viol.items()})

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("--seeds", type=int, default=5); ap.add_argument("--out", default="results/sim3_results.csv")
    a = ap.parse_args()
    rows = []
    scen = [("base", {}), ("urgent", dict(urgent=0.002)), ("urgent_no_dominance", dict(urgent=0.002, dominance=False)),
            ("crash_resync", dict(crash=0.0005)), ("crash_stale", dict(crash=0.0005, resync=False)),
            ("n8", dict(n=8)), ("stall", dict(stall=True)), ("busy_ntx80", dict(ntx=80))]
    for name, kw in scen:
        for proto in ("inter", "tags"):
            for seed in range(1, a.seeds + 1):
                s = Sim(proto, seed=seed, **kw).run()
                row = dict(scenario=name, seed=seed, **summarize(s)); rows.append(row)
    w = csv.DictWriter(open(a.out, "w"), fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
    # aggregate
    agg = {}
    for r in rows: agg.setdefault((r["scenario"], r["proto"]), []).append(r)
    keys = ["done", "aborted", "unavail_mean", "unavail_max", "reconf_mean", "reconf_max", "dropped", "conservative_refusals",
            "max_inflight", "z_refused", "stalled", "AInterOld", "AInterNew", "Order", "ExclTarget", "UrgentHolds"]
    for (sc, pr), rs in agg.items():
        vals = []
        for k in keys:
            xs = [r[k] for r in rs if r[k] is not None]
            vals.append(f"{k}={round(statistics.mean(xs), 1) if xs else None}" if k in ("unavail_mean", "reconf_mean") else
                        f"{k}={max(xs) if xs and 'max' in k else sum(xs) if xs else None}")
        print(f"{sc:20s} {pr:5s} " + " ".join(vals))
