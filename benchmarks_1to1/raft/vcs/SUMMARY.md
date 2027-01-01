# Raft original VCS test

**Observed outcome.** Pass. All 256 one-bit register updates matched expectations across two operations, four source-tag combinations and 32 destinations.

**Scope.** The original Verilator count agrees. This is an extracted register update test, not a test of memory tags, compiler instrumentation or enforcement at sinks. Extended results are separate.

This summary was checked against the archived VCS run and the [original testbench](../tb.sv). No new simulation was run. See the [benchmark report](../result.md) and [original Verilator observations](../verilator/sim.log).

SHA-256 of the archived log, using the original Git blob bytes: `0613fe201cc845e44676ce151b516420ee009092219f383d46efb5cd653d4444`.
