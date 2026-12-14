---------------------------- MODULE MC_NoSound ----------------------------
(* Bounded instances of TapInterProof for TLC. Three participants with different checkers:
   ChkHet: "a" is conservative (never grants a pair of P_new \ P_old), "b" and "c" grant
   exactly their level's policy. ChkBad: "c" also grants P_old \ P_new at level 1 (violates
   assumption Sound): a negative check that Sound is needed. *)
EXTENDS TapInterNoSound
PartMC == {"a", "b", "c"}
ChkExact(p, c, l) == (c = "old" /\ l = 0) \/ (c = "new" /\ l = 2)
ChkHet(p, c, l)   == IF p = "a" THEN (c = "old" /\ l = 0) ELSE ChkExact(p, c, l)
ChkBad(p, c, l)   == IF p = "c" THEN (c = "old" /\ l \in {0, 1}) \/ (c = "new" /\ l = 2) ELSE ChkExact(p, c, l)
=============================================================================
