tap2_results_run1.csv : first complete run of run_tap2.py (RVTAP2.tla without crash bound).
  The three Ends rows marked ERROR were counterexamples misclassified by the runner
  (message "Temporal property Ends was violated"). Their traces: a coordinator that crashes
  again after every recovery never finishes (crash/recover lasso). Kept as a negative result.
tap2_results.csv      : final table. Safety rows come from run 1 (the crash-bounded model has a
  subset of the behaviours, so the safety results still hold); the Ends rows of the crash
  configurations and of inter_disjoint come from the rerun with at most 2 crashes.
