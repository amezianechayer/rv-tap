module tb_guard;
 logic clk=0,rst_n;always #5 clk=!clk;
 logic [1:0] request,accepted,busy,done,blocked,exhausted,recover;
 logic [1:0][2:0] footprint,held,epoch;
 logic [2:0]urgent,deny;
 logic [1:0][1:0] failed,ack,drained,command,phase;
 logic [1:0][1:0][2:0] ack_epoch,drain_epoch;
 logic [1:0][1:0][1:0] readback;
 tap_guard dut(.*);
 logic [1:0] la,lb,ld,le;
 logic [1:0][2:0] lh,lt;
 logic [1:0][1:0] lc,ll;
 rvtap_dual #(.R(3),.E(3)) legacy(.clk,.rst_n,.request,.footprint,.accepted(la),.busy(lb),.done(ld),.exhausted(le),.held(lh),.epoch(lt),.command(lc),.level(ll),.ack,.drained,.readback,.ack_epoch);
 task tick;@(posedge clk);#1;endtask
 task respond(input int age);
   ack='1;drained='1;
   for(int i=0;i<2;i++)for(int j=0;j<2;j++)begin
     ack_epoch[i][j]=epoch[i];drain_epoch[i][j]=epoch[i]-age;readback[i][j]=phase[i]==1 ? 1:2;
   end
   tick();
 endtask
 initial begin
  request=0;recover=0;failed=0;urgent=0;ack=0;drained=0;rst_n=0;tick();rst_n=1;
  footprint[0]=1;footprint[1]=2;request=3;tick();request=0;
  respond(0);respond(0);respond(0);
  if(done!=3 || ld!=3)$fatal;
  footprint[0]=3;footprint[1]=6;request=3;#1;if(accepted!=1)$fatal;tick();request=0;
  footprint[0]=4;respond(1);respond(1);
  if(ll[0]!=2 || phase[0]!=2 || held[0]!=3)$fatal;
  $display("COUNTEREXAMPLE stale held-high drain from epoch 1: legacy level=%d guarded phase=%d",ll[0],phase[0]);
  repeat(10)respond(1);if(phase[0]!=2)$fatal;
  urgent=2;#1;if(!(deny&2))$fatal;tick();urgent=0;
  failed[0]=1;
  repeat(1024)begin respond(0);if(!busy[0] || done[0] || (deny&3)!=3)$fatal;end
  failed=0;repeat(2)respond(0);if(!blocked[0])$fatal;
  recover=1;tick();recover=0;tick();if(phase[0]!=1 || epoch[0]!=3 || (deny&3)!=3)$fatal;
  respond(0);respond(0);if(phase[0]!=3)$fatal;
  failed[0]=2;tick();failed=0;recover=1;tick();recover=0;
  if(epoch[0]!=4 || phase[0]!=3)$fatal;
  respond(0);if(!done[0] || deny!=2)$fatal;
  $display("PASS dual, overlap, stale and duplicate drain, fail-stop, recovery in drain and grant, sticky veto");
  $finish;
 end
endmodule
