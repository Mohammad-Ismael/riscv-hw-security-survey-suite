`timescale 1ns/1ps

module tb_ftr_se_puf;
  logic         clk;
  logic         Resetn;
  logic         PUF_Go;
  logic [1:0]   Op_Type;
  logic         PUF_Done;
  logic [0:7]   Challenge_Seed;
  logic [255:0] data_in;
  logic [0:95]  i_helper;
  logic [255:0] data_out;

  PUF_Top dut_puf (
    .PUF_Go         ( PUF_Go ),
    .Op_Type        ( Op_Type ),
    .clk            ( clk ),
    .Resetn         ( Resetn ),
    .PUF_Done       ( PUF_Done ),
    .Challenge_Seed ( Challenge_Seed ),
    .data_in        ( data_in ),
    .i_helper       ( i_helper ),
    .data_out       ( data_out )
  );

  // Also instantiate full AXI4-Lite PUF_wrapper to verify peripheral integration
  logic        S_AXI_AWREADY;
  logic        S_AXI_WREADY;
  logic [1:0]  S_AXI_BRESP;
  logic        S_AXI_BVALID;
  logic        S_AXI_ARREADY;
  logic [31:0] S_AXI_RDATA;
  logic [1:0]  S_AXI_RRESP;
  logic        S_AXI_RVALID;

  logic [6:0] addr;
  logic [31:0] wd;
  logic [3:0] strb;
  logic [2:0] prot;
  logic wr,rd;
  PUF_wrapper #(
    .C_S_AXI_DATA_WIDTH ( 32 ),
    .C_S_AXI_ADDR_WIDTH ( 7 )
  ) dut_wrapper (
    .S_AXI_ACLK    ( clk ),
    .S_AXI_ARESETN ( Resetn ),
    .S_AXI_AWADDR  ( addr ),
    .S_AXI_AWPROT  ( 3'd0 ),
    .S_AXI_AWVALID ( wr ),
    .S_AXI_AWREADY ( S_AXI_AWREADY ),
    .S_AXI_WDATA   ( wd ),
    .S_AXI_WSTRB   ( strb ),
    .S_AXI_WVALID  ( wr ),
    .S_AXI_WREADY  ( S_AXI_WREADY ),
    .S_AXI_BRESP   ( S_AXI_BRESP ),
    .S_AXI_BVALID  ( S_AXI_BVALID ),
    .S_AXI_BREADY  ( 1'b1 ),
    .S_AXI_ARADDR  ( addr ),
    .S_AXI_ARPROT  ( prot ),
    .S_AXI_ARVALID ( rd ),
    .S_AXI_ARREADY ( S_AXI_ARREADY ),
    .S_AXI_RDATA   ( S_AXI_RDATA ),
    .S_AXI_RRESP   ( S_AXI_RRESP ),
    .S_AXI_RVALID  ( S_AXI_RVALID ),
    .S_AXI_RREADY  ( 1'b1 )
  );

  initial clk = 1'b0;
  always #5.0 clk = ~clk; // 100 MHz (10.0 ns)

  initial #200000 $fatal(1,"timeout");

  // Address and data are presented together. Sample after the active edge.
  task automatic write_reg(input int index, input logic [31:0] value,
                           input logic [3:0] mask=4'hf);
    @(negedge clk); addr=7'(index*4); wd=value; strb=mask; wr=1;
    do @(posedge clk); while (!(S_AXI_AWREADY && S_AXI_WREADY));
    @(negedge clk); wr=0;
    do @(posedge clk); while (!S_AXI_BVALID);
    if(S_AXI_BRESP!==0) $fatal(1,"write response %d",index);
  endtask

  task automatic read_reg(input int index, output logic [31:0] value);
    @(negedge clk); addr=7'(index*4); rd=1;
    do @(posedge clk); while (!S_AXI_ARREADY);
    @(negedge clk); rd=0;
    do @(posedge clk); while (!S_AXI_RVALID);
    if(S_AXI_RRESP!==0) $fatal(1,"read response %d",index);
    value=S_AXI_RDATA;
  endtask

  task automatic direct(input bit mode, output logic [255:0] result);
    int n;
    @(negedge clk); Op_Type={1'b0,mode}; PUF_Go=1;
    @(negedge clk); PUF_Go=0;
    @(negedge clk);
    if(PUF_Done!==0) $fatal(1,"no busy");
    n=1;
    while(!PUF_Done && n<400) begin @(negedge clk); n++; end
    if(PUF_Done!==1 || $isunknown(data_out)) $fatal(1,"completion");
    // The first low sample starts the busy interval.
    if(n-1 != (mode ? 286 : 260)) $fatal(1,"busy duration %d",n-1);
    result=data_out;
    $display("direct mode=%b seed=%h cycles_after_go_low=%d busy_cycles=%d response=%064h",mode,Challenge_Seed,n,n-1,result);
  endtask

  task automatic wrapped(input bit mode, input logic [255:0] expected);
    logic [31:0] v;
    write_reg(1,mode);
    write_reg(0,1);
    write_reg(0,0);
    read_reg(22,v);
    if(v!==0) $fatal(1,"missing busy");
    while(v==0) read_reg(22,v);
    if(v!==1) $fatal(1,"status");
    for(int j=0;j<8;j++) begin
      prot=3'(j);
      for(int i=0;i<8;i++) begin
        read_reg(14+i,v);
        if(v!==expected[i*32+:32]) $fatal(1,"mode=%b prot=%d word=%d got=%h expected=%h",mode,j,i,v,expected[i*32+:32]);
      end
    end
    $display("PASS mode=%b AXI readback: 8 ARPROT values x 8 words",mode);
  endtask

  logic [255:0] a,b,c;
  logic [31:0] r;
  initial begin
    addr=0; prot=0; wd=0; strb=0; wr=0; rd=0;
    Resetn=0; PUF_Go=0; Op_Type=0; Challenge_Seed=8'ha5;
    data_in={8{32'hcafebabe}}; i_helper=0;
    repeat(5) @(negedge clk); Resetn=1;
    repeat(3) @(negedge clk);
    direct(0,a);
    direct(0,b);
    if(a!==b || a[63:0]!==64'h395720baf8ddec05) $fatal(1,"enrollment");
    Challenge_Seed=8'h5a;
    direct(0,c);
    if(c===a) $fatal(1,"seed change");
    Challenge_Seed=8'ha5;
    direct(1,b);
    direct(1,c);
    if(b!==c || b[63:0]!==64'h3da74ba18fae7000) $fatal(1,"decode repeat");
    $display("PASS repeatability and enrollment seed variation");
    for (int bit_index=0; bit_index<32; bit_index++) begin
      write_reg(2,32'b1 << bit_index);
      if (dut_wrapper.UUT.Challenge_Seed !== 8'(32'b1 << bit_index))
        $fatal(1,"seed mapping bit %0d",bit_index);
    end
    $display("PASS 32 one-hot seed writes: low byte reaches core");
    write_reg(2,32'h12345600);
    write_reg(2,32'hffffffa5,1);
    read_reg(2,r);
    if(r!==32'h123456a5) $fatal(1,"strobe %h",r);
    for(int i=3;i<6;i++) write_reg(i,0);
    for(int i=6;i<14;i++) write_reg(i,32'hcafebabe);
    wrapped(0,a);
    wrapped(1,b);
    $display("PASS byte strobe, busy/done and full response comparisons");
    for(int i=0;i<8;i++) begin
      data_in[i*32+:32]=32'h13572460+i;
      write_reg(6+i,data_in[i*32+:32]);
      read_reg(6+i,r);
      if(r!==data_in[i*32+:32]) $fatal(1,"input %d",i);
    end
    direct(0,a);
    wrapped(0,a);
    direct(1,b);
    i_helper=96'h12345678_90abcdef_13579bdf;
    for(int i=0;i<3;i++) begin
      write_reg(3+i,i_helper[i*32+:32]);
      read_reg(3+i,r);
      if(r!==i_helper[i*32+:32]) $fatal(1,"helper %d",i);
    end
    direct(1,c);
    if(b===c) $fatal(1,"helper variation");
    $display("helper variation changed response=%b",b!==c);
    wrapped(1,c);
    $display("PASS distinct input and helper word ordering");
    $finish;
  end
endmodule
