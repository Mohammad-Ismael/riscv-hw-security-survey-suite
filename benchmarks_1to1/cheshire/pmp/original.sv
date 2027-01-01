module tb;
function automatic config_pkg::cva6_cfg_t select_cfg(int n);
 config_pkg::cva6_cfg_t v;
 v=build_config_pkg::build_config(cva6_config_pkg::cva6_cfg);
 v.NrPMPEntries=n;return v;
endfunction
localparam config_pkg::cva6_cfg_t CFG=select_cfg(8);
logic [CFG.PLEN-1:0] addr;
logic [7:0][CFG.PLEN-3:0] bounds;
riscv::pmpcfg_t [7:0] conf;
riscv::priv_lvl_t priv;
riscv::pmp_access_t op;
logic allow,base;
pmp #(.CVA6Cfg(CFG)) dut(addr,op,priv,bounds,conf,allow);
pmp #(.CVA6Cfg(select_cfg(0))) ref0(addr,op,priv,'0,'0,base);
int total,passed,blocked;
task automatic probe(input int ad,input int kind,input int mode,input bit expected);
addr=ad;op=riscv::pmp_access_t'(kind);priv=riscv::priv_lvl_t'(mode);#1;
if(allow!==expected || base!==1) $fatal(1,"addr=%h kind=%d priv=%d expected=%b got=%b base=%b",addr,kind,mode,expected,allow,base);
total++;if(expected)passed++;else blocked++;
endtask
initial begin
conf='0;bounds='0;
bounds[0]='h400; bounds[1]='h800;
conf[1].addr_mode=riscv::TOR; conf[1].access_type=3'b001;
for(int mode=0;mode<2;mode++)begin
probe('hffc,1,mode,0);probe('h1000,1,mode,1);probe('h1ffc,1,mode,1);
probe('h2000,1,mode,0);probe('h1800,2,mode,0);probe('h1800,4,mode,0);
end
probe('h1800,2,3,1);conf[1].locked=1;
probe('h1800,2,3,0);probe('h1800,1,3,1);probe('h2000,2,3,1);
$display("PASS PMP cases=%0d allowed=%0d denied=%0d baseline_all_allowed PLEN=%0d",total,passed,blocked,CFG.PLEN);$finish;
end
endmodule
