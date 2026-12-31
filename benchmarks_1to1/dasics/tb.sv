module tb;
  logic [38:0] pc;
  logic [63:0] addr, cfg, maincfg;
  logic [1:0] mode;
  logic valid, ld;
  wire s_trusted,u_trusted,can_rd,can_wr,deny,sl,ss,ul,us;
  integer n=0;
  DasicsChecker dut(
    .io_isu_pc(pc), .io_isu_addr(addr), .io_csr_pc(pc), .io_csr_pmode(mode),
    .io_csr_MainCfg(maincfg), .io_csr_LibCfgBase(cfg),
    .io_csr_UMainBoundLo(64'h1000), .io_csr_UMainBoundHi(64'h2000),
    .io_csr_SMainBoundLo(64'h1000), .io_csr_SMainBoundHi(64'h2000),
    .io_alu_RedirectValid(1'b0), .io_alu_RedirectTarget(64'b0),
    .io_csr_ReturnPC(64'b0), .io_csr_MaincallEntry(64'b0), .io_csr_ActiveZoneReturnPC(64'b0),
    .io_csr_JumpCfgBase(64'b0),
    .io_csr_JumpBoundHiList_0(64'b0), .io_csr_JumpBoundLoList_0(64'b0),
    .io_csr_JumpBoundHiList_1(64'b0), .io_csr_JumpBoundLoList_1(64'b0),
    .io_csr_JumpBoundHiList_2(64'b0), .io_csr_JumpBoundLoList_2(64'b0),
    .io_csr_JumpBoundHiList_3(64'b0), .io_csr_JumpBoundLoList_3(64'b0),
    .io_csr_LibBoundLoList_0(64'h4000), .io_csr_LibBoundHiList_0(64'h4100),
    .io_csr_LibBoundLoList_1(64'h4200), .io_csr_LibBoundHiList_1(64'h4300),
    .io_csr_LibBoundLoList_2(64'h4400), .io_csr_LibBoundHiList_2(64'h4500),
    .io_csr_LibBoundLoList_3(64'h4600), .io_csr_LibBoundHiList_3(64'h4700),
    .io_csr_LibBoundLoList_4(64'h4800), .io_csr_LibBoundHiList_4(64'h4900),
    .io_csr_LibBoundLoList_5(64'h4a00), .io_csr_LibBoundHiList_5(64'h4b00),
    .io_csr_LibBoundLoList_6(64'h4c00), .io_csr_LibBoundHiList_6(64'h4d00),
    .io_csr_LibBoundLoList_7(64'h4e00), .io_csr_LibBoundHiList_7(64'h4f00),
    .io_csr_LibBoundLoList_8(64'h5000), .io_csr_LibBoundHiList_8(64'h5100),
    .io_csr_LibBoundLoList_9(64'h5200), .io_csr_LibBoundHiList_9(64'h5300),
    .io_csr_LibBoundLoList_10(64'h5400), .io_csr_LibBoundHiList_10(64'h5500),
    .io_csr_LibBoundLoList_11(64'h5600), .io_csr_LibBoundHiList_11(64'h5700),
    .io_csr_LibBoundLoList_12(64'h5800), .io_csr_LibBoundHiList_12(64'h5900),
    .io_csr_LibBoundLoList_13(64'h5a00), .io_csr_LibBoundHiList_13(64'h5b00),
    .io_csr_LibBoundLoList_14(64'h5c00), .io_csr_LibBoundHiList_14(64'h5d00),
    .io_csr_LibBoundLoList_15(64'h5e00), .io_csr_LibBoundHiList_15(64'h5f00),
    .io_isu_InSTrustedZone(s_trusted), .io_isu_InUTrustedZone(u_trusted),
    .io_isu_PermitLibLoad(can_rd), .io_isu_PermitLibStore(can_wr),
    .io_lsu_InSTrustedZone(s_trusted), .io_lsu_InUTrustedZone(u_trusted),
    .io_lsu_PermitLibLoad(can_rd), .io_lsu_PermitLibStore(can_wr),
    .io_lsu_addr(addr), .io_lsu_valid(valid), .io_lsu_IsLoad(ld), .io_lsu_Deny(deny),
    .io_csr_lsuSLibLoadFault(sl), .io_csr_lsuSLibStoreFault(ss),
    .io_csr_lsuULibLoadFault(ul), .io_csr_lsuULibStoreFault(us));
  task automatic probe(input logic [63:0] a,input bit load,input bit block_expected);
    logic [3:0] fault;
    begin
      addr=a; ld=load; #1;
      fault=(block_expected && valid) ? (mode==1 ? (ld ? 4'b1000 : 4'b0100) : (ld ? 4'b0010 : 4'b0001)) : 0;
      if(deny!==block_expected || {sl,ss,ul,us}!==fault)
        $fatal(1,"mode=%d pc=%h cfg=%h addr=%h ld=%b deny=%b faults=%b expected=%b", mode,pc,cfg,a,ld,deny,{sl,ss,ul,us},fault);
      n++;
    end
  endtask
  initial begin
    for(integer m=0;m<2;m++) begin
      mode=m[1:0]; maincfg=3; valid=1; pc=39'h2000;
      for(integer i=0;i<16;i++) begin
        for(integer p=0;p<4;p++) begin
          cfg=(64'h8 | 64'(p)) << (4*i);
          for(integer op=0;op<2;op++) begin
            probe(64'h3fff+512*i,op[0],1);
            probe(64'h4000+512*i,op[0],!p[op]);
            probe(64'h40ff+512*i,op[0],!p[op]);
            probe(64'h4100+512*i,op[0],1);
          end
        end
        cfg=64'h3 << (4*i);
        probe(64'h4000+512*i,1,1); probe(64'h4000+512*i,0,1);
      end
      cfg=0;
      pc=39'hfff; probe(0,1,1);
      pc=39'h1000; probe(0,1,0);
      pc=39'h1fff; probe(0,0,0);
      pc=39'h2000; probe(0,0,1);
      valid=0; probe(0,1,1); valid=1;
      maincfg=0; probe(0,0,0);
      $display("mode=%d cumulative checks=%0d",mode,n);
    end
    if(n!=1100) $fatal(1,"case count");
    $display("PASS %0d checker vectors",n); $finish;
  end
endmodule
