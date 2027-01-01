# DASICS original VCS test

**Observed outcome.** Pass. The standalone checker satisfied 550 vectors in each of two modes, for 1,100 total. The second counter is cumulative.

**Scope.** The original Verilator count agrees. This test observes checker outputs with directly supplied settings. It does not establish pipeline suppression. The 2,496 additional checks belong to the Verilator extension.

This summary was checked against the archived VCS run and the [original testbench](../tb.sv). No new simulation was run. See the [benchmark report](../result.md) and [original Verilator observations](../verilator/sim.log).

SHA-256 of the archived log, using the original Git blob bytes: `1af42814f6a27e2e15aff0500a52fcdbe45ace8661e620ecfd2e2b5e28d0af49`.
