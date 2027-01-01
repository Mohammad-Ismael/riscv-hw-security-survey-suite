module tb;
timeunit 1ns;
timeprecision 1ps;
int allowed, denied;
import kv_defines_pkg::*;
import caliptra_prim_mubi_pkg::*;
logic clk=0, rst=0, pw=0,wr=0,fw=0;
always #5 clk=~clk;
logic [31:0] wd=0;
kv_read_t [KV_NUM_READ-1:0] rd;
kv_write_t [KV_NUM_WRITE-1:0] wt;
kv_rd_resp_t [KV_NUM_READ-1:0] ro;
kv_wr_resp_t [KV_NUM_WRITE-1:0] wo;
logic ready,err;
kv dut(.clk(clk),.rst_b(rst),.core_only_rst_b(rst),.cptra_pwrgood(pw),.fw_update_rst_window(fw),
.cptra_in_debug_scan_mode(1'b0),.debugUnlock_or_scan_mode_switch(1'b0),.cold_boot(1'b0),
.boot_flow_fmc(MuBi4False),.boot_flow_rt(MuBi4False),.boot_flow_error(MuBi4False),
.stable_owner_key_en(1'b0),.ocp_lock_mode_en(1'b0),
.haddr_i(KV_ADDR_W'(12)),.hwdata_i(wd),.hsel_i(wr),.hwrite_i(wr),.hready_i(1'b1),.htrans_i({wr,1'b0}),.hsize_i(3'd2),
.hreadyout_o(ready),.hresp_o(err),.kv_read(rd),.kv_write(wt),.kv_rd_resp(ro),.kv_wr_resp(wo),.hrdata_o(),.kv_monitor_alert(),.pcr_ecc_signing_key(),.pcr_mldsa_signing_key());
initial #100000 $fatal(1,"timeout");
task automatic control(input logic [31:0] value);
  @(negedge clk); wr=1;
  @(negedge clk); wr=0; wd=value;
  @(negedge clk);
  if(ready!==1 || err!==0) $fatal(1,"control response");
  repeat(5) @(negedge clk); wd=0;
endtask

task automatic fill(input int client);
  for(int i=0;i<KV_NUM_DWORDS;i++) begin
    @(negedge clk);
    wt[0].write_entry=3;
    wt[0].write_offset=KV_ENTRY_SIZE_W'(i);
    wt[0].write_dest_valid=KV_NUM_READ'(1)<<client;
    wt[0].write_en=1;
    wt[0].write_data=32'ha55a1234+i;
    #1;
    if(wo[0].error!==0) $fatal(1,"write %d",i);
  end
  @(negedge clk); wt='0;
endtask

// A denied response alone cannot establish erasure.
task automatic check_slot(input int permitted, input bit cleared);
  for(int i=0;i<KV_NUM_DWORDS;i++) begin
    for(int j=0;j<KV_NUM_READ;j++) begin
      rd[j].read_entry=3;
      rd[j].read_offset=KV_ENTRY_SIZE_W'(i);
    end
    #1;
    if(dut.kv_reg_hwif_out.KEY_ENTRY[3][i].data.value !==
       (cleared ? 0 : 32'ha55a1234+i)) $fatal(1,"storage %d",i);
    for(int j=0;j<KV_NUM_READ;j++) begin
      if(ro[j].error!==(j!=permitted) ||
         ro[j].read_data!==(j==permitted ? 32'ha55a1234+i : 0))
        $fatal(1,"permission client=%d word=%d allowed=%d",j,i,permitted);
      if (ro[j].error) denied++;
      else allowed++;
    end
  end
endtask

initial begin
  rd='0; wt='0;
  repeat(3) @(negedge clk); pw=1;
  repeat(2) @(negedge clk); rst=1;
  repeat(4) @(negedge clk);
  for(int c=0;c<KV_NUM_READ;c++) begin
    fill(c);
    check_slot(c,0);
  end
  if (allowed!=144 || denied!=1152 || KV_DEST_IDX_RSVD0!=7)
    $fatal(1,"Unexpected permission sweep or reserved index");
  $display("PASS slot 3: %0d one-hot masks x %0d read indices x %0d words",
           KV_NUM_READ,KV_NUM_READ,KV_NUM_DWORDS);
  $display("PASS sweep: allowed=%0d denied=%0d reserved_index=%0d",allowed,denied,KV_DEST_IDX_RSVD0);
  control(4);
  check_slot(-1,1);
  if(dut.kv_reg_hwif_out.KEY_CTRL[3].dest_valid.value!=='0)
    $fatal(1,"destinations retained");
  $display("PASS unlocked clear: storage, destination mask and denied reads");
  fill(0);
  check_slot(0,0);
  fw=1; check_slot(-1,0);
  fw=0; check_slot(0,0);
  control(2);
  if(dut.lock_use_q[3]!==1) $fatal(1,"use lock");
  check_slot(-1,0);
  @(negedge clk);
  wt[0].write_entry=3; wt[0].write_en=1; wt[0].write_dest_valid=2;
  #1;
  if(wo[0].error!==1) $fatal(1,"locked write");
  @(negedge clk); wt='0;
  check_slot(-1,0);
  control(4);
  check_slot(-1,0);
  if(dut.kv_reg_hwif_out.KEY_CTRL[3].dest_valid.value!==1)
    $fatal(1,"locked permissions changed");
  $display("PASS refill, firmware window, use lock, blocked write and blocked clear");
  $finish;
end
endmodule
