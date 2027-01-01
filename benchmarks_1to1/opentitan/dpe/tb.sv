module tb;
import keymgr_dpe_pkg::*;
import prim_mubi_pkg::*;
logic clk=0,rst=0,init=0,wipe=0,dv=0,prng,se,fe;
always #5 clk=~clk;
keymgr_dpe_sideload_clr_e clr;
keymgr_dpe_key_dest_e dest;
mubi4_t sel;
internal_key_t ki;
hw_key_req_t aes,km;
wide_hw_key_req_t hm,ot;
logic [Shares-1:0][RandWidth-1:0] entropy;
logic [Shares-1:0][kmac_pkg::AppDigestW-1:0] data;
keymgr_dpe_sideload_key_ctrl dut(.clk_i(clk),.rst_ni(rst),.init_i(init),.clr_key_i(clr),.wipe_key_i(wipe),.entropy_i(entropy),.dest_sel_i(dest),.hw_key_sel_i(sel),.otbn_as_kdf_engine_i(MuBi4False),.data_en_i(1'b1),.data_valid_i(dv),.key_i(ki),.data_i(data),.prng_en_o(prng),.aes_key_o(aes),.kmac_key_o(km),.hmac_key_o(hm),.otbn_key_o(ot),.sideload_sel_err_o(se),.fsm_err_o(fe));
task automatic tick; @(negedge clk);endtask
task automatic send(input keymgr_dpe_key_dest_e dst,input mubi4_t enable);
dest=dst;sel=enable;ki.valid=1;dv=1;tick();ki.valid=0;dv=0;sel=MuBi4False;#1;
endtask
int n;
task automatic verify(input logic [3:0] valid);
#1; n++;
$display("case=%0d valid=%b expected=%b",n,{ot.valid,hm.valid,km.valid,aes.valid},valid);
if({ot.valid,hm.valid,km.valid,aes.valid}!==valid || {se,fe}!==0) $fatal(1,"routing");
endtask
initial begin
clr=SideLoadClrIdle;sel=MuBi4False;dest=Aes;ki='0;entropy='0;entropy[0]='1;
data[0]=512'h1234;data[1]=512'h5678;
repeat(3) tick();rst=1;init=1;tick();init=0;verify(0);
send(Aes,MuBi4False);verify(0);
send(Aes,MuBi4True);verify(1);
if(aes.key[0]!==256'h1234 || aes.key[1]!==256'h5678) $fatal(1,"AES payload");
data[0]=512'h9abc;data[1]=512'hdef0;
send(Hmac,MuBi4True);verify(5);
if(hm.key!==data || aes.key[0]!==256'h1234) $fatal(1,"HMAC routing");
clr=SideLoadClrAes;tick();clr=SideLoadClrIdle;verify(4);
if(aes.key[0]!=='1 || aes.key[1]!=='0 || hm.key!==data) $fatal(1,"clear");
send(Aes,MuBi4True);verify(5);
wipe=1;tick();verify(0);
if(hm.key[0]!=='1 || hm.key[1]!=='0 || aes.key[0]!=='1 || aes.key[1]!=='0) $fatal(1,"wipe");
wipe=0;tick();send(Aes,MuBi4True);verify(0);
rst=0;tick();rst=1;init=1;tick();init=0;send(Aes,MuBi4True);verify(1);
$display("PASS DPE routing, selective clear, wipe, valid lockout, restart");$finish;
end
`ifdef INC_ASSERT
`ASSERT_PRIM_FSM_ERROR_TRIGGER_ERR(SideloadCtrlFsmCheck_A,dut.u_state_regs,fe,0,2,clk,!rst)
`endif
endmodule
