// Fixed two local issue lanes, one immutable nonempty footprint per transaction.
// Participants have independent per-lane command contexts and apply commands
// only to the latched footprint. Epochs never roll over during a powered session.
module rvtap_dual #(parameter int R=4,N=2,E=8)(
 input logic clk,rst_n,input logic [1:0] request,
 input logic [1:0][R-1:0] footprint,output logic [1:0] accepted,exhausted,busy,done,
 output logic [1:0][R-1:0] held,
 output logic [1:0][E-1:0] epoch,
 output logic [1:0][N-1:0] command,
 output logic [1:0][1:0] level,
 input logic [1:0][N-1:0] ack,drained,
 input logic [1:0][N-1:0][1:0] readback,
 input logic [1:0][N-1:0][E-1:0] ack_epoch
);
 logic prefer_lane1;
 logic [1:0][2:0] lane_phase;
 logic [1:0] can_issue;
 always_comb begin
   for(int i=0;i<2;i++) begin
     exhausted[i]=&epoch[i];
     can_issue[i]=rst_n && request[i] && footprint[i]!='0 && !busy[i] && command[i]=='0 &&
       !exhausted[i] && !(busy[1-i] && |(footprint[i] & held[1-i]));
   end
   accepted=can_issue;
   if((&can_issue) && |(footprint[0]&footprint[1])) accepted=prefer_lane1?2'b10:2'b01;
 end
 always_ff @(posedge clk or negedge rst_n) begin
   if(!rst_n) begin held<='0;epoch<='0;prefer_lane1<=0;end
   else begin
     if(accepted==1) prefer_lane1<=1; else if(accepted==2) prefer_lane1<=0;
     for(int i=0;i<2;i++) if(accepted[i]) begin
       held[i]<=footprint[i];epoch[i]<=epoch[i]+1'b1;
     end
   end
 end
 for(genvar i=0;i<2;i++) begin
   logic [N-1:0] matching;
   for(genvar j=0;j<N;j++)
     assign matching[j]=command[i][j] && ack[i][j] && ack_epoch[i][j]==epoch[i];
   rvtap_coord #(.N(N)) lane(.clk,.rst_n,.start(accepted[i]),.recover(1'b0),
     .busy(busy[i]),.done_ok(done[i]),.done_abort(),.phase(lane_phase[i]),.urg_in(1'b0),.urg_out(),
     .cmd_valid(command[i]),.cmd_level(level[i]),.cmd_ack(matching),.lvl(readback[i]),
     .drained(drained[i]),.failed('0),.failed_at0('0));
 end
`ifdef ASSERTIONS
 assert property (@(posedge clk) disable iff(!rst_n) (&busy) |-> !(|(held[0]&held[1])));
`endif
endmodule
