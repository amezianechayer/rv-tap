----------------------------- MODULE RVTAP_series -----------------------------
(***************************************************************************)
(* RV-TAP v0.2: two checkers in series, with translations.                 *)
(*                                                                         *)
(* Device dx is translated by an IOMMU (page table pt, cached in an IOTLB) *)
(* then checked by an MPT checker (SDCL classification of dx, MPT          *)
(* permissions per SDID). Device dy (domain Y) uses Y's buffer a2.         *)
(*                                                                         *)
(*   old : dx in X ; v1 -> a1, v2 -> a2 (v2 is a leftover mapping, useless *)
(*         because X has no right on a2) ; X: {a1}, Y: {a2, a5}            *)
(*   new : dx in Y ; v1 -> a5, v2 unmapped                                  *)
(*   P_old = {(dx,a1), (dy,a2)}   P_new = {(dx,a5), (dy,a2)}               *)
(* An OLD translation (v2 -> a2) combined with the NEW classification (Y) *)
(* grants (dx, a2): in neither policy. dx would reach Y's buffer.          *)
(*                                                                         *)
(* Each stage has a level: 0 old, 1 intersection (dx unmapped / dx denied),*)
(* 2 new. MODE "inter": both stages to 1, drain, both to 2 (any order     *)
(* inside a phase). MODE "naive": each stage 0 -> 2 in any order.          *)
(* INVAL: an IOMMU level change counts as done only after the IOTLB        *)
(* invalidation and IOFENCE.C (no request of dx in flight). Otherwise only *)
(* the page table is written and stale IOTLB entries remain until evicted. *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets
CONSTANTS MODE, INVAL, MaxId
IOVA == {"v1", "v2"}
Stages == {"iommu", "chk"}
Map(l, v) == CASE l = 0 -> (IF v = "v1" THEN "a1" ELSE "a2")
               [] l = 1 -> "none"
               [] l = 2 -> (IF v = "v1" THEN "a5" ELSE "none")
SdOf(l) == CASE l = 0 -> "X" [] l = 1 -> "none" [] l = 2 -> "Y"
PermOf(s) == CASE s = "X" -> {"a1"} [] s = "Y" -> {"a2", "a5"} [] OTHER -> {}
Pold == {<<"dx", "a1">>, <<"dy", "a2">>}
Pnew == {<<"dx", "a5">>, <<"dy", "a2">>}

VARIABLES lv, tlb, tx, nid, phase, viol
vars == <<lv, tlb, tx, nid, phase, viol>>
Init == /\ lv = [s \in Stages |-> 0] /\ tlb = [v \in IOVA |-> "empty"] /\ tx = {} /\ nid = 0
        /\ phase = "idle" /\ viol = {}

AnyNew == \E s \in Stages : lv[s] = 2
AllLeftOld == \A s \in Stages : lv[s] >= 1
Switching == phase \in {"p1", "drain", "p2", "naive"}
Flags(p) == {f \in {"Union", "AInterOld", "AInterNew"} :
               \/ f = "Union" /\ p \notin Pold \cup Pnew
               \/ f = "AInterOld" /\ Switching /\ ~AnyNew /\ p \notin Pold
               \/ f = "AInterNew" /\ Switching /\ AllLeftOld /\ p \notin Pnew}
Keep == UNCHANGED <<lv, phase>>

\* ---------------- traffic ----------------
Fill(v) == tlb[v] = "empty" /\ Map(lv["iommu"], v) # "none" /\ tlb' = [tlb EXCEPT ![v] = Map(lv["iommu"], v)]
           /\ UNCHANGED <<tx, nid, viol>> /\ Keep
Evict(v) == tlb[v] # "empty" /\ tlb' = [tlb EXCEPT ![v] = "empty"] /\ UNCHANGED <<tx, nid, viol>> /\ Keep
DecideDx(v) == LET pa == IF tlb[v] # "empty" THEN tlb[v] ELSE Map(lv["iommu"], v) IN
               /\ nid < MaxId /\ pa # "none" /\ pa \in PermOf(SdOf(lv["chk"]))
               /\ tx' = tx \cup {[id |-> nid, d |-> "dx", pa |-> pa]} /\ nid' = nid + 1
               /\ viol' = viol \cup Flags(<<"dx", pa>>) /\ UNCHANGED tlb /\ Keep
DecideDy == /\ nid < MaxId /\ tx' = tx \cup {[id |-> nid, d |-> "dy", pa |-> "a2"]} /\ nid' = nid + 1
            /\ viol' = viol \cup Flags(<<"dy", "a2">>) /\ UNCHANGED tlb /\ Keep
Land(t) == t \in tx /\ tx' = tx \ {t} /\ UNCHANGED <<tlb, nid, viol>> /\ Keep

\* ---------------- coordinator ----------------
DxInFlight == \E t \in tx : t.d = "dx"
SetLv(s, l) == /\ lv' = [lv EXCEPT ![s] = l]
               /\ IF s = "iommu" /\ INVAL
                  THEN ~DxInFlight /\ tlb' = [v \in IOVA |-> "empty"]   \* IOTINVAL + IOFENCE.C
                  ELSE UNCHANGED tlb
Start == phase = "idle" /\ phase' = (IF MODE = "inter" THEN "p1" ELSE "naive") /\ UNCHANGED <<lv, tlb, tx, nid, viol>>
Sw1(s) == phase = "p1" /\ lv[s] = 0 /\ SetLv(s, 1) /\ UNCHANGED <<tx, nid, phase, viol>>
EndP1 == phase = "p1" /\ AllLeftOld /\ phase' = "drain" /\ UNCHANGED <<lv, tlb, tx, nid, viol>>
OldOnlyInFlight == \E t \in tx : <<t.d, t.pa>> \notin Pnew
EndDrain == phase = "drain" /\ ~OldOnlyInFlight /\ phase' = "p2" /\ UNCHANGED <<lv, tlb, tx, nid, viol>>
Sw2(s) == phase = "p2" /\ lv[s] = 1 /\ SetLv(s, 2) /\ UNCHANGED <<tx, nid, phase, viol>>
SwNaive(s) == phase = "naive" /\ lv[s] = 0 /\ SetLv(s, 2) /\ UNCHANGED <<tx, nid, phase, viol>>
Done == phase \in {"p2", "naive"} /\ \A s \in Stages : lv[s] = 2 /\ phase' = "done" /\ UNCHANGED <<lv, tlb, tx, nid, viol>>

Next == \/ \E v \in IOVA : Fill(v) \/ Evict(v) \/ DecideDx(v)
        \/ DecideDy \/ \E t \in tx : Land(t)
        \/ Start \/ EndP1 \/ EndDrain \/ Done \/ \E s \in Stages : Sw1(s) \/ Sw2(s) \/ SwNaive(s)
Spec == Init /\ [][Next]_vars

Union     == "Union" \notin viol
AInterOld == "AInterOld" \notin viol
AInterNew == "AInterNew" \notin viol
NeverDone == phase # "done"     \* non-vacuity witness: must be VIOLATED
=============================================================================
