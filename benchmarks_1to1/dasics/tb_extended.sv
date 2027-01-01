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
    .io_csr_SMainBoundLo(64'h2000), .io_csr_SMainBoundHi(64'h3000),
    .io_alu_RedirectValid(1'b0), .io_alu_RedirectTarget(64'b0),
    .io_csr_ReturnPC(64'b0), .io_csr_MaincallEntry(64'b0), .io_csr_ActiveZoneReturnPC(64'b0),
    .io_csr_JumpCfgBase(64'b0),
    .io_csr_JumpBoundHiList_0(64'b0), .io_csr_JumpBoundLoList_0(64'b0),
    .io_csr_JumpBoundHiList_1(64'b0), .io_csr_JumpBoundLoList_1(64'b0),
    .io_csr_JumpBoundHiList_2(64'b0), .io_csr_JumpBoundLoList_2(64'b0),
    .io_csr_JumpBoundHiList_3(64'b0), .io_csr_JumpBoundLoList_3(64'b0),
    .io_csr_LibBoundLoList_0(64'h4000), .io_csr_LibBoundHiList_0(64'h4100),
    .io_csr_LibBoundLoList_1(64'h4080), .io_csr_LibBoundHiList_1(64'h4180),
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
  // State 0..3 keeps the rights bits but clears valid. State 4..7 enables them.
  function automatic logic [3:0] slot(input logic [2:0] state);
    return {state[2],1'b0,state[1:0]};
  endfunction

  task automatic pair(input logic [63:0] a, input logic [1:0] rights);
    probe(a,1,!rights[1]);
    probe(a,0,!rights[0]);
  endtask

  initial begin
    valid=1;
    for(int m=0;m<2;m++) begin
      mode=m[1:0]; maincfg=3; pc=39'h3000;
      // Slot 0 alone, intersection, slot 1 alone, and neither.
      for(int a=0;a<8;a++) for(int b=0;b<8;b++) begin
        logic [1:0] left,right;
        cfg={56'd0,slot(b[2:0]),slot(a[2:0])};
        left=a>=4 ? a[1:0] : 0;
        right=b>=4 ? b[1:0] : 0;
        pair('h3fff,0);
        pair('h4000,left);
        pair('h407f,left);
        pair('h4080,left|right);
        pair('h40ff,left|right);
        pair('h4100,right);
        pair('h417f,right);
        pair('h4180,0);
      end
    end
    if(n!=2048) $fatal(1,"overlap count");
    $display("PASS 2048 overlap and boundary checks");
    cfg=0;
    for(int m=0;m<2;m++) for(int mask=0;mask<4;mask++) begin
      logic [1:0] outside;
      mode=m[1:0]; maincfg=64'(mask);
      outside=mask[1-m] ? 0 : 3;
      pc='hfff;  pair(0,outside);
      pc='h1000; pair(0,m==0 ? 3 : outside);
      pc='h1001; pair(0,m==0 ? 3 : outside);
      pc='h1fff; pair(0,m==0 ? 3 : outside);
      pc='h2000; pair(0,m==1 ? 3 : outside);
      pc='h2001; pair(0,m==1 ? 3 : outside);
      pc='h2fff; pair(0,m==1 ? 3 : outside);
      pc='h3000; pair(0,outside);
    end
    if(n!=2176) $fatal(1,"privilege count");
    $display("PASS 128 privilege and independent enable checks");
    pc='h3000; maincfg=3;
    for(int m=0;m<2;m++) for(int i=0;i<16;i++) begin
      logic [63:0] base;
      mode=m[1:0];
      base=i==1 ? 64'h4080 : 64'h4000+512*i;
      cfg=64'hb<<(4*i); pair(base,3);
      cfg=64'ha<<(4*i); pair(base,2);
      cfg=64'h9<<(4*i); pair(base,1);
      cfg=64'h3<<(4*i); pair(base,0);
      cfg=64'hb<<(4*i); pair(base,3);
    end
    if(n!=2496) $fatal(1,"total count");
    $display("PASS 320 grant, change, invalidate and restore checks");
    $display("PASS %0d extended checker vectors",n);
    $finish;
  end
endmodule
