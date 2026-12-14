----------------------------- MODULE RVTAP_prep -----------------------------
(***************************************************************************)
(* RV-TAP v0.1: protection of a candidate configuration held in memory,   *)
(* with several controllers. Validation scenario derived from the PREPARE *)
(* race found in IOMPT-RT v0.4.                                            *)
(*                                                                         *)
(* The candidate is a set of entries in a memory region. Every controller *)
(* in Ctrl can authorize writes into it (a DMA-side checker for devices,   *)
(* a CPU-side checker for the harts of other domains). An authorized write *)
(* is in flight until it lands (any later step).                            *)
(* PREPARE: install the protection on the controllers of PROT (one by one), *)
(* drain the writes authorized before (if DRAIN), read the entries one by  *)
(* one, prepared; then activation or abandonment.                          *)
(* Required: once activated, the active configuration equals the candidate *)
(* in memory and no write that could change it is still in flight.          *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets
CONSTANTS Ctrl, PROT, DRAIN, Entries, Vals, MaxInf
VARIABLES mem, inf, prot, phase, rd, snap, active
vars == <<mem, inf, prot, phase, rd, snap, active>>
Init == /\ mem = [e \in Entries |-> 0] /\ inf = {} /\ prot = [c \in Ctrl |-> FALSE] /\ phase = "idle"
        /\ rd = {} /\ snap = [e \in Entries |-> 0] /\ active = [e \in Entries |-> 0]
Issue(c, e, v) == /\ phase \notin {"done", "aborted"} /\ ~prot[c] /\ Cardinality(inf) < MaxInf
                  /\ inf' = inf \cup {[c |-> c, e |-> e, v |-> v, pre |-> FALSE]}
                  /\ UNCHANGED <<mem, prot, phase, rd, snap, active>>
Land(w) == /\ w \in inf /\ inf' = inf \ {w} /\ mem' = [mem EXCEPT ![w.e] = w.v]
           /\ UNCHANGED <<prot, phase, rd, snap, active>>
Start == /\ phase = "idle" /\ phase' = "install" /\ inf' = {[w EXCEPT !.pre = TRUE] : w \in inf}
         /\ UNCHANGED <<mem, prot, rd, snap, active>>
Install(c) == /\ phase = "install" /\ c \in PROT /\ ~prot[c] /\ prot' = [prot EXCEPT ![c] = TRUE]
              /\ UNCHANGED <<mem, inf, phase, rd, snap, active>>
\* every write accepted before its controller was protected is "pre" as well
Installed == /\ phase = "install" /\ (\A c \in PROT : prot[c])
             /\ inf' = {[w EXCEPT !.pre = TRUE] : w \in inf}
             /\ phase' = (IF DRAIN THEN "drain" ELSE "read") /\ UNCHANGED <<mem, prot, rd, snap, active>>
Drained == /\ phase = "drain" /\ (\A w \in inf : ~w.pre) /\ phase' = "read"
           /\ UNCHANGED <<mem, inf, prot, rd, snap, active>>
Read(e) == /\ phase = "read" /\ e \notin rd /\ rd' = rd \cup {e} /\ snap' = [snap EXCEPT ![e] = mem[e]]
           /\ UNCHANGED <<mem, inf, prot, phase, active>>
Prepared == /\ phase = "read" /\ rd = Entries /\ phase' = "prepared" /\ UNCHANGED <<mem, inf, prot, rd, snap, active>>
Activate == /\ phase = "prepared" /\ active' = snap /\ phase' = "done" /\ prot' = [c \in Ctrl |-> FALSE]
            /\ UNCHANGED <<mem, inf, rd, snap>>
Abandon == /\ phase \in {"install", "drain", "read", "prepared"} /\ phase' = "aborted"
           /\ prot' = [c \in Ctrl |-> FALSE] /\ UNCHANGED <<mem, inf, rd, snap, active>>
Next == \/ \E c \in Ctrl, e \in Entries, v \in Vals : Issue(c, e, v)
        \/ \E w \in inf : Land(w)
        \/ Start \/ (\E c \in Ctrl : Install(c)) \/ Installed \/ Drained \/ (\E e \in Entries : Read(e))
        \/ Prepared \/ Activate \/ Abandon
Spec == Init /\ [][Next]_vars
NoTOCTOU == phase = "done" => (active = mem /\ inf = {})
=============================================================================
