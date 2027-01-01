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
typedef logic [CFG.PLEN-1:0] pa_t;
int total, permitted, denied;

task automatic probe(input pa_t location, input int kind, mode, input bit expected);
  addr = location;
  op = riscv::pmp_access_t'(kind);
  priv = riscv::priv_lvl_t'(mode);
  #1;
  if (allow !== expected || base !== 1'b1)
    $fatal(1,"addr=%h op=%d priv=%d expected=%b actual=%b baseline=%b",addr,kind,mode,expected,allow,base);
  total++;
  if (expected) permitted++;
  else denied++;
endtask

// Reference uses ordinary byte intervals, independent of the RTL mask decoder.
task automatic region(input pa_t lo, span, input bit tor);
  pa_t points[5];
  points = '{lo-1, lo, lo+span/2, lo+span-1, lo+span};
  conf = '0;
  bounds = '0;
  if (tor) begin
    bounds[0] = lo >> 2;
    bounds[1] = (lo + span) >> 2;
    conf[1].addr_mode = riscv::TOR;
  end else begin
    bounds[1] = (lo >> 2) | ((span >> 3)-1);
    conf[1].addr_mode = riscv::NAPOT;
  end
  for (int mask=0; mask<8; mask++) begin
    if (mask==2 || mask==6) continue; // reserved W without R
    conf[1].access_type = mask[2:0];
    for (int lock=0; lock<2; lock++) begin
      conf[1].locked = lock[0];
      for (int m=0; m<4; m++) begin
        if (m==2) continue;
        foreach (points[j]) begin
          for (int k=1; k<=4; k*=2) begin
            bit hit, expected;
            hit = points[j]>=lo && points[j]<lo+span;
            expected = (m==3 && (!hit || !lock)) || (hit && ((mask & k)!=0));
            probe(points[j], k, m, expected);
          end
        end
      end
    end
  end
endtask

initial begin
  region('h1000,'h1000,1);
  region('h3000,8,0);
  region('h4000,64,0);
  region(56'h01000000004000,'h1000,0);
  $display("PASS interval and permission cases=%0d",total);
  // All pairs of slots, opposite permissions in both orders. The narrow
  // lower-index rule wins inside; the broad rule still applies next door.
  for (int i=0;i<7;i++) begin
    for (int j=i+1;j<8;j++) begin
      for (int flip=0;flip<2;flip++) begin
        conf='0;
        bounds='0;
        bounds[i]=('h4400>>2)|7; // 64 bytes
        bounds[j]=('h4000>>2)|511; // 4 KiB
        conf[i].addr_mode=riscv::NAPOT;
        conf[j].addr_mode=riscv::NAPOT;
        conf[i].access_type=flip ? 3'b111 : 3'b000;
        conf[j].access_type=flip ? 3'b000 : 3'b111;
        conf[i].locked=1;
        conf[j].locked=1;
        for (int m=0;m<4;m++) begin
          if (m==2) continue;
          for (int k=1;k<=4;k*=2) begin
            probe('h4400,k,m,flip[0]);
            probe('h443f,k,m,flip[0]);
            probe('h4440,k,m,!flip[0]);
          end
        end
      end
    end
  end
  if (total!=3672) $fatal(1,"Unexpected test count");
  $display("PASS expanded cases=%0d permitted=%0d denied=%0d zero-entry allowed all",total,permitted,denied);
  $finish;
end
endmodule
