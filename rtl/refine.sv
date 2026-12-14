// Abstract transaction ledger. No assumptions on participants or schedules.
// Separate accepted footprints, withdrawal receipts, barrier and grant receipts.
module refine(input clk,rst_n,input [1:0]request,input [1:0][2:0]footprint,
 input [1:0][1:0] ack,drained,input [1:0][1:0][1:0] readback,ack_epoch,
 output logic witness);
 logic [1:0] accepted,exhausted,busy,done;
 logic [1:0][2:0] held;
 logic [1:0][1:0] epoch,level,command;
 rvtap_dual #(.R(3),.E(2)) dut(.*);
 logic past;
 always_ff @(posedge clk) begin
   past<=1;
   if(!past) assume(!rst_n);
   if(rst_n) begin
     if(&busy) assert(!(held[0]&held[1]));
     if(&accepted) assert(!(footprint[0]&footprint[1]));
   end
 end
 assign witness= &done;
 for(genvar i=0;i<2;i++) begin
   logic [2:0] lockset;
   logic [1:0] ticket,removed,installed;
   logic barrier,live;
   always_ff @(posedge clk) begin
     if(!rst_n) begin
       ticket<=0;live<=0;removed<=0;installed<=0;barrier<=0;
     end else begin
       assert(ticket==epoch[i]);
       assert(live==(busy[i] || done[i]));
       if(live) assert(held[i]==lockset && |lockset);
       if(done[i]) begin assert(&installed && barrier);live<=0;end
       if(accepted[i]) begin
         assert(!busy[i] && !(&ticket));
         if(busy[1-i]) assert(!(footprint[i]&held[1-i]));
         lockset<=footprint[i];ticket<=ticket+1'b1;live<=1;
         barrier<=0;removed<=0;installed<=0;
       end else if(busy[i]) begin
         if(&removed && &drained[i]) barrier<=1;
         if(level[i]==2) assert(barrier && &removed);
         for(int j=0;j<2;j++) if(command[i][j] && ack[i][j] &&
             ack_epoch[i][j]==ticket && readback[i][j]==level[i]) begin
           if(level[i]==1) removed[j]<=1;
           if(level[i]==2) installed[j]<=1;
         end
       end
     end
   end
 end
endmodule
