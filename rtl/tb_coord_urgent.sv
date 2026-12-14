`timescale 1ns/1ps
module tb_coord_urgent;
  localparam int N=3, PAIRS=4;
  logic clk=0,rst_n=0,start=0,recover=0,busy,done_ok,done_abort;
  logic [2:0] phase;
  logic [N-1:0] cmd_valid,cmd_ack='0,drained='0,failed='0,failed_at0='0;
  logic [1:0] cmd_level;
  logic [N-1:0][1:0] lvl='0;
  logic [PAIRS-1:0] urgent_add='0,urgent_required,urgent_committed;
  logic [N-1:0][PAIRS-1:0] urgent_effective='0;
  logic urgent_all_committed;
  int checks=0;
  always #5 clk=~clk;
  rvtap_coord_urgent #(.N(N),.PAIRS(PAIRS)) dut(.*);
  task automatic observe(input int want,input int committed,input bit all);
    #1;
    checks++;
    if (urgent_required!==PAIRS'(want) || urgent_committed!==PAIRS'(committed) ||
        urgent_all_committed!==all) $fatal(1,"urgent observation %0d",checks);
  endtask
  initial begin
    repeat(2) @(negedge clk); rst_n=1;
    observe(0,0,0);
    start=1; urgent_add=1;
    observe(1,0,0);
    @(negedge clk); start=0; urgent_add=0;
    if (!busy) $fatal(1,"normal transaction did not start");
    urgent_effective[0]=1; urgent_effective[1]=1; failed[2]=1;
    observe(1,0,0);
    urgent_add=6; urgent_effective[2]=1; recover=1;
    observe(7,1,0);
    @(negedge clk); recover=0; urgent_add=0;
    urgent_effective[0]=7; urgent_effective[1]=3; failed[2]=0;
    observe(7,1,0);
    urgent_effective[2]=7; observe(7,3,0);
    urgent_effective[1]=7; observe(7,7,1);
    urgent_effective[0]=0; observe(7,0,0);
    urgent_effective[0]=7; urgent_add=1; observe(7,7,1);
    $display("PASS %0d mask checks during start/failure/recovery",checks);
    $finish;
  end
endmodule
