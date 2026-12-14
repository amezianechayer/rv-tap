// Concurrent profile with physically disjoint masks. Cold reset requires a platform purge.
// Failure recovery retains the journal, changes the ticket and replays the safe phase.
module tap_guard #(parameter int R=3,E=3,N=2)(
 input logic clk,rst_n,input logic [1:0] request,
 input logic [1:0][R-1:0] footprint,input logic [R-1:0] urgent,
 input logic [1:0][N-1:0] failed,ack,drained,
 input logic [1:0][N-1:0][E-1:0] ack_epoch,drain_epoch,
 input logic [1:0][N-1:0][1:0] readback,
 input logic [1:0] recover,
 output logic [1:0] accepted,busy,done,blocked,exhausted,
 output logic [1:0][N-1:0] command,
 output logic [1:0][E-1:0] epoch,
 output logic [1:0][R-1:0] held,
 output logic [1:0][1:0] phase,
 output logic [R-1:0] deny);
 localparam logic [1:0] IDLE=0,REMOVE=1,DRAIN=2,GRANT=3;
 logic [R-1:0] veto;
 logic prefer;
 logic [1:0] paused,replaying;
 logic [1:0][N-1:0] pending,match_ack,empty_now;
 always_comb begin
  deny=rst_n ? veto|urgent : '1;
  for(int i=0;i<2;i++)begin
   busy[i]=phase[i]!=IDLE;
   exhausted[i]=&epoch[i];
   blocked[i]=busy[i] && (paused[i] || |failed[i]);
   if(blocked[i] || replaying[i])deny|=held[i];
   command[i]=!rst_n || blocked[i] || phase[i]==DRAIN ? '0 : pending[i];
   for(int j=0;j<N;j++)begin
    match_ack[i][j]=command[i][j] && ack[i][j] && ack_epoch[i][j]==epoch[i] &&
          readback[i][j]==(phase[i]==REMOVE ? 1 : 2);
    empty_now[i][j]=drained[i][j] && drain_epoch[i][j]==epoch[i];
   end
  end
  for(int i=0;i<2;i++)accepted[i]=rst_n && request[i] && |footprint[i] && !(|failed[i]) &&
     !busy[i] && !exhausted[i] && !(busy[1-i] && |(held[1-i]&footprint[i]));
  if(&accepted && |(footprint[0]&footprint[1]))accepted=prefer ? 2 : 1;
 end
 always_ff @(posedge clk)begin
  if(!rst_n)begin veto<=0;phase<=0;pending<=0;done<=0;epoch<=0;held<=0;prefer<=0;paused<=0;replaying<=0;end
  else begin
   veto<=veto|urgent;done<=0;
   if(accepted==1)prefer<=1;else if(accepted==2)prefer<=0;
   for(int i=0;i<2;i++)begin
    if(accepted[i])begin
     held[i]<=footprint[i];epoch[i]<=epoch[i]+1'b1;phase[i]<=REMOVE;pending[i]<='1;
    end else if(busy[i])begin
     if(|failed[i])begin paused[i]<=1;replaying[i]<=1;end
     else if(paused[i])begin
      if(recover[i] && !exhausted[i])begin
       epoch[i]<=epoch[i]+1'b1;paused[i]<=0;pending[i]<='1;
       phase[i]<=phase[i]==GRANT ? GRANT : REMOVE;
      end
     end else if(phase[i]==DRAIN)begin
      if(&empty_now[i])begin phase[i]<=GRANT;pending[i]<='1;end
     end else begin
      pending[i]<=pending[i]&~match_ack[i];
      if(!( |(pending[i]&~match_ack[i])))begin
       if(phase[i]==REMOVE)phase[i]<=DRAIN;
       else begin done[i]<=1;replaying[i]<=0;phase[i]<=IDLE;end
      end
     end
    end
   end
  end
 end
`ifdef FORMAL
 logic past;
 always_ff @(posedge clk)begin
  past<=1;
  if(!past)assume(!rst_n);
  if(past && rst_n)begin
   assert(!(&busy) || !(|(held[0]&held[1])));
   assert((deny&urgent)==urgent);
   for(int i=0;i<2;i++)begin
    if(busy[i])assert(|held[i] && |epoch[i]);
    if(paused[i])assert(busy[i]);
    if(!busy[i])assert(pending[i]==0);
    if($past(rst_n))begin
     if(phase[i]==GRANT && $past(phase[i])!=GRANT)
       assert($past(phase[i]==DRAIN && !blocked[i] && (&empty_now[i])));
     if(done[i])assert($past(phase[i]==GRANT && !blocked[i] && (pending[i]&~match_ack[i])==0));
     if($past(blocked[i]))assert(!done[i] && busy[i]);
     if($past(busy[i]))assert(held[i]==$past(held[i]));
     assert(epoch[i]>=$past(epoch[i]));
     if($past(phase[i]==REMOVE) && phase[i]==DRAIN)assert($past((pending[i]&~match_ack[i])==0 && !blocked[i]));
    end
   end
  end
 end
`endif
endmodule
