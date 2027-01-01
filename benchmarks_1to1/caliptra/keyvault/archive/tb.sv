module tb;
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
task automatic verify(input bit ok);
#1;
$display("ok_expected=%b client0=%h err=%b client1=%h err=%b lock=%b",ok,ro[0].read_data,ro[0].error,ro[1].read_data,ro[1].error,dut.lock_use_q[3]);
if(ro[0].error!== !ok || ro[0].read_data!==(ok?32'hA55A1234:0) || ro[1].error!==1'b1 || ro[1].read_data!==0) $fatal(1,"read response");
endtask
initial begin
rd='0;wt='0;
repeat(3) @(negedge clk);pw=1;repeat(2) @(negedge clk);rst=1;repeat(4) @(negedge clk);
wt[0].write_en=1;wt[0].write_entry=3;wt[0].write_data=32'hA55A1234;wt[0].write_dest_valid=1;
@(negedge clk);wt='0;rd[0].read_entry=3;rd[1].read_entry=3;
repeat(2) @(negedge clk);verify(1);
for(int j=1;j<KV_NUM_READ;j++) begin
rd[j].read_entry=3;#1;
if(ro[j].error!==1 || ro[j].read_data!==0) $fatal(1,"destination %d",j);
end
$display("unauthorized clients checked=%0d",KV_NUM_READ-1);
fw=1;verify(0);fw=0;verify(1);
@(negedge clk);wr=1;@(negedge clk);wr=0;wd=2;
repeat(5) @(negedge clk);wd=0;verify(0);
if(dut.lock_use_q[3]!==1) $fatal(1,"lock");
wt[0].write_entry=3;wt[0].write_en=1;#1;
if(wo[0].error!==1) $fatal(1,"write");
@(negedge clk);wt='0;verify(0);
$display("PASS destination, update window, use lock, locked write");$finish;
end
endmodule