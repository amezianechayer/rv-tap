------------------------------ MODULE RVTAP_time ------------------------------
(***************************************************************************)
(* RV-TAP v0.2: timed model of the preservation of the contract of an      *)
(* independent domain Z while protection transactions run on the same     *)
(* checker. One step = one clock cycle (action Tick, synchronous).         *)
(*                                                                         *)
(* Z (outside every transaction scope) presents at most one request every *)
(* W cycles (its declared rate). A request either hits (its verdict can   *)
(* be given at the next cycle) or misses (it first needs one read on the  *)
(* table port). Z's contract: the age of its pending request never        *)
(* exceeds BZ cycles.                                                      *)
(*                                                                         *)
(* NT transactions, started at arbitrary cycles. Each reads K candidate   *)
(* entries through the same table port (PREPARE), then switches its scope *)
(* during D cycles (COMMIT).                                               *)
(*   SUSP : "none"   switch on a shadow configuration, atomic swap         *)
(*          "scope"  only the domains of the scope wait during a switch    *)
(*          "global" the checker gives no verdict during a switch          *)
(*   ARB  : table-port arbitration between Z and the transactions:         *)
(*          "zfirst", "rr" (alternating priority), "txfirst"              *)
(*   SPLIT: the transactions read through a separate port (no sharing)     *)
(*   REPEAT: a finished transaction may start again (unbounded stream)     *)
(* The bound is found by bisection on BZ (run_time.py): the smallest BZ   *)
(* for which ZOK holds in every reachable state.                          *)
(***************************************************************************)
EXTENDS Naturals
CONSTANTS NT, K, D, W, SUSP, ARB, SPLIT, REPEAT, BZ
Idx == 1..NT
VARIABLES zage, zgap, zneed, stage, left, rrz
vars == <<zage, zgap, zneed, stage, left, rrz>>
NoReq == BZ + 2                       \* zage = NoReq: no Z request pending
Init == /\ zage = NoReq /\ zgap = W /\ zneed = FALSE
        /\ stage = [i \in Idx |-> "idle"] /\ left = [i \in Idx |-> 0] /\ rrz \in BOOLEAN   \* round-robin pointer: arbitrary initial value

ZWantsRead == zage # NoReq /\ zneed
TxWants(i) == ~SPLIT /\ stage[i] = "prep" /\ left[i] > 0
AnyTxWants == \E i \in Idx : TxWants(i)
\* table port: who gets the read this cycle
ZGets == ZWantsRead /\ (~AnyTxWants \/ ARB = "zfirst" \/ (ARB = "rr" /\ rrz))
TxWinner == IF ZGets \/ ~AnyTxWants THEN 0
            ELSE CHOOSE i \in Idx : TxWants(i) /\ \A j \in Idx : TxWants(j) => i <= j
Switching == \E i \in Idx : stage[i] = "sw"
ZBlocked == SUSP = "global" /\ Switching
ZDecided == zage # NoReq /\ ~zneed /\ ~ZBlocked

Tick ==
    \E start \in SUBSET {i \in Idx : stage[i] = "idle"}, issue \in BOOLEAN, miss \in BOOLEAN :
    /\ \* Z: verdict, ageing, new request (rate: one request per W cycles at most)
       IF ZDecided \/ zage = NoReq
       THEN IF zage = NoReq /\ zgap >= W /\ issue
            THEN zage' = 0 /\ zneed' = miss /\ zgap' = 0
            ELSE zage' = NoReq /\ zneed' = FALSE /\ zgap' = IF zgap < W THEN zgap + 1 ELSE W
       ELSE /\ zage' = IF zage < BZ + 1 THEN zage + 1 ELSE BZ + 1
            /\ zneed' = (zneed /\ ~ZGets)
            /\ zgap' = IF zgap < W THEN zgap + 1 ELSE W
    /\ rrz' = IF ZWantsRead /\ AnyTxWants THEN ~rrz ELSE rrz
    /\ stage' = [i \in Idx |->
          IF i \in start THEN (IF K = 0 \/ SPLIT THEN "sw" ELSE "prep")
          ELSE IF stage[i] = "prep" /\ (SPLIT \/ (TxWinner = i /\ left[i] = 1)) THEN "sw"
          ELSE IF stage[i] = "sw" /\ left[i] = 1 THEN "done"
          ELSE IF stage[i] = "done" /\ REPEAT THEN "idle"
          ELSE stage[i]]
    /\ left' = [i \in Idx |->
          IF i \in start THEN (IF K = 0 \/ SPLIT THEN D ELSE K)
          ELSE IF stage[i] = "prep" /\ (SPLIT \/ (TxWinner = i /\ left[i] = 1)) THEN D
          ELSE IF stage[i] = "prep" /\ TxWinner = i THEN left[i] - 1
          ELSE IF stage[i] = "sw" THEN left[i] - 1
          ELSE left[i]]

Spec == Init /\ [][Tick]_vars
ZOK == zage = NoReq \/ zage <= BZ
=============================================================================
