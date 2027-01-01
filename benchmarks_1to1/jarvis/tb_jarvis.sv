`timescale 1ns/1ps
module tb_jarvis;
  logic CLK_PIN = 1'b0;
  logic NRST_PIN = 1'b0;
  logic sysUartTx;
  logic sysUartRx = 1'b1;
  logic TRIGGER_PIN_0;

  always #10 CLK_PIN = ~CLK_PIN; // 50 MHz (WORKING_FREQ = 50)

  jarvisTop dut (
    .CLK_PIN       (CLK_PIN),
    .NRST_PIN      (NRST_PIN),
    .sysUartTx     (sysUartTx),
    .sysUartRx     (sysUartRx),
    .TRIGGER_PIN_0 (TRIGGER_PIN_0)
  );

  int clock_edges = 0;
  int samples = 0;
  bit monitoring = 0;
  always @(posedge dut.clk) clock_edges++;

  // Detect output changes between samples as well as incorrect steady levels.
  always @(sysUartTx or TRIGGER_PIN_0)
    if (monitoring) $fatal(1, "Output transition during idle at %t", $time);

  task automatic sample_pins;
    #1;
    if ({dut.NRST_PIN_IBUF,dut.sysUartRx_IBUF} !== {NRST_PIN,sysUartRx})
      $fatal(1, "Reset or UART input did not propagate");
    if (monitoring) begin
      if ({sysUartTx,TRIGGER_PIN_0} !== 2'b10)
        $fatal(1, "Unexpected idle state at %t", $time);
      samples++;
    end
  endtask

  task automatic exercise(input int hold_cycles, idle_cycles, pulse_cycles);
    int start_edges;
    monitoring = 0;
    @(negedge CLK_PIN);
    NRST_PIN = 0;
    sysUartRx = 1;
    repeat (hold_cycles) begin
      sample_pins();
      @(negedge CLK_PIN);
    end
    NRST_PIN = 1;
    sample_pins();
    repeat (50) @(negedge CLK_PIN);
    monitoring = 1;
    start_edges = clock_edges;
    for (int i=0; i<idle_cycles; i++) begin
      // Short low pulses are input disturbances, not valid UART frames.
      sysUartRx = !(i >= 32 && i < 32 + pulse_cycles);
      sample_pins();
      @(posedge CLK_PIN);
      sample_pins();
      @(negedge CLK_PIN);
    end
    if (clock_edges - start_edges != idle_cycles)
      $fatal(1, "Unexpected modeled clock count %0d", clock_edges-start_edges);
    $display("PASS reset=%0d idle=%0d RX_low=%0d clock_edges=%0d",
             hold_cycles,idle_cycles,pulse_cycles,clock_edges-start_edges);
  endtask

  initial begin
    exercise(10,200,0);
    exercise(100,512,1);
    exercise(4,1024,2);
    exercise(16,2048,4);
    $display("PASS JARVIS: %0d idle samples", samples);
    $finish;
  end
endmodule
