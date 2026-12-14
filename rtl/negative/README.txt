RV-TAP v0.3 coordinator: negative results and run history (kept on purpose)

Bench runs, in order (N = 4, default seed), before the final version:
 1. First RTL + first bench: 365 completed, 35 rolled back, transactions blocked (20001 cycles);
    Order 28, Drain 145, ExclTarget 294. Main cause: bench defect. The participant signals were
    driven by always_comb from unpacked arrays written with a variable index from an initial
    block; Verilator did not re-evaluate them, so the coordinator never saw the failures.
    File: tb_coord_unpacked_bug.sv (debug lines included).
    In the same step the coordinator was changed: recovery with nothing applied now rolls back,
    and the drain also waits for failed participants (old rule = mutant DRAINFAIL).
 2. Bench with packed vectors: Order 1, ExclTarget 5. Coordinator defect: a command still
    pending for a failed participant at the end of a transaction was applied during the next
    one (participant at level 2 in phase 1). Fixes: acknowledgement counted only if the level
    register shows the commanded level (mutant ACKLVL) and commands withdrawn at the end
    (mutant CLEAR).
 3. Then: a transaction "did not end" (bench defect: done pulse missed while the scenario
    pulsed recover) and AInterNew 10 (bench defect: AInterNew checked after a roll-back, which
    cancels the transaction). Both fixed in the bench.
 4. With rejoins: Order and ExclTarget violations from a one-cycle window where a rejoining
    participant was considered open (bench), then from a resynchronization command issued in
    IDLE and applied after the policies were rebased. Fixes: rule R6 in the coordinator (start
    only when no command to an open participant is outstanding) and quiescence in the bench
    before rebasing; start held until accepted.
 Final: run_rtl.out, 9 of 9 PASS.

Mutation campaigns (each kept):
 mutation_coord_run1.txt  4 of 7 caught; ACKLVL, ROLLBACK, P1WAIT survived (bench too weak:
                          stale acknowledgements left a participant at level 1, harmless for
                          the X/Y check; drain masked P1WAIT because traffic never paused).
 mutation_coord_run2.txt  4 of 9 caught after adding REJOIN and STARTWAIT (bench with rejoins,
                          outcome check, slow acknowledgements).
 mutation_coord_run3.txt  6 of 9 after bursty traffic and the Reopen check; ROLLBACK survived:
                          with closed failures only, roll-back is not needed for safety.
 ../mutation_coord.txt    final: 7 of 9 with frozen failures in the bench. CLEAR equivalent
                          (redundant with REJOIN and STARTWAIT), STARTWAIT not exercised (the
                          bench establishes quiescence before rebasing the policies).
 tb_coord_run1.sv         bench used for campaign 1.
