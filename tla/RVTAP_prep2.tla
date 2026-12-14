----------------------------- MODULE RVTAP_prep2 -----------------------------
(***************************************************************************)
(* RV-TAP v0.2: protection of a candidate configuration reachable by       *)
(* several paths, with caches and global visibility.                       *)
(*                                                                         *)
(* The coordinator has written the candidate CAND (value 1 in every entry) *)
(* before PREPARE. A checker then reads it and activates what it read.     *)
(* Writers of other domains write the value 2 through:                     *)
(*   "hart" : a hart, guarded by the hart-side MPT (controller "cpu");     *)
(*            its writes go to a write-back cache                          *)
(*   "dma1" : a device behind I/O bridge 1, guarded by checker "chk1"      *)
(*   "dma2" : a device behind I/O bridge 2, guarded by checker "chk2"      *)
(*   "raw"  : a path guarded by no checker of the transaction              *)
(* A device write is first in flight, then acknowledged (response         *)
(* returned), then visible in memory. With POSTED, the acknowledgement     *)
(* may come before visibility; without, the write is visible when acked.   *)
(* COHERENT: the checker's table reads see dirty cache lines. Otherwise    *)
(* they read memory, and a dirty line reaches memory only on eviction     *)
(* (any time) or on the coordinator's FLUSH of the region (cache-block    *)
(* flush over the region, then a fence).                                   *)
(* DRAINPT: the drain waits until the writes authorized before the         *)
(* protection are "acked" or "visible".                                    *)
(* CANDW: "before" the coordinator wrote CAND before PREPARE (v0.1 view);  *)
(*        "after"  it writes CAND once the protection is installed and the *)
(*                 drain is over (then FLUSH if not coherent);             *)
(*        "check"  as "before", and the snapshot read by the checker is    *)
(*                 compared with CAND; PREPARE aborts if they differ.      *)
(* Every in-flight write has a unique id.                                  *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets
CONSTANTS PATHS, PROT, DRAIN, DRAINPT, POSTED, COHERENT, FLUSH, CANDW, MaxId
Entries == {"e1", "e2"}
Guard == [hart |-> "cpu", dma1 |-> "chk1", dma2 |-> "chk2", raw |-> "none"]
CAND == [e \in Entries |-> 1]
Clean == 9                    \* cache line holds no dirty data
VARIABLES mem, cache, inf, nid, prot, phase, rd, snap, active
vars == <<mem, cache, inf, nid, prot, phase, rd, snap, active>>

\* the coordinator's candidate is in its cache (dirty) unless the system is coherent
Early == CANDW # "after"
Init == /\ mem = [e \in Entries |-> IF COHERENT /\ Early THEN 1 ELSE 0]
        /\ cache = [e \in Entries |-> IF ~COHERENT /\ Early THEN 1 ELSE Clean]
        /\ inf = {} /\ nid = 0 /\ prot = {} /\ phase = "idle"
        /\ rd = {} /\ snap = [e \in Entries |-> 0] /\ active = [e \in Entries |-> 0]
Visible(e) == IF COHERENT /\ cache[e] # Clean THEN cache[e] ELSE mem[e]
KeepC == UNCHANGED <<prot, phase, rd, snap, active>>

\* ---------------- writers ----------------
Issue(p, e) == /\ p \in PATHS /\ phase \notin {"done", "aborted"} /\ nid < MaxId
               /\ Guard[p] \notin prot
               /\ inf' = inf \cup {[id |-> nid, p |-> p, e |-> e, st |-> "inflight", pre |-> FALSE]}
               /\ nid' = nid + 1 /\ UNCHANGED <<mem, cache>> /\ KeepC
Ack(w) == /\ w \in inf /\ w.st = "inflight"
          /\ IF POSTED /\ w.p # "hart"
             THEN inf' = (inf \ {w}) \cup {[w EXCEPT !.st = "acked"]} /\ UNCHANGED <<mem, cache>>
             ELSE /\ inf' = inf \ {w}
                  /\ IF w.p = "hart"
                     THEN cache' = [cache EXCEPT ![w.e] = 2] /\ UNCHANGED mem
                     ELSE mem' = [mem EXCEPT ![w.e] = 2]
                          /\ cache' = IF COHERENT THEN [cache EXCEPT ![w.e] = Clean] ELSE cache
          /\ UNCHANGED nid /\ KeepC
Visibly(w) == /\ w \in inf /\ w.st = "acked" /\ inf' = inf \ {w}
              /\ mem' = [mem EXCEPT ![w.e] = 2]
              /\ cache' = IF COHERENT THEN [cache EXCEPT ![w.e] = Clean] ELSE cache
              /\ UNCHANGED nid /\ KeepC
Evict(e) == /\ cache[e] # Clean /\ mem' = [mem EXCEPT ![e] = cache[e]] /\ cache' = [cache EXCEPT ![e] = Clean]
            /\ UNCHANGED <<inf, nid>> /\ KeepC

\* ---------------- PREPARE ----------------
Mark == inf' = {[w EXCEPT !.pre = TRUE] : w \in inf}
Start == phase = "idle" /\ phase' = "install" /\ Mark /\ UNCHANGED <<mem, cache, nid, prot, rd, snap, active>>
Install(c) == /\ phase = "install" /\ c \in PROT /\ c \notin prot /\ prot' = prot \cup {c}
              /\ UNCHANGED <<mem, cache, inf, nid, phase, rd, snap, active>>
Installed == /\ phase = "install" /\ PROT \subseteq prot /\ Mark
             /\ phase' = (IF DRAIN THEN "drain" ELSE IF ~Early THEN "write" ELSE IF FLUSH THEN "flush" ELSE "read")
             /\ UNCHANGED <<mem, cache, nid, prot, rd, snap, active>>
PendingPre == \E w \in inf : w.pre /\ (DRAINPT = "visible" \/ w.st = "inflight")
Drained == /\ phase = "drain" /\ ~PendingPre /\ phase' = (IF ~Early THEN "write" ELSE IF FLUSH THEN "flush" ELSE "read")
           /\ UNCHANGED <<mem, cache, inf, nid, prot, rd, snap, active>>
WriteCand == /\ phase = "write" /\ phase' = (IF FLUSH THEN "flush" ELSE "read")
             /\ IF COHERENT THEN mem' = CAND /\ cache' = [e \in Entries |-> Clean]
                ELSE cache' = CAND /\ UNCHANGED mem
             /\ UNCHANGED <<inf, nid, prot, rd, snap, active>>
Flush == /\ phase = "flush"
         /\ mem' = [e \in Entries |-> IF cache[e] # Clean THEN cache[e] ELSE mem[e]]
         /\ cache' = [e \in Entries |-> Clean] /\ phase' = "read"
         /\ UNCHANGED <<inf, nid, prot, rd, snap, active>>
Read(e) == /\ phase = "read" /\ e \notin rd /\ rd' = rd \cup {e} /\ snap' = [snap EXCEPT ![e] = Visible(e)]
           /\ UNCHANGED <<mem, cache, inf, nid, prot, phase, active>>
Prepared == /\ phase = "read" /\ rd = Entries
            /\ IF CANDW = "check" /\ snap # CAND THEN phase' = "aborted" /\ prot' = {} ELSE phase' = "prepared" /\ UNCHANGED prot
            /\ UNCHANGED <<mem, cache, inf, nid, rd, snap, active>>
Activate == /\ phase = "prepared" /\ active' = snap /\ phase' = "done" /\ prot' = {}
            /\ UNCHANGED <<mem, cache, inf, nid, rd, snap>>
Next == \/ \E p \in PATHS, e \in Entries : Issue(p, e)
        \/ \E w \in inf : Ack(w) \/ Visibly(w)
        \/ \E e \in Entries : Evict(e) \/ Read(e)
        \/ Start \/ (\E c \in PROT : Install(c)) \/ Installed \/ Drained \/ WriteCand \/ Flush \/ Prepared \/ Activate
Spec == Init /\ [][Next]_vars

\* the configuration activated is the candidate the coordinator wrote and validated
Integrity == phase = "done" => active = CAND
\* and nothing written before the activation can still change the memory copy afterwards
Stable == phase = "done" => (\A e \in Entries : Visible(e) = active[e]) /\ inf = {}
             /\ (~COHERENT => \A e \in Entries : cache[e] = Clean \/ cache[e] = active[e])
NeverDone == phase # "done"     \* non-vacuity witness: must be VIOLATED
=============================================================================
