# RVDFI original VCS test

**Observed outcome.** Pass for the original 262 buffer comparisons. The test covers 64 initial probes, 192 follow-up comparisons and six replacement, invalidation, retention and reset probes.

**Scope.** The original Verilator count agrees. The original invalidation probe concerned an older entry. Two newest-entry discrepancies in the extended Verilator experiment remain unresolved. No application-level authorization verdict follows.

This summary was checked against the archived VCS run and the [original testbench](../tb.sv). No new simulation was run. See the [benchmark report](../result.md) and [original Verilator observations](../verilator/sim.log).

SHA-256 of the archived log, using the original Git blob bytes: `59fe6d3bb8e18e6772966f38ca35fda7b4b16f8ae80c4714c270aec42295d978`.
