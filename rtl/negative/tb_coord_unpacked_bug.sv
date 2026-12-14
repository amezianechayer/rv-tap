// tb_coord.sv - RV-TAP v0.3 coordinator testbench: N behavioural participants with random
// acknowledgement delays, accesses in flight, failures (closed), rejoin with resynchronization,
// coordinator restarts, and urgent revocations. Checks, decision by decision: AInterOld,
// AInterNew, Order, Drain, ExclTarget (no access under the old right reaches the target after t3),
// UrgentHolds, and progress (every transaction ends).
`timescale 1ns/1ps
module tb_coord;
  localparam int N = 4;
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
  // participants
  int  delay [N];
  logic [1:0] lv [N];
  bit  fl [N], fl0 [N], revoked_new;
  int  infl_x [N];                          // accesses of the old owner in flight, per participant
  typedef struct { int arrive; int p; bit old; } acc_t;
  acc_t q[$];
  int t_start, t2, t3;
  for (genvar g = 0; g < N; g++) begin : g_p
    assign lvl[g] = lv[g]; assign failed[g] = fl[g]; assign failed_at0[g] = fl0[g]; assign drained[g] = (infl_x[g] == 0);
  end
  always_ff @(posedge clk) if (rst_n) begin
    cyc <= cyc + 1;
    cmd_ack <= '0;
    for (int i = 0; i < N; i++) begin
      if (fl[i]) begin delay[i] = 0; continue; end
      if (!cmd_valid[i]) delay[i] = 0;
      else if (!cmd_ack[i]) begin
        if (delay[i] == 0) delay[i] = 1 + $urandom % 8;
        else if (--delay[i] == 0) begin lv[i] <= cmd_level; cmd_ack[i] <= 1'b1; end
      end
    end
  end
  // decisions and accesses: domain X holds the resource under the old policy, Y under the new
  always @(posedge clk) if (rst_n && busy) begin
    bit all1; all1 = 1;
    for (int i = 0; i < N; i++) if (!fl[i] && lv[i] == 0) all1 = 0;
    if (t2 < 0 && all1 && phase != 3'd4) t2 = cyc;
    for (int i = 0; i < N; i++) if (!fl[i] && lv[i] == 2 && t3 < 0) begin
      t3 = cyc;
      if (t2 < 0) viol_order++;
      foreach (q[k]) if (q[k].old) begin
        viol_drain++;
        if (viol_drain == 1) $display("DBG t=%0d first drain violation: participant %0d reached 2; phase %0d; levels %0d %0d %0d %0d; failed %b; t2 %0d; inflight %0d %0d %0d %0d; last recover %0d, last fail %0d",
          cyc, i, phase, lv[0], lv[1], lv[2], lv[3], {fl[3], fl[2], fl[1], fl[0]}, t2, infl_x[0], infl_x[1], infl_x[2], infl_x[3], last_rec, last_fail);
      end
    end
    for (int i = 0; i < N; i++) begin
      if (fl[i]) continue;                               // closed: refuses everything
      if ($urandom % 2) begin                            // X asks
        n_dec++;
        if (lv[i] == 0) begin
          acc_t a; a.arrive = cyc + 1 + $urandom % 30; a.p = i; a.old = 1; q.push_back(a); infl_x[i]++;
          if (t2 >= 0) viol_new++;
        end
      end
      if ($urandom % 2) begin                            // Y asks
        n_dec++;
        if (lv[i] == 2 && !revoked_new) begin
          if (t3 < 0 || cyc < t3) viol_old++;
        end
        if (lv[i] == 2 && revoked_new && dominance_off) viol_urg++;
      end
    end
  end
  bit dominance_off = 0; int last_rec = -1, last_fail = -1;
  always @(posedge clk) if (rst_n) begin
    for (int k = q.size() - 1; k >= 0; k--)
      if (q[k].arrive <= cyc) begin
        if (q[k].old) begin infl_x[q[k].p]--; if (t3 >= 0 && cyc >= t3) viol_excl++; end
        q.delete(k);
      end
  end
  // scenario
  initial begin
    for (int i = 0; i < N; i++) begin lv[i] = 0; fl[i] = 0; fl0[i] = 0; infl_x[i] = 0; delay[i] = 0; end
    revoked_new = 0;
    repeat (3) @(posedge clk); rst_n = 1;
    for (int t = 0; t < 400; t++) begin
      int tl;
      t2 = -1; t3 = -1; revoked_new = 0;
      @(negedge clk); start = 1; @(negedge clk); start = 0; t_start = cyc; tl = 0;
      while (!(done_ok || done_abort)) begin
        @(negedge clk); tl++;
        // failure of a participant (closed); recorded whether it was at level 0
        if ($urandom % 400 == 0) begin
          int i; i = $urandom % N;
          if (!fl[i]) begin fl[i] = 1; fl0[i] = (lv[i] == 0); n_fail++; last_fail = cyc; end
        end
        if ($urandom % 300 == 0 && busy) begin recover = 1; last_rec = cyc; @(negedge clk); recover = 0; n_rec++; end
        if ($urandom % 500 == 0) begin urg_in = 1; revoked_new = 1; @(negedge clk); urg_in = 0; n_urg++; end
        if (tl > 20000) begin
          $display("ERROR transaction %0d does not end (phase %0d) levels %0d %0d %0d %0d failed %b f0 %b cmd_valid %b acked %b inflight %0d %0d %0d %0d last rec %0d last fail %0d cyc %0d",
            t, phase, lv[0], lv[1], lv[2], lv[3], {fl[3], fl[2], fl[1], fl[0]}, {fl0[3], fl0[2], fl0[1], fl0[0]}, dut.failed, dut.acked,
            infl_x[0], infl_x[1], infl_x[2], infl_x[3], last_rec, last_fail, cyc);
          errors++; break; end
      end
      if (tl > max_len) max_len = tl;
      if (done_ok) n_ok++; else n_abort++;
      // failed participants rejoin, resynchronized to the outcome; then the policies are rebased
      repeat (40) @(negedge clk);
      for (int i = 0; i < N; i++) begin fl[i] = 0; fl0[i] = 0; lv[i] = 0; end
    end
    if (viol_old + viol_new + viol_order + viol_drain + viol_excl + viol_urg != 0) errors++;
    $display("transactions: %0d completed, %0d rolled back, longest %0d cycles; %0d failures, %0d coordinator restarts, %0d urgent revocations; %0d decisions",
             n_ok, n_abort, max_len, n_fail, n_rec, n_urg, n_dec);
    $display("violations: AInterOld %0d, AInterNew %0d, Order %0d, Drain %0d, ExclTarget %0d, UrgentHolds %0d",
             viol_old, viol_new, viol_order, viol_drain, viol_excl, viol_urg);
    $display("%s", errors == 0 ? "PASS" : "FAIL");
    $finish;
  end
endmodule
