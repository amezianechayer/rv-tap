--------------------------- MODULE TapInterProof ---------------------------
(* RV-TAP v0.3: parametrized model of one transaction (intersection then drain) and the
   inductive invariant that implies Order, Drain, exclusivity at the target and AInterNew,
   for ANY finite set of participants and ANY number of accesses in flight.

   Heterogeneous checkers: each participant decides with its own predicate Chk(p, c, l)
   (c = "old" for a pair of P_old \ P_new, "new" for a pair of P_new \ P_old, l = its level).
   The only requirement (assumption Sound) is that a checker never grants a pair outside the
   policy of its level; a checker may refuse more (conservative refusals). The proofs below do
   not depend on Chk beyond Sound: this is the monotone composition lemma (spec section 4).

   Proof backend and scope are recorded in verification-lot2. *)
EXTENDS Naturals, FiniteSets, TLAPS
CONSTANTS Part, Chk(_, _, _), MaxInFlight
ASSUME Sound == \A p \in Part, l \in {0, 1, 2} :
                  /\ (Chk(p, "old", l) => l = 0)
                  /\ (Chk(p, "new", l) => l = 2)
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
EndDrain    == /\ ph = "drain" /\ (\A q \in Part : infl[q] = 0) /\ ph' = "p2"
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

I4 == SomeAt2 => ph = "p2"
Ind == Inv /\ I4

LEMMA InitType == Init => TypeOK
  BY Isa DEF Init, TypeOK

THEOREM InitInv == Init => Ind
  BY SMT, InitType DEF Init, Ind, Inv, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2

LEMMA Step0 == \A p \in Part : Ind /\ GrantOld(p) => Ind'
  BY SMT, Sound DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, GrantOld

LEMMA Step1 == \A p \in Part : Ind /\ GrantNew(p) => Ind'
  BY SMT, Sound DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, GrantNew

LEMMA Step2 == \A p \in Part : Ind /\ Land(p) => Ind'
  BY SMT DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, Land

LEMMA Step3 == \A p \in Part : Ind /\ ToLevel1(p) => Ind'
  BY SMT DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, ToLevel1

LEMMA Step4 == \A p \in Part : Ind /\ ToLevel2(p) => Ind'
  BY SMT DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, ToLevel2

LEMMA Step5 == Ind /\ EndPhase1 => Ind'
  BY SMT DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, EndPhase1

LEMMA Step6 == Ind /\ EndDrain => Ind'
  BY SMT DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, EndDrain

LEMMA Step7 == Ind /\ UNCHANGED vars => Ind'
  BY SMT DEF Ind, Inv, TypeOK, I1, I2, I3, I4, AInterNew, AInterOld, AllAtLeast1, SomeAt2, vars

THEOREM NextInv == Ind /\ [Next]_vars => Ind'
  BY SMT, Step0, Step1, Step2, Step3, Step4, Step5, Step6, Step7 DEF Next

THEOREM Safety == Spec => [](Order /\ Drain /\ AInterNew /\ AInterOld)
<1>1. Ind => Order /\ Drain /\ AInterNew /\ AInterOld
      BY SMT DEF Ind, Inv, I2, I3, I4, Order, Drain
<1>2. Spec => []Ind BY PTL, InitInv, NextInv DEF Spec
<1>3. QED BY PTL, <1>1, <1>2
====
