-------------------------------- MODULE RVTAP2 --------------------------------
(***************************************************************************)
(* RV-TAP v0.2: coordinated protection transactions over several checkers. *)
(*                                                                         *)
(* Two transactions. T1 moves a1 from X to Y. T2 either conflicts with T1  *)
(* (moves a1 from X to Z) or is disjoint (moves a2 from Z to Y).          *)
(* Each checker c holds a permission set perm[c] of <<domain, resource>>.  *)
(* lev[T][c] is the level of checker c for T: 0 old, 1 intersection,      *)
(* 2 new. Every decision creates an in-flight access with a UNIQUE id.    *)
(*                                                                         *)
(* Normative properties of the corrected A-inter definition are checked    *)
(* DIRECTLY on every decision, through the history variable viol:          *)
(*   AInterOld : a decision taken before the first switch to new (t3) is   *)
(*               in P_old                                                  *)
(*   AInterNew : a decision taken once every checker has left the old      *)
(*               policy (t2) is in P_new                                   *)
(*   Order     : at the first switch to new, every checker has left old    *)
(*               (t2 <= t3)                                                *)
(*   Drain     : at the first switch to new, no access permitted by the    *)
(*               old policy only is in flight                              *)
(*   V01Window : the v0.1 definition (every decision between the first     *)
(*               switch and the last one is in P_old /\ P_new); expected  *)
(*               to FAIL for the distributed protocol: that is the        *)
(*               inconsistency found by the review                         *)
(*   Urgent    : no decision for a pair revoked by an urgent revocation    *)
(*                                                                         *)
(* MODE "inter" | "sync" | "naive"                                         *)
(* CONFLICT  : T2 conflicts with T1 (same resource) or is disjoint         *)
(* NOLOCK    : conflicting transactions are NOT serialized (negative)      *)
(* URGENT    : one urgent revocation, at any time, in any phase            *)
(* BUGGY_URG : the transaction re-grants a pair revoked by an urgent       *)
(*             revocation (negative)                                       *)
(* FAIL      : "none" | "frozen" (a failed checker keeps deciding with its *)
(*             last policy and accepts no command) | "closed" (it denies  *)
(*             everything)                                                 *)
(* CRASH     : the coordinator may stop (at most MaxCrash times in a run); *)
(*             RECOVER: a new coordinator restarts from the checkers'     *)
(*             level registers                                            *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets
CONSTANTS Ctrl, MODE, CONFLICT, NOLOCK, URGENT, BUGGY_URG, FAIL, CRASH, RECOVER, MaxId
MaxCrash == 2

Dom == {"X", "Y", "Z"}
Res == {"a1", "a2"}
TXS == {"T1", "T2"}
Mv == [T1 |-> [r |-> "a1", from |-> "X", to |-> "Y"],
       T2 |-> IF CONFLICT THEN [r |-> "a1", from |-> "X", to |-> "Z"]
                          ELSE [r |-> "a2", from |-> "Z", to |-> "Y"]]
Perm0 == {<<"X", "a1">>, <<"Z", "a2">>}

VARIABLES perm, st, lev, tx, nid, crashed, failed, revoked, viol, ncr
vars == <<perm, st, lev, tx, nid, crashed, failed, revoked, viol, ncr>>

Init == /\ perm = [c \in Ctrl |-> Perm0]
        /\ st = [t \in TXS |-> "idle"]
        /\ lev = [t \in TXS |-> [c \in Ctrl |-> 0]]
        /\ tx = {} /\ nid = 0 /\ crashed = FALSE /\ failed = {} /\ revoked = {} /\ viol = {} /\ ncr = 0

Active(T)    == st[T] \in {"prep", "val", "res", "p1", "drain", "p2", "committed"}
Switching(T) == st[T] \in {"p1", "drain", "p2", "committed"}
FromP(T) == <<Mv[T].from, Mv[T].r>>
ToP(T)   == <<Mv[T].to, Mv[T].r>>
AnyNew(T)     == \E c \in Ctrl : lev[T][c] = 2
AllLeftOld(T) == \A c \in Ctrl : lev[T][c] >= 1
Started(T)    == \E c \in Ctrl : lev[T][c] >= 1
Ended(T)      == \A c \in Ctrl : lev[T][c] = 2
OldInFlight(T) == \E t \in tx : <<t.d, t.r>> = FromP(T)
Live(c) == c \notin failed

\* ---------------- traffic ----------------
Flags(d, r) ==
    {f \in {"AInterOld", "AInterNew", "V01Window", "Urgent"} :
        \/ /\ f = "AInterOld"
           /\ \E T \in TXS : Switching(T) /\ Mv[T].r = r /\ ~AnyNew(T) /\ <<d, r>> # FromP(T)
        \/ /\ f = "AInterNew"
           /\ \E T \in TXS : Switching(T) /\ Mv[T].r = r /\ AllLeftOld(T) /\ <<d, r>> # ToP(T)
        \/ /\ f = "V01Window"
           /\ \E T \in TXS : Switching(T) /\ Mv[T].r = r /\ Started(T) /\ ~Ended(T)
        \/ f = "Urgent" /\ <<d, r>> \in revoked}
Decide(c, d, r) ==
    /\ <<d, r>> \in perm[c] /\ nid < MaxId
    /\ tx' = tx \cup {[id |-> nid, c |-> c, d |-> d, r |-> r]}
    /\ nid' = nid + 1
    /\ viol' = viol \cup Flags(d, r)
    /\ UNCHANGED <<perm, st, lev, crashed, failed, revoked>>
Land(t) == t \in tx /\ tx' = tx \ {t} /\ UNCHANGED <<perm, st, lev, nid, crashed, failed, revoked, viol>>

\* ---------------- coordinator ----------------
Up == ~crashed
Lockfree(T) == NOLOCK \/ \A U \in TXS \ {T} : Active(U) => Mv[U].r # Mv[T].r
SetSt(T, s) == st' = [st EXCEPT ![T] = s]
KeepS == UNCHANGED <<perm, lev, tx, nid, crashed, failed, revoked, viol>>
Prep(T) == Up /\ st[T] = "idle" /\ Lockfree(T) /\ SetSt(T, "prep") /\ KeepS
Valid(T) == (\A c \in Ctrl \ failed : FromP(T) \in perm[c]) /\ ToP(T) \notin revoked
Val(T) == Up /\ st[T] = "prep" /\ SetSt(T, IF Valid(T) THEN "val" ELSE "aborted") /\ KeepS
Reserve(T) == Up /\ st[T] = "val" /\ SetSt(T, IF failed = {} THEN "res" ELSE "aborted") /\ KeepS
AbortT(T) == Up /\ st[T] \in {"prep", "val", "res"} /\ SetSt(T, "aborted") /\ KeepS
NewPairs(T) == IF BUGGY_URG THEN {ToP(T)} ELSE {ToP(T)} \ revoked
FirstNewFlags(T) ==
    IF AnyNew(T) THEN {}
    ELSE (IF AllLeftOld(T) THEN {} ELSE {"Order"}) \cup (IF OldInFlight(T) THEN {"Drain"} ELSE {})

\* mode inter: intersection, drain, new
StartP1(T) == Up /\ MODE = "inter" /\ st[T] = "res" /\ SetSt(T, "p1") /\ KeepS
Sw1(T, c) == /\ Up /\ st[T] = "p1" /\ lev[T][c] = 0 /\ Live(c)
             /\ perm' = [perm EXCEPT ![c] = @ \ {FromP(T)}]
             /\ lev' = [lev EXCEPT ![T][c] = 1]
             /\ UNCHANGED <<st, tx, nid, crashed, failed, revoked, viol>>
EndP1(T) == Up /\ st[T] = "p1" /\ AllLeftOld(T) /\ SetSt(T, "drain") /\ KeepS
\* a failed checker never left the old policy: roll back the others (inter -> old is safe)
RollBack(T) == /\ Up /\ st[T] = "p1" /\ \E c \in failed : lev[T][c] = 0
               /\ perm' = [c \in Ctrl |-> IF lev[T][c] = 1 /\ Live(c) /\ FromP(T) \notin revoked
                                          THEN perm[c] \cup {FromP(T)} ELSE perm[c]]
               /\ lev' = [lev EXCEPT ![T] = [c \in Ctrl |-> IF Live(c) THEN 0 ELSE lev[T][c]]]
               /\ SetSt(T, "aborted")
               /\ UNCHANGED <<tx, nid, crashed, failed, revoked, viol>>
EndDrain(T) == Up /\ st[T] = "drain" /\ ~OldInFlight(T) /\ SetSt(T, "p2") /\ KeepS
Sw2(T, c) == /\ Up /\ MODE = "inter" /\ st[T] = "p2" /\ lev[T][c] = 1 /\ Live(c)
             /\ perm' = [perm EXCEPT ![c] = @ \cup NewPairs(T)]
             /\ lev' = [lev EXCEPT ![T][c] = 2]
             /\ viol' = viol \cup FirstNewFlags(T)
             /\ UNCHANGED <<st, tx, nid, crashed, failed, revoked>>
EndP2(T) == Up /\ st[T] = "p2" /\ (\A c \in Ctrl : Live(c) => lev[T][c] = 2) /\ SetSt(T, "committed") /\ KeepS
Complete(T) == Up /\ st[T] = "committed" /\ ~OldInFlight(T) /\ SetSt(T, "done") /\ KeepS

\* mode sync: one synchronous epoch edge on every live checker
CommitSync(T) == /\ Up /\ MODE = "sync" /\ st[T] = "res"
                 /\ perm' = [c \in Ctrl |-> IF Live(c) THEN (perm[c] \ {FromP(T)}) \cup NewPairs(T) ELSE perm[c]]
                 /\ lev' = [lev EXCEPT ![T] = [c \in Ctrl |-> IF Live(c) THEN 2 ELSE lev[T][c]]]
                 /\ viol' = viol \cup (IF (\E c \in Ctrl : ~Live(c) /\ lev[T][c] = 0) THEN {"Order"} ELSE {})
                                     \cup (IF OldInFlight(T) THEN {"Drain"} ELSE {})
                 /\ SetSt(T, "committed")
                 /\ UNCHANGED <<tx, nid, crashed, failed, revoked>>
\* mode naive: each checker old -> new on its own
StartNaive(T) == Up /\ MODE = "naive" /\ st[T] = "res" /\ SetSt(T, "p2") /\ KeepS
SwNaive(T, c) == /\ Up /\ MODE = "naive" /\ st[T] = "p2" /\ lev[T][c] = 0 /\ Live(c)
                 /\ perm' = [perm EXCEPT ![c] = (@ \ {FromP(T)}) \cup NewPairs(T)]
                 /\ lev' = [lev EXCEPT ![T][c] = 2]
                 /\ viol' = viol \cup FirstNewFlags(T)
                 /\ UNCHANGED <<st, tx, nid, crashed, failed, revoked>>

\* urgent revocation: any time, any phase (including COMMIT); pre-commit transactions on the
\* resource are aborted, switching ones continue with the pair removed from their new policy
UrgCand == {<<"X", "a1">>, <<"Y", "a1">>}
Urgent(p) == /\ URGENT /\ Up /\ revoked = {} /\ p \in UrgCand
             /\ revoked' = {p}
             /\ perm' = [c \in Ctrl |-> IF Live(c) THEN perm[c] \ {p} ELSE perm[c]]
             /\ st' = [T \in TXS |-> IF st[T] \in {"prep", "val", "res"} /\ Mv[T].r = p[2]
                                     THEN "aborted" ELSE st[T]]
             /\ UNCHANGED <<lev, tx, nid, crashed, failed, viol>>

