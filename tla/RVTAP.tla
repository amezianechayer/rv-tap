-------------------------------- MODULE RVTAP --------------------------------
(***************************************************************************)
(* RV-TAP v0.1: transactions of protection changes over several checkers  *)
(* (CPU-side and DMA-side controllers). Generic: no IOMPT-RT mechanism.   *)
(*                                                                         *)
(* Scenario: a buffer a1 moves from domain X to domain Y on every          *)
(* controller; a2 stays with X (an access outside the change, whose        *)
(* availability must not suffer). Each controller decides an access with   *)
(* the policy it applies at that step: "old", "inter" (old /\ new), "new", *)
(* or "urg" (old minus X on a1, urgent revocation). An access it permits   *)
(* stays in flight until it lands. LSpec: landing is fair. LSpecBlock: an *)
(* external component may hold an access in flight forever.               *)
(*                                                                         *)
(* MODE "sync" : COMMIT switches every controller old -> new in one step   *)
(*              (one clock edge, synchronous epoch line)                    *)
(*      "inter": phase 1 switches the controllers one by one to the        *)
(*              intersection, then waits until no access permitted by the  *)
(*              old policy only is in flight (drain), then phase 2 switches *)
(*              them one by one to the new policy                          *)
(*      "naive": the controllers are switched old -> new one by one         *)
(* CRASH  : the coordinator may stop for ever at any step                  *)
(* URGENT : an urgent revocation of X on a1 may preempt the transaction    *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets
CONSTANTS Ctrl, MODE, CRASH, URGENT, MaxTx

Acc == {<<"X", "a1">>, <<"Y", "a1">>, <<"X", "a2">>}
Pold == {<<"X", "a1">>, <<"X", "a2">>}
Pnew == {<<"Y", "a1">>, <<"X", "a2">>}
Pol(p) == CASE p = "old" -> Pold [] p = "new" -> Pnew [] p = "inter" -> Pold \cap Pnew
             [] p = "urg" -> Pold \ {<<"X", "a1">>}

VARIABLES cfg, phase, tx, crashed, p2
vars == <<cfg, phase, tx, crashed, p2>>
\* phase: idle prepared validated reserved | p1 drain p2 (inter) | committed done | aborted
Init == /\ cfg = [c \in Ctrl |-> "old"] /\ phase = "idle" /\ tx = {} /\ crashed = FALSE /\ p2 = FALSE

\* ---------------- traffic (environment) ----------------
Decide(c, a) ==
    /\ a \in Pol(cfg[c]) /\ Cardinality(tx) < MaxTx
    /\ tx' = tx \cup {[c |-> c, a |-> a, pol |-> cfg[c]]}
    /\ UNCHANGED <<cfg, phase, crashed, p2>>
Land(t) == /\ t \in tx /\ tx' = tx \ {t} /\ UNCHANGED <<cfg, phase, crashed, p2>>

\* ---------------- coordinator ----------------
Up == ~crashed
Step(from, to) == Up /\ phase = from /\ phase' = to /\ UNCHANGED <<cfg, tx, crashed, p2>>
Prepare  == Step("idle", "prepared")       \* candidates stored and protected (see RVTAP_prep)
Validate == Step("prepared", "validated")
Reserve  == Step("validated", "reserved")
Abort    == Up /\ phase \in {"prepared", "validated", "reserved"} /\ phase' = "aborted"
            /\ UNCHANGED <<cfg, tx, crashed, p2>>
CommitSync == Up /\ MODE = "sync" /\ phase = "reserved"
              /\ cfg' = [c \in Ctrl |-> "new"] /\ phase' = "committed" /\ UNCHANGED <<tx, crashed, p2>>
StartNaive == Up /\ MODE = "naive" /\ phase = "reserved" /\ phase' = "p2" /\ p2' = TRUE
              /\ UNCHANGED <<cfg, tx, crashed>>
StartInter == Up /\ MODE = "inter" /\ phase = "reserved" /\ phase' = "p1" /\ UNCHANGED <<cfg, tx, crashed, p2>>
SwitchInter(c) == Up /\ phase = "p1" /\ cfg[c] = "old" /\ cfg' = [cfg EXCEPT ![c] = "inter"]
                  /\ UNCHANGED <<phase, tx, crashed, p2>>
EndP1 == Up /\ phase = "p1" /\ (\A c \in Ctrl : cfg[c] = "inter") /\ phase' = "drain"
         /\ UNCHANGED <<cfg, tx, crashed, p2>>
OldOnly == {t \in tx : t.a \notin Pnew}
EndDrain == Up /\ phase = "drain" /\ OldOnly = {} /\ phase' = "p2" /\ p2' = TRUE
            /\ UNCHANGED <<cfg, tx, crashed>>
SwitchNew(c) == Up /\ phase = "p2" /\ cfg[c] \in {"old", "inter"} /\ cfg' = [cfg EXCEPT ![c] = "new"]
                /\ UNCHANGED <<phase, tx, crashed, p2>>
EndP2 == Up /\ phase = "p2" /\ (\A c \in Ctrl : cfg[c] = "new") /\ phase' = "committed"
         /\ UNCHANGED <<cfg, tx, crashed, p2>>
Complete == Up /\ phase = "committed" /\ OldOnly = {} /\ phase' = "done"
            /\ UNCHANGED <<cfg, tx, crashed, p2>>
Urgent == URGENT /\ Up /\ phase \in {"idle", "prepared", "validated", "reserved"}
          /\ cfg' = [c \in Ctrl |-> "urg"] /\ phase' = "aborted" /\ UNCHANGED <<tx, crashed, p2>>
Crash == CRASH /\ Up /\ crashed' = TRUE /\ UNCHANGED <<cfg, phase, tx, p2>>

Coord == Prepare \/ Validate \/ Reserve \/ CommitSync \/ StartNaive \/ StartInter \/ EndP1 \/ EndDrain
         \/ EndP2 \/ Complete \/ (\E c \in Ctrl : SwitchInter(c) \/ SwitchNew(c))
Next == \/ \E c \in Ctrl, a \in Acc : Decide(c, a)
        \/ \E t \in tx : Land(t)
        \/ Coord \/ Abort \/ Urgent \/ Crash
Spec == Init /\ [][Next]_vars
\* the coordinator keeps going unless it crashed
TxSet == [c : Ctrl, a : Acc, pol : {"old", "inter", "new", "urg"}]
LSpec      == Spec /\ WF_vars(Coord) /\ \A t \in TxSet : WF_vars(Land(t))   \* accesses complete
LSpecBlock == Spec /\ WF_vars(Coord)                                        \* they may never complete

\* ---------------- properties ----------------
Perm(c, a) == a \in Pol(cfg[c])
\* decisions: X and Y never both allowed on a1, on any pair of controllers
ExclDecision == ~(\E c, d \in Ctrl : Perm(c, <<"X", "a1">>) /\ Perm(d, <<"Y", "a1">>))
\* physical: Y never allowed on a1 while an access of X on a1 is still in flight (and conversely)
ExclInFlight == /\ ~(\E t \in tx : t.a = <<"X", "a1">>) \/ ~(\E c \in Ctrl : Perm(c, <<"Y", "a1">>))
                /\ ~(\E t \in tx : t.a = <<"Y", "a1">>) \/ ~(\E c \in Ctrl : Perm(c, <<"X", "a1">>))
\* the access outside the change (X on a2) is permitted at every step on every controller
Untouched == \A c \in Ctrl : Perm(c, <<"X", "a2">>)
\* an aborted transaction leaves the old policy (or the urgent one) everywhere
AbortClean == phase = "aborted" => \A c \in Ctrl : cfg[c] \in {"old", "urg"}
\* COMPLETE: nothing permitted by the old policy only is still in flight
CompleteDrained == phase = "done" => OldOnly = {}
\* termination of the transaction once started
Ends == [](phase \in {"prepared", "validated", "reserved", "p1", "drain", "p2", "committed"}
           => <>(phase \in {"done", "aborted"}))
=============================================================================
