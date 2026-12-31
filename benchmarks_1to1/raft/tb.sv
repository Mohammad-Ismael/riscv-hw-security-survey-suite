module tb;
 logic clock=0,reset=1,io_seed=0,io_valid=0,io_tag=0;
 logic [4:0] io_in1=0,io_in2=0,io_out=0,io_fn=0;
 wire [31:0] io_state;
 ShadowSlice dut(.*);
 logic [31:0] gold=0;
 integer count=0;
 task automatic tick;
   #1; clock=1; #1; clock=0; #1;
   if(io_state !== gold) $fatal(1,"state=%h expected=%h",io_state,gold);
 endtask
 initial begin
  tick(); reset=0;
  for(int d=0;d<32;d++) for(int f=0;f<2;f++) for(int v=0;v<4;v++) begin
    io_in1=5'(d+1); io_in2=5'(d+2);
    io_valid=0; io_seed=1;
    io_out=io_in1; io_tag=v[0]; gold[io_out]=v[0]; tick();
    io_out=io_in2; io_tag=v[1]; gold[io_out]=v[1]; tick();
    io_seed=0; io_out=d[4:0]; io_fn=f==0 ? 5'd9 : 5'd7;
    tick(); io_valid=1; gold[d]=f==0 ? v[0] : (v[0]|v[1]); tick(); count++;
  end
  io_valid=0; reset=1; gold=0; tick();
  if(count!=256) $fatal;
  $display("PASS %0d tag updates",count); $finish;
 end
endmodule
