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
 task automatic seed(input logic [4:0] index,input bit value);
   io_valid=0; io_seed=1; io_out=index; io_tag=value;
   gold[index]=value; tick();
 endtask
 task automatic update(input logic [4:0] a,b,d,input bit merge);
   logic [31:0] before_edge;
   before_edge=gold;
   io_valid=1; io_seed=0; io_in1=a; io_in2=b; io_out=d;
   io_fn=merge ? 5'd7 : 5'd9;
   gold[d]=before_edge[a] | (merge & before_edge[b]);
   tick(); count++;
 endtask
 initial begin
   tick(); reset=0;
   for(int a=0;a<32;a++) for(int b=0;b<32;b++)
     for(int d=0;d<32;d++) for(int f=0;f<2;f++)
       for(int v=0;v<4;v++) begin
         // A shared source has only two possible tag assignments.
         if(a!=b || v[0]==v[1]) begin
           seed(a[4:0],v[0]);
           seed(b[4:0],v[1]);
           if(d!=a && d!=b) seed(d[4:0],~(v[0] | (f[0]&v[1])));
           update(a[4:0],b[4:0],d[4:0],f[0]);
         end
       end
   if(count!=258048) $fatal(1,"matrix count");
   $display("PASS %0d operand and tag combinations",count);
   // Chain updates without seeding between edges, then clear by copying zero.
   seed(0,1); seed(31,0);
   for(int i=1;i<=30;i++) update(5'(i-1),31,i[4:0],i[0]);
   for(int i=0;i<=30;i++) update(31,i[4:0],i[4:0],0);
   if(count!=258109 || gold!==0) $fatal(1,"chain");
   $display("PASS 61 dependent propagation and clearing updates");
   seed(15,1); io_seed=0; io_valid=0;
   io_out=15; io_in1=31; io_fn=9; tick();
   reset=1; gold=0; tick();
   $display("PASS %0d updates, idle and reset",count);
   $finish;
 end
endmodule
