  logic start_trace = 0, capture_trace = 0;
  wire [31:0] addresses[4], payloads[4], address_tags[4], payload_tags[4];
  wire [31:0] raw_addr[4], raw_data[4];
  wire [3:0] missed_addr, missed_data;
  for (genvar j=0; j<4; j++) begin
    TraceDependency addr_dep(clk_i, start_trace, capture_trace,
      bus_addresses[j], bus_address_tags[j], addresses[j], raw_addr[j], address_tags[j], missed_addr[j]);
    TraceDependency data_dep(clk_i, start_trace, capture_trace,
      bus_payloads[j], bus_payload_tags[j], payloads[j], raw_data[j], payload_tags[j], missed_data[j]);
  end

  int replays=0, refined=0;
  task automatic execute(input logic [31:0] data, sources, k, ix, input bit baseline);
    @(negedge clk_i);
    rst_ni=0; value=data; labels=sources; keep=k; index_mask=ix;
    repeat (5) @(negedge clk_i);
    rst_ni=1;
    repeat (80) @(negedge clk_i);
    if (reads!=1 || writes!=4) $fatal(1,"Trace diverged");
    start_trace=baseline; capture_trace=!baseline;
    @(negedge clk_i);
    start_trace=0; capture_trace=0;
  endtask

  // Deposit the binary execution number into the marked input positions.
  // This driver does not compute instruction results or expected addresses.
  task automatic measure(input logic [31:0] data, sources, k, ix);
    logic [31:0] alternative;
    int bit_index;
    execute(data,sources,k,ix,1);
    for (int n=1; n<(1 << $countones(sources)); n++) begin
      alternative=data;
      bit_index=0;
      for (int j=0;j<32;j++) if (sources[j]) begin
        alternative[j]=data[j]^n[bit_index];
        bit_index++;
      end
      execute(alternative,sources,k,ix,0);
      replays++;
    end
    if (|missed_addr || |missed_data) $fatal(1,"Missing raw dependency");
    for (int j=0;j<4;j++) begin
      if (raw_data[j]!==payload_tags[j]) $fatal(1,"Data mask changed");
      if (raw_addr[j]!==address_tags[j]) refined++;
    end
  endtask
