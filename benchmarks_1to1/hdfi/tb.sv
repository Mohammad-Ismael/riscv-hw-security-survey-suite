module tb;
  integer failed=0;
  logic clk=0, reset=1, issue=0, resp=0, tag=0;
  logic [31:0] insn=32'h13;
  logic [5:0] cmd;
  logic [7:0] rd;
  logic [3:0] typ;
  always #5 clk=~clk;
  Rocket dut(
    `include "../build/ports.svh"
  );
  task automatic check_load(input bit expected_tag, input bit returned_tag);
    integer traps, writes, alarms;
    begin
      traps=0; writes=0; alarms=0;
      reset=1; repeat(6) @(negedge clk); reset=0;
      repeat(3) @(negedge clk);
      insn=expected_tag ? 32'h10d7 : 32'h00d7;
      issue=1;
      @(negedge clk); issue=0; insn=32'h13;
      if (dut.io_dmem_req_valid!==1 || dut.io_dmem_req_bits_cmd!==6'h14)
        $fatal(1,"LDCHK not accepted");
      cmd=dut.io_dmem_req_bits_cmd; rd=dut.io_dmem_req_bits_tag; typ=dut.io_dmem_req_bits_typ;
      repeat(2) @(negedge clk);
      tag=returned_tag; resp=1;
      for(integer i=0;i<7;i++) begin
        #1;
        if(i==0 && (dut.wb_reg_inst[12]!==expected_tag || dut.dmem_resp_dfi_valid!==1)) $fatal(1,"response alignment");
        if($isunknown({dut.wb_xcpt,dut.rf_wen,dut.mem_dfi_xcpt_interrupt})) $fatal(1,"unknown control");
        if(dut.wb_xcpt===1) traps++;
        if(dut.rf_wen===1 && dut.rf_waddr===5'd1 && dut.rf_wdata===64'h5a) writes++;
        if(dut.mem_dfi_xcpt_interrupt===1) alarms++;
        @(negedge clk); resp=0;
      end
      // Rocket indexes its register array with the complemented destination.
      if(writes==1 && dut.T837[30]!==64'h5a) $fatal(1,"x1 write did not commit");
      $display("LDCHK%0d tag=%0d alarms=%0d traps=%0d writes=%0d",expected_tag,tag,alarms,traps,writes);
      if(alarms!=(expected_tag!=returned_tag)) $fatal(1,"DFI detection");
      if(expected_tag==returned_tag && (traps!=0 || writes!=1)) $fatal(1,"matching load");
      if(expected_tag!=returned_tag && (traps==0 || writes!=0)) begin failed++; $display("ENFORCEMENT FAIL"); end
    end
  endtask
  initial begin
    check_load(0,0); check_load(1,1); check_load(0,1); check_load(1,0);
    $display("DETECTION PASS 4/4"); if(failed) $fatal(1,"Mismatch enforcement failed %0d/2",failed); $finish;
  end
endmodule