\* ---------------- failures ----------------
Fail(c) == /\ FAIL # "none" /\ failed = {} /\ failed' = {c}
           /\ perm' = IF FAIL = "closed" THEN [perm EXCEPT ![c] = {}] ELSE perm
           /\ UNCHANGED <<st, lev, tx, nid, crashed, revoked, viol>>
Crash == CRASH /\ ~crashed /\ ncr < MaxCrash /\ crashed' = TRUE /\ ncr' = ncr + 1
         /\ UNCHANGED <<perm, st, lev, tx, nid, failed, revoked, viol>>
\* the new coordinator knows which transactions were active (persistent record) and reads levels
Recover == /\ RECOVER /\ crashed /\ crashed' = FALSE
           /\ st' = [T \in TXS |-> IF ~Active(T) THEN st[T]
                                  ELSE IF AnyNew(T) THEN "p2"
                                  ELSE IF Started(T) THEN "p1"
                                  ELSE "aborted"]
           /\ UNCHANGED <<perm, lev, tx, nid, failed, revoked, viol>>

CoordStep == \E T \in TXS :
    \/ Prep(T) \/ Val(T) \/ Reserve(T) \/ StartP1(T) \/ EndP1(T) \/ EndDrain(T) \/ EndP2(T) \/ Complete(T)
    \/ CommitSync(T) \/ StartNaive(T) \/ RollBack(T)
    \/ \E c \in Ctrl : Sw1(T, c) \/ Sw2(T, c) \/ SwNaive(T, c)
