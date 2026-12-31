# Candidate 13 — HDFI

**Partial reproduction.** The released Rocket core detects both tag mismatches in simulation. Neither raises a writeback exception in this test. Both commit the supplied data to x1. Do not count this run as full parity or as a verified security guarantee.

## Source and scope

- Song et al., [HDFI, IEEE S&P 2016](../../Papers/HDFI%20Hardware-Assisted%20Data-Flow%20Isolation.pdf), PDF pp. 5, 8–9. The paper specifies a memory exception on mismatch.
- [Upstream revision](https://github.com/sslab-gatech/hdfi/tree/b917c9e245ad1121549b300d9cb548d926a9cdeb). The [Rocket source](https://github.com/sslab-gatech/hdfi/blob/b917c9e245ad1121549b300d9cb548d926a9cdeb/chip/rocket/src/main/scala/rocket.scala#L345-L450) computes the mismatch flag at line 425. The DFI exception and cause assignments at lines 353, 362–363, 379 and 383 are commented out. The flag also drives simulation diagnostics.
- The test instantiates Rocket from DefaultTaggerCPPConfig and supplies instruction and data responses directly. It covers the core's LDCHK instructions. It excludes the cache, DFITaggerTop, operating system, compiler and application workloads. It cannot establish system-level protection or incremental area. The default untagged configuration still shares the modified core, so no unmodified Rocket delta is claimed.

## Simulation

The [testbench](tb.sv) supplies a valid tagged response at writeback, checks the instruction tag, observes the registered alarm and writeback exception for seven cycles, and checks writes to x1 and its stored value. Both [VCS](vcs/sim.log) and [Verilator](verilator/sim.log) returned the same observations.

| Instruction | Returned tag | Alarm | Exception | x1 writes | Paper behavior |
|---|---:|---:|---:|---:|---|
| LDCHK0 | 0 | 0 | 0 | 1 | PASS |
| LDCHK1 | 1 | 0 | 0 | 1 | PASS |
| LDCHK0 | 1 | 1 | 0 | 1 | FAIL |
| LDCHK1 | 0 | 1 | 0 | 1 | FAIL |

Detection 4/4. Mismatch enforcement 0/2. Both scripts intentionally return failure on the final enforcement assertion. The two matches are positive controls. The test follows the tagged-load cases in the upstream rv64ui tests using a custom memory model.

## Synthesis

| Quantity | Observation |
|---|---:|
| Yosys 0.71+211, hierarchy total | 32,381 generic cells |
| DC O-2018.06-SP5-3, reported cells | 33,281 |
| [Total cell area](design_compiler/area_hier.rpt) | 14,253.909522 µm² |
| Area divided by 310.8 | 45.862 kGE |
| [Worst reported path slack](design_compiler/timing.rpt) at 20 ns | +9.14 ns |
| [Dynamic / leakage power](design_compiler/power.rpt) | 954.7609 / 5.6579 µW |
| Power group total | 0.9604 mW |

SAED 14 nm RVT TT 0.8 V 25 °C, 50 MHz exploratory constraint, zero external delays. Power is a vectorless estimate. Simulation-only diagnostics may be optimized away. These figures describe the released core and exclude the full memory system.

## Reproduction on Linux

From this directory, with the pinned clone at ../../repositories/hdfi/repo, run bash generate.sh under Java 8. It compiles bundled Chisel with Scala 2.11.6 and changes only two reserved identifiers in generated Verilog (union and interconnect). Run each script independently with bash, including after the expected negative tests.

- vcs/run_vcs.sh (VCS T-2022.06-SP2)
- verilator/run_verilator.sh (Verilator 5.055)
- yosys/run_yosys.sh
- design_compiler/run_dc.sh

The generated RTL used for the reported run had SHA-256 194f07dff0c2f85555e3a77c4c7f4224af855c1ce7d14060fd9eb975eb7c80b3. The probe of T837[30] is specific to this elaboration. Verify the register array mapping if the generator changes.
