--------------------------- MODULE TapInterNoSound ---------------------------
(* RV-TAP v0.3: parametrized model of one transaction (intersection then drain) and the
   inductive invariant that implies Order, Drain, exclusivity at the target and AInterNew,
   for ANY finite set of participants and ANY number of accesses in flight.

   Heterogeneous checkers: each participant decides with its own predicate Chk(p, c, l)
   (c = "old" for a pair of P_old \ P_new, "new" for a pair of P_new \ P_old, l = its level).
   The only requirement (assumption Sound) is that a checker never grants a pair outside the
   policy of its level; a checker may refuse more (conservative refusals). The proofs below do
   not depend on Chk beyond Sound: this is the monotone composition lemma (spec section 4).

   STATUS: the hierarchical proofs are written for TLAPS but have NOT been checked: TLAPS and
   Isabelle are not installed in the environment where this file was written, and the Z3
   installation was refused. The module parses with SANY. The invariants were model-checked
   by TLC on bounded instances (TapInterProof_tlc.cfg); that is evidence, not a proof. *)
EXTENDS Naturals, FiniteSets
CONSTANTS Part, Chk(_, _, _), MaxInFlight
\* (assumption Sound removed: negative check)
ASSUME PartFinite == IsFiniteSet(Part) /\ Part /= {}
VARIABLES lvl, ph, infl, oldAfterT2, newBeforeT3
vars == <<lvl, ph, infl, oldAfterT2, newBeforeT3>>

TypeOK == /\ lvl \in [Part -> {0, 1, 2}]
          /\ ph \in {"p1", "drain", "p2"}
          /\ infl \in [Part -> Nat]
          /\ oldAfterT2 \in BOOLEAN /\ newBeforeT3 \in BOOLEAN

AllAtLeast1 == \A q \in Part : lvl[q] >= 1           \* t2 has passed
SomeAt2     == \E q \in Part : lvl[q] = 2            \* t3 has passed

Init == /\ lvl = [p \in Part |-> 0] /\ ph = "p1" /\ infl = [p \in Part |-> 0]
        /\ oldAfterT2 = FALSE /\ newBeforeT3 = FALSE

\* decisions: a grant under P_old \ P_new creates an access in flight; history flags record
\* any grant that would violate AInterNew (old after t2) or AInterOld (new before t3)
GrantOld(p) == /\ Chk(p, "old", lvl[p]) /\ infl[p] < MaxInFlight
               /\ infl' = [infl EXCEPT ![p] = @ + 1]
               /\ oldAfterT2' = (oldAfterT2 \/ AllAtLeast1)
               /\ UNCHANGED <<lvl, ph, newBeforeT3>>
GrantNew(p) == /\ Chk(p, "new", lvl[p])
               /\ newBeforeT3' = (newBeforeT3 \/ ~SomeAt2)
               /\ UNCHANGED <<lvl, ph, infl, oldAfterT2>>
Land(p)     == /\ infl[p] > 0 /\ infl' = [infl EXCEPT ![p] = @ - 1]
               /\ UNCHANGED <<lvl, ph, oldAfterT2, newBeforeT3>>
\* coordinator and participants
ToLevel1(p) == /\ ph = "p1" /\ lvl[p] = 0 /\ lvl' = [lvl EXCEPT ![p] = 1]
               /\ UNCHANGED <<ph, infl, oldAfterT2, newBeforeT3>>
EndPhase1   == /\ ph = "p1" /\ AllAtLeast1 /\ ph' = "drain"
               /\ UNCHANGED <<lvl, infl, oldAfterT2, newBeforeT3>>
EndDrain    == /\ ph = "drain" /\ \A q \in Part : infl[q] = 0 /\ ph' = "p2"
               /\ UNCHANGED <<lvl, infl, oldAfterT2, newBeforeT3>>
ToLevel2(p) == /\ ph = "p2" /\ lvl' = [lvl EXCEPT ![p] = 2]
               /\ UNCHANGED <<ph, infl, oldAfterT2, newBeforeT3>>

Next == \E p \in Part : GrantOld(p) \/ GrantNew(p) \/ Land(p) \/ ToLevel1(p) \/ ToLevel2(p)
        \/ EndPhase1 \/ EndDrain
Spec == Init /\ [][Next]_vars

\* ---- properties (spec section 3) ----
Order     == SomeAt2 => AllAtLeast1                              \* t2 <= t3
Drain     == SomeAt2 => \A q \in Part : infl[q] = 0              \* nothing of P_old \ P_new in flight after t3
AInterNew == ~oldAfterT2
AInterOld == ~newBeforeT3

\* ---- inductive invariant ----
I1 == ph = "p1" => \A q \in Part : lvl[q] \in {0, 1}
I2 == ph \in {"drain", "p2"} => AllAtLeast1
I3 == ph = "p2" => \A q \in Part : infl[q] = 0
Inv == TypeOK /\ I1 /\ I2 /\ I3 /\ AInterNew /\ AInterOld

=============================================================================
