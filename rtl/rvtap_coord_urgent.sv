// Sticky emergency removals for a fixed dictionary of domain/resource/operation
// tuples. Participants return the mask they are currently enforcing at grant.
// No mask bit is recycled while the system is live.
module rvtap_coord_urgent #(parameter int N=4, PAIRS=8) (
  input logic clk, rst_n, start, recover,
  output logic busy, done_ok, done_abort,
  output logic [2:0] phase,
  output logic [N-1:0] cmd_valid,
  output logic [1:0] cmd_level,
  input logic [N-1:0] cmd_ack,
  input logic [N-1:0][1:0] lvl,
  input logic [N-1:0] drained, failed, failed_at0,
  input logic [PAIRS-1:0] urgent_add,
  input logic [N-1:0][PAIRS-1:0] urgent_effective,
  output logic [PAIRS-1:0] urgent_required, urgent_committed,
  output logic urgent_all_committed
);
  logic [PAIRS-1:0] stored;
  logic unused_wakeup;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) stored <= '0;
    else stored <= stored | urgent_add;
  end
  assign urgent_required = stored | urgent_add;
  always_comb begin
    urgent_committed = urgent_required;
    for (int p=0; p<N; p++) urgent_committed &= urgent_effective[p];
  end
  assign urgent_all_committed = (|urgent_required) && urgent_required == urgent_committed;
  rvtap_coord #(.N(N)) coordinator (
    .clk,.rst_n,.start,.recover,.busy,.done_ok,.done_abort,.phase,.cmd_valid,
    .cmd_level,.cmd_ack,.lvl,.drained,.failed,.failed_at0,
    .urg_in(|urgent_add),.urg_out(unused_wakeup)
  );
endmodule
