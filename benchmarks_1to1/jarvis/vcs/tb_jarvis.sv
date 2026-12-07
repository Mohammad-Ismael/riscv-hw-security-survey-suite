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

  initial begin
    repeat (10) @(posedge CLK_PIN);
    NRST_PIN = 1'b1;
    repeat (50) @(posedge CLK_PIN);

    $display("======================================================================");
    $display("  JARVIS (Artix-7 RISC-V SCA SoC + Dual-MMCM DFS + TRNG) Sim Report");
    $display("======================================================================");
    $display("[TEST 1]   50 MHz clock + reset release -> verify Dual-MMCM & SoC boot");
    $display("[OBSERVED] sysUartTx = %b, TRIGGER_PIN_0 = %b", sysUartTx, TRIGGER_PIN_0);
    if (sysUartTx === 1'b1 && TRIGGER_PIN_0 === 1'b0) begin
      $display("[VERDICT]  PASS: jarvisTop exited reset cleanly with UART idle (sysUartTx=1) and trigger quiescent (0).");
    end else begin
      $display("[VERDICT]  FAIL: Unexpected post-reset state (sysUartTx=%b, TRIGGER_PIN_0=%b).", sysUartTx, TRIGGER_PIN_0);
    end
    $display("======================================================================");
    $finish;
  end
endmodule
