// rvtap_coord.sv - RV-TAP v0.3: first reference RTL of a coordinator with N participants.
// One transaction at a time (intersection then drain), urgent revocations broadcast at any time,
// roll-back when a participant fails at level 0 in phase 1, and recovery of the coordinator
// from the level registers of the participants (section 6 of the specification).
// Participants are reached through level commands (0: old, 1: old & new, 2: new), each answered
// by an acknowledgement once the level is effective (caches included), a readable level, a
// "drained" signal (no access granted under old \ new still in flight) and a failure flag.
// Not synthesized, not timed: a functional reference.
module rvtap_coord #(
  parameter int N = 4
) (
  input  logic         clk,
  input  logic         rst_n,
  // transaction control
  input  logic         start,          // begin a transaction (ignored unless idle)
  input  logic         recover,        // the coordinator restarts: rebuild the phase from the levels
  output logic         busy,
  output logic         done_ok,        // one cycle: the transaction completed
  output logic         done_abort,     // one cycle: the transaction was rolled back
  output logic [2:0]   phase,          // 0 idle, 1 phase 1, 2 drain, 3 phase 2, 4 roll-back
  // urgent revocation: forwarded at once to every participant, with dominance over phase 2
  input  logic         urg_in,
  output logic         urg_out,
  // participants
  output logic [N-1:0] cmd_valid,
  output logic [1:0]   cmd_level,      // same level for every participant
  input  logic [N-1:0] cmd_ack,        // the commanded level is effective
  input  logic [N-1:0][1:0] lvl,       // readable level registers
  input  logic [N-1:0] drained,
  input  logic [N-1:0] failed,         // participant failed (declared behaviour: closed)
  input  logic [N-1:0] failed_at0      // it failed while at level 0
);
  typedef enum logic [2:0] {IDLE = 3'd0, P1 = 3'd1, DRAIN = 3'd2, P2 = 3'd3, ROLLBACK = 3'd4} st_t;
  st_t st;
  logic [N-1:0] acked, ackm, lvl_ok, failed_q, rejoin;
  assign rejoin = failed_q & ~failed;            // a participant left the failed state
  // an acknowledgement counts only if the level register shows the commanded level: a late
  // acknowledgement of an earlier command (recovery, roll-back, previous transaction) is ignored
  // MUT:ACKLVL
  assign ackm = cmd_ack & lvl_ok;
  always_comb for (int i = 0; i < N; i++) lvl_ok[i] = (lvl[i] == cmd_level);
  assign phase = st;
  assign busy = (st != IDLE);
  assign urg_out = urg_in;                       // dominance is applied by each participant
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      st <= IDLE; acked <= '0; cmd_valid <= '0; cmd_level <= 2'd0; done_ok <= 1'b0; done_abort <= 1'b0; failed_q <= '0;
    end else begin
      failed_q <= failed;
      done_ok <= 1'b0; done_abort <= 1'b0;
      cmd_valid <= cmd_valid & ~ackm;
      acked <= acked | ackm;
      if (recover) begin
        // rebuild from the levels (section 6.4): some participant at 2 -> phase 2;
        // else some at 1 -> phase 1 again; else nothing applied: idle
        // MUT:RECOVER
        if (|level_is(2'd2)) begin
          st <= P2; cmd_level <= 2'd2; cmd_valid <= ~failed; acked <= failed;
        end else if (|level_is(2'd1)) begin
          st <= P1; cmd_level <= 2'd1; cmd_valid <= ~failed; acked <= failed;
        end else if (st != IDLE) begin
          // nothing applied yet, but commands may still be pending: command level 0 everywhere
          st <= ROLLBACK; cmd_level <= 2'd0; cmd_valid <= ~failed; acked <= failed;
        end
      end else begin
        case (st)
          // levels are relative to a transaction and commands carry no transaction tag: a new
          // transaction starts only when no command to an open participant is outstanding
          // (a resynchronization in IDLE must complete first)
          IDLE: if (start && (cmd_valid & ~failed) == '0) begin st <= P1; cmd_level <= 2'd1; cmd_valid <= '1; acked <= '0; end
          P1: begin
            // MUT:ROLLBACK
            if (|(failed & failed_at0)) begin
              st <= ROLLBACK; cmd_level <= 2'd0; cmd_valid <= ~failed; acked <= failed;
            // MUT:P1WAIT
            end else if (&(acked | ackm | failed)) st <= DRAIN;
          end
          // MUT:DRAIN
          // a failed participant still has to report its accesses in flight (tracked on its port)
          DRAIN: if (&drained) begin st <= P2; cmd_level <= 2'd2; cmd_valid <= ~failed; acked <= failed; end
          // at the end, commands still addressed to failed participants are withdrawn: a participant
          // that rejoins is resynchronized from the outcome (section 6), not by a stale command
          // MUT:CLEAR
          P2: if (&(acked | ackm | failed)) begin st <= IDLE; done_ok <= 1'b1; cmd_valid <= '0; end
          ROLLBACK: if (&(acked | ackm | failed)) begin st <= IDLE; done_abort <= 1'b1; cmd_valid <= '0; end
          default: st <= IDLE;
        endcase
      end
      // resynchronization: a participant that rejoins (it stays closed until it acknowledges)
      // receives the current command again; in IDLE this is the last outcome (section 6.3)
      // MUT:REJOIN
      for (int i = 0; i < N; i++) if (rejoin[i]) begin cmd_valid[i] <= 1'b1; acked[i] <= 1'b0; end
    end
  end
  function automatic logic [N-1:0] level_is(input logic [1:0] v);
    logic [N-1:0] m;
    for (int i = 0; i < N; i++) m[i] = (lvl[i] == v) && !failed[i];
    return m;
  endfunction
endmodule
