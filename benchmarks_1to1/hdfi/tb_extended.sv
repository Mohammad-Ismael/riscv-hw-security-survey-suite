module tb;
  integer failed=0, controls=0, denied=0, committed=0, exceptions=0;
  logic [63:0] payload;
  logic clk=0, reset=1, issue=0, resp=0, tag=0;
  logic [31:0] insn=32'h13;
  logic [5:0] cmd;
  logic [7:0] rd;
  logic [3:0] typ;
  always #5 clk=~clk;
  Rocket dut(
    `include "extended_ports.svh"
  );
  initial #1000000 $fatal(1,"timeout");

  task automatic load_word(input logic [4:0] dest, input bit expected_tag,
                           input bit returned_tag, input logic [63:0] value);
    integer traps, writes, alarms;
    logic [63:0] prior;
    bit mismatch;
    mismatch=expected_tag!=returned_tag;
    traps=0; writes=0; alarms=0;
    prior=dut.T837[31-int'(dest)];
    if(mismatch && prior!==~value) $fatal(1,"preload");
    payload=value;
    insn={19'b0,expected_tag,dest,7'h57};
    issue=1;
    @(negedge clk); issue=0; insn=32'h13;
    if(dut.io_dmem_req_valid!==1 || dut.io_dmem_req_bits_cmd!==6'h14)
      $fatal(1,"LDCHK request");
    cmd=dut.io_dmem_req_bits_cmd; rd=dut.io_dmem_req_bits_tag; typ=dut.io_dmem_req_bits_typ;
    repeat(2) @(negedge clk);
    tag=returned_tag; resp=1;
    for(int i=0;i<7;i++) begin
      #1;
      if(i==0 && (dut.wb_reg_inst[12]!==expected_tag ||
         dut.wb_reg_inst[11:7]!==dest || dut.dmem_resp_dfi_valid!==1))
        $fatal(1,"response alignment");
      if(dut.wb_xcpt) traps++;
      if(dut.mem_dfi_xcpt_interrupt) alarms++;
      if(dut.rf_wen && dut.rf_waddr!=0) begin
        if(dut.rf_waddr!==dest || dut.rf_wdata!==value) $fatal(1,"unexpected write");
        writes++;
      end
      @(negedge clk); resp=0;
    end
    if(alarms!=int'(mismatch) || writes>1) $fatal(1,"alarm or write count");
    if(dut.T837[31-int'(dest)]!==(writes!=0 ? value : prior)) $fatal(1,"register storage");
    if(!mismatch) begin
      if(traps!=0 || writes!=1) $fatal(1,"matching control");
      controls++;
    end else begin
      denied++;
      committed+=writes;
      exceptions+=int'(traps!=0);
      if(traps==0 || writes!=0) failed++;
    end
    $display("x%0d LDCHK%0d tag=%b value=%016h alarms=%0d traps=%0d writes=%0d",
             dest,expected_tag,returned_tag,value,alarms,traps,writes);
  endtask

  initial begin
    for(int x=1;x<=31;x++) for(int t=0;t<2;t++) for(int k=0;k<3;k++) begin
      logic [63:0] v;
      case(k)
        0: v='0;
        1: v='1;
        default: v=64'h8123456789abcdef ^ (64'(x)<<32) ^ 64'(t);
      endcase
      reset=1; repeat(6) @(negedge clk); reset=0;
      repeat(3) @(negedge clk);
      load_word(x[4:0],t[0],t[0],~v);
      load_word(x[4:0],t[0],!t[0],v);
    end
    $display("controls=%0d mismatches=%0d trapped=%0d committed=%0d enforcement_failures=%0d",
             controls,denied,exceptions,committed,failed);
    if(failed!=0) $fatal(1,"mismatch enforcement");
    $finish;
  end
endmodule
