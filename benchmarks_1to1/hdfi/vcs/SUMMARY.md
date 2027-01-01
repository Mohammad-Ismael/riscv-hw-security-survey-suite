# HDFI original VCS test

**Observed outcome.** Detection passed in all four combinations. Both matching loads wrote once without alarms. Each of the two mismatches raised an alarm, raised no trap and still wrote once. Enforcement failed on both mismatches.

**Scope.** The original Verilator test agrees. The seven-cycle observation window and directly supplied core responses limit this conclusion. The 186 additional mismatches are a separate Verilator result.

This summary was checked against the archived VCS run and the [original testbench](../tb.sv). No new simulation was run. See the [benchmark report](../result.md) and [original Verilator observations](../verilator/sim.log).

SHA-256 of the archived log, using the original Git blob bytes: `f7eaf0462d4f99fdb590348d5dd95c233e8fd0bed8933e53d6f3f8734d3625ea`.
