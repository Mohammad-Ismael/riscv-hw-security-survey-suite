module tb;
 logic clock=0,reset=1,io_rst=0,io_rw=0;
 logic [15:0] io_id=0;
 logic [63:0] io_taraddr=0;
 wire io_red;
 DFILdOptBuf dut(.*);
 integer count=0;
 task automatic tick;
   #1; clock=1; #1; clock=0; #1;
 endtask
 task automatic probe(input logic [15:0] id,input logic [63:0] addr,input logic hit);
   io_id=id; io_taraddr=addr; #1;
   if(io_red !== hit) $fatal(1,"id=%h addr=%h expected=%b got=%b",id,addr,hit,io_red);
   count++;
 endtask
 initial begin
   tick(); reset=0; io_rw=1;
   for(int i=1;i<=64;i++) begin
     probe(16'(i),64'h100000000+64'(i),0); tick();
   end
   for(int i=1;i<=64;i++) begin
     probe(16'(i),64'h100000000+64'(i),1);
     probe(16'(i+1),64'h100000000+64'(i),0);
     probe(16'(i),64'(i),0);
   end
   probe(65,65,0); tick();
   probe(1,64'h100000001,0);
   probe(2,64'h100000002,1);
   io_rw=0; tick(); probe(2,64'h100000002,0);
   probe(65,65,1);
   io_rst=1; tick(); io_rst=0; probe(65,65,0);
   if(count!=262) $fatal;
   $display("PASS %0d buffer comparisons",count); $finish;
 end
endmodule