Next == \/ (\/ \E c \in Ctrl, d \in Dom, r \in Res : Decide(c, d, r)
            \/ \E t \in tx : Land(t)
            \/ CoordStep \/ (\E T \in TXS : AbortT(T)) \/ (\E p \in UrgCand : Urgent(p))
            \/ (\E c \in Ctrl : Fail(c)) \/ Recover) /\ UNCHANGED ncr
        \/ Crash
Spec == Init /\ [][Next]_vars
TxSet == [id : 0..MaxId, c : Ctrl, d : Dom, r : Res]
LSpec == Spec /\ WF_vars(CoordStep /\ UNCHANGED ncr) /\ WF_vars(Recover /\ UNCHANGED ncr)
         /\ \A t \in TxSet : WF_vars(Land(t) /\ UNCHANGED ncr)

\* ---------------- properties ----------------
AInterOld == "AInterOld" \notin viol
AInterNew == "AInterNew" \notin viol
Order     == "Order" \notin viol
Drain     == "Drain" \notin viol
V01Window == "V01Window" \notin viol
UrgentHolds == "Urgent" \notin viol
ExclDecision == \A r \in Res : Cardinality({d \in Dom : \E c \in Ctrl : <<d, r>> \in perm[c]}) <= 1
ExclInFlight == \A r \in Res : Cardinality({d \in Dom : (\E c \in Ctrl : <<d, r>> \in perm[c])
                                                    \/ (\E t \in tx : t.d = d /\ t.r = r)}) <= 1
AbortClean == \A T \in TXS : st[T] = "aborted" => \A c \in Ctrl : lev[T][c] = 0
Untouched == CONFLICT => \A c \in Ctrl \ failed : <<"Z", "a2">> \in perm[c]
Ends == \A T \in TXS : [](Active(T) => <>(st[T] \in {"done", "aborted"}))
=============================================================================
