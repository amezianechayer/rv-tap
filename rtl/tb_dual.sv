module tb_dual;
 logic clk=0;always #5 clk=!clk;
 logic rst_n;logic [1:0]request,accepted,exhausted,busy,done;
 logic [1:0][3:0]footprint,held;
 logic [1:0][1:0]epoch,command,level,ack,drained;
 logic [1:0][1:0][1:0]readback,ack_epoch;
 rvtap_dual #(.E(2)) dut(.*);
 task tick;@(posedge clk);#1;endtask
 task respond(input bit stale);
   for(int i=0;i<2;i++)for(int j=0;j<2;j++) begin
     ack[i][j]=command[i][j];readback[i][j]=level[i];ack_epoch[i][j]=epoch[i]-stale;
   end
   tick();
 endtask
 task finish_lanes;repeat(12)respond(0);if(busy!=0)$fatal;endtask
 initial begin
   // Persistent silence is not a timeout grant. A disjoint lane completes.
   rst_n=0;request=3;footprint[0]=3;footprint[1]=4;tick();if(accepted)$fatal;
   rst_n=1;tick();request=0;drained='1;
   repeat(512) begin
     ack[0]=1;ack[1]=3;
     for(int i=0;i<2;i++)for(int j=0;j<2;j++) begin
       readback[i][j]=level[i];ack_epoch[i][j]=epoch[i];
     end
     tick();if(!busy[0] || done[0] || level[0]!=1)$fatal;
   end
   if(busy[1])$fatal;
   request=2;footprint[1]=2;tick();if(accepted || busy[1])$fatal;
   request=0;ack=0;drained=0;
   rst_n=0;tick();rst_n=1;footprint[0]=1;footprint[1]=2;request=3;#1;
   if(accepted!=3)$fatal;tick();request=0;#1;if(busy!=3)$fatal;
   repeat(4)respond(1);if(command!='1 || level[0]!=1 || level[1]!=1)$fatal;
   repeat(4)respond(0);if(busy!=3)$fatal;
   drained='1;finish_lanes();
   footprint[1]=1;request=3;#1;if(accepted!=1)$fatal;tick();request=2;
   repeat(2)begin if(accepted!=0)$fatal;respond(0);end
   while(busy[0])respond(0);#1;if(accepted!=2)$fatal;tick();request=0;finish_lanes();
   footprint[1]=2;request=3;#1;if(accepted!=3)$fatal;tick();request=0;finish_lanes();
   request=3;#1;if(exhausted!=3 || accepted!=0)$fatal;
   $display("PASS dual disjoint progress, overlapping locks, pending waiter, stale epoch, drain gate, exhaustion");$finish;
 end
endmodule
