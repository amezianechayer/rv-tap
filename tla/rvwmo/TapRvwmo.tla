---------------------------- MODULE TapRvwmo ----------------------------
(* RV-TAP v0.3: software ordering around one coordinated transaction under RVWMO.
   Abstract operational model, not the RVWMO axiomatic model:
   - the hart writes the new policy table with a normal store, which sits in a store buffer
     and reaches memory later (Drain); it then starts the coordinator with an MMIO store;
   - a participant reads the policy table when it applies the new level;
   - the old owner writes a buffer by DMA while it still holds the right; the coordinator
     reports "done" only after the drain;
   - after reading "done" (MMIO load, device input), the hart reads the buffer. Without
     fence i,r, RVWMO lets that load be satisfied before the polling load (a control dependency
     does not order a later load), modelled by LoadEarly.
   The fences are the standard RVWMO usage for device programming and DMA completion; nothing
   here is new. The model only checks that RV-TAP needs nothing beyond them for these two
   patterns. Expected: TableNew needs FenceWO (fence w,o), ReadFinal needs FenceIR (fence i,r). *)
EXTENDS Naturals, Sequences
CONSTANTS FenceWO, FenceIR, MaxOld
VARIABLES hpc, sb, table, started, cst, pread, issued, inflight, buf, hread, hld
vars == <<hpc, sb, table, started, cst, pread, issued, inflight, buf, hread, hld>>

Init == /\ hpc = 1 /\ sb = <<>> /\ table = "OLD" /\ started = FALSE /\ cst = "idle"
        /\ pread = "none" /\ issued = 0 /\ inflight = 0 /\ buf = 0 /\ hread = 0 /\ hld = FALSE

\* hart program
StoreTable == hpc = 1 /\ sb' = Append(sb, "NEW") /\ hpc' = 2
              /\ UNCHANGED <<hld, table, started, cst, pread, issued, inflight, buf, hread>>
StartMmio  == hpc = 2 /\ (FenceWO => sb = <<>>) /\ started' = TRUE /\ hpc' = 3
              /\ UNCHANGED <<hld, sb, table, cst, pread, issued, inflight, buf, hread>>
PollDone   == hpc = 3 /\ cst = "done" /\ hpc' = 4
              /\ UNCHANGED <<hld, sb, table, started, cst, pread, issued, inflight, buf, hread>>
LoadEarly  == ~FenceIR /\ hpc = 3 /\ ~hld /\ hread' = buf /\ hld' = TRUE
              /\ UNCHANGED <<hpc, sb, table, started, cst, pread, issued, inflight, buf>>
LoadBuf    == hpc = 4 /\ hread' = (IF hld THEN hread ELSE buf) /\ hld' = TRUE /\ hpc' = 5
              /\ UNCHANGED <<sb, table, started, cst, pread, issued, inflight, buf>>
\* store buffer
Drain      == sb /= <<>> /\ table' = Head(sb) /\ sb' = Tail(sb)
              /\ UNCHANGED <<hld, hpc, started, cst, pread, issued, inflight, buf, hread>>
\* coordinator and participants (abstracted to the phases that matter here)
Phase1     == started /\ cst = "idle" /\ cst' = "p1"
              /\ UNCHANGED <<hld, hpc, sb, table, started, pread, issued, inflight, buf, hread>>
Apply      == cst = "p1" /\ pread' = table /\ cst' = "drain"
              /\ UNCHANGED <<hld, hpc, sb, table, started, issued, inflight, buf, hread>>
Done       == cst = "drain" /\ inflight = 0 /\ cst' = "done"
              /\ UNCHANGED <<hld, hpc, sb, table, started, pread, issued, inflight, buf, hread>>
\* old owner: issues writes while it holds the right (before the participant applies level 1)
OldIssue   == cst \in {"idle", "p1"} /\ issued < MaxOld /\ issued' = issued + 1 /\ inflight' = inflight + 1
              /\ UNCHANGED <<hld, hpc, sb, table, started, cst, pread, buf, hread>>
OldLand    == inflight > 0 /\ inflight' = inflight - 1 /\ buf' = buf + 1
              /\ UNCHANGED <<hld, hpc, sb, table, started, cst, pread, issued, hread>>

Finished   == hpc = 5 /\ cst = "done" /\ UNCHANGED vars   \* end of the program (no deadlock)
Next == Finished \/ StoreTable \/ StartMmio \/ PollDone \/ LoadEarly \/ LoadBuf \/ Drain
        \/ Phase1 \/ Apply \/ Done \/ OldIssue \/ OldLand
Spec == Init /\ [][Next]_vars

TableNew  == pread \in {"none", "NEW"}            \* the participant applies the new table
ReadFinal == hpc = 5 => hread = issued            \* the hart sees every write of the old owner
=============================================================================
