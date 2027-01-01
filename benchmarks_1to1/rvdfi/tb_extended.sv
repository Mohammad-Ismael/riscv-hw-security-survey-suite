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
 integer deviations=0;
 task automatic push(input logic [15:0] id,input logic [63:0] addr);
   io_rw=1; io_id=id; io_taraddr=addr; tick();
 endtask
 task automatic invalidate(input logic [63:0] addr);
   io_rw=0; io_id=16'hffff; io_taraddr=addr; tick();
 endtask
 task automatic check_pair(input logic [15:0] id,input logic [63:0] addr,input bit hit);
   io_rw=1; io_id=id; io_taraddr=addr; #1;
   count++;
   if(io_red!==hit) begin
     deviations++;
     $display("MISMATCH check=%0d id=%h addr=%h expected=%b observed=%b",count,id,addr,hit,io_red);
   end
 endtask
 task automatic clear_buffer;
   io_rst=1; tick(); io_rst=0;
 endtask
 initial begin
   tick(); reset=0;
   // Sweep three complete windows, checking all retained and evicted pairs.
   for(int i=1;i<=192;i++) begin
     push(16'(i),64'h8000000000000000+8*64'(i));
     for(int j=1;j<=i;j++)
       check_pair(16'(j),64'h8000000000000000+8*64'(j),j>i-64);
   end
   $display("replacement checks=%0d deviations=%0d",count,deviations);
   // Store to one of 64 distinct addresses, then inspect all 64 pairs.
   for(int k=1;k<=64;k++) begin
     clear_buffer();
     for(int i=1;i<=64;i++) push(16'(i),8*64'(i));
     invalidate(8*64'(k));
     for(int j=1;j<=64;j++) check_pair(16'(j),8*64'(j),j!=k);
   end
   $display("after invalidation checks=%0d deviations=%0d",count,deviations);
   // Multiple IDs share one address. Preserve a disjoint control.
   clear_buffer();
   push(16'h8001,64'h100000010);
   for(int i=1;i<=63;i++) push(16'(i),64'h10);
   for(int i=1;i<=63;i++) check_pair(16'(i),64'h10,1);
   invalidate(64'h10);
   for(int i=1;i<=63;i++) check_pair(16'(i),64'h10,0);
   check_pair(16'h8001,64'h100000010,1);
   clear_buffer();
   for(int i=1;i<=63;i++) check_pair(16'(i),64'h10,0);
   check_pair(16'h8001,64'h100000010,0);
   if(count!=22815) $fatal(1,"count %0d",count);
   $display("checks=%0d deviations=%0d",count,deviations);
   if(deviations!=0) $fatal(1,"buffer contract");
   $finish;
 end
endmodule
