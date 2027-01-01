`timescale 1ns/1ps
module tb;
  logic clk=0, reset=1;
  logic [31:0] ram[0:32767];
  logic [16:0] addr;
  logic [3:0] id, rid, strb;
  logic [7:0] len;
  logic [31:0] data,rd,result;
  logic av,wr,wv,br,rr,done,last;
  logic rv=0,bv=0,pending=0;
  logic [14:0] wa;
  logic [3:0] bid;

  logic [31:0] original[0:223];
  logic [15:0] code_seen=0;
  logic [31:0] data_seen=0;
  integer variant,stall,cycles=0;
  logic [31:0] marker;
  wire ready=!(rv||bv||pending) && (stall==0 || cycles%3!=0);
  integer mode,cw=0,dw=0,fetches=0;
  always #5 clk=~clk;
  wire accept=ready && av && wr;
  wire [14:0] target=pending ? wa : addr[16:2];
  Core dut(.clk(clk),.reset(reset),.io_byteDev_rdata_valid(1'b0),.io_byteDev_rdata_payload(8'b0),
    .io_testDev_valid(done),.io_testDev_payload(result),
    .io_axi_arw_valid(av),.io_axi_arw_ready(ready),.io_axi_arw_payload_id(id),
    .io_axi_arw_payload_addr(addr),.io_axi_arw_payload_write(wr),.io_axi_arw_payload_len(len),
    .io_axi_r_valid(rv),.io_axi_r_ready(rr),.io_axi_r_payload_id(rid),
    .io_axi_r_payload_resp(2'b0),.io_axi_r_payload_data(rd),.io_axi_r_payload_last(1'b1),
    .io_axi_w_valid(wv),.io_axi_w_ready(pending || accept),.io_axi_w_payload_data(data),
    .io_axi_w_payload_last(last),.io_axi_w_payload_strb(strb),
    .io_axi_b_valid(bv),.io_axi_b_ready(br),.io_axi_b_payload_id(bid),.io_axi_b_payload_resp(2'b0));
  initial begin
    if(!$value$plusargs("MODE=%d",mode)) $fatal(1,"MODE required");
    for(integer i=0;i<32768;i++) ram[i]=0;
    if(mode==1) $readmemh("../case1.hex",ram,0,223);
    else $readmemh("../case0.hex",ram,0,223);
    if(!$value$plusargs("VARIANT=%d",variant) || !$value$plusargs("STALL=%d",stall))
      $fatal(1,"missing parameters");
    case(variant)
      0: marker=90;
      1: marker=341;
      2: marker=1023;
      default: $fatal(1,"variant");
    endcase
    if(ram[128]!==32'h05a00e13) $fatal(1,"unexpected program");
    ram[128]=(marker<<20)|32'he13;
    if(variant!=0)
      for(int i=192;i<208;i++) ram[i]=32'habc00000 + i + 256*variant;
    for(int i=0;i<224;i++) original[i]=ram[i];
    repeat(8) @(negedge clk); reset=0;
  end
  always @(posedge clk) if(!reset) begin
    cycles<=cycles+1;
    if(rv && rr) rv<=0;
    if(bv && br) bv<=0;
    if($test$plusargs("TRACE") && cycles<650 && dut.pipeline.execute_arbitration_isValid)
      $display("T%0d pc=%h trap=%b cause=%h",cycles,dut.pipeline.execute_out_PC,dut.pipeline.execute_out_HAS_TRAPPED,dut.pipeline.execute_out_CEXC_CAUSE);
    if(av && ready) begin
      if(len!==0) $fatal(1,"unexpected AXI burst");
      if($test$plusargs("TRACE")) $display("%0d %h W=%b",cycles,addr,wr);
      if(wr) begin wa<=addr[16:2]; bid<=id; pending<=1; end
      else begin
        rd<=ram[addr[16:2]]; rid<=id; rv<=1;
        if(addr==17'h200) fetches<=fetches+1;
      end
    end
    if((pending || accept) && wv) begin
      pending<=0; bv<=1;
      if(!last) $fatal(1,"unexpected W beat");
      for(integer j=0;j<4;j++) if(strb[j]) ram[target][8*j+:8]<=data[8*j+:8];
      if(mode==0 || strb!==4'hf) $fatal(1,"unexpected write or partial strobe");
      if(target>=128 && target<144) begin
        code_seen[target-128]<=1;
        cw<=cw+1;
      end
      else if(target>=192 && target<224) begin
        data_seen[target-192]<=1;
        dw<=dw+1;
      end else $fatal(1,"write outside allocated regions %h",target);

    end
    if(done) begin
      $display("mode=%0d cycles=%0d marker=%h code_writes=%0d data_writes=%0d code0=%h",mode,cycles,result,cw,dw,ram[128]);
      if(result!==marker || fetches==0) $fatal(1,"marker or code read");
      if(mode==0) begin
        for(int i=0;i<224;i++)
          if(ram[i]!==original[i]) $fatal(1,"control memory changed");
      end else begin
        if(code_seen!=='1 || data_seen!=='1 || cw!=16 || dw!=32)
          $fatal(1,"incomplete or duplicate writes");
        if(ram[128]===original[128]) $fatal(1,"first instruction unchanged");
      end
      $display("PASS mode=%0d variant=%0d stall=%0d",mode,variant,stall);
      $finish;
    end
    if(cycles>20000) $fatal(1,"timeout");
  end
endmodule
