// tb_coord.sv - RV-TAP v0.3 coordinator testbench: N behavioural participants with random
// acknowledgement delays, accesses in flight, failures (closed), coordinator restarts and urgent
// revocations. Checks: AInterOld, AInterNew, Order, Drain, ExclTarget (no access under the old
// right reaches the target after t3), Outcome (at the end every open participant holds the
// outcome level: 2 after a commit, 0 after a roll-back) and progress (every transaction ends).
// A failed participant is closed (refuses everything) or frozen (keeps deciding at its last
// level, takes no command; excluded from Outcome only), half each.
// Failed participants may rejoin during a transaction: they stay closed until they acknowledge
// a command issued after the rejoin (resynchronization). 10 % of acknowledgements are slow
// (20 to 80 cycles). The old owner's traffic rate varies per transaction (1/2, 1/8, 1/32 per
// cycle). Reopen: once the bench is quiescent after a transaction, no participant is still
// closed waiting for resynchronization (liveness). UrgentHolds is
// printed but not exercised: the coordinator only forwards urgent revocations, dominance is
// applied by the participants and is checked by the Python simulator (sim/rvtap_sim3.py).
// Participant state is kept in packed vectors (Verilator does not re-evaluate continuous
// assignments on element writes to unpacked arrays made with a variable index from an initial
// block: first version kept in negative/tb_coord_unpacked_bug.sv).
`timescale 1ns/1ps
module tb_coord #(parameter int N = 4);

  logic clk = 0, rst_n = 0; always #5 clk = ~clk;
  logic start = 0, recover = 0, busy, done_ok, done_abort, urg_in = 0, urg_out;
  logic [2:0] phase;
  logic [N-1:0] cmd_valid, cmd_ack, drained, failed, failed_at0;
  logic [1:0] cmd_level;
  logic [N-1:0][1:0] lvl;
  rvtap_coord #(.N(N)) dut (.*);

  int errors = 0, cyc = 0;
  int viol_old = 0, viol_new = 0, viol_order = 0, viol_drain = 0, viol_excl = 0, viol_urg = 0;
  int n_ok = 0, n_abort = 0, n_rec = 0, n_fail = 0, n_urg = 0, n_dec = 0, max_len = 0;
  logic [N-1:0] fl = '0, fl0 = '0;            // written by the scenario only
  logic [N-1:0] fl_q = '0, syncp = '0;        // syncp: rejoined, closed until resynchronized
  logic [N-1:0] frz = '0;                     // failure mode: 1 frozen (keeps deciding at its level), 0 closed
  logic [N-1:0] closed;
  assign closed = (fl & ~frz) | syncp | (fl_q & ~fl);   // closed from the rejoin itself
  int viol_outcome = 0, viol_reopen = 0, n_rejoin = 0, n_frozen = 0;
  int xrate = 2;                              // X asks with probability 1/xrate (bursty traffic)
  logic rebase = 0;                           // scenario asks the participants to return to level 0
  logic [N-1:0][15:0] infl = '0;              // old-owner accesses in flight, per participant
  int delay [N];
  bit revoked_new;
  typedef struct { int arrive; int p; bit old; } acc_t;
  acc_t q[$];
  int t2, t3; int last_rec = -1;
  bit got_ok, got_abort;                     // sticky: the scenario may skip a negedge while pulsing
  always @(posedge clk) begin if (done_ok) got_ok = 1; if (done_abort) got_abort = 1; end
  assign failed = fl; assign failed_at0 = fl0;
  for (genvar g = 0; g < N; g++) begin : g_p
    assign drained[g] = (infl[g] == 0);
  end
  // participants: level register and acknowledgement after a random delay; closed when failed
  always_ff @(posedge clk) begin
    if (!rst_n || rebase) begin
      lvl <= '0; cmd_ack <= '0; syncp <= '0; fl_q <= fl; for (int i = 0; i < N; i++) delay[i] = 0;
    end else begin
      cyc <= cyc + 1;
      cmd_ack <= '0;
      fl_q <= fl;
      for (int i = 0; i < N; i++) if (fl_q[i] && !fl[i]) syncp[i] <= 1'b1;
      for (int i = 0; i < N; i++) begin
        if (fl[i] || !cmd_valid[i]) delay[i] = 0;
        else if (!cmd_ack[i]) begin
          if (delay[i] == 0) delay[i] = ($urandom % 10 == 0) ? 20 + $urandom % 61 : 1 + $urandom % 8;
          else begin delay[i]--; if (delay[i] == 0) begin lvl[i] <= cmd_level; cmd_ack[i] <= 1'b1; syncp[i] <= 1'b0; end end
        end
      end
    end
  end
  // decisions, accesses and checks: domain X owns the resource under the old policy, Y under the new
  always @(posedge clk) if (rst_n) begin
    logic [N-1:0][15:0] ni; bit all1;
    ni = infl;
    for (int k = q.size() - 1; k >= 0; k--)
      if (q[k].arrive <= cyc) begin
        if (q[k].old) begin ni[q[k].p] = ni[q[k].p] - 1; if (t3 >= 0) viol_excl++; end
        q.delete(k);
      end
    if (busy) begin
      all1 = 1;
      for (int i = 0; i < N; i++) if (!closed[i] && lvl[i] == 0) all1 = 0;
      // a roll-back cancels the transaction: the old right is reinstated, A-inter does not apply
      if (phase == 3'd4) t2 = -1;
      else if (t2 < 0 && all1) t2 = cyc;
      for (int i = 0; i < N; i++) if (!closed[i] && lvl[i] == 2 && t3 < 0) begin
        t3 = cyc;
        if (t2 < 0) viol_order++;
        foreach (q[k]) if (q[k].old) viol_drain++;
      end
      for (int i = 0; i < N; i++) begin
        if (closed[i]) continue;                           // closed: refuses everything
        if ($urandom % xrate == 0) begin                  // X asks
          n_dec++;
          if (lvl[i] == 0) begin
            acc_t a; a.arrive = cyc + 1 + $urandom % 30; a.p = i; a.old = 1; q.push_back(a); ni[i] = ni[i] + 1;
            if (t2 >= 0) viol_new++;
          end
        end
        if ($urandom % 2) begin                            // Y asks
          n_dec++;
          if (lvl[i] == 2 && !revoked_new && t3 < 0) viol_old++;
          // urgent revocation of Y: the participant applies it whatever its level (dominance)
        end
      end
    end
    infl <= ni;
    // outcome: every open participant holds the outcome level when the coordinator reports the end
    if (done_ok || done_abort)
      for (int i = 0; i < N; i++) if (!closed[i] && !fl[i] && lvl[i] != (done_ok ? 2'd2 : 2'd0)) viol_outcome++;
  end
  // scenario
  initial begin
    revoked_new = 0;
    repeat (3) @(posedge clk); rst_n = 1;
    for (int t = 0; t < 400; t++) begin
      int tl;
      t2 = -1; t3 = -1; revoked_new = 0; got_ok = 0; got_abort = 0;
      case ($urandom % 3) 0: xrate = 2; 1: xrate = 8; default: xrate = 32; endcase
      // start is held until accepted (the coordinator refuses it while a command is outstanding)
      @(negedge clk); start = 1;
      begin
        int w; w = 0;
        do begin @(negedge clk); w++; end while (!busy && w < 1000);
        if (!busy) begin $display("ERROR start of transaction %0d not accepted", t); errors++; end
      end
      start = 0; tl = 0;
      while (!(got_ok || got_abort)) begin
        @(negedge clk); tl++;
        if ($urandom % 400 == 0) begin
          int i; i = $urandom % N;
          if (!fl[i]) begin fl0[i] = (lvl[i] == 0); frz[i] = $urandom % 2; fl[i] = 1; n_fail++; if (frz[i]) n_frozen++; end
        end
        if ($urandom % 40 == 0 && fl != '0) begin
          int i; i = $urandom % N;
          if (fl[i]) begin fl[i] = 0; fl0[i] = 0; frz[i] = 0; n_rejoin++; end
        end
        if ($urandom % 300 == 0 && busy) begin recover = 1; last_rec = cyc; @(negedge clk); recover = 0; n_rec++; end
        if ($urandom % 500 == 0) begin urg_in = 1; revoked_new = 1; @(negedge clk); urg_in = 0; n_urg++; end
        if (tl > 20000) begin
          $display("ERROR transaction %0d does not end: phase %0d levels %b failed %b", t, phase, lvl, fl);
          errors++; break;
        end
      end
      if (tl > max_len) max_len = tl;
      if (got_ok) n_ok++; else if (got_abort) n_abort++;
      // the old accesses drain, failed participants rejoin and are resynchronized to the outcome,
      // then the policies are rebased (relabelling: the outcome becomes level 0). Relabelling is
      // only meaningful when no command is outstanding, so the bench waits for quiescence.
      repeat (40) @(negedge clk);
      fl = '0; fl0 = '0; frz = '0;
      repeat (2) @(negedge clk);                   // the coordinator sees the rejoins
      begin
        int w; w = 0;
        while (cmd_valid != '0 && w < 1000) begin @(negedge clk); w++; end
        if (cmd_valid != '0) begin $display("ERROR resynchronization after transaction %0d does not end", t); errors++; end
        // liveness of the resynchronization: once quiescent, every participant is open again
        repeat (2) @(negedge clk);
        if (syncp != '0) viol_reopen++;
      end
      rebase = 1; @(negedge clk); rebase = 0;
    end
    if (viol_old + viol_new + viol_order + viol_drain + viol_excl + viol_urg + viol_outcome + viol_reopen != 0) errors++;
    $display("transactions: %0d completed, %0d rolled back, longest %0d cycles; %0d failures (%0d frozen), %0d rejoins, %0d coordinator restarts, %0d urgent revocations; %0d decisions",
             n_ok, n_abort, max_len, n_fail, n_frozen, n_rejoin, n_rec, n_urg, n_dec);
    $display("violations: AInterOld %0d, AInterNew %0d, Order %0d, Drain %0d, ExclTarget %0d, Outcome %0d, Reopen %0d, UrgentHolds %0d",
             viol_old, viol_new, viol_order, viol_drain, viol_excl, viol_outcome, viol_reopen, viol_urg);
    $display("%s", errors == 0 ? "PASS" : "FAIL");
    $finish;
  end
endmodule
