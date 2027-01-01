# CHERI-Crypt original VCS test

**Observed outcome.** Mixed. The unencrypted control completed in 91 cycles with marker 0x5A and no code or data writes. The encrypted run timed out at the testbench limit of 20,000 cycles after 16 code writes and 32 data writes.

**Scope.** The default run did not complete both modes. Verilator completed both. Other initialization experiments are separate and cannot turn this timeout into a pass.

This summary was checked against the archived VCS run and the [original testbench](../tb.sv). No new simulation was run. See the [benchmark report](../result.md) and [original Verilator observations](../verilator/sim.log).

SHA-256 of the archived log, using the original Git blob bytes: `5a111f6a93515178fe0c40df06452fec496a2b1ab4f21dc4d3af105c3c6bbe05`.
